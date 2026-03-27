"""OCR helpers built on pytesseract and OpenCV preprocessing."""

from __future__ import annotations

from typing import Optional

import cv2
import numpy as np
import pandas as pd
import pytesseract
from PIL import Image, ImageEnhance, ImageFilter

from config import OCRConfig, Region


def configure_tesseract(ocr_config: OCRConfig) -> None:
    """Apply an optional explicit Tesseract executable path."""
    if ocr_config.tesseract_cmd:
        pytesseract.pytesseract.tesseract_cmd = ocr_config.tesseract_cmd


def preprocess_image(image: Image.Image) -> Image.Image:
    """Apply practical OCR-focused preprocessing to a page image."""
    grayscale = image.convert("L")
    grayscale = ImageEnhance.Contrast(grayscale).enhance(1.8)
    grayscale = grayscale.filter(ImageFilter.MedianFilter(size=3))
    image_array = np.array(grayscale)
    thresholded = cv2.adaptiveThreshold(
        image_array,
        255,
        cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
        cv2.THRESH_BINARY,
        31,
        12,
    )
    return Image.fromarray(thresholded)


def build_tesseract_config(ocr_config: OCRConfig) -> str:
    """Build the Tesseract CLI options string."""
    options = [f"--oem {ocr_config.oem}", f"--psm {ocr_config.psm}"]
    if ocr_config.char_whitelist:
        options.append(f'-c tessedit_char_whitelist="{ocr_config.char_whitelist}"')
    return " ".join(options)


def image_to_text(image: Image.Image, ocr_config: OCRConfig) -> str:
    """Run OCR and return plain text."""
    configure_tesseract(ocr_config)
    source = preprocess_image(image) if ocr_config.enable_preprocessing else image
    return pytesseract.image_to_string(
        source,
        lang=ocr_config.language,
        config=build_tesseract_config(ocr_config),
    )


def image_to_dataframe(image: Image.Image, ocr_config: OCRConfig) -> pd.DataFrame:
    """Run OCR and return word-level data."""
    configure_tesseract(ocr_config)
    source = preprocess_image(image) if ocr_config.enable_preprocessing else image
    data = pytesseract.image_to_data(
        source,
        lang=ocr_config.language,
        config=build_tesseract_config(ocr_config),
        output_type=pytesseract.Output.DATAFRAME,
    )
    data = data.fillna("")
    data = data[data["text"].astype(str).str.strip() != ""].copy()
    return data


def crop_dataframe_to_region(
    data: pd.DataFrame,
    image_size: tuple[int, int],
    region: Region,
) -> pd.DataFrame:
    """Filter OCR words to a ratio-based image region."""
    width, height = image_size
    x0 = width * region.x0
    y0 = height * region.y0
    x1 = width * region.x1
    y1 = height * region.y1
    return data[
        (data["left"] >= x0)
        & (data["top"] >= y0)
        & ((data["left"] + data["width"]) <= x1)
        & ((data["top"] + data["height"]) <= y1)
    ].copy()


def find_anchor_bbox_in_dataframe(
    data: pd.DataFrame,
    anchor_text: str,
) -> Optional[tuple[int, int, int, int]]:
    """Find the first OCR word bounding box that matches the anchor text."""
    if data.empty:
        return None

    normalized_anchor = anchor_text.strip().upper()
    candidates = data[data["text"].astype(str).str.upper() == normalized_anchor]
    if candidates.empty:
        candidates = data[
            data["text"].astype(str).str.upper().str.contains(normalized_anchor, regex=False)
        ]
    if candidates.empty:
        return None

    row = candidates.sort_values(["top", "left"]).iloc[0]
    left = int(row["left"])
    top = int(row["top"])
    right = left + int(row["width"])
    bottom = top + int(row["height"])
    return left, top, right, bottom
