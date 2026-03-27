# Irsaliye Flutter App

Windows desktop Flutter app for running the local Python extractor and showing the results in plain language.

## What it does

- Lets the user enter a folder that contains PDF files.
- Runs the existing Python extractor.
- Reads `receiver_extraction_report.json`.
- Shows understandable status cards instead of raw extraction/debug fields.

## Before running

1. Install Flutter with Windows desktop support.
2. Install Python dependencies in the repo root.
3. Install Tesseract OCR and make sure it is on `PATH`, or provide the full path in the app.
4. From this folder, run `flutter pub get`.

## Run

```powershell
flutter run -d windows
```

The app expects the Python backend to live in the parent folder of this Flutter project.
