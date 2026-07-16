---
name: Document Tools module
description: 8 fully offline document processing screens added in Part 4; uses image + pdf packages
---

# Document Tools Module

**Why:** CSC toolkit needs print-ready document processing (Aadhaar, PAN, etc.) 100% offline.

**How to apply:** All document screens live under `lib/screens/document_tools/`. Shared service is `lib/services/document_image_service.dart`.

## Architecture
- `DocumentImageService.instance` — singleton; methods: cropToDocumentRatio, generateMultiCopyLayout, enhanceDocumentScan, removeWhiteBackground, exportToPdf
- Heavy ops use `compute()` isolates with serialisable arg classes
- Stamp Maker and ID Card use `RepaintBoundary` + `boundary.toImage(pixelRatio:4)` → PNG bytes
- Shared UI widgets (ModeChip, CountChip, FormatSelector, ToggleRow, AiBadge, InfoCard) exported from aadhaar_tools_screen.dart and imported by other screens

## Routes (AppConstants)
- `/document-tools` → DocumentToolsScreen
- `/document-tools/aadhaar` → AadhaarToolsScreen
- `/document-tools/pan` → PanToolsScreen
- `/document-tools/voter-id` → VoterIdScreen
- `/document-tools/driving-license` → DrivingLicenseScreen
- `/document-tools/passport` → PassportDocScreen
- `/document-tools/signature` → SignatureDocScreen
- `/document-tools/stamp-maker` → StampMakerScreen
- `/document-tools/id-card` → IdCardScreen

## Key decisions
- Shared UI helper widgets live in aadhaar_tools_screen.dart and are imported by sibling screens (keeps files slim)
- Document aspect ratios: Aadhaar/PAN/Voter/DL = 85.6×54mm; Passport page = 125×88mm
- Multi-copy layout DPI: 200 (balance of quality vs mobile processing speed)
- SignatureDocScreen draws checkerboard transparency preview with a CustomPainter (no asset file needed)
