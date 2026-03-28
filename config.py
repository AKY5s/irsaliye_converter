"""Application configuration for the irsaliye receiver extractor."""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Optional


BASE_DIR = Path(__file__).resolve().parent
INPUT_DIR = BASE_DIR / "input"
OUTPUT_DIR = BASE_DIR / "output"
LOG_DIR = OUTPUT_DIR / "logs"


@dataclass(frozen=True)
class Region:
    """Relative page/image crop coordinates expressed as ratios."""

    x0: float
    y0: float
    x1: float
    y1: float


@dataclass(frozen=True)
class OCRConfig:
    """Settings for Tesseract OCR."""

    language: str = "tur+eng"
    dpi: int = 300
    psm: int = 6
    oem: int = 3
    char_whitelist: Optional[str] = None
    tesseract_cmd: Optional[str] = None
    enable_preprocessing: bool = True


@dataclass(frozen=True)
class ExtractionConfig:
    """Heuristics and template settings for receiver block extraction."""

    page_number: int = 0
    text_min_characters: int = 40
    text_min_words: int = 8
    anchor_text: str = "SAYIN"
    anchor_search_padding: Region = Region(0.0, 0.01, 0.58, 0.38)
    receiver_region_fallback: Region = Region(0.06, 0.11, 0.60, 0.40)
    receiver_region_relative_to_anchor: Region = Region(0.0, 0.02, 0.92, 0.28)
    max_name_lines: int = 2
    min_name_length: int = 3
    suspicious_name_tokens: tuple[str, ...] = (
        "IRSALIYE",
        "SEVK",
        "FATURA",
        "TARIH",
        "NO",
        "VERGI",
        "SAAT",
        "ARAC",
        "KOLI",
    )
    phone_labels: tuple[str, ...] = (
        "TEL",
        "TELEFON",
        "GSM",
        "CEP",
    )


@dataclass(frozen=True)
class OutputConfig:
    """Output file names."""

    excel_file_name: str = "receiver_extraction_results.xlsx"
    review_excel_name: str = "receiver_extraction_review.xlsx"
    review_csv_name: str = "receiver_extraction_review.csv"
    app_report_file_name: str = "receiver_extraction_report.json"
    log_file_name: str = "extraction.log"


@dataclass(frozen=True)
class AppConfig:
    """Root configuration object."""

    input_dir: Path = INPUT_DIR
    output_dir: Path = OUTPUT_DIR
    log_dir: Path = LOG_DIR
    ocr: OCRConfig = field(default_factory=OCRConfig)
    extraction: ExtractionConfig = field(default_factory=ExtractionConfig)
    output: OutputConfig = field(default_factory=OutputConfig)


DEFAULT_CONFIG = AppConfig()
