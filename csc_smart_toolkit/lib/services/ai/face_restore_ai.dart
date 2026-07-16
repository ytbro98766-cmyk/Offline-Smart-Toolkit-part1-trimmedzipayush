import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'model_manager.dart';
import 'face_detection_ai.dart';
import '../advanced_image_service.dart';

/// Result from GFPGAN face restoration.
class FaceRestoreResult {
  final String outputPath;
  final bool usedAiModel;
  final int facesRestored;
  final int processingMs;
  const FaceRestoreResult({
    required this.outputPath,
    required this.usedAiModel,
    required this.facesRestored,
    required this.processingMs,
  });
}

/// GFPGAN-based face restoration service.
///
/// Pipeline:
///   1. Detect faces using MLKit (offline)
///   2. For each face: crop 512×512 region
///   3. Run GFPGAN inference on each face crop
///   4. Blend restored faces back onto original
///
/// Model: gfpgan_v1.4.onnx
/// Input:  [1, 3, 512, 512] float32, normalised to [-1, 1]
/// Output: [1, 3, 512, 512] float32, restored face
class FaceRestoreAI {
  FaceRestoreAI._();
  static final FaceRestoreAI instance = FaceRestoreAI._();

  static const _faceSize = 512;

  /// Restore faces in an image using GFPGAN.
  /// Falls back to advanced sharpness enhancement if model unavailable.
  Future<FaceRestoreResult> restoreFaces(
    String inputPath, {
    void Function(String step, double progress)? onProgress,
  }) async {
    final sw = Stopwatch()..start();

    // Step 1: Detect faces
    onProgress?.call('Detecting faces…', 0.1);
    final detection = await FaceDetectionAI.instance.detectFaces(inputPath);

    if (!detection.hasFaces) {
      sw.stop();
      return FaceRestoreResult(
        outputPath: inputPath,
        usedAiModel: false,
        facesRestored: 0,
        processingMs: sw.elapsedMilliseconds,
      );
    }

    // Step 2: Load GFPGAN model
    onProgress?.call('Loading GFPGAN model…', 0.2);
    final (session, reason) = await ModelManager.instance.getSession(
      AiModel.gfpgan,
      onProgress: (s) => onProgress?.call(s, 0.3),
    );

    if (session == null) {
      // Fallback: sharpen the whole image
      onProgress?.call('Using sharpness fallback…', 0.5);
      final out = await AdvancedImageService.instance.advancedEnhance(
        inputPath, {'sharpness': 0.35, 'noiseReduction': 0.1},
      );
      sw.stop();
      return FaceRestoreResult(
        outputPath: out,
        usedAiModel: false,
        facesRestored: 0,
        processingMs: sw.elapsedMilliseconds,
      );
    }

    // Step 3: Restore each detected face
    onProgress?.call('Restoring faces…', 0.4);
    final resultPath = await compute(_runGfpgan, _GfpganArgs(
      inputPath: inputPath,
      session: session,
      faces: detection.faces.take(3).toList(), // max 3 faces
      faceSize: _faceSize,
    ));

    sw.stop();
    onProgress?.call('Face restoration complete ✓', 1.0);
    return FaceRestoreResult(
      outputPath: resultPath,
      usedAiModel: true,
      facesRestored: detection.faces.length.clamp(0, 3),
      processingMs: sw.elapsedMilliseconds,
    );
  }
}

// ── Isolate payload ────────────────────────────────────────────────────────

class _GfpganArgs {
  final String inputPath;
  final OrtSession session;
  final List<DetectedFace> faces;
  final int faceSize;
  const _GfpganArgs({
    required this.inputPath,
    required this.session,
    required this.faces,
    required this.faceSize,
  });
}

