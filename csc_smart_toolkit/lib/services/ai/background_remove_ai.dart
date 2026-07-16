import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'model_manager.dart';
import '../image_processing_service.dart';

/// U2-Net background removal result.
class BgRemoveResult {
  final String outputPath;
  final bool usedAiModel;       // false = classical fallback was used
  final int processingMs;
  const BgRemoveResult({
    required this.outputPath,
    required this.usedAiModel,
    required this.processingMs,
  });
}

/// U2-Net based background removal service.
/// Input:  any size RGB image
/// Output: transparent PNG with subject isolated, or replaced background
///
/// Model: u2net_portrait.onnx (4.7 MB lightweight variant)
/// Input tensor:  [1, 3, 320, 320] float32, ImageNet normalised
/// Output tensor: [1, 1, 320, 320] float32, per-pixel foreground probability
class BackgroundRemoveAI {
  BackgroundRemoveAI._();
  static final BackgroundRemoveAI instance = BackgroundRemoveAI._();

  // ImageNet normalisation constants
  static const _mean = [0.485, 0.456, 0.406];
  static const _std  = [0.229, 0.224, 0.225];
  static const _inputSize = 320;

  // ── Public API ────────────────────────────────────────────────────────────

  /// Remove background using U2-Net AI model.
  /// Falls back to classical edge-detection if model unavailable.
  Future<BgRemoveResult> removeBackground(
    String inputPath, {
    String outputBg = 'transparent',  // transparent | white | blue | red | custom
    int customR = 255, int customG = 255, int customB = 255,
    void Function(String step, double progress)? onProgress,
  }) async {
    final sw = Stopwatch()..start();

    onProgress?.call('Loading AI model…', 0.1);
    final (session, reason) = await ModelManager.instance
        .getSession(AiModel.u2net, onProgress: (s) => onProgress?.call(s, 0.2));

    if (session == null) {
      // Graceful fallback to classical processing
      onProgress?.call('Using classical processing (fallback)…', 0.5);
      final out = await ImageProcessingService.instance
          .removeBackground(inputPath, outputBg: outputBg);
      sw.stop();
      return BgRemoveResult(
        outputPath: out ?? inputPath,
        usedAiModel: false,
        processingMs: sw.elapsedMilliseconds,
      );
    }

    onProgress?.call('Preprocessing image…', 0.3);
    final resultPath = await compute(_runU2Net, _U2NetArgs(
      inputPath: inputPath,
      session: session,
      outputBg: outputBg,
      customR: customR, customG: customG, customB: customB,
    ));

    sw.stop();
    onProgress?.call('Done ✓', 1.0);
    return BgRemoveResult(
      outputPath: resultPath,
      usedAiModel: true,
      processingMs: sw.elapsedMilliseconds,
    );
  }
}

// ── Isolate payload ────────────────────────────────────────────────────────

class _U2NetArgs {
  final String inputPath, outputBg;
  final OrtSession session;
  final int customR, customG, customB;
  const _U2NetArgs({
    required this.inputPath,
    required this.session,
    required this.outputBg,
    this.customR = 255, this.customG = 255, this.customB = 255,
  });
}

