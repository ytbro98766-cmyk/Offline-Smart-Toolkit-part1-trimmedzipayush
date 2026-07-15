# CSC Smart Toolkit — Flutter

**Complete Offline Toolkit for CSC & Cyber Cafe**  
_100% offline • No internet required • APK-ready Flutter project_

---

## Overview

CSC Smart Toolkit is a professional Flutter application providing offline tools for CSC centres, cyber cafes, and photo studios. All processing runs locally on the device — no data is ever sent to any server.

## Project Structure

```
csc_smart_toolkit/
├── lib/
│   ├── main.dart                    # App entry point, routes
│   ├── utils/
│   │   ├── app_colors.dart          # Light & dark color tokens
│   │   ├── app_constants.dart       # Routes, sizes, presets
│   │   └── app_theme.dart           # Material 3 ThemeData
│   ├── models/
│   │   ├── tool_model.dart          # Tool & Category model
│   │   └── recent_file_model.dart   # SQLite recent file model
│   ├── services/
│   │   ├── database_service.dart    # SQLite (sqflite) service
│   │   └── image_processing_service.dart  # All image operations
│   ├── providers/
│   │   ├── theme_provider.dart      # Dark/light toggle + persistence
│   │   └── app_provider.dart        # Tools, favorites, recent files
│   ├── widgets/
│   │   ├── app_drawer.dart          # Side navigation drawer
│   │   ├── stat_card.dart           # Dashboard stat cards
│   │   ├── quick_access_card.dart   # Dashboard quick-access grid
│   │   ├── tool_card.dart           # Favorites/search tool card
│   │   ├── section_title.dart       # Section heading
│   │   ├── image_upload_widget.dart # Reusable image picker
│   │   ├── search_modal.dart        # Full-screen search
│   │   └── tool_scaffold.dart       # Reusable tool screen shell
│   └── screens/
│       ├── splash_screen.dart
│       ├── dashboard_screen.dart
│       ├── tools_screen.dart
│       ├── favorites_screen.dart
│       ├── recent_screen.dart
│       ├── settings_screen.dart
│       └── photo_tools/
│           ├── photo_tools_screen.dart      # Photo tools home (16 tools)
│           ├── background_remove_screen.dart
│           ├── passport_photo_screen.dart
│           ├── photo_resize_screen.dart
│           ├── photo_crop_screen.dart
│           ├── photo_compress_screen.dart
│           ├── photo_enhance_screen.dart
│           ├── rotate_flip_screen.dart
│           ├── mirror_tool_screen.dart
│           ├── image_converter_screen.dart
│           ├── watermark_screen.dart
│           ├── batch_resize_screen.dart
│           ├── face_center_screen.dart
│           ├── white_background_screen.dart
│           ├── blue_background_screen.dart
│           ├── red_background_screen.dart
│           └── transparent_png_screen.dart
├── android/                         # Android APK configuration
│   ├── app/
│   │   ├── build.gradle
│   │   └── src/main/
│   │       ├── AndroidManifest.xml
│   │       ├── kotlin/com/csc/smart_toolkit/MainActivity.kt
│   │       └── res/
│   ├── build.gradle
│   ├── settings.gradle
│   └── gradle.properties
├── assets/images/                   # App image assets
└── pubspec.yaml                     # Flutter dependencies
```

## Key Dependencies

| Package | Purpose |
|---|---|
| `sqflite` | SQLite — favorites, recent files, tool usage |
| `image` | Offline image processing (resize, crop, enhance, convert…) |
| `image_picker` | Camera + gallery photo selection |
| `path_provider` | Output file storage |
| `shared_preferences` | Theme persistence |
| `provider` | State management |
| `archive` | ZIP generation for batch resize |
| `open_filex` | Open/share output files |
| `permission_handler` | Storage & camera permissions |

## Building the APK

### Prerequisites
- Flutter SDK ≥ 3.19.0 ([flutter.dev](https://flutter.dev))
- Android SDK (API 21+)
- Java 8+

### Steps

```bash
# 1. Navigate to the project
cd csc_smart_toolkit

# 2. Install dependencies
flutter pub get

# 3. Build debug APK (quick test)
flutter build apk --debug

# 4. Build release APK
flutter build apk --release

# APK output: build/app/outputs/flutter-apk/app-release.apk
```

### Android Requirements
- `android/local.properties` must point to your Flutter SDK:
  ```
  flutter.sdk=/path/to/flutter
  sdk.dir=/path/to/android/sdk
  ```

## Features

### Photo Tools Module (16 tools — all offline)
1. **Background Remove** — Corner-sample flood-fill background removal
2. **Passport Photo Maker** — Resize to standard passport/visa dimensions
3. **Photo Resize** — Custom dimensions + 7 quick presets
4. **Photo Crop** — Center-crop with aspect ratio presets
5. **Photo Compress** — Quality slider (10–100%) with before/after size
6. **Photo Enhance** — Brightness, contrast, saturation sliders
7. **Rotate & Flip** — Rotate 90°/180°, flip horizontal/vertical
8. **Mirror Tool** — Horizontal or vertical mirror
9. **Image Converter** — Convert between PNG, JPG, BMP, GIF
10. **Watermark Tool** — Add text watermarks with opacity control
11. **Batch Resize** — Resize multiple images, export as ZIP
12. **Face Center Tool** — Center-crop to passport-ready dimensions
13. **White Background** — Replace background with pure white
14. **Blue Background** — Replace with passport blue (RGB 0,112,192)
15. **Red Background** — Replace with red background
16. **Transparent PNG** — Export as PNG with transparent background

### Main Screens
- **Splash Screen** — Animated entry with progress bar
- **Dashboard** — Stats, Quick Access grid, Most Used tools
- **Tools** — 8-category gradient grid
- **Favorites** — SQLite-persisted favorites
- **Recent Files** — SQLite history of processed files
- **Settings** — Dark mode toggle, storage info, about

## Architecture Decisions

- **State Management**: Provider (ChangeNotifier) — simple, well-tested
- **Navigation**: Named routes (`MaterialApp.routes`) — straightforward, no extra packages
- **Image Processing**: `image` Dart package — fully offline, no native code needed
- **Heavy operations**: Run via `compute()` (Dart isolates) — UI stays smooth
- **Theme**: Persisted in `SharedPreferences`, system theme respected
- **Database**: Single SQLite DB with 3 tables (recent_files, favorites, tool_usage)

## Adding More Modules

To add a new tool screen:
1. Create `lib/screens/<module>/<tool>_screen.dart` using `ToolScaffold`
2. Add a route constant to `AppConstants`
3. Register the route in `main.dart`
4. Add a `ToolModel` entry to `AppProvider.allTools`
5. Update the category count in `AppProvider.allCategories`
