"""Deterministic text parsing helpers for receiver fields."""

from __future__ import annotations

import re
from typing import Iterable

from config import ExtractionConfig
from extractor.models import ReceiverFields

PHONE_PATTERN = re.compile(
    r"(?:(?:\+?90|0)\s*)?(?:\(?5\d{2}\)?[\s\-]*)?\d{3}[\s\-]*\d{2}[\s\-]*\d{2}|"
    r"(?:(?:\+?90|0)\s*)?\(?\d{3,4}\)?[\s\-]*\d{3}[\s\-]*\d{2}[\s\-]*\d{2}"
)
PHONE_LABEL_PATTERN = re.compile(
    r"\b(?:TEL|TELEFON|GSM|CEP)\b[:\s-]*(.*)",
    flags=re.IGNORECASE,
)
NOISE_LINE_PATTERN = re.compile(
    r"^\s*(?:SAYIN|TESLIM|SEVK|IRSALIYE|FATURA|TARIH|NO|VERGI|DAIRESI)\b",
    flags=re.IGNORECASE,
)


def normalize_whitespace(value: str) -> str:
    """Collapse repeated whitespace and trim the string."""
    return re.sub(r"\s+", " ", value or "").strip(" ,;")


def normalize_phone(value: str) -> str:
    """Normalize Turkish phone numbers into a readable format."""
    digits = re.sub(r"\D", "", value or "")
    if len(digits) == 12 and digits.startswith("90"):
        digits = digits[2:]
    elif len(digits) == 11 and digits.startswith("0"):
        digits = digits[1:]

    if len(digits) == 10:
        return f"+90 {digits[:3]} {digits[3:6]} {digits[6:8]} {digits[8:10]}"
    return normalize_whitespace(value)


def split_lines(raw_text: str) -> list[str]:
    """Split text into clean, non-empty lines."""
    lines = []
    for line in raw_text.splitlines():
        cleaned = normalize_whitespace(line)
        if cleaned:
            lines.append(cleaned)
    return lines


def extract_phone_from_lines(lines: Iterable[str]) -> tuple[str, list[str]]:
    """Extract a phone number and return remaining lines."""
    remaining = []
    phone = ""

    for line in lines:
        if not phone:
            label_match = PHONE_LABEL_PATTERN.search(line)
            if label_match:
                candidate = label_match.group(1) or line
                phone_match = PHONE_PATTERN.search(candidate)
                if phone_match:
                    phone = normalize_phone(phone_match.group(0))
                    continue

            phone_match = PHONE_PATTERN.search(line)
            if phone_match:
                phone = normalize_phone(phone_match.group(0))
                line = PHONE_PATTERN.sub("", line).strip(" ,-:")
                if not line:
                    continue
        remaining.append(line)
    return phone, remaining


def looks_like_name(line: str, config: ExtractionConfig) -> bool:
    """Heuristic for identifying the receiver name line."""
    if len(line) < config.min_name_length:
        return False
    upper = line.upper()
    if any(token in upper for token in config.suspicious_name_tokens):
        return False
    if sum(char.isalpha() for char in line) < 3:
        return False
    return True


def parse_receiver_block(raw_text: str, config: ExtractionConfig) -> ReceiverFields:
    """Parse the receiver block into name, address, and phone."""
    lines = split_lines(raw_text)
    phone, remaining_lines = extract_phone_from_lines(lines)

    meaningful_lines = [
        line for line in remaining_lines if not NOISE_LINE_PATTERN.search(line)
    ]

    name_parts: list[str] = []
    address_parts: list[str] = []

    for line in meaningful_lines:
        if not name_parts and looks_like_name(line, config):
            name_parts.append(line)
            continue

        if name_parts and len(name_parts) < config.max_name_lines and looks_like_name(line, config):
            if len(line.split()) <= 4 and line.upper() == line:
                name_parts.append(line)
                continue

        address_parts.append(line)

    receiver_name = normalize_whitespace(" ".join(name_parts[: config.max_name_lines]))
    receiver_address = normalize_whitespace(" ".join(address_parts))
    return ReceiverFields(
        receiver_name=receiver_name,
        receiver_address=receiver_address,
        receiver_phone=phone,
    )


def truncate_text(value: str, max_length: int = 300) -> str:
    """Truncate text for Excel-friendly debug output."""
    cleaned = normalize_whitespace(value)
    if len(cleaned) <= max_length:
        return cleaned
    return f"{cleaned[: max_length - 3]}..."
