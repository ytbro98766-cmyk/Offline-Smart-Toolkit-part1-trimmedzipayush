---
name: ONNX placeholder pattern
description: AI packages declared in pubspec but no model binaries committed; graceful classical fallback always applies
---

# ONNX Placeholder Pattern

**Why:** Real ONNX model binaries are large; placeholder lets the app compile and ship with classical fallbacks.

**How to apply:**
- `onnxruntime: ^1.4.0` and `google_mlkit_face_detection: ^0.11.0` are in pubspec.yaml
- `assets/models/` directory declared in flutter assets; contains only MODEL_README.md
- `ModelManager.isModelAvailable(AiModel.X)` always returns false until actual .onnx files are placed there
- Every AI screen checks `_modelAvailable` and falls back to classical processing if false
- `PlannedTool` (public class) used in coming_soon_screen.dart for upcoming tool declarations
