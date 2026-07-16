import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Central service for document image operations.
/// All processing is 100% offline using the `image` and `pdf` packages.
/// Heavy operations run via compute() isolates to keep the UI responsive.
class DocumentImageService {
  DocumentImageService._();
  static final DocumentImageService instance = DocumentImageService._();

  // ── Document aspect ratios (width / height) ───────────────────────────────
  static const Map<String, double> _aspects = {
    'aadhaar':  85.6 / 54.0,
    'pan':      85.6 / 54.0,
    'voter':    85.6 / 54.0,
    'driving':  85.6 / 54.0,
    'passport': 125.0 / 88.0,
  };

  Future<String> _outPath(String prefix, String ext) async {
    final dir = await getTemporaryDirectory();
    return p.join(dir.path, '${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext');
  }

  // ── Crop to document aspect ratio ─────────────────────────────────────────

  /// Centre-crop the image to the standard aspect ratio for [docType].
  Future<String?> cropToDocumentRatio(
    String inputPath, {
    String docType = 'aadhaar',
  }) async {
    try {
      return await compute(_cropIsolate, _CropArgs(
        inputPath: inputPath,
        aspect: _aspects[docType] ?? (85.6 / 54.0),
        outDir: (await getTemporaryDirectory()).path,
        prefix: docType,
      ));
    } catch (_) {
      return null;
    }
  }

  // ── Multi-copy A4 layout ──────────────────────────────────────────────────

  /// Place [copies] copies of the image on an A4 sheet (200 DPI).
  Future<String?> generateMultiCopyLayout(
    String inputPath, {
    required int copies,
  }) async {
    try {
      return await compute(_layoutIsolate, _LayoutArgs(
        inputPath: inputPath,
        copies: copies,
        outDir: (await getTemporaryDirectory()).path,
      ));
    } catch (_) {
      return null;
    }
  }

  // ── Document scan enhancement ─────────────────────────────────────────────

  /// Boost contrast and brightness for scanned document readability.
  Future<String?> enhanceDocumentScan(
    String inputPath, {
    double contrast   = 0.25,
    double brightness = 0.05,
  }) async {
    try {
      final bytes = await File(inputPath).readAsBytes();
      final src   = img.decodeImage(bytes)!;
      final enhanced = img.adjustColor(src,
          contrast: 1.0 + contrast,
          brightness: 1.0 + brightness);
      final out = await _outPath('doc_enhanced', 'jpg');
      await File(out).writeAsBytes(img.encodeJpg(enhanced, quality: 96));
      return out;
    } catch (_) {
      return null;
    }
  }

  // ── Signature background removal ──────────────────────────────────────────

  /// Make light pixels transparent for clean signature export.
  Future<String?> removeWhiteBackground(
    String inputPath, {
    int threshold = 210,
  }) async {
    try {
      return await compute(_sigBgIsolate, _SigArgs(
        inputPath: inputPath,
        threshold: threshold,
        outDir: (await getTemporaryDirectory()).path,
      ));
    } catch (_) {
      return null;
    }
  }

  // ── PDF export ────────────────────────────────────────────────────────────

  /// Bundle one or more images into an A4 PDF.
  Future<String?> exportToPdf(
    List<String> imagePaths, {
    String title = 'CSC Document',
  }) async {
    try {
      final doc = pw.Document(title: title);
      for (final imgPath in imagePaths) {
        final bytes = await File(imgPath).readAsBytes();
        final image = pw.MemoryImage(bytes);
        doc.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (_) => pw.Center(
            child: pw.Image(image, fit: pw.BoxFit.contain),
          ),
        ));
      }
      final out = await _outPath('doc_export', 'pdf');
      await File(out).writeAsBytes(await doc.save());
      return out;
    } catch (_) {
      return null;
    }
  }

  // ── Utility: process all steps ────────────────────────────────────────────

  /// Convenience pipeline: crop → enhance (opt) → layout (opt) → pdf (opt).
  Future<String?> processDocument({
    required String inputPath,
    required String docType,
    bool crop         = true,
    bool enhance      = false,
    int  copies       = 1,
    bool exportAsPdf  = false,
  }) async {
    try {
      String current = inputPath;

      if (crop) {
        current = await cropToDocumentRatio(current, docType: docType) ?? current;
      }
      if (enhance) {
        current = await enhanceDocumentScan(current) ?? current;
      }
      if (copies > 1) {
        current = await generateMultiCopyLayout(current, copies: copies) ?? current;
      }
      if (exportAsPdf) {
        return await exportToPdf([current]);
      }
      return current;
    } catch (_) {
      return null;
    }
  }
}

