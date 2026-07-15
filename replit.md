# CSC Smart Toolkit

## Project Overview

This workspace contains two projects:

### 1. `csc_smart_toolkit/` — Flutter App (primary deliverable)
A complete offline toolkit for CSC centres, cyber cafes, and photo studios.  
Built with Flutter (Dart) using Material 3 design.

**Stack:** Flutter 3.19+ • Dart 3.3+ • SQLite (sqflite) • Provider • image package

**To build the APK:**
```bash
cd csc_smart_toolkit
flutter pub get
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### 2. `Offline-Smart-Toolkit/` — Original React Native/Expo Project
The original imported project (React Native + Expo + TypeScript).  
Kept for reference — the Flutter project is the conversion target.

**To run the Expo web app (for reference only):**
```bash
cd Offline-Smart-Toolkit/artifacts/mobile
PORT=5000 pnpm exec expo start --web --port 5000
```

## Flutter Project Structure

```
csc_smart_toolkit/
├── lib/
│   ├── main.dart              # Routes, providers, MaterialApp
│   ├── utils/                 # Colors, constants, theme
│   ├── models/                # Tool, Category, RecentFile
│   ├── services/              # SQLite, image processing
│   ├── providers/             # Theme, App state
│   ├── widgets/               # Reusable UI components
│   └── screens/               # All screens
│       └── photo_tools/       # 16 photo tool screens
├── android/                   # Android APK config
├── assets/images/
└── pubspec.yaml
```

## User Preferences
- Build Flutter projects, not React Native
- All features must work 100% offline — no API calls, no internet
- Follow existing architecture when adding new modules
- Use `ToolScaffold` widget for all tool screens
- Use `ImageUploadWidget` for all image selection UIs
- Keep APK-ready Android structure intact
