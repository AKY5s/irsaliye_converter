"""Regression tests for the app-facing batch contract."""

from __future__ import annotations

import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path
from unittest.mock import patch

from config import AppConfig, OCRConfig, OutputConfig
from extractor.models import ExtractionResult
from extractor.processor import BatchProcessor
from extractor.reporting import build_batch_report


class BatchProcessorContractTests(unittest.TestCase):
    def test_build_run_directory_uses_timestamp(self) -> None:
        started_at = datetime(2026, 3, 27, 20, 45, 10, tzinfo=timezone.utc)
        run_dir = BatchProcessor.build_run_directory(Path("output"), started_at)
        self.assertEqual(run_dir.as_posix(), "output/2026-03-27_20-45-10")

    def test_build_batch_report_contains_summary_and_artifacts(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            input_dir = root / "input"
            output_dir = root / "output"
            input_dir.mkdir()
            output_dir.mkdir()
            pdf_path = input_dir / "sample.pdf"
            pdf_path.write_bytes(b"%PDF-1.4")

            processor = BatchProcessor(
                AppConfig(
                    input_dir=input_dir,
                    output_dir=output_dir,
                    log_dir=output_dir / "logs",
                    ocr=OCRConfig(),
                    output=OutputConfig(),
                ),
                generate_csv=False,
                run_id="testrun",
                started_at=datetime(2026, 3, 27, 20, 45, 10, tzinfo=timezone.utc),
            )

            result = ExtractionResult(
                pdf_file_name="sample.pdf",
                receiver_name="ABC TICARET",
                receiver_address="Istanbul",
                receiver_phone="+90 555 111 22 33",
                extraction_method="native_text",
                status="success",
                review_required=False,
                confidence_score=0.95,
            )

            with patch.object(BatchProcessor, "_process_single_pdf", return_value=result):
                run = processor.run()

            report = build_batch_report(run)
            self.assertEqual(report["runId"], "testrun")
            self.assertEqual(report["summary"]["totalFiles"], 1)
            self.assertEqual(report["summary"]["successCount"], 1)
            self.assertTrue(report["artifacts"]["excelPath"].endswith(".xlsx"))
            self.assertIsNone(report["artifacts"]["csvPath"])
            self.assertEqual(report["documents"][0]["statusLabel"], "Ready to use")

    def test_run_emits_progress_and_optional_csv(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir)
            input_dir = root / "input"
            output_dir = root / "output"
            input_dir.mkdir()
            output_dir.mkdir()
            for name in ("a.pdf", "b.pdf"):
                (input_dir / name).write_bytes(b"%PDF-1.4")

            events: list[dict[str, object]] = []
            processor = BatchProcessor(
                AppConfig(
                    input_dir=input_dir,
                    output_dir=output_dir,
                    log_dir=output_dir / "logs",
                    ocr=OCRConfig(),
                    output=OutputConfig(),
                ),
                generate_csv=True,
                progress_callback=events.append,
                run_id="events",
                started_at=datetime(2026, 3, 27, 20, 45, 10, tzinfo=timezone.utc),
            )

            def fake_process(pdf_path: Path) -> ExtractionResult:
                return ExtractionResult(
                    pdf_file_name=pdf_path.name,
                    receiver_name="Receiver",
                    receiver_address="Address line 1",
                    extraction_method="ocr",
                    status="partial",
                    review_required=True,
                    confidence_score=0.5,
                )

            with patch.object(BatchProcessor, "_process_single_pdf", side_effect=fake_process):
                run = processor.run()

            self.assertEqual(events[0]["event"], "run_started")
            self.assertEqual(events[1]["event"], "file_started")
            self.assertEqual(events[-1]["event"], "run_finished")
            self.assertEqual(run.partial_count, 2)
            self.assertIsNotNone(run.artifacts.csv_path)
            self.assertTrue(run.artifacts.review_path.exists())


if __name__ == "__main__":
    unittest.main()
