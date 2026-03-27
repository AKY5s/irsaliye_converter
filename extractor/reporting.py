"""User-friendly reporting helpers for the desktop app."""

from __future__ import annotations

from datetime import datetime, timezone

from extractor.models import ExtractionResult


def _friendly_status(status: str, review_required: bool) -> str:
    if status == "success" and not review_required:
        return "Ready to use"
    if status == "partial":
        return "Needs a quick check"
    return "Needs attention"


def _friendly_summary(result: ExtractionResult) -> str:
    if result.status == "success" and not result.review_required:
        return "Receiver details were found clearly and are ready to use."
    if result.receiver_name and result.receiver_address and not result.receiver_phone:
        return "Receiver name and address were found, but the phone number is missing."
    if result.receiver_name and result.receiver_address:
        return "Most receiver details were found, but a quick review is recommended."
    if result.receiver_name or result.receiver_address or result.receiver_phone:
        return "Some receiver details were found, but the document should be checked manually."
    return "Receiver details could not be read reliably from this document."


def _next_step(result: ExtractionResult) -> str:
    if result.status == "success" and not result.review_required:
        return "You can use this result without extra review."
    if result.receiver_name and result.receiver_address and not result.receiver_phone:
        return "Confirm the phone number if you need contact details."
    if result.receiver_name or result.receiver_address or result.receiver_phone:
        return "Review this document once before using the extracted details."
    return "Open the PDF and enter the receiver details manually."


def _friendly_method(method: str) -> str:
    labels = {
        "native_text": "Read directly from the PDF",
        "ocr": "Read from a scanned image",
        "mixed": "Combined PDF text and scan reading",
    }
    return labels.get(method, "Processed")


def _confidence_label(score: float) -> str:
    if score >= 0.85:
        return "High"
    if score >= 0.5:
        return "Medium"
    return "Low"


def build_app_report(results: list[ExtractionResult]) -> dict[str, object]:
    """Create a UI-oriented report that avoids debug-heavy raw fields."""
    ready_count = sum(result.status == "success" and not result.review_required for result in results)
    quick_check_count = sum(result.status == "partial" for result in results)
    attention_count = len(results) - ready_count - quick_check_count

    documents = []
    for result in results:
        documents.append(
            {
                "fileName": result.pdf_file_name,
                "receiverName": result.receiver_name or "Not found",
                "receiverAddress": result.receiver_address or "Not found",
                "receiverPhone": result.receiver_phone or "Not found",
                "statusLabel": _friendly_status(result.status, result.review_required),
                "summary": _friendly_summary(result),
                "nextStep": _next_step(result),
                "confidenceLabel": _confidence_label(result.confidence_score),
                "confidenceScore": result.confidence_score,
                "methodLabel": _friendly_method(result.extraction_method),
                "readyForUse": result.status == "success" and not result.review_required,
            }
        )

    return {
        "generatedAt": datetime.now(timezone.utc).isoformat(),
        "summary": {
            "totalDocuments": len(results),
            "readyToUse": ready_count,
            "needsQuickCheck": quick_check_count,
            "needsAttention": attention_count,
        },
        "documents": documents,
    }
