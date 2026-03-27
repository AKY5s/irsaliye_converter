"""Utilities for loading PDFs and extracting text or rendered images."""

from __future__ import annotations

import logging
from pathlib import Path
from typing import Iterable

import fitz
from PIL import Image

from config import AppConfig, Region

LOGGER = logging.getLogger(__name__)


class PDFProcessingError(RuntimeError):
    """Raised when a PDF cannot be processed."""


def open_document(pdf_path: Path) -> fitz.Document:
    """Open a PDF document with defensive error handling."""
    try:
        return fitz.open(pdf_path)
    except Exception as exc:  # pragma: no cover - depends on bad input PDFs
        raise PDFProcessingError(f"Unable to open PDF: {pdf_path}") from exc


def get_page(document: fitz.Document, page_number: int) -> fitz.Page:
    """Return the requested page, raising a clear exception if missing."""
    if page_number < 0 or page_number >= document.page_count:
        raise PDFProcessingError(
            f"Requested page {page_number + 1} but document has {document.page_count} page(s)."
        )
    return document.load_page(page_number)


def extract_page_words(page: fitz.Page) -> list[tuple]:
    """Extract words from a page sorted in reading order."""
    words = page.get_text("words")
    return sorted(words, key=lambda item: (round(item[3], 1), item[0]))


def extract_page_text(page: fitz.Page) -> str:
    """Extract plain text from a page."""
    return page.get_text("text") or ""


def has_usable_text_layer(page: fitz.Page, config: AppConfig) -> bool:
    """Heuristic to decide whether a page text layer is useful."""
    text = extract_page_text(page)
    word_count = len(text.split())
    alnum_count = sum(1 for char in text if char.isalnum())
    usable = (
        alnum_count >= config.extraction.text_min_characters
        and word_count >= config.extraction.text_min_words
    )
    LOGGER.debug(
        "Text layer check: usable=%s, alnum=%s, words=%s",
        usable,
        alnum_count,
        word_count,
    )
    return usable


def render_page_to_image(page: fitz.Page, dpi: int) -> Image.Image:
    """Render a PDF page to a PIL image."""
    zoom = dpi / 72.0
    matrix = fitz.Matrix(zoom, zoom)
    pixmap = page.get_pixmap(matrix=matrix, alpha=False)
    return Image.frombytes("RGB", [pixmap.width, pixmap.height], pixmap.samples)


def crop_image_by_region(image: Image.Image, region: Region) -> Image.Image:
    """Crop a PIL image using ratio-based coordinates."""
    width, height = image.size
    box = (
        int(width * region.x0),
        int(height * region.y0),
        int(width * region.x1),
        int(height * region.y1),
    )
    return image.crop(box)


def crop_page_rect(page: fitz.Page, region: Region) -> fitz.Rect:
    """Convert a ratio-based region into a PyMuPDF rectangle."""
    rect = page.rect
    return fitz.Rect(
        rect.x0 + rect.width * region.x0,
        rect.y0 + rect.height * region.y0,
        rect.x0 + rect.width * region.x1,
        rect.y0 + rect.height * region.y1,
    )


def extract_region_text(page: fitz.Page, region: Region) -> str:
    """Extract text from a page region."""
    rect = crop_page_rect(page, region)
    return page.get_text("text", clip=rect) or ""


def iter_pdfs(input_dir: Path) -> Iterable[Path]:
    """Yield PDF files from the input directory in a stable order."""
    if not input_dir.exists():
        return []
    return sorted(path for path in input_dir.iterdir() if path.suffix.lower() == ".pdf")
