"""Validation and scoring logic for extracted receiver fields."""

from __future__ import annotations

import re

from extractor.models import ReceiverFields

ADDRESS_MIN_LENGTH = 10
NAME_MIN_LENGTH = 3
BROKEN_TEXT_PATTERN = re.compile(r"^[\W_]+$")


def _field_has_meaningful_text(value: str, min_length: int) -> bool:
    if not value or len(value.strip()) < min_length:
        return False
    if BROKEN_TEXT_PATTERN.match(value.strip()):
        return False
    return sum(char.isalnum() for char in value) >= min_length


def evaluate_fields(fields: ReceiverFields) -> tuple[str, bool, float, list[str]]:
    """Return status, review flag, confidence, and notes."""
    notes: list[str] = []
    score = 0.0

    name_ok = _field_has_meaningful_text(fields.receiver_name, NAME_MIN_LENGTH)
    address_ok = _field_has_meaningful_text(fields.receiver_address, ADDRESS_MIN_LENGTH)
    phone_ok = bool(re.fullmatch(r"\+90 \d{3} \d{3} \d{2} \d{2}", fields.receiver_phone or ""))

    if name_ok:
        score += 0.4
    else:
        notes.append("Receiver name missing or suspicious.")

    if address_ok:
        score += 0.4
    else:
        notes.append("Receiver address missing or too short.")

    if phone_ok:
        score += 0.2
    elif fields.receiver_phone:
        score += 0.1
        notes.append("Phone extracted but format is suspicious.")
    else:
        notes.append("Phone number not found.")

    if name_ok and address_ok and phone_ok:
        return "success", False, round(score, 2), notes
    if name_ok or address_ok or fields.receiver_phone:
        return "partial", True, round(score, 2), notes
    return "failed", True, round(score, 2), notes
