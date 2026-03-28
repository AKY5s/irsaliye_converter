"""Reporting helpers for app-facing batch contracts."""

from __future__ import annotations

from extractor.models import BatchRun, ExtractionResult


def _friendly_status(result: ExtractionResult) -> str:
    if result.status == "success" and not result.review_required:
        return "Ready to use"
    if result.status == "partial":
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


def build_batch_report(run: BatchRun) -> dict[str, object]:
    """Create the stable app-facing report with presentation hints."""
    report = run.to_report_dict()
    documents = []
    for result in run.documents:
        document = result.to_report_document()
        document.update(
            {
                "statusLabel": _friendly_status(result),
                "summaryText": _friendly_summary(result),
                "nextStep": _next_step(result),
                "methodLabel": _friendly_method(result.extraction_method),
                "confidenceLabel": _confidence_label(result.confidence_score),
                "readyForUse": result.status == "success" and not result.review_required,
            }
        )
        documents.append(document)
    report["documents"] = documents
    return report
