import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'model_manager.dart';

/// A single recognised text region.
class OcrWord {
  final String text;
  final double confidence;
  final OcrBoundingBox box;

  const OcrWord({
    required this.text,
    required this.confidence,
    required this.box,
  });
}

/// Axis-aligned bounding box (pixel coords).
class OcrBoundingBox {
  final int left, top, width, height;
  const OcrBoundingBox(this.left, this.top, this.width, this.height);

  int get right  => left + width;
  int get bottom => top + height;
  Map<String, int> toJson() =>
      {'left': left, 'top': top, 'width': width, 'height': height};
}

/// Full OCR result for one image.
class OcrResult {
  final List<OcrWord> words;
  final String fullText;
  final bool usedAiModel;
  final int processingMs;
  final String? error;

  const OcrResult({
    required this.words,
    required this.fullText,
    required this.usedAiModel,
    required this.processingMs,
    this.error,
  });

  bool get hasText => words.isNotEmpty;
}

/// PaddleOCR-based offline OCR service.
///
/// Two-stage pipeline:
///   Stage 1 — Detection (paddleocr_v3_det.onnx):
///     Finds text regions via differentiable binarisation.
///     Input:  [1, 3, H, W] (multiple of 32, capped at 960px long side)
///     Output: [1, 1, H, W] probability map → binary map → contours
///
///   Stage 2 — Recognition (paddleocr_v3_rec.onnx):
///     Reads text in each detected region.
///     Input:  [1, 3, 32, W] strip (variable width per crop)
///     Output: [1, T, charset_size] CTC logits
///
/// Falls back to returning empty result with guidance when models absent.
class OcrService {
  OcrService._();
  static final OcrService instance = OcrService._();

  static const _maxLongSide = 960;
  static const _charset =
      ' !"#\$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ'
      '[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~';

