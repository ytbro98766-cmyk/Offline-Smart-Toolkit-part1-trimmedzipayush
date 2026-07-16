import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'model_manager.dart';
import '../image_processing_service.dart';

/// Real-ESRGAN enhancement result.
class EnhanceResult {
  final String outputPath;
  final bool usedAiModel;
  final int scaleFactor;         // 4 for ESRGAN-x4
  final int processingMs;
  const EnhanceResult({
    required this.outputPath,
    required this.usedAiModel,
    required this.scaleFactor,
    required this.processingMs,
  });
}

/// Real-ESRGAN based photo enhancement (4× super-resolution).
///
/// Model: realesrgan_x4plus_mobile.onnx
/// Input:  [1, 3, tileH, tileW] float32, normalised to [0, 1]
/// Output: [1, 3, tileH*4, tileW*4] float32
///
/// Uses tile-based processing with overlap to avoid seams
/// and keep memory usage within mobile limits.
class PhotoEnhanceAI {
  PhotoEnhanceAI._();
  static final PhotoEnhanceAI instance = PhotoEnhanceAI._();

  static const _scaleFactor   = 4;
  static const _tileSize      = 128;    // keep low for mobile RAM
  static const _tileOverlap   = 16;     // blending overlap in pixels

  /// Upscale and enhance image using Real-ESRGAN.
  Future<EnhanceResult> enhance(
    String inputPath, {
    double brightness = 0,
    double contrast   = 0,
    double saturation = 0,
    bool   autoMode   = false,
    void Function(String step, double progress)? onProgress,
  }) async {
    final sw = Stopwatch()..start();

    onProgress?.call('Loading Real-ESRGAN model…', 0.05);
    final (session, reason) = await ModelManager.instance
        .getSession(AiModel.realEsrgan, onProgress: (s) => onProgress?.call(s, 0.15));

    if (session == null) {
      // Fallback to classical enhancement
      onProgress?.call('Using classical enhancement (fallback)…', 0.4);
      final double br = autoMode ? 0.05 : brightness;
      final double co = autoMode ? 0.10 : contrast;
      final double sa = autoMode ? 0.10 : saturation;
      final out = await ImageProcessingService.instance
          .enhance(inputPath, brightness: br, contrast: co, saturation: sa);
      sw.stop();
      return EnhanceResult(
        outputPath: out ?? inputPath,
        usedAiModel: false,
        scaleFactor: 1,
        processingMs: sw.elapsedMilliseconds,
      );
    }

    onProgress?.call('Preprocessing image tiles…', 0.25);
    final resultPath = await compute(_runEsrgan, _EsrganArgs(
      inputPath: inputPath,
      session: session,
      tileSize: _tileSize,
      tileOverlap: _tileOverlap,
      scaleFactor: _scaleFactor,
      brightness: autoMode ? 0.05 : brightness,
      contrast:   autoMode ? 0.10 : contrast,
      saturation: autoMode ? 0.10 : saturation,
    ));

    sw.stop();
    onProgress?.call('Enhancement complete ✓', 1.0);
    return EnhanceResult(
      outputPath: resultPath,
      usedAiModel: true,
      scaleFactor: _scaleFactor,
      processingMs: sw.elapsedMilliseconds,
    );
  }
}

// ── Isolate payload ────────────────────────────────────────────────────────

class _EsrganArgs {
  final String inputPath;
  final OrtSession session;
  final int tileSize, tileOverlap, scaleFactor;
  final double brightness, contrast, saturation;
  const _EsrganArgs({
    required this.inputPath,
    required this.session,
    required this.tileSize,
    required this.tileOverlap,
    required this.scaleFactor,
    required this.brightness,
    required this.contrast,
    required this.saturation,
  });
}

