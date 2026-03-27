"""Template-based extraction logic centered around the SAYIN anchor."""

from __future__ import annotations

from typing import Optional

import fitz
import pandas as pd
from PIL import Image

from config import AppConfig, Region
from extractor.ocr_utils import crop_dataframe_to_region, find_anchor_bbox_in_dataframe
from extractor.parsers import parse_receiver_block


def _group_word_lines(words: list[tuple], y_tolerance: float = 4.0) -> list[str]:
    """Group native PDF words into text lines."""
    if not words:
        return []

    lines: list[list[tuple]] = []
    current_line: list[tuple] = []
    current_y = None

    for word in words:
        _x0, _y0, _x1, y1, _text, *_ = word
        baseline = y1
        if current_y is None or abs(baseline - current_y) <= y_tolerance:
            current_line.append(word)
            current_y = baseline if current_y is None else (current_y + baseline) / 2
        else:
            lines.append(sorted(current_line, key=lambda item: item[0]))
            current_line = [word]
            current_y = baseline
    if current_line:
        lines.append(sorted(current_line, key=lambda item: item[0]))

    return [" ".join(item[4] for item in line).strip() for line in lines]


def _rect_from_anchor(page_rect: fitz.Rect, anchor_rect: fitz.Rect, relative: Region) -> fitz.Rect:
    """Build a target rect starting near the anchor."""
    return fitz.Rect(
        max(page_rect.x0, anchor_rect.x0 + page_rect.width * relative.x0),
        max(page_rect.y0, anchor_rect.y1 + page_rect.height * relative.y0),
        min(page_rect.x1, anchor_rect.x0 + page_rect.width * relative.x1),
        min(page_rect.y1, anchor_rect.y1 + page_rect.height * relative.y1),
    )


def _find_anchor_rect_native(words: list[tuple], anchor_text: str) -> Optional[fitz.Rect]:
    """Find the SAYIN anchor in native PDF word data."""
    anchor_upper = anchor_text.upper()
    for word in words:
        x0, y0, x1, y1, text, *_ = word
        normalized = str(text).upper()
        if normalized == anchor_upper or anchor_upper in normalized:
            return fitz.Rect(x0, y0, x1, y1)
    return None


def extract_receiver_block_from_native(page: fitz.Page, words: list[tuple], config: AppConfig) -> str:
    """Extract receiver text block from native PDF text data."""
    anchor_rect = _find_anchor_rect_native(words, config.extraction.anchor_text)
    if anchor_rect:
        target_rect = _rect_from_anchor(
            page.rect,
            anchor_rect,
            config.extraction.receiver_region_relative_to_anchor,
        )
        clipped_words = [
            word for word in words
            if fitz.Rect(word[0], word[1], word[2], word[3]).intersects(target_rect)
        ]
        lines = _group_word_lines(clipped_words)
        if lines:
            return "\n".join(lines)

    fallback_rect = fitz.Rect(
        page.rect.x0 + page.rect.width * config.extraction.receiver_region_fallback.x0,
        page.rect.y0 + page.rect.height * config.extraction.receiver_region_fallback.y0,
        page.rect.x0 + page.rect.width * config.extraction.receiver_region_fallback.x1,
        page.rect.y0 + page.rect.height * config.extraction.receiver_region_fallback.y1,
    )
    fallback_words = [
        word for word in words
        if fitz.Rect(word[0], word[1], word[2], word[3]).intersects(fallback_rect)
    ]
    return "\n".join(_group_word_lines(fallback_words))


def _build_ocr_target_region(
    image_size: tuple[int, int],
    anchor_bbox: tuple[int, int, int, int],
    relative: Region,
) -> Region:
    """Create a ratio-based OCR target region based on the anchor location."""
    width, height = image_size
    left, _top, _right, bottom = anchor_bbox

    return Region(
        x0=max(0.0, left / width + relative.x0),
        y0=max(0.0, bottom / height + relative.y0),
        x1=min(1.0, left / width + relative.x1),
        y1=min(1.0, bottom / height + relative.y1),
    )


def _group_ocr_lines(data: pd.DataFrame) -> list[str]:
    """Group OCR dataframe rows into lines."""
    if data.empty:
        return []

    line_texts = []
    grouped = data.sort_values(["top", "left"]).groupby(
        ["block_num", "par_num", "line_num"],
        sort=False,
    )
    for _, group in grouped:
        ordered = group.sort_values(["left", "top"])
        line = " ".join(str(value).strip() for value in ordered["text"] if str(value).strip())
        if line:
            line_texts.append(line)
    return line_texts


def extract_receiver_block_from_ocr(
    ocr_data: pd.DataFrame,
    image: Image.Image,
    config: AppConfig,
) -> str:
    """Extract receiver text block from OCR word data."""
    anchor_bbox = find_anchor_bbox_in_dataframe(ocr_data, config.extraction.anchor_text)
    if anchor_bbox:
        target_region = _build_ocr_target_region(
            image.size,
            anchor_bbox,
            config.extraction.receiver_region_relative_to_anchor,
        )
        target_data = crop_dataframe_to_region(ocr_data, image.size, target_region)
        lines = _group_ocr_lines(target_data)
        if lines:
            return "\n".join(lines)

    fallback_data = crop_dataframe_to_region(
        ocr_data,
        image.size,
        config.extraction.receiver_region_fallback,
    )
    return "\n".join(_group_ocr_lines(fallback_data))


def parse_native_receiver_fields(page: fitz.Page, words: list[tuple], config: AppConfig):
    """Native-text extraction wrapper."""
    block = extract_receiver_block_from_native(page, words, config)
    return parse_receiver_block(block, config.extraction), block


def parse_ocr_receiver_fields(ocr_data: pd.DataFrame, image: Image.Image, config: AppConfig):
    """OCR extraction wrapper."""
    block = extract_receiver_block_from_ocr(ocr_data, image, config)
    return parse_receiver_block(block, config.extraction), block
