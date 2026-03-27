# Irsaliye Receiver Extractor

Local Python tool for extracting receiver information from Turkish delivery note PDFs and exporting the results to Excel.

## Architecture Overview

This project uses a deterministic hybrid pipeline:

1. Load page 1 of each PDF with `PyMuPDF`.
2. Check whether the page has a usable native text layer.
3. If native text is available, extract words and look for the `SAYIN` anchor.
4. If native text is weak or incomplete, render the page as an image and run OCR with Tesseract.
5. Crop or derive the receiver block using template regions near `SAYIN`.
6. Parse the block into `receiver_name`, `receiver_address`, and `receiver_phone`.
7. Validate and normalize the extracted fields.
8. Export all rows to Excel and write uncertain rows to a dedicated review sheet and CSV.

The goal is deterministic extraction, not open-ended semantic guessing.

## Project Structure

```text
irsaliye_converter/
|-- config.py
|-- main.py
|-- requirements.txt
|-- README.md
|-- input/
|-- output/
|   `-- logs/
`-- extractor/
    |-- __init__.py
    |-- models.py
    |-- ocr_utils.py
    |-- parsers.py
    |-- pdf_utils.py
    |-- processor.py
    |-- template_extractor.py
    `-- validators.py
```

## Setup Instructions

### 1. Create a virtual environment

On Windows PowerShell:

```powershell
py -3 -m venv .venv
.venv\Scripts\Activate.ps1
```

### 2. Install Python dependencies

```powershell
pip install -r requirements.txt
```

### 3. Install Tesseract OCR

Install Tesseract locally and make sure the executable is available on `PATH`, or pass it explicitly with `--tesseract-cmd`.

For Turkish OCR, make sure the `tur.traineddata` language pack exists inside your Tesseract `tessdata` folder. Recommended OCR language values:

- `tur`
- `eng`
- `tur+eng`

### 4. Prepare input files

Put your PDF files into:

```text
input/
```

## Run Instructions

Basic usage:

```powershell
py -3 main.py
```

With explicit OCR settings:

```powershell
py -3 main.py --ocr-lang tur+eng --tesseract-cmd "C:\Program Files\Tesseract-OCR\tesseract.exe"
```

Outputs are written to:

- `output/receiver_extraction_results.xlsx`
- `output/receiver_extraction_review.csv`
- `output/receiver_extraction_report.json`
- `output/logs/extraction.log`

## Flutter Desktop App

A Windows Flutter desktop app is included in:

```text
irsaliye_app/
```

The app runs the Python extractor and presents a plain-language summary for each document, such as:

- `Ready to use`
- `Needs a quick check`
- `Needs attention`

Run it from the `irsaliye_app/` folder after installing Flutter dependencies:

```powershell
flutter pub get
flutter run -d windows
```

## Output Schema

The Excel `results` sheet contains:

- `pdf_file_name`
- `receiver_name`
- `receiver_address`
- `receiver_phone`
- `extraction_method`
- `status`
- `notes`
- `page_number`
- `raw_text_snippet`
- `review_required`
- `confidence_score`

The Excel `review` sheet and review CSV include only rows marked for manual review.

## Where to Edit Template Coordinates

Edit the template settings in `config.py`.

Most important fields:

- `ExtractionConfig.anchor_text`
- `ExtractionConfig.receiver_region_fallback`
- `ExtractionConfig.receiver_region_relative_to_anchor`
- `ExtractionConfig.anchor_search_padding`

Coordinates are ratios of page or image size:

- `x0`, `y0` = top-left
- `x1`, `y1` = bottom-right
- `0.0` to `1.0`

Example:

```python
receiver_region_fallback = Region(0.06, 0.11, 0.60, 0.40)
```

This means the extractor reads a block starting around the upper-left receiver area and ending before the document center.

## Notes About Extraction Logic

- `native_text`: successful extraction from PDF text layer only
- `ocr`: extraction from OCR only
- `mixed`: both methods were used and the best fields were merged

Status values:

- `success`
- `partial`
- `failed`

Validation rules include:

- whitespace normalization
- multiline address merging
- Turkish phone normalization when possible
- suspicious or missing value detection
- review flagging for uncertain rows

## Accuracy Improvement Suggestions

1. Tune `receiver_region_relative_to_anchor` against a few real samples.
2. Add per-supplier template presets if multiple layouts exist.
3. Save debug crops of the extracted receiver region for failed rows.
4. Add fuzzy matching for OCR variants of `SAYIN`, such as broken characters.
5. Add postcode, il/ilce, or tax-office patterns to strengthen address parsing.
6. Add supplier-specific stopwords and cleaner name heuristics.
7. Add optional second-pass OCR with a different preprocessing profile for failed documents.

## Assumptions

- First page contains the receiver block.
- `SAYIN` is a stable visual anchor for the target layout.
- Most documents share one common template with small OCR noise differences.
- Local machine has Python and Tesseract installed or installable.