Future<String> _runU2Net(_U2NetArgs args) async {
  // 1. Load and decode original image
  final originalBytes = await File(args.inputPath).readAsBytes();
  final original = img.decodeImage(originalBytes)!;
  final origW = original.width;
  final origH = original.height;

  // 2. Resize to 320×320 for model input
  final resized = img.copyResize(original,
      width: BackgroundRemoveAI._inputSize,
      height: BackgroundRemoveAI._inputSize,
      interpolation: img.Interpolation.linear);

  // 3. Build float32 input tensor [1, 3, 320, 320] — NCHW format
  const n = BackgroundRemoveAI._inputSize;
  final inputData = Float32List(1 * 3 * n * n);
  int rOff = 0, gOff = n * n, bOff = 2 * n * n;
  for (int y = 0; y < n; y++) {
    for (int x = 0; x < n; x++) {
      final px = resized.getPixel(x, y);
      final idx = y * n + x;
      inputData[rOff + idx] =
          ((px.r.toDouble() / 255.0) - BackgroundRemoveAI._mean[0]) /
          BackgroundRemoveAI._std[0];
      inputData[gOff + idx] =
          ((px.g.toDouble() / 255.0) - BackgroundRemoveAI._mean[1]) /
          BackgroundRemoveAI._std[1];
      inputData[bOff + idx] =
          ((px.b.toDouble() / 255.0) - BackgroundRemoveAI._mean[2]) /
          BackgroundRemoveAI._std[2];
    }
  }

  // 4. Run U2-Net inference
  final inputTensor = OrtValueTensor.createTensorWithDataList(
    inputData, [1, 3, n, n],
  );
  final outputs = await ModelManager.instance.runInference(
    args.session, {'input': inputTensor},
  );

  // 5. Extract probability mask [1,1,320,320]
  final rawMask = outputs?[0]?.value as List?;
  if (rawMask == null) {
    // Inference failed — return original
    return args.inputPath;
  }
  // Flatten nested list → Float32List
  final mask = Float32List(n * n);
  final d1 = rawMask[0] as List; // batch=0
  final d2 = d1[0] as List;      // channel=0
  for (int y = 0; y < n; y++) {
    final row = d2[y] as List;
    for (int x = 0; x < n; x++) {
      // Apply sigmoid to raw logits if not already applied by model
      final v = (row[x] as num).toDouble();
      mask[y * n + x] = 1.0 / (1.0 + math.exp(-v));
    }
  }
  // Release output tensors
  outputs?.forEach((e) => e?.release());

  // 6. Upscale mask to original image size via bilinear interpolation
  final maskImg = img.Image(width: n, height: n, numChannels: 1);
  for (int y = 0; y < n; y++) {
    for (int x = 0; x < n; x++) {
      final v = (mask[y * n + x] * 255).round().clamp(0, 255);
      maskImg.setPixel(x, y, img.ColorUint8.rgba(v, v, v, 255));
    }
  }
  final scaledMask = img.copyResize(maskImg,
      width: origW, height: origH,
      interpolation: img.Interpolation.linear);

  // 7. Compose output image
  final output = img.Image(width: origW, height: origH, numChannels: 4);

  // Background color
  int bgR = 0, bgG = 0, bgB = 0;
  bool useAlpha = args.outputBg == 'transparent';
  if (!useAlpha) {
    switch (args.outputBg) {
      case 'white': bgR = 255; bgG = 255; bgB = 255;
      case 'blue':  bgR = 0;   bgG = 112; bgB = 192;
      case 'red':   bgR = 220; bgG = 20;  bgB = 20;
      case 'custom': bgR = args.customR; bgG = args.customG; bgB = args.customB;
    }
  }

  for (int y = 0; y < origH; y++) {
    for (int x = 0; x < origW; x++) {
      final alpha = scaledMask.getPixel(x, y).r.toInt();
      final src = original.getPixel(x, y);
      if (useAlpha) {
        output.setPixel(x, y, img.ColorRgba8(
          src.r.toInt(), src.g.toInt(), src.b.toInt(), alpha));
      } else {
        // Blend foreground over solid background
        final a = alpha / 255.0;
        final r = (src.r.toDouble() * a + bgR * (1 - a)).round().clamp(0, 255);
        final g = (src.g.toDouble() * a + bgG * (1 - a)).round().clamp(0, 255);
        final b = (src.b.toDouble() * a + bgB * (1 - a)).round().clamp(0, 255);
        output.setPixel(x, y, img.ColorRgba8(r, g, b, 255));
      }
    }
  }

  // 8. Encode and save
  final dir = await getTemporaryDirectory();
  final ext = useAlpha ? 'png' : 'jpg';
  final outPath = p.join(dir.path, 'ai_bg_${DateTime.now().millisecondsSinceEpoch}.$ext');
  final encoded = useAlpha
      ? img.encodePng(output)
      : img.encodeJpg(output, quality: 95);
  await File(outPath).writeAsBytes(encoded);
  return outPath;
}
