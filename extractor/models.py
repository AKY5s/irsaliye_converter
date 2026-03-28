"""Shared data models used by the extractor."""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Optional


@dataclass
class ReceiverFields:
    """Normalized receiver fields extracted from a document."""

    receiver_name: str = ""
    receiver_address: str = ""
    receiver_phone: str = ""


@dataclass
class ExtractionResult:
    """Result row for a single processed PDF."""

    pdf_file_name: str
    receiver_name: str = ""
    receiver_address: str = ""
    receiver_phone: str = ""
    extraction_method: str = ""
    status: str = "failed"
    notes: str = ""
    page_number: int = 1
    raw_text_snippet: str = ""
    review_required: bool = True
    confidence_score: float = 0.0
    source_pdf: Optional[Path] = None
    errors: list[str] = field(default_factory=list)

    def to_dict(self) -> dict[str, object]:
        """Convert the result to a flat dictionary for export."""
        return {
            "pdf_file_name": self.pdf_file_name,
            "receiver_name": self.receiver_name,
            "receiver_address": self.receiver_address,
            "receiver_phone": self.receiver_phone,
            "extraction_method": self.extraction_method,
            "status": self.status,
            "notes": self.notes,
            "page_number": self.page_number,
            "raw_text_snippet": self.raw_text_snippet,
            "review_required": self.review_required,
            "confidence_score": self.confidence_score,
        }

    def to_report_document(self) -> dict[str, object]:
        """Convert the result to the app-facing document contract."""
        return {
            "fileName": self.pdf_file_name,
            "receiverName": self.receiver_name,
            "receiverAddress": self.receiver_address,
            "receiverPhone": self.receiver_phone,
            "extractionMethod": self.extraction_method,
            "status": self.status,
            "notes": self.notes,
            "pageNumber": self.page_number,
            "rawTextSnippet": self.raw_text_snippet,
            "reviewRequired": self.review_required,
            "confidenceScore": self.confidence_score,
        }


@dataclass(frozen=True)
class RunArtifacts:
    """Paths to files produced by a batch run."""

    excel_path: Path
    review_path: Path
    log_path: Path
    report_path: Path
    csv_path: Optional[Path] = None

    def to_report_dict(self) -> dict[str, object]:
        """Convert paths into the app-facing artifact contract."""
        return {
            "excelPath": str(self.excel_path),
            "csvPath": str(self.csv_path) if self.csv_path else None,
            "reviewPath": str(self.review_path),
            "logPath": str(self.log_path),
            "reportPath": str(self.report_path),
        }


@dataclass(frozen=True)
class BatchRun:
    """Full metadata for a completed batch run."""

    run_id: str
    started_at: str
    completed_at: str
    input_folder: Path
    output_folder: Path
    total_files: int
    processed_files: int
    success_count: int
    partial_count: int
    failed_count: int
    artifacts: RunArtifacts
    documents: list[ExtractionResult]

    def to_report_dict(self) -> dict[str, object]:
        """Convert the batch run to the stable app-facing JSON contract."""
        return {
            "runId": self.run_id,
            "startedAt": self.started_at,
            "completedAt": self.completed_at,
            "inputFolder": str(self.input_folder),
            "outputFolder": str(self.output_folder),
            "artifacts": self.artifacts.to_report_dict(),
            "summary": {
                "totalFiles": self.total_files,
                "processedFiles": self.processed_files,
                "successCount": self.success_count,
                "partialCount": self.partial_count,
                "failedCount": self.failed_count,
            },
            "documents": [document.to_report_document() for document in self.documents],
        }
