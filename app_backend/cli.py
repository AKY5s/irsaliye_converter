"""NDJSON-based app backend CLI for Flutter desktop integration."""

from __future__ import annotations

import argparse
import json
import sys
from datetime import datetime, timezone
from pathlib import Path
from uuid import uuid4

from config import AppConfig, DEFAULT_CONFIG
from extractor.processor import BatchProcessor


def _emit(payload: dict[str, object]) -> None:
    sys.stdout.write(json.dumps(payload, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def parse_args() -> argparse.Namespace:
    """Parse app-facing CLI arguments."""
    parser = argparse.ArgumentParser(
        description="Local batch backend for the Irsaliye Converter desktop app."
    )
    parser.add_argument("--input-folder", type=Path, required=True)
    parser.add_argument("--output-root", type=Path, required=True)
    parser.add_argument("--ocr-language", default=DEFAULT_CONFIG.ocr.language)
    parser.add_argument("--template-profile", default="")
    parser.add_argument("--generate-csv", action="store_true")
    parser.add_argument("--tesseract-cmd", default=DEFAULT_CONFIG.ocr.tesseract_cmd)
    return parser.parse_args()


def build_config(args: argparse.Namespace, run_id: str, started_at: datetime) -> AppConfig:
    """Create a runtime configuration for a single app-triggered batch run."""
    run_output_dir = BatchProcessor.build_run_directory(args.output_root, started_at)
    return AppConfig(
        input_dir=args.input_folder,
        output_dir=run_output_dir,
        log_dir=run_output_dir / "logs",
        ocr=DEFAULT_CONFIG.ocr.__class__(
            language=args.ocr_language,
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
    """Run the app backend and stream progress to stdout."""
    args = parse_args()
    started_at = datetime.now(timezone.utc)
    run_id = uuid4().hex
    _emit(
        {
            "event": "backend_ready",
            "runId": run_id,
            "inputFolder": str(args.input_folder),
            "outputRoot": str(args.output_root),
            "templateProfile": args.template_profile or None,
            "generateCsv": args.generate_csv,
        }
    )

    try:
        config = build_config(args, run_id, started_at)
        processor = BatchProcessor(
            config,
            generate_csv=args.generate_csv,
            progress_callback=_emit,
            run_id=run_id,
            started_at=started_at,
        )
        processor.run()
        return 0
    except Exception as exc:  # pragma: no cover - runtime integration path
        _emit(
            {
                "event": "run_error",
                "runId": run_id,
                "message": str(exc),
            }
        )
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