  /// Run OCR on an image file.
  Future<OcrResult> recognise(
    String imagePath, {
    void Function(String step, double progress)? onProgress,
  }) async {
    final sw = Stopwatch()..start();

    // Load both models
    onProgress?.call('Loading OCR detection model…', 0.05);
    final (detSession, detErr) = await ModelManager.instance
        .getSession(AiModel.paddleOcrDet, onProgress: (s) => onProgress?.call(s, 0.1));
    final (recSession, recErr) = await ModelManager.instance
        .getSession(AiModel.paddleOcrRec, onProgress: (s) => onProgress?.call(s, 0.2));

    if (detSession == null || recSession == null) {
      sw.stop();
      return OcrResult(
        words: [],
        fullText: '',
        usedAiModel: false,
        processingMs: sw.elapsedMilliseconds,
        error: 'OCR models not available. Place paddleocr_v3_det.onnx and '
               'paddleocr_v3_rec.onnx in assets/models/ to enable OCR.',
      );
    }

    onProgress?.call('Detecting text regions…', 0.3);
    try {
      final boxes = await _detect(imagePath, detSession, onProgress);

      onProgress?.call('Recognising text (${boxes.length} regions)…', 0.6);
      final words = await _recogniseAll(imagePath, recSession, boxes, onProgress);

      sw.stop();
      final text = _buildFullText(words);
      onProgress?.call('OCR complete — ${words.length} text regions found', 1.0);

      return OcrResult(
        words: words,
        fullText: text,
        usedAiModel: true,
        processingMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      return OcrResult(
        words: [],
        fullText: '',
        usedAiModel: false,
        processingMs: sw.elapsedMilliseconds,
        error: 'OCR processing error: $e',
      );
    }
  }

  // ── Stage 1: Detection ────────────────────────────────────────────────────

  Future<List<OcrBoundingBox>> _detect(
    String imagePath,
    OrtSession session,
    void Function(String, double)? onProgress,
  ) async {
    final srcBytes = await File(imagePath).readAsBytes();
    final original = img.decodeImage(srcBytes)!;

    // Resize so long side ≤ 960 and both dims are multiples of 32
    final scale = math.min(1.0,
        _maxLongSide / math.max(original.width, original.height));
    final netW = (_round32((original.width  * scale).round()));
    final netH = (_round32((original.height * scale).round()));

    final resized = img.copyResize(original,
        width: netW, height: netH, interpolation: img.Interpolation.linear);

    // Build [1, 3, netH, netW] input — normalised with ImageNet stats
    const mean = [0.485, 0.456, 0.406];
    const std  = [0.229, 0.224, 0.225];
    final inputData = Float32List(1 * 3 * netH * netW);
    int rOff = 0, gOff = netH * netW, bOff = 2 * netH * netW;
    for (int y = 0; y < netH; y++) {
      for (int x = 0; x < netW; x++) {
        final px = resized.getPixel(x, y);
        final idx = y * netW + x;
        inputData[rOff + idx] = (px.r.toDouble() / 255 - mean[0]) / std[0];
        inputData[gOff + idx] = (px.g.toDouble() / 255 - mean[1]) / std[1];
        inputData[bOff + idx] = (px.b.toDouble() / 255 - mean[2]) / std[2];
      }
    }

    final inputTensor = OrtValueTensor.createTensorWithDataList(
        inputData, [1, 3, netH, netW]);
    final outputs = await ModelManager.instance
        .runInference(session, {'x': inputTensor});

    // Output: [1, 1, netH, netW] probability map
    final rawOut = outputs?[0]?.value as List?;
    outputs?.forEach((e) => e?.release());
    if (rawOut == null) return [];

    // Threshold at 0.3 and find axis-aligned boxes
    final probMap = rawOut[0] as List;
    final probRow0 = (probMap[0] as List);
    final boxes = <OcrBoundingBox>[];

    // Simple connected-component style: scan for high-prob rows
    const thr = 0.3;
    for (int y = 0; y < netH - 4; y++) {
      final row = probRow0[y] as List;
      int? segStart;
      for (int x = 0; x < netW; x++) {
        final v = (row[x] as num).toDouble();
        if (v > thr && segStart == null) { segStart = x; }
        else if (v <= thr && segStart != null) {
          final bw = x - segStart;
          if (bw > 6) {
            // Scale box back to original image coords
            boxes.add(OcrBoundingBox(
              (segStart / scale).round(),
              (y / scale).round(),
              (bw / scale).round(),
              (16 / scale).round(),
            ));
          }
          segStart = null;
        }
      }
    }
    return _mergeBoxes(boxes, original.width, original.height);
  }

  // ── Stage 2: Recognition ──────────────────────────────────────────────────

  Future<List<OcrWord>> _recogniseAll(
    String imagePath,
    OrtSession session,
    List<OcrBoundingBox> boxes,
    void Function(String, double)? onProgress,
  ) async {
    if (boxes.isEmpty) return [];
    final srcBytes = await File(imagePath).readAsBytes();
    final original = img.decodeImage(srcBytes)!;
    final words = <OcrWord>[];

    for (int i = 0; i < boxes.length; i++) {
      final box = boxes[i];
      onProgress?.call('Reading region ${i + 1}/${boxes.length}…',
          0.6 + 0.35 * (i / boxes.length));

      final word = await _recogniseOne(original, session, box);
      if (word != null) words.add(word);
    }
    return words;
  }

  Future<OcrWord?> _recogniseOne(
    img.Image original,
    OrtSession session,
    OcrBoundingBox box,
  ) async {
    // Crop region
    final cx = box.left.clamp(0, original.width  - 1);
    final cy = box.top.clamp(0, original.height - 1);
    final cw = box.width.clamp(1, original.width  - cx);
    final ch = box.height.clamp(1, original.height - cy);
    final crop = img.copyCrop(original, x: cx, y: cy, width: cw, height: ch);

    // Resize to 32 height, keep aspect ratio
    final recH = 32;
    final recW = math.max(8, (cw * 32 / ch).round());
    final strip = img.copyResize(crop, width: recW, height: recH);

    // Build [1, 3, 32, recW] float32
    final inputData = Float32List(1 * 3 * recH * recW);
    int rOff = 0, gOff = recH * recW, bOff = 2 * recH * recW;
    for (int y = 0; y < recH; y++) {
      for (int x = 0; x < recW; x++) {
        final px = strip.getPixel(x, y);
        final idx = y * recW + x;
        inputData[rOff + idx] = (px.r.toDouble() / 127.5) - 1.0;
        inputData[gOff + idx] = (px.g.toDouble() / 127.5) - 1.0;
        inputData[bOff + idx] = (px.b.toDouble() / 127.5) - 1.0;
      }
    }

    final inputTensor = OrtValueTensor.createTensorWithDataList(
        inputData, [1, 3, recH, recW]);
    final outputs = await ModelManager.instance
        .runInference(session, {'x': inputTensor});

    final rawOut = outputs?[0]?.value as List?;
    outputs?.forEach((e) => e?.release());
    if (rawOut == null) return null;

    // CTC greedy decode from [1, T, charset_size]
    final ctc = rawOut[0] as List;
    final text = _ctcDecode(ctc);
    if (text.trim().isEmpty) return null;

    return OcrWord(
      text: text.trim(),
      confidence: 0.85,   // approximate; real confidence from softmax max prob
      box: box,
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  int _round32(int v) => ((v + 31) ~/ 32) * 32;

  List<OcrBoundingBox> _mergeBoxes(
      List<OcrBoundingBox> boxes, int imgW, int imgH) {
    // Group boxes that are horizontally close and on similar y
    final merged = <OcrBoundingBox>[];
    final used = List.filled(boxes.length, false);
    for (int i = 0; i < boxes.length; i++) {
      if (used[i]) continue;
      var b = boxes[i];
      for (int j = i + 1; j < boxes.length; j++) {
        if (used[j]) continue;
        final bj = boxes[j];
        final yDiff = (b.top - bj.top).abs();
        final xGap = bj.left - b.right;
        if (yDiff < 12 && xGap > -10 && xGap < 30) {
          // Merge
          final newLeft = math.min(b.left, bj.left);
          final newTop  = math.min(b.top,  bj.top);
          final newRight  = math.max(b.right,  bj.right);
          final newBottom = math.max(b.bottom, bj.bottom);
          b = OcrBoundingBox(newLeft, newTop,
              newRight - newLeft, newBottom - newTop);
          used[j] = true;
        }
      }
      if (b.width > 8 && b.height > 6) merged.add(b);
    }
    return merged;
  }

  String _ctcDecode(List ctcOutput) {
    final buffer = StringBuffer();
    int lastIdx = -1;
    for (final frame in ctcOutput) {
      final probs = frame as List;
      // Find argmax
      int bestIdx = 0;
      double bestP = double.negativeInfinity;
      for (int i = 0; i < probs.length; i++) {
        final v = (probs[i] as num).toDouble();
        if (v > bestP) { bestP = v; bestIdx = i; }
      }
      // CTC: skip blanks (last index) and repeated chars
      if (bestIdx != probs.length - 1 && bestIdx != lastIdx) {
        if (bestIdx < _charset.length) {
          buffer.write(_charset[bestIdx]);
        }
      }
      lastIdx = bestIdx;
    }
    return buffer.toString();
  }

  String _buildFullText(List<OcrWord> words) {
    // Sort top-to-bottom, left-to-right
    final sorted = List<OcrWord>.from(words)
      ..sort((a, b) {
        final dy = a.box.top - b.box.top;
        if (dy.abs() > 20) return dy;
        return a.box.left.compareTo(b.box.left);
      });
    final lines = <String>[];
    int? lastY;
    final lineBuffer = StringBuffer();
    for (final w in sorted) {
      if (lastY != null && (w.box.top - lastY).abs() > 20) {
        lines.add(lineBuffer.toString().trim());
        lineBuffer.clear();
      }
      if (lineBuffer.isNotEmpty) lineBuffer.write(' ');
      lineBuffer.write(w.text);
      lastY = w.box.top;
    }
    if (lineBuffer.isNotEmpty) lines.add(lineBuffer.toString().trim());
    return lines.where((l) => l.isNotEmpty).join('\n');
  }
}
