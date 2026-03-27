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
