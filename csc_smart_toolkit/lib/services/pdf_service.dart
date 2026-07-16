import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Central service for all PDF operations.
/// Uses [Printing.rasterizePdf] to render pages → image bytes,
/// then [pdf] package to create new PDFs. 100% offline, no internet.
class PdfService {
  PdfService._();
  static final PdfService instance = PdfService._();

  Future<String> _tmpPath(String name) async {
    final dir = await getTemporaryDirectory();
    return p.join(dir.path, name);
  }

  // ── Internal helpers ──────────────────────────────────────────────────────

  /// Rasterise [pdfPath] → stream of page images (JPEG bytes, [dpi] DPI).
  /// Returns null on failure.
  Stream<_PageData> _rasterise(String pdfPath, {double dpi = 150}) async* {
    final bytes = await File(pdfPath).readAsBytes();
    int pageIdx = 0;
    await for (final raster in Printing.raster(bytes, dpi: dpi)) {
      final jpgBytes = await compute(_encodeJpg,
          _ImgArgs(Uint8List.fromList(raster.pixels), raster.width, raster.height, 90));
      yield _PageData(
        pageIdx: pageIdx,
        width: raster.width / dpi * 72,   // points
        height: raster.height / dpi * 72, // points
        jpgBytes: jpgBytes,
      );
      pageIdx++;
    }
  }

  /// Build a [pw.Document] from a list of JPEG pages and save to [outPath].
  Future<String?> _saveDoc(List<_PageData> pages, String outPath) async {
    try {
      final doc = pw.Document();
      for (final page in pages) {
        doc.addPage(pw.Page(
          pageFormat: PdfPageFormat(page.width, page.height),
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(pw.MemoryImage(page.jpgBytes), fit: pw.BoxFit.fill),
        ));
      }
      await File(outPath).writeAsBytes(await doc.save());
      return outPath;
    } catch (_) {
      return null;
    }
  }

  // ── Page count (cheap: renders at 36 DPI just to count) ──────────────────
  Future<int> getPageCount(String pdfPath) async {
    try {
      int count = 0;
      final bytes = await File(pdfPath).readAsBytes();
      await for (final _ in Printing.raster(bytes, dpi: 36)) {
        count++;
      }
      return count;
    } catch (_) {
      return 0;
    }
  }

  // ── PDF Info ──────────────────────────────────────────────────────────────
  Future<Map<String, String>> getPdfInfo(String pdfPath) async {
    try {
      final file = File(pdfPath);
      final fileSizeBytes = await file.length();
      double pageW = 0, pageH = 0;
      int pages = 0;
      final bytes = await file.readAsBytes();
      await for (final raster in Printing.raster(bytes, dpi: 72)) {
        pages++;
        if (pages == 1) {
          pageW = raster.width / 72.0 * 25.4; // mm
          pageH = raster.height / 72.0 * 25.4;
        }
      }
      return {
        'pages':    '$pages',
        'size':     _formatBytes(fileSizeBytes),
        'width':    '${pageW.toStringAsFixed(1)} mm',
        'height':   '${pageH.toStringAsFixed(1)} mm',
        'fileName': p.basename(pdfPath),
      };
    } catch (_) {
      return {};
    }
  }

  // ── Merge PDFs ────────────────────────────────────────────────────────────
  Future<String?> mergePdfs(
    List<String> paths, {
    void Function(String msg, double progress)? onProgress,
  }) async {
    try {
      final allPages = <_PageData>[];
      int doneFiles = 0;
      for (final path in paths) {
        onProgress?.call('Processing ${p.basename(path)}…', doneFiles / paths.length);
        await for (final page in _rasterise(path, dpi: 150)) {
          allPages.add(page);
        }
        doneFiles++;
      }
      onProgress?.call('Saving merged PDF…', 0.9);
      return await _saveDoc(allPages, await _tmpPath('merged_${_ts()}.pdf'));
    } catch (_) {
      return null;
    }
  }

  // ── Split PDF ─────────────────────────────────────────────────────────────
  /// Split into chunks at [splitAfterPages] (e.g. [2,4] splits page 1-2, 3-4, 5+).
  Future<List<String>?> splitPdf(
    String path,
    int splitEveryN, {
    void Function(String msg, double progress)? onProgress,
  }) async {
    try {
      final allPages = <_PageData>[];
      onProgress?.call('Rasterising…', 0.1);
      await for (final page in _rasterise(path, dpi: 150)) {
        allPages.add(page);
      }
      if (allPages.isEmpty) return null;

      final outputs = <String>[];
      int start = 0;
      int part = 1;
      while (start < allPages.length) {
        final end = (start + splitEveryN).clamp(0, allPages.length);
        final chunk = allPages.sublist(start, end);
        onProgress?.call('Saving part $part…', 0.5 + (start / allPages.length) * 0.45);
        final outPath = await _tmpPath('split_part${part}_${_ts()}.pdf');
        await _saveDoc(chunk, outPath);
        outputs.add(outPath);
        start = end;
        part++;
      }
      return outputs;
    } catch (_) {
      return null;
    }
  }

