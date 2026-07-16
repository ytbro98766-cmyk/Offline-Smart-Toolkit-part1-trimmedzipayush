---
name: Flutter Widget & Service APIs
description: Exact parameter signatures for shared widgets and image service — prevents recurring errors
---

## ImageUploadWidget (`lib/widgets/image_upload_widget.dart`)
```dart
ImageUploadWidget({
  required void Function(File file) onImageSelected,  // File, NOT String path
  File? currentImage,                                  // File?, NOT String?
  String? label,
})
```

**Why:** The widget handles File internally; earlier screens incorrectly passed String paths and caused type errors.

**How to apply:**
```dart
ImageUploadWidget(
  onImageSelected: (file) => setState(() => _imagePath = file.path),
  currentImage: _imagePath != null ? File(_imagePath!) : null,
  label: 'Select image',
)
```

## ImageProcessingService (`lib/services/image_processing_service.dart`)
All methods return `String?` (nullable output path). Use `?? inputPath` as fallback.
- `resize(inputPath, width, height, {bool maintainRatio})` — NOT resizeImage()
- `compress(inputPath, quality)` — NOT compressImage()
- `convertFormat(inputPath, targetFormat, {int quality})` — 2 positional, 1 named
- `makePassportPhoto(inputPath, {int widthPx, int heightPx, String bgColor})` — named params only
- `enhance(inputPath, {...sliders})` — brightness/contrast/saturation/sharpness

## ToolScaffold (`lib/widgets/tool_scaffold.dart`)
```dart
ToolScaffold({
  required String title,
  required List<Widget> children,
  String processLabel = 'Process',   // optional, defaults to 'Process'
  VoidCallback? onProcess,
  VoidCallback? onDownload,
  VoidCallback? onReset,
  bool processing = false,
  bool hasResult = false,
  String? errorMessage,
  String? successMessage,
})
```
No `processLabel2` parameter exists. Delete button logic goes in `onDownload`.