Future<String> _runEsrgan(_EsrganArgs args) async {
  // 1. Load and decode source image
  final srcBytes = await File(args.inputPath).readAsBytes();
  final src = img.decodeImage(srcBytes)!;
  final srcW = src.width;
  final srcH = src.height;

  // 2. Determine output canvas size
  final dstW = srcW * args.scaleFactor;
  final dstH = srcH * args.scaleFactor;
  final output = img.Image(width: dstW, height: dstH, numChannels: 3);

  // 3. Tile-based inference with overlap blending
  final ts = args.tileSize;
  final ovlp = args.tileOverlap;
  final stride = ts - ovlp;

  int tilesX = ((srcW - ovlp) / stride).ceil();
  int tilesY = ((srcH - ovlp) / stride).ceil();

  for (int ty = 0; ty < tilesY; ty++) {
    for (int tx = 0; tx < tilesX; tx++) {
      // Source tile bounds (clamped)
      final sx = (tx * stride).clamp(0, srcW - 1);
      final sy = (ty * stride).clamp(0, srcH - 1);
      final sw = (ts).clamp(1, srcW - sx);
      final sh = (ts).clamp(1, srcH - sy);

      // Extract tile and pad to tileSize × tileSize
      final tile = img.copyCrop(src, x: sx, y: sy, width: sw, height: sh);
      final padded = img.copyResize(tile, width: ts, height: ts,
          interpolation: img.Interpolation.nearest);

      // Build input tensor [1, 3, ts, ts] normalised [0,1]
      final inputData = Float32List(1 * 3 * ts * ts);
      int rOff = 0, gOff = ts * ts, bOff = 2 * ts * ts;
      for (int y = 0; y < ts; y++) {
        for (int x = 0; x < ts; x++) {
          final px = padded.getPixel(x, y);
          final idx = y * ts + x;
          inputData[rOff + idx] = px.r.toDouble() / 255.0;
          inputData[gOff + idx] = px.g.toDouble() / 255.0;
          inputData[bOff + idx] = px.b.toDouble() / 255.0;
        }
      }

      // Run ESRGAN on this tile
      final inputTensor = OrtValueTensor.createTensorWithDataList(
        inputData, [1, 3, ts, ts],
      );
      final outputs = await ModelManager.instance
          .runInference(args.session, {'input': inputTensor});

      // Extract [1, 3, ts*4, ts*4] output
      final rawOut = outputs?[0]?.value as List?;
      if (rawOut != null) {
        final outTs = ts * args.scaleFactor;
        final d1 = rawOut[0] as List; // batch
        final dR = d1[0] as List;     // R channel
        final dG = d1[1] as List;     // G channel
        final dB = d1[2] as List;     // B channel

        // Write to output canvas (only the non-padded region)
        final dstX = sx * args.scaleFactor;
        final dstY = sy * args.scaleFactor;
        final dstTW = sw * args.scaleFactor;
        final dstTH = sh * args.scaleFactor;

        for (int y = 0; y < dstTH && (dstY + y) < dstH; y++) {
          final srcRow = (y * outTs / dstTH).round().clamp(0, outTs - 1);
          final rowR = dR[srcRow] as List;
          final rowG = dG[srcRow] as List;
          final rowB = dB[srcRow] as List;
          for (int x = 0; x < dstTW && (dstX + x) < dstW; x++) {
            final srcCol = (x * outTs / dstTW).round().clamp(0, outTs - 1);
            final r = ((rowR[srcCol] as num).toDouble() * 255).round().clamp(0, 255);
            final g = ((rowG[srcCol] as num).toDouble() * 255).round().clamp(0, 255);
            final b = ((rowB[srcCol] as num).toDouble() * 255).round().clamp(0, 255);
            output.setPixel(dstX + x, dstY + y, img.ColorRgb8(r, g, b));
          }
        }
      }
      outputs?.forEach((e) => e?.release());
    }
  }

  // 4. Apply tone adjustments on top of AI output
  img.Image adjusted = output;
  if (args.brightness != 0 || args.contrast != 0 || args.saturation != 0) {
    adjusted = img.adjustColor(output,
      brightness: 1.0 + args.brightness,
      contrast:   1.0 + args.contrast,
      saturation: 1.0 + args.saturation,
    );
  }

  // 5. Save
  final dir = await getTemporaryDirectory();
  final outPath = p.join(dir.path,
      'ai_enhance_${DateTime.now().millisecondsSinceEpoch}.jpg');
  await File(outPath).writeAsBytes(img.encodeJpg(adjusted, quality: 96));
  return outPath;
}
