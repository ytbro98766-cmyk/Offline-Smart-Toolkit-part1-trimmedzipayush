# AI Model Files

This directory holds ONNX model binaries for the AI-powered tools.
The app compiles and runs without them — all tools gracefully fall back
to classical (non-AI) processing when a model file is absent.

## Required Models

| File | Tool | Size | Download |
|------|------|------|----------|
| `u2net_portrait.onnx` | Background Remove AI | ~4.7 MB | [u2net releases](https://github.com/xuebinqin/U-2-Net) |
| `realesrgan_x4plus_mobile.onnx` | Photo Enhance AI (4× SR) | ~67 MB | [Real-ESRGAN](https://github.com/xinntao/Real-ESRGAN) |
| `gfpgan_v1.4.onnx` | Face Restore AI | ~348 MB | [GFPGAN](https://github.com/TencentARC/GFPGAN) |
| `paddleocr_v3_det.onnx` | OCR Text Detection | ~2.3 MB | [PaddleOCR](https://github.com/PaddlePaddle/PaddleOCR) |
| `paddleocr_v3_rec.onnx` | OCR Recognition | ~10 MB | [PaddleOCR](https://github.com/PaddlePaddle/PaddleOCR) |

## Behaviour Without Models

- **Background Remove**: Falls back to edge-detection flood-fill (works on solid backgrounds)
- **Photo Enhance**: Falls back to brightness/contrast/saturation sliders
- **Face Restore**: Falls back to classical sharpness enhancement
- **OCR**: Shows guidance message to install models

## APK Size Notes

- Exclude large models from debug builds to keep APK size manageable
- `u2net_portrait.onnx` and `paddleocr_v3_*.onnx` are recommended for production
- `gfpgan_v1.4.onnx` and `realesrgan_x4plus_mobile.onnx` are optional (large)
