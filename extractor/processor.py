"""Batch processor coordinating native-text extraction, OCR fallback, and export."""

from __future__ import annotations

import json
import logging
from pathlib import Path

import pandas as pd

from config import AppConfig
from extractor.models import ExtractionResult, ReceiverFields
from extractor.ocr_utils import image_to_dataframe
from extractor.parsers import truncate_text
from extractor.reporting import build_app_report
from extractor.pdf_utils import (
    PDFProcessingError,
    extract_page_text,
    extract_page_words,
    get_page,
    has_usable_text_layer,
    iter_pdfs,
    open_document,
    render_page_to_image,
)
from extractor.template_extractor import parse_native_receiver_fields, parse_ocr_receiver_fields
from extractor.validators import evaluate_fields


class BatchProcessor:
    """Process a directory of PDFs and export structured extraction results."""

    def __init__(self, config: AppConfig) -> None:
        self.config = config
        self._ensure_directories()
        self.logger = self._configure_logging()

    def _ensure_directories(self) -> None:
        self.config.input_dir.mkdir(parents=True, exist_ok=True)
        self.config.output_dir.mkdir(parents=True, exist_ok=True)
        self.config.log_dir.mkdir(parents=True, exist_ok=True)

    def _configure_logging(self) -> logging.Logger:
        logger = logging.getLogger("irsaliye_converter")
        logger.setLevel(logging.INFO)
        logger.handlers.clear()

        formatter = logging.Formatter(
            "%(asctime)s | %(levelname)s | %(name)s | %(message)s"
        )

        file_handler = logging.FileHandler(
            self.config.log_dir / self.config.output.log_file_name,
            encoding="utf-8",
        )
        file_handler.setFormatter(formatter)
        logger.addHandler(file_handler)

        console_handler = logging.StreamHandler()
        console_handler.setFormatter(formatter)
        logger.addHandler(console_handler)
        return logger

    def run(self) -> None:
        """Run batch extraction for all PDFs in the input directory."""
        pdf_files = list(iter_pdfs(self.config.input_dir))
        if not pdf_files:
            self.logger.warning("No PDF files found in %s", self.config.input_dir)
            self._export_results([])
            return

        results = [self._process_single_pdf(pdf_path) for pdf_path in pdf_files]
        self._export_results(results)
        success_count = sum(result.status == "success" for result in results)
        self.logger.info(
            "Finished processing %s PDF(s). Successful: %s, review required: %s",
            len(results),
            success_count,
            sum(result.review_required for result in results),
        )

    def _process_single_pdf(self, pdf_path: Path) -> ExtractionResult:
        """Process a single PDF and return a structured result."""
        result = ExtractionResult(
            pdf_file_name=pdf_path.name,
            page_number=self.config.extraction.page_number + 1,
            source_pdf=pdf_path,
        )
        self.logger.info("Processing %s", pdf_path.name)

        try:
            document = open_document(pdf_path)
            try:
                page = get_page(document, self.config.extraction.page_number)
                native_text_available = has_usable_text_layer(page, self.config)
                native_fields = ReceiverFields()
                native_block = ""
                native_notes: list[str] = []

                if native_text_available:
                    words = extract_page_words(page)
                    native_fields, native_block = parse_native_receiver_fields(page, words, self.config)
                    native_status, _, native_score, native_notes = evaluate_fields(native_fields)
                    if native_status == "success":
                        return self._finalize_result(
                            result=result,
                            fields=native_fields,
                            extraction_method="native_text",
                            raw_text=native_block or extract_page_text(page),
                            notes=native_notes,
                            confidence=native_score,
                        )

                image = render_page_to_image(page, self.config.ocr.dpi)
                ocr_data = image_to_dataframe(image, self.config.ocr)
                ocr_fields, ocr_block = parse_ocr_receiver_fields(ocr_data, image, self.config)
                ocr_status, _, ocr_score, ocr_notes = evaluate_fields(ocr_fields)

                if native_text_available:
                    chosen_fields, chosen_block, chosen_score, chosen_notes = self._choose_best_fields(
                        native_fields=native_fields,
                        native_block=native_block,
                        ocr_fields=ocr_fields,
                        ocr_block=ocr_block,
                    )
                    method = "mixed"
                    return self._finalize_result(
                        result=result,
                        fields=chosen_fields,
                        extraction_method=method,
                        raw_text=chosen_block,
                        notes=native_notes + ocr_notes + chosen_notes,
                        confidence=max(native_score, ocr_score, chosen_score),
                    )

                return self._finalize_result(
                    result=result,
                    fields=ocr_fields,
                    extraction_method="ocr",
                    raw_text=ocr_block,
                    notes=ocr_notes if ocr_status != "success" else [],
                    confidence=ocr_score,
                )
            finally:
                document.close()
        except PDFProcessingError as exc:
            self.logger.exception("PDF processing failed for %s", pdf_path.name)
            result.errors.append(str(exc))
            result.notes = str(exc)
        except Exception as exc:  # pragma: no cover - environment-specific failures
            self.logger.exception("Unexpected failure for %s", pdf_path.name)
            result.errors.append(str(exc))
            result.notes = str(exc)

        result.status = "failed"
        result.review_required = True
        return result

    def _choose_best_fields(
        self,
        native_fields: ReceiverFields,
        native_block: str,
        ocr_fields: ReceiverFields,
        ocr_block: str,
    ) -> tuple[ReceiverFields, str, float, list[str]]:
        """Combine the stronger parts of native and OCR extraction."""
        merged = ReceiverFields(
            receiver_name=ocr_fields.receiver_name or native_fields.receiver_name,
            receiver_address=ocr_fields.receiver_address or native_fields.receiver_address,
            receiver_phone=native_fields.receiver_phone or ocr_fields.receiver_phone,
        )
        merged_block = ocr_block or native_block
        status, _review, score, notes = evaluate_fields(merged)
        if status == "failed":
            fallback = ReceiverFields(
                receiver_name=native_fields.receiver_name or ocr_fields.receiver_name,
                receiver_address=native_fields.receiver_address or ocr_fields.receiver_address,
                receiver_phone=ocr_fields.receiver_phone or native_fields.receiver_phone,
            )
            _status, _review, fallback_score, fallback_notes = evaluate_fields(fallback)
            if fallback_score > score:
                return fallback, native_block or ocr_block, fallback_score, fallback_notes
        return merged, merged_block, score, notes

    def _finalize_result(
        self,
        result: ExtractionResult,
        fields: ReceiverFields,
        extraction_method: str,
        raw_text: str,
        notes: list[str],
        confidence: float,
    ) -> ExtractionResult:
        """Populate result fields and validate final status."""
        status, review_required, score, validation_notes = evaluate_fields(fields)
        combined_notes = [note for note in notes + validation_notes if note]
        result.receiver_name = fields.receiver_name
        result.receiver_address = fields.receiver_address
        result.receiver_phone = fields.receiver_phone
        result.extraction_method = extraction_method
        result.status = status
        result.review_required = review_required
        result.confidence_score = max(confidence, score)
        result.notes = " | ".join(dict.fromkeys(combined_notes))
        result.raw_text_snippet = truncate_text(raw_text)
        return result

    def _export_results(self, results: list[ExtractionResult]) -> None:
        """Write Excel, review CSV, and app-friendly JSON outputs."""
        columns = [
            "pdf_file_name",
            "receiver_name",
            "receiver_address",
            "receiver_phone",
            "extraction_method",
            "status",
            "notes",
            "page_number",
            "raw_text_snippet",
            "review_required",
            "confidence_score",
        ]
        rows = [result.to_dict() for result in results]
        dataframe = pd.DataFrame(rows, columns=columns)
        review_df = dataframe[dataframe["review_required"] == True].copy()  # noqa: E712

        excel_path = self.config.output_dir / self.config.output.excel_file_name
        review_csv_path = self.config.output_dir / self.config.output.review_csv_name
        app_report_path = self.config.output_dir / self.config.output.app_report_file_name

        with pd.ExcelWriter(excel_path, engine="openpyxl") as writer:
            dataframe.to_excel(writer, sheet_name="results", index=False)
            review_df.to_excel(writer, sheet_name="review", index=False)

        review_df.to_csv(review_csv_path, index=False, encoding="utf-8-sig")
        app_report_path.write_text(
            json.dumps(build_app_report(results), ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        self.logger.info("Excel output written to %s", excel_path)
        self.logger.info("Review CSV written to %s", review_csv_path)
        self.logger.info("App report written to %s", app_report_path)