Future<String> _runGfpgan(_GfpganArgs args) async {
  final srcBytes = await File(args.inputPath).readAsBytes();
  final original = img.decodeImage(srcBytes)!;

  // Work on a mutable copy of the original
  img.Image result = original.clone();

  for (final face in args.faces) {
    // Expand bounding box to include forehead and chin
    final expanded = face.expandForPassport(wScale: 1.5, hScale: 2.0);
    final cropX = expanded.left.clamp(0, original.width  - 1);
    final cropY = expanded.top.clamp(0, original.height - 1);
    final cropW = expanded.width.clamp(1,  original.width  - cropX);
    final cropH = expanded.height.clamp(1, original.height - cropY);

    // Crop face region
    final faceCrop = img.copyCrop(original,
        x: cropX, y: cropY, width: cropW, height: cropH);

    // Resize to 512×512 for GFPGAN
    final faceResized = img.copyResize(faceCrop,
        width: args.faceSize, height: args.faceSize,
        interpolation: img.Interpolation.cubic);

    // Build input tensor [1, 3, 512, 512] normalised to [-1, 1]
    final fs = args.faceSize;
    final inputData = Float32List(1 * 3 * fs * fs);
    int rOff = 0, gOff = fs * fs, bOff = 2 * fs * fs;
    for (int y = 0; y < fs; y++) {
      for (int x = 0; x < fs; x++) {
        final px = faceResized.getPixel(x, y);
        final idx = y * fs + x;
        // Normalise to [-1, 1]  (GFPGAN convention)
        inputData[rOff + idx] = (px.r.toDouble() / 127.5) - 1.0;
        inputData[gOff + idx] = (px.g.toDouble() / 127.5) - 1.0;
        inputData[bOff + idx] = (px.b.toDouble() / 127.5) - 1.0;
      }
    }

    // Run GFPGAN
    final inputTensor = OrtValueTensor.createTensorWithDataList(
      inputData, [1, 3, fs, fs],
    );
    final outputs = await ModelManager.instance.runInference(
      args.session, {'input': inputTensor},
    );

    final rawOut = outputs?[0]?.value as List?;
    if (rawOut != null) {
      // Extract [1, 3, 512, 512] — de-normalise from [-1,1] to [0,255]
      final d1 = rawOut[0] as List;
      final dR  = d1[0] as List;
      final dG  = d1[1] as List;
      final dB  = d1[2] as List;

      // Build restored face image at 512×512
      final restored = img.Image(width: fs, height: fs, numChannels: 3);
      for (int y = 0; y < fs; y++) {
        final rowR = dR[y] as List;
        final rowG = dG[y] as List;
        final rowB = dB[y] as List;
        for (int x = 0; x < fs; x++) {
          final r = (((rowR[x] as num).toDouble() + 1.0) * 127.5).round().clamp(0, 255);
          final g = (((rowG[x] as num).toDouble() + 1.0) * 127.5).round().clamp(0, 255);
          final b = (((rowB[x] as num).toDouble() + 1.0) * 127.5).round().clamp(0, 255);
          restored.setPixel(x, y, img.ColorRgb8(r, g, b));
        }
      }

      // Resize restored face back to original crop size
      final scaledBack = img.copyResize(restored,
          width: cropW, height: cropH,
          interpolation: img.Interpolation.cubic);

      // Paste back onto result image with feathered blending at edges
      for (int y = 0; y < cropH; y++) {
        for (int x = 0; x < cropW; x++) {
          final dx = cropX + x;
          final dy = cropY + y;
          if (dx >= result.width || dy >= result.height) continue;

          // Edge feathering (20px soft border)
          const feather = 20;
          final fx = x < feather ? x / feather : (x > cropW - feather ? (cropW - x) / feather : 1.0);
          final fy = y < feather ? y / feather : (y > cropH - feather ? (cropH - y) / feather : 1.0);
          final alpha = (fx * fy).clamp(0.0, 1.0);

          final restored_px = scaledBack.getPixel(x, y);
          final orig_px = result.getPixel(dx, dy);
          final r = (restored_px.r.toDouble() * alpha + orig_px.r.toDouble() * (1 - alpha)).round().clamp(0, 255);
          final g = (restored_px.g.toDouble() * alpha + orig_px.g.toDouble() * (1 - alpha)).round().clamp(0, 255);
          final b = (restored_px.b.toDouble() * alpha + orig_px.b.toDouble() * (1 - alpha)).round().clamp(0, 255);
          result.setPixel(dx, dy, img.ColorRgb8(r, g, b));
        }
      }
    }
    outputs?.forEach((e) => e?.release());
  }

  // Save final result
  final dir = await getTemporaryDirectory();
  final outPath = p.join(dir.path,
      'ai_facerest_${DateTime.now().millisecondsSinceEpoch}.jpg');
  await File(outPath).writeAsBytes(img.encodeJpg(result, quality: 96));
  return outPath;
}