// ── Isolate helpers ────────────────────────────────────────────────────────

class _CropArgs {
  final String inputPath, outDir, prefix;
  final double aspect;
  const _CropArgs({required this.inputPath, required this.aspect,
      required this.outDir, required this.prefix});
}

Future<String?> _cropIsolate(_CropArgs a) async {
  final bytes = await File(a.inputPath).readAsBytes();
  final src   = img.decodeImage(bytes)!;
  final srcAspect = src.width / src.height;

  int cropW, cropH, cropX, cropY;
  if (srcAspect > a.aspect) {
    cropH = src.height; cropW = (cropH * a.aspect).round();
    cropX = (src.width - cropW) ~/ 2; cropY = 0;
  } else {
    cropW = src.width; cropH = (cropW / a.aspect).round();
    cropX = 0; cropY = (src.height - cropH) ~/ 2;
  }
  final cropped = img.copyCrop(src, x: cropX, y: cropY, width: cropW, height: cropH);
  final out = p.join(a.outDir, '${a.prefix}_crop_${DateTime.now().millisecondsSinceEpoch}.jpg');
  await File(out).writeAsBytes(img.encodeJpg(cropped, quality: 96));
  return out;
}

class _LayoutArgs {
  final String inputPath, outDir;
  final int copies;
  const _LayoutArgs({required this.inputPath, required this.copies, required this.outDir});
}

Future<String?> _layoutIsolate(_LayoutArgs a) async {
  // A4 at 200 DPI
  const a4W = 1654, a4H = 2339, margin = 79, gap = 24, cols = 2;
  final rows = ((a.copies + cols - 1) ~/ cols);
  final cellW = (a4W - 2 * margin - (cols - 1) * gap) ~/ cols;
  final cellH = (a4H - 2 * margin - (rows - 1) * gap) ~/ rows;

  final bytes = await File(a.inputPath).readAsBytes();
  final src   = img.decodeImage(bytes)!;
  final srcAspect  = src.width / src.height;
  final cellAspect = cellW / cellH;
  int targetW, targetH;
  if (srcAspect > cellAspect) {
    targetW = cellW; targetH = (cellW / srcAspect).round();
  } else {
    targetH = cellH; targetW = (cellH * srcAspect).round();
  }
  final resized = img.copyResize(src,
      width: targetW, height: targetH, interpolation: img.Interpolation.cubic);

  final canvas = img.Image(width: a4W, height: a4H, numChannels: 3);
  img.fill(canvas, color: img.ColorRgb8(255, 255, 255));

  for (int i = 0; i < a.copies; i++) {
    final col = i % cols, row = i ~/ cols;
    final x = margin + col * (cellW + gap) + (cellW - targetW) ~/ 2;
    final y = margin + row * (cellH + gap) + (cellH - targetH) ~/ 2;
    img.compositeImage(canvas, resized, dstX: x, dstY: y);
  }

  final out = p.join(a.outDir, 'layout_${a.copies}x_${DateTime.now().millisecondsSinceEpoch}.jpg');
  await File(out).writeAsBytes(img.encodeJpg(canvas, quality: 95));
  return out;
}

class _SigArgs {
  final String inputPath, outDir;
  final int threshold;
  const _SigArgs({required this.inputPath, required this.threshold, required this.outDir});
}

Future<String?> _sigBgIsolate(_SigArgs a) async {
  final bytes = await File(a.inputPath).readAsBytes();
  final src   = img.decodeImage(bytes)!;
  final out   = img.Image(width: src.width, height: src.height, numChannels: 4);

  for (int y = 0; y < src.height; y++) {
    for (int x = 0; x < src.width; x++) {
      final px  = src.getPixel(x, y);
      final r   = px.r.toInt(); final g = px.g.toInt(); final b = px.b.toInt();
      final lum = (r * 0.299 + g * 0.587 + b * 0.114).round();
      final alpha = lum > a.threshold
          ? ((255 - lum) * 255 ~/ (255 - a.threshold)).clamp(0, 255)
          : 255;
      out.setPixel(x, y, img.ColorRgba8(r, g, b, alpha));
    }
  }

  final outPath = p.join(a.outDir, 'sig_transparent_${DateTime.now().millisecondsSinceEpoch}.png');
  await File(outPath).writeAsBytes(img.encodePng(out));
  return outPath;
}
