"""CLI entry point for extracting receiver info from irsaliye PDFs."""

from __future__ import annotations

import argparse
import logging
from datetime import datetime, timezone
from pathlib import Path

from config import AppConfig, DEFAULT_CONFIG
from extractor.processor import BatchProcessor


def parse_args() -> argparse.Namespace:
    """Parse command line arguments."""
    parser = argparse.ArgumentParser(
        description="Extract receiver name, address, and phone from Turkish delivery note PDFs."
    )
    parser.add_argument(
        "--input-dir",
        type=Path,
        default=DEFAULT_CONFIG.input_dir,
        help="Directory containing input PDF files.",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=DEFAULT_CONFIG.output_dir,
        help="Directory where Excel, CSV, and logs will be written.",
    )
    parser.add_argument(
        "--ocr-lang",
        default=DEFAULT_CONFIG.ocr.language,
        help="Tesseract language string, for example 'tur' or 'tur+eng'.",
    )
    parser.add_argument(
        "--tesseract-cmd",
        default=DEFAULT_CONFIG.ocr.tesseract_cmd,
        help="Optional full path to tesseract executable.",
    )
    parser.add_argument(
        "--log-level",
        default="INFO",
        choices=["DEBUG", "INFO", "WARNING", "ERROR"],
        help="Logging verbosity.",
    )
    return parser.parse_args()


def build_config(args: argparse.Namespace) -> AppConfig:
    """Create a runtime config based on CLI arguments."""
    started_at = datetime.now(timezone.utc)
    run_output_dir = BatchProcessor.build_run_directory(args.output_dir, started_at)
    return AppConfig(
        input_dir=args.input_dir,
        output_dir=run_output_dir,
        log_dir=run_output_dir / "logs",
        ocr=DEFAULT_CONFIG.ocr.__class__(
            language=args.ocr_lang,
            dpi=DEFAULT_CONFIG.ocr.dpi,
            psm=DEFAULT_CONFIG.ocr.psm,
            oem=DEFAULT_CONFIG.ocr.oem,
            char_whitelist=DEFAULT_CONFIG.ocr.char_whitelist,
            tesseract_cmd=args.tesseract_cmd,
            enable_preprocessing=DEFAULT_CONFIG.ocr.enable_preprocessing,
        ),
        extraction=DEFAULT_CONFIG.extraction,
        output=DEFAULT_CONFIG.output,
    )


def main() -> int:
    """Run the batch processor."""
    args = parse_args()
    config = build_config(args)
    logging.basicConfig(level=getattr(logging, args.log_level))
    processor = BatchProcessor(config)
    processor.run()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
