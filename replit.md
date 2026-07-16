# CSC Smart Toolkit — Flutter

**Primary project:** `csc_smart_toolkit/` (Flutter, Android APK)  
**Status:** Active development — Photo Tools complete, AI services wired, other modules in progress.

---

## Overview

CSC Smart Toolkit is a fully offline Flutter app for CSC centres, cyber cafes, and photo studios.
All image processing runs on-device — no internet required.

The repo also contains `Offline-Smart-Toolkit/` (an Expo/React Native prototype) which is **not
the active project** and should be ignored for development purposes.

---

## Project Structure

```
csc_smart_toolkit/               ← PRIMARY Flutter project
├── lib/
│   ├── main.dart                # App entry point + all named routes
│   ├── utils/
│   │   ├── app_colors.dart      # Color tokens (light & dark)
│   │   ├── app_constants.dart   # Route names, sizes, presets
│   │   └── app_theme.dart       # Material 3 ThemeData
│   ├── models/                  # ToolModel, RecentFileModel
│   ├── services/
│   │   ├── image_processing_service.dart   # Core image ops (offline)
│   │   ├── advanced_image_service.dart     # Advanced ops (enhance, DPI, etc.)
│   │   ├── database_service.dart           # SQLite (favorites, recent, usage)
│   │   └── ai/
│   │       ├── model_manager.dart          # ONNX Runtime session manager
│   │       ├── background_remove_ai.dart   # U2-Net background removal
│   │       ├── face_detection_ai.dart      # ML Kit face detection
│   │       ├── face_restore_ai.dart        # GFPGAN face restoration
│   │       ├── photo_enhance_ai.dart       # Real-ESRGAN 4× super-resolution
│   │       └── ocr_service.dart            # PaddleOCR text extraction
│   ├── providers/               # State (ThemeProvider, AppProvider)
│   ├── widgets/                 # Reusable UI components
│   └── screens/
│       ├── photo_tools/         # 18 tools (all implemented + AI tools)
│       ├── advanced_photo_tools/ # 10 advanced tools (all implemented)
│       ├── pdf_tools/           # Coming soon placeholder
│       ├── qr_tools/            # Coming soon placeholder
│       ├── signature/           # Coming soon placeholder
│       ├── aadhaar/             # Coming soon placeholder
│       ├── pan/                 # Coming soon placeholder
│       ├── print/               # Coming soon placeholder
│       └── utilities/           # Coming soon placeholder
├── assets/
│   ├── images/                  # App icons and image assets
│   └── models/                  # ONNX model binaries (not committed — see MODEL_README.md)
├── android/                     # Android APK configuration (minSdk 21)
└── pubspec.yaml
```

---

## Running / Building

Flutter is installed via Nix. Use the "Flutter Analyze" workflow in Replit to check for errors.

```bash
# Navigate to the Flutter project
cd csc_smart_toolkit

# Install dependencies
flutter pub get

# Analyse for errors
flutter analyze

# Build debug APK
flutter build apk --debug

# Build release APK
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## AI Models (ONNX — optional)

Place model files in `csc_smart_toolkit/assets/models/` to enable AI features.
Without them the app falls back to classical processing automatically.

| Model file | Tool | Size |
|---|---|---|
| `u2net_portrait.onnx` | Background Remove AI | 4.7 MB |
| `realesrgan_x4plus_mobile.onnx` | Photo Enhance AI | 67 MB |
| `gfpgan_v1.4.onnx` | Face Restore AI | 348 MB |
| `paddleocr_v3_det.onnx` | OCR Detection | 2.3 MB |
| `paddleocr_v3_rec.onnx` | OCR Recognition | 10 MB |

See `csc_smart_toolkit/assets/models/MODEL_README.md` for download links.

---

## Implemented Features

### Photo Tools (18 tools — all implemented)
Background Remove · Passport Photo · Resize · Crop · Compress · Enhance ·
Rotate & Flip · Mirror · Converter · Watermark · Batch Resize · Face Center ·
White/Blue/Red Background · Transparent PNG · **Face Restore (GFPGAN AI)** · **OCR (PaddleOCR)**

### Advanced Photo Tools (10 tools — all implemented)
Advanced Enhance · Batch Processing · Smart Face Center · Smart Background ·
Metadata Tool · DPI Converter · Bulk Watermark · Image Comparison · Duplicate Finder · Image Information

### Upcoming Modules (placeholder screens in place)
PDF Tools · QR & Barcode · Signature Tools · Aadhaar Tools · PAN Tools · Print Tools · Utilities

---

## Architecture

- **State**: Provider (ChangeNotifier) — simple and well-tested
- **Navigation**: Named routes (`MaterialApp.routes`)
- **Image processing**: `image` Dart package — fully offline, no native code
- **Heavy ops**: `compute()` isolates — keeps UI responsive
- **AI inference**: `onnxruntime` — lazy-loaded with graceful fallback
- **Face detection**: `google_mlkit_face_detection` — bundled model, offline
- **Theme**: Material 3, persisted in SharedPreferences
- **Database**: SQLite via `sqflite` — 3 tables (recent_files, favorites, tool_usage)

---

## User Preferences

- Use only the Flutter project (`csc_smart_toolkit/`). The Expo project is ignored.
- Maintain APK-ready structure — no web-only dependencies.
- All processing must remain 100% offline.
- ONNX models are placeholders; classical fallbacks are always available.
- Maintain Flutter Material 3, Light/Dark themes, and SQLite integration.