  // ── Compress PDF ──────────────────────────────────────────────────────────
  /// [quality] 0-100 (JPEG quality). Lower = smaller file.
  Future<String?> compressPdf(
    String path,
    int quality, {
    void Function(String msg, double progress)? onProgress,
  }) async {
    try {
      onProgress?.call('Rasterising…', 0.1);
      final dpi = quality > 70 ? 150.0 : quality > 40 ? 96.0 : 72.0;
      final allPages = <_PageData>[];
      await for (final raster in Printing.raster(
          await File(path).readAsBytes(), dpi: dpi)) {
        final jpg = await compute(_encodeJpg,
            _ImgArgs(Uint8List.fromList(raster.pixels), raster.width, raster.height, quality));
        allPages.add(_PageData(
          pageIdx: allPages.length,
          width: raster.width / dpi * 72,
          height: raster.height / dpi * 72,
          jpgBytes: jpg,
        ));
        onProgress?.call('Compressing page ${allPages.length}…', 0.3 + allPages.length * 0.05);
      }
      onProgress?.call('Saving…', 0.9);
      return await _saveDoc(allPages, await _tmpPath('compressed_${_ts()}.pdf'));
    } catch (_) {
      return null;
    }
  }

  // ── Rotate PDF ────────────────────────────────────────────────────────────
  Future<String?> rotatePdf(
    String path,
    int degrees, {
    void Function(String msg, double progress)? onProgress,
  }) async {
    try {
      final allPages = <_PageData>[];
      final bytes = await File(path).readAsBytes();
      await for (final raster in Printing.raster(bytes, dpi: 150)) {
        onProgress?.call('Rotating page ${allPages.length + 1}…', 0.2 + allPages.length * 0.05);
        final rotated = await compute(
            _rotateJpg, _RotateArgs(Uint8List.fromList(raster.pixels), raster.width, raster.height, degrees));
        // After rotation swap dimensions if ±90
        final swap = degrees == 90 || degrees == 270;
        allPages.add(_PageData(
          pageIdx: allPages.length,
          width:  swap ? raster.height / 150.0 * 72 : raster.width  / 150.0 * 72,
          height: swap ? raster.width  / 150.0 * 72 : raster.height / 150.0 * 72,
          jpgBytes: rotated,
        ));
      }
      onProgress?.call('Saving…', 0.9);
      return await _saveDoc(allPages, await _tmpPath('rotated_${_ts()}.pdf'));
    } catch (_) {
      return null;
    }
  }

  // ── Extract Pages ─────────────────────────────────────────────────────────
  /// [pageNumbers] are 1-indexed.
  Future<String?> extractPages(
    String path,
    List<int> pageNumbers, {
    void Function(String msg, double progress)? onProgress,
  }) async {
    try {
      final wanted = Set<int>.from(pageNumbers);
      final allPages = <_PageData>[];
      int idx = 1;
      await for (final page in _rasterise(path, dpi: 150)) {
        if (wanted.contains(idx)) allPages.add(page);
        onProgress?.call('Reading page $idx…', idx * 0.05);
        idx++;
      }
      onProgress?.call('Saving…', 0.9);
      return await _saveDoc(allPages, await _tmpPath('extracted_${_ts()}.pdf'));
    } catch (_) {
      return null;
    }
  }

  // ── Delete Pages ──────────────────────────────────────────────────────────
  /// [pageNumbers] are 1-indexed pages to REMOVE.
  Future<String?> deletePages(
    String path,
    List<int> pageNumbers, {
    void Function(String msg, double progress)? onProgress,
  }) async {
    try {
      final toDelete = Set<int>.from(pageNumbers);
      final allPages = <_PageData>[];
      int idx = 1;
      await for (final page in _rasterise(path, dpi: 150)) {
        if (!toDelete.contains(idx)) allPages.add(page);
        onProgress?.call('Processing page $idx…', idx * 0.05);
        idx++;
      }
      onProgress?.call('Saving…', 0.9);
      return await _saveDoc(allPages, await _tmpPath('pages_removed_${_ts()}.pdf'));
    } catch (_) {
      return null;
    }
  }

