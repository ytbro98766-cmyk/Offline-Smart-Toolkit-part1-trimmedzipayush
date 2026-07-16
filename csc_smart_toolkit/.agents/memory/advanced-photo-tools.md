---
name: Advanced Photo Tools Module
description: Architecture decisions for the 11-screen Advanced Photo Tools Flutter module
---

## Routes
All 11 routes registered in `lib/main.dart` and constants in `lib/utils/app_constants.dart`.
- `/advanced-photo-tools` → AdvancedPhotoToolsScreen (home grid)
- `/advanced/enhance`, `/advanced/batch`, `/advanced/face-center`, `/advanced/background`
- `/advanced/metadata`, `/advanced/dpi`, `/advanced/bulk-watermark`
- `/advanced/comparison`, `/advanced/duplicates`, `/advanced/info`

## Service
`lib/services/advanced_image_service.dart` — singleton, all heavy ops via `compute()` isolates.
- `advancedEnhance(path, Map<String,double> params)` → brightness/contrast/saturation/temp/tint/sharpness/noise via `image` package
- `convertDpi(path, targetDpi)` → pixel resize at 3.5" base width
- `applyBackground(path, {type, r,g,b,...})` → type: solid/blur/gradient
- `applyWatermark(path, {text, opacity, position})` → uses arial24 font
- `getImageInfo(path)` → returns Map<String,String> of 11 fields
- `removeMetadata(path)` → re-encode JPEG without EXIF
- `findDuplicates(paths)` → perceptual 8×8 average hash, Hamming distance ≤8

## Database
`database_service.dart` bumped to version 2; `processing_history` table added in both `onCreate` and `onUpgrade`.

## Provider
10 new ToolModels added to `AppProvider.allTools` + 1 new CategoryModel (id:'advanced', count:10).

**Why:** All processing is offline-first; image package does all transforms in compute() isolates so UI never blocks.