  // ── Image to PDF ──────────────────────────────────────────────────────────
  Future<String?> imagesToPdf(
    List<String> imagePaths, {
    PdfPageFormat pageFormat = PdfPageFormat.a4,
    bool fitToPage = true,
    int quality = 90,
    void Function(String msg, double progress)? onProgress,
  }) async {
    try {
      final doc = pw.Document();
      for (int i = 0; i < imagePaths.length; i++) {
        onProgress?.call('Adding image ${i + 1}/${imagePaths.length}…', i / imagePaths.length);
        final rawBytes = await File(imagePaths[i]).readAsBytes();
        // Re-encode at desired quality
        final encoded = await compute(_reencodeImg, _ReencodeArgs(rawBytes, quality));
        final pwImg = pw.MemoryImage(encoded);
        doc.addPage(pw.Page(
          pageFormat: pageFormat,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Center(child: pw.Image(pwImg, fit: pw.BoxFit.contain)),
        ));
      }
      onProgress?.call('Saving PDF…', 0.95);
      final outPath = await _tmpPath('images_${_ts()}.pdf');
      await File(outPath).writeAsBytes(await doc.save());
      return outPath;
    } catch (_) {
      return null;
    }
  }

  // ── PDF to Images ─────────────────────────────────────────────────────────
  /// Returns list of saved image paths.
  Future<List<String>?> pdfToImages(
    String path, {
    String format = 'jpg',
    double dpi = 150,
    List<int>? pageNumbers, // null = all pages
    void Function(String msg, double progress)? onProgress,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final base = 'pdf_page_${_ts()}';
      final outputs = <String>[];
      final bytes = await File(path).readAsBytes();
      int idx = 1;
      await for (final raster in Printing.raster(bytes, dpi: dpi)) {
        if (pageNumbers == null || pageNumbers.contains(idx)) {
          onProgress?.call('Exporting page $idx…', idx * 0.08);
          final isJpg = format == 'jpg';
          final outPath = p.join(dir.path, '${base}_p$idx.${format}');
          if (isJpg) {
            final jpg = await compute(_encodeJpg,
                _ImgArgs(Uint8List.fromList(raster.pixels), raster.width, raster.height, 92));
            await File(outPath).writeAsBytes(jpg);
          } else {
            final png = await compute(_encodePng,
                _ImgArgs(Uint8List.fromList(raster.pixels), raster.width, raster.height, 0));
            await File(outPath).writeAsBytes(png);
          }
          outputs.add(outPath);
        }
        idx++;
      }
      return outputs;
    } catch (_) {
      return null;
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String _ts() => DateTime.now().millisecondsSinceEpoch.toString();

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }
}

// ── Isolate data classes ───────────────────────────────────────────────────

class _PageData {
  final int pageIdx;
  final double width, height; // points
  final Uint8List jpgBytes;
  const _PageData({required this.pageIdx, required this.width, required this.height, required this.jpgBytes});
}

class _ImgArgs {
  final Uint8List pixels;
  final int width, height, quality;
  const _ImgArgs(this.pixels, this.width, this.height, this.quality);
}

class _RotateArgs {
  final Uint8List pixels;
  final int width, height, degrees;
  const _RotateArgs(this.pixels, this.width, this.height, this.degrees);
}

class _ReencodeArgs {
  final Uint8List inputBytes;
  final int quality;
  const _ReencodeArgs(this.inputBytes, this.quality);
}

// ── Top-level isolate functions ────────────────────────────────────────────

Uint8List _encodeJpg(_ImgArgs a) {
  final image = img.Image.fromBytes(
    width: a.width, height: a.height,
    bytes: a.pixels.buffer, numChannels: 4,
  );
  return Uint8List.fromList(img.encodeJpg(image, quality: a.quality));
}

Uint8List _encodePng(_ImgArgs a) {
  final image = img.Image.fromBytes(
    width: a.width, height: a.height,
    bytes: a.pixels.buffer, numChannels: 4,
  );
  return Uint8List.fromList(img.encodePng(image));
}

Uint8List _rotateJpg(_RotateArgs a) {
  var image = img.Image.fromBytes(
    width: a.width, height: a.height,
    bytes: a.pixels.buffer, numChannels: 4,
  );
  image = img.copyRotate(image, angle: a.degrees.toDouble());
  return Uint8List.fromList(img.encodeJpg(image, quality: 90));
}

Uint8List _reencodeImg(_ReencodeArgs a) {
  final src = img.decodeImage(a.inputBytes);
  if (src == null) return a.inputBytes;
  return Uint8List.fromList(img.encodeJpg(src, quality: a.quality));
}

// ── Page-range parser (shared by multiple screens) ─────────────────────────
List<int> parsePdfPageRange(String input, int maxPages) {
  final result = <int>{};
  for (final part in input.split(',')) {
    final t = part.trim();
    if (t.contains('-')) {
      final r = t.split('-');
      if (r.length == 2) {
        final s = int.tryParse(r[0].trim()) ?? 0;
        final e = int.tryParse(r[1].trim()) ?? 0;
        for (int i = s; i <= e; i++) if (i >= 1 && i <= maxPages) result.add(i);
      }
    } else {
      final n = int.tryParse(t) ?? 0;
      if (n >= 1 && n <= maxPages) result.add(n);
    }
  }
  return result.toList()..sort();
}
