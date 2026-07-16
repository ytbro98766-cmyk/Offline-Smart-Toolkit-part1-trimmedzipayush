import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

/// Advanced image processing operations — all run in isolates via compute().
class AdvancedImageService {
  AdvancedImageService._();
  static final AdvancedImageService instance = AdvancedImageService._();

  // ── Helpers ───────────────────────────────────────────────────────────────

  Future<String> _tempPath(String suffix) async {
    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    return p.join(dir.path, 'csc_adv_${ts}_$suffix');
  }

  Future<img.Image?> _load(String path) async {
    final bytes = await File(path).readAsBytes();
    return compute(_decodeBytes, bytes);
  }

  static img.Image? _decodeBytes(Uint8List bytes) => img.decodeImage(bytes);

  // ── Advanced Enhance ──────────────────────────────────────────────────────

  static Uint8List _processEnhance(Map<String, dynamic> args) {
    final bytes  = args['bytes']  as Uint8List;
    final params = args['params'] as Map<String, double>;

    img.Image image = img.decodeImage(bytes)!;

    // Brightness + Contrast + Saturation via adjustColor
    image = img.adjustColor(
      image,
      brightness: 1.0 + (params['brightness'] ?? 0.0),
      contrast:   1.0 + (params['contrast']   ?? 0.0),
      saturation: 1.0 + (params['saturation'] ?? 0.0),
      gamma:      1.0 + (params['exposure']   ?? 0.0) * 0.5,
    );

    // Temperature (warm/cool): shift red+green vs blue
    final temp = (params['temperature'] ?? 0.0);
    if (temp.abs() > 0.01) {
      image = img.colorOffset(
        image,
        red:   (temp * 20).round(),
        blue:  (-temp * 20).round(),
      );
    }

    // Tint: shift green vs magenta
    final tint = (params['tint'] ?? 0.0);
    if (tint.abs() > 0.01) {
      image = img.colorOffset(image, green: (tint * 15).round());
    }

    // Sharpness via convolution
    final sharp = (params['sharpness'] ?? 0.0);
    if (sharp > 0.01) {
      final k = sharp * 1.5;
      image = img.convolution(image, filter: [
        0,    -k,     0,
       -k,  1+4*k,   -k,
        0,    -k,     0,
      ], div: 1);
    }

    // Gaussian blur for noise reduction
    final noise = (params['noiseReduction'] ?? 0.0);
    if (noise > 0.01) {
      image = img.gaussianBlur(image, radius: (noise * 3).round().clamp(1, 5));
    }

    return Uint8List.fromList(img.encodeJpg(image, quality: 95));
  }

  Future<String> advancedEnhance(String inputPath, Map<String, double> params) async {
    final bytes = await File(inputPath).readAsBytes();
    final result = await compute(_processEnhance, {'bytes': bytes, 'params': params});
    final outPath = await _tempPath('enhance.jpg');
    await File(outPath).writeAsBytes(result);
    return outPath;
  }

  // ── DPI Conversion ────────────────────────────────────────────────────────

  static Uint8List _processDpi(Map<String, dynamic> args) {
    final bytes     = args['bytes']     as Uint8List;
    final targetDpi = args['targetDpi'] as int;
    // Standard print size = 3.5 × 4.5 inches (passport default)
    // Resize so pixel dimensions = inches × DPI
    img.Image image = img.decodeImage(bytes)!;
    final aspect = image.width / image.height;
    final targetW = (3.5 * targetDpi).round();
    final targetH = (targetW / aspect).round();
    image = img.copyResize(image, width: targetW, height: targetH,
        interpolation: img.Interpolation.cubic);
    return Uint8List.fromList(img.encodeJpg(image, quality: 97));
  }

  Future<String> convertDpi(String inputPath, int targetDpi) async {
    final bytes = await File(inputPath).readAsBytes();
    final result = await compute(_processDpi, {'bytes': bytes, 'targetDpi': targetDpi});
    final outPath = await _tempPath('dpi_${targetDpi}.jpg');
    await File(outPath).writeAsBytes(result);
    return outPath;
  }

  // ── Background Tools ──────────────────────────────────────────────────────

  static Uint8List _processBackground(Map<String, dynamic> args) {
    final bytes   = args['bytes'] as Uint8List;
    final type    = args['type']  as String;
    final r       = args['r']     as int;
    final g       = args['g']     as int;
    final b       = args['b']     as int;
    final blurSig = (args['blurSigma'] as num?)?.toDouble() ?? 6.0;

    img.Image image = img.decodeImage(bytes)!;

    if (type == 'blur') {
      // Blur the original as background, then composite subject on top
      final blurred = img.gaussianBlur(image, radius: blurSig.round().clamp(2, 15));
      // Simple threshold-based subject mask from corner sample
      final bgPx = image.getPixel(0, 0);
      final bgR = bgPx.r.toInt(), bgG = bgPx.g.toInt(), bgB = bgPx.b.toInt();
      const thr = 55;
      final result = blurred.clone();
      for (int py = 0; py < image.height; py++) {
        for (int px = 0; px < image.width; px++) {
          final p = image.getPixel(px, py);
          final dr = (p.r.toInt() - bgR).abs();
          final dg = (p.g.toInt() - bgG).abs();
          final db = (p.b.toInt() - bgB).abs();
          if (dr + dg + db > thr) {
            result.setPixel(px, py, p);
          }
        }
      }
      return Uint8List.fromList(img.encodeJpg(result, quality: 93));
    }

    if (type == 'solid') {
      final bgPx = image.getPixel(0, 0);
      final bgR0 = bgPx.r.toInt(), bgG0 = bgPx.g.toInt(), bgB0 = bgPx.b.toInt();
      const thr = 50;
      final result = img.Image(width: image.width, height: image.height,
          numChannels: type == 'transparent' ? 4 : 3);
      for (int py = 0; py < image.height; py++) {
        for (int px = 0; px < image.width; px++) {
          final p = image.getPixel(px, py);
          final dr = (p.r.toInt() - bgR0).abs();
          final dg = (p.g.toInt() - bgG0).abs();
          final db = (p.b.toInt() - bgB0).abs();
          if (dr + dg + db < thr * 3) {
            result.setPixel(px, py, img.ColorRgb8(r, g, b));
          } else {
            result.setPixel(px, py, p);
          }
        }
      }
      return Uint8List.fromList(img.encodeJpg(result, quality: 93));
    }

    if (type == 'gradient') {
      final r2 = args['r2'] as int? ?? 0;
      final g2 = args['g2'] as int? ?? 112;
      final b2 = args['b2'] as int? ?? 192;
      final result = img.Image(width: image.width, height: image.height);
      for (int py = 0; py < image.height; py++) {
        final t = py / image.height;
        final cr = (r + (r2 - r) * t).round();
        final cg = (g + (g2 - g) * t).round();
        final cb = (b + (b2 - b) * t).round();
        for (int px = 0; px < image.width; px++) {
          result.setPixel(px, py, img.ColorRgb8(cr, cg, cb));
        }
      }
      // Composite original subject on gradient
      final bgPx = image.getPixel(0, 0);
      final bgR0 = bgPx.r.toInt(), bgG0 = bgPx.g.toInt(), bgB0 = bgPx.b.toInt();
      const thr = 55;
      for (int py = 0; py < image.height; py++) {
        for (int px = 0; px < image.width; px++) {
          final p = image.getPixel(px, py);
          final dr = (p.r.toInt() - bgR0).abs();
          final dg = (p.g.toInt() - bgG0).abs();
          final db = (p.b.toInt() - bgB0).abs();
          if (dr + dg + db > thr) {
            result.setPixel(px, py, p);
          }
        }
      }
      return Uint8List.fromList(img.encodeJpg(result, quality: 93));
    }

    return Uint8List.fromList(img.encodeJpg(image, quality: 93));
  }

  Future<String> applyBackground(String inputPath, {
    required String type,
    int r = 255, int g = 255, int b = 255,
    int r2 = 0,  int g2 = 112, int b2 = 192,
    double blurSigma = 6.0,
  }) async {
    final bytes = await File(inputPath).readAsBytes();
    final result = await compute(_processBackground, {
      'bytes': bytes, 'type': type,
      'r': r, 'g': g, 'b': b,
      'r2': r2, 'g2': g2, 'b2': b2,
      'blurSigma': blurSigma,
    });
    final ext = type == 'transparent' ? 'png' : 'jpg';
    final outPath = await _tempPath('bg_$type.$ext');
    await File(outPath).writeAsBytes(result);
    return outPath;
  }

  // ── Bulk Watermark ────────────────────────────────────────────────────────

  static Uint8List _processWatermark(Map<String, dynamic> args) {
    final bytes     = args['bytes']    as Uint8List;
    final text      = args['text']     as String;
    final opacity   = (args['opacity'] as num).toDouble();
    final posIndex  = args['position'] as int; // 0=center,1=topLeft,2=topRight,3=botLeft,4=botRight

    img.Image image = img.decodeImage(bytes)!;

    final fontSize = (image.width / 20).round().clamp(24, 120);
    final font = img.arial24;

    final alpha = (opacity * 255).round().clamp(0, 255);
    final color = img.ColorRgba8(255, 255, 255, alpha);

    // Estimate text size
    final tw = text.length * (fontSize ~/ 2);
    final th = fontSize;

    int tx, ty;
    switch (posIndex) {
      case 1: tx = 20; ty = 20; break;
      case 2: tx = image.width - tw - 20; ty = 20; break;
      case 3: tx = 20; ty = image.height - th - 20; break;
      case 4: tx = image.width - tw - 20; ty = image.height - th - 20; break;
      default: tx = (image.width - tw) ~/ 2; ty = (image.height - th) ~/ 2;
    }

    img.drawString(image, text, font: font, x: tx, y: ty, color: color);

    return Uint8List.fromList(img.encodeJpg(image, quality: 92));
  }

  Future<String> applyWatermark(String inputPath, {
    required String text,
    double opacity = 0.5,
    int position = 0,
  }) async {
    final bytes = await File(inputPath).readAsBytes();
    final result = await compute(_processWatermark, {
      'bytes': bytes, 'text': text, 'opacity': opacity, 'position': position,
    });
    final outPath = await _tempPath('wm.jpg');
    await File(outPath).writeAsBytes(result);
    return outPath;
  }

  // ── Image Info ────────────────────────────────────────────────────────────

  Future<Map<String, String>> getImageInfo(String path) async {
    final file = File(path);
    final bytes = await file.readAsBytes();
    final image = img.decodeImage(bytes);
    final stat = await file.stat();
    final ext = p.extension(path).replaceAll('.', '').toUpperCase();
    if (image == null) return {'error': 'Could not decode image'};

    final aspect = _gcd(image.width, image.height);
    final arW = image.width ~/ aspect;
    final arH = image.height ~/ aspect;
    final sizeKb = (stat.size / 1024).toStringAsFixed(1);
    final sizeMb = (stat.size / 1048576).toStringAsFixed(2);

    return {
      'fileName':    p.basename(path),
      'format':      ext,
      'width':       '${image.width} px',
      'height':      '${image.height} px',
      'resolution':  '${image.width} × ${image.height}',
      'aspectRatio': '$arW:$arH',
      'fileSize':    '$sizeKb KB ($sizeMb MB)',
      'colorDepth':  '${image.numChannels * 8} bit',
      'channels':    '${image.numChannels} (${image.numChannels == 4 ? 'RGBA' : 'RGB'})',
      'hasAlpha':    image.numChannels == 4 ? 'Yes' : 'No',
      'modified':    stat.modified.toLocal().toString().split('.')[0],
    };
  }

  int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

  // ── Remove Metadata ───────────────────────────────────────────────────────

  static Uint8List _stripMeta(Uint8List bytes) {
    final image = img.decodeImage(bytes);
    if (image == null) return bytes;
    return Uint8List.fromList(img.encodeJpg(image, quality: 95));
  }

  Future<String> removeMetadata(String inputPath) async {
    final bytes = await File(inputPath).readAsBytes();
    final result = await compute(_stripMeta, bytes);
    final outPath = await _tempPath('no_meta.jpg');
    await File(outPath).writeAsBytes(result);
    return outPath;
  }

  // ── Duplicate Detection ───────────────────────────────────────────────────

  /// Returns a simple perceptual hash (average hash) of the image.
  static Future<String> computeHash(String path) async {
    final bytes = await File(path).readAsBytes();
    return compute(_averageHash, bytes);
  }

  static String _averageHash(Uint8List bytes) {
    final image = img.decodeImage(bytes);
    if (image == null) return '';
    // Resize to 8×8 grayscale
    final small = img.copyResize(img.grayscale(image), width: 8, height: 8);
    // Compute average
    int total = 0;
    for (int y = 0; y < 8; y++) {
      for (int x = 0; x < 8; x++) {
        total += small.getPixel(x, y).r.toInt();
      }
    }
    final avg = total ~/ 64;
    // Build hash string
    final buffer = StringBuffer();
    for (int y = 0; y < 8; y++) {
      for (int x = 0; x < 8; x++) {
        buffer.write(small.getPixel(x, y).r.toInt() >= avg ? '1' : '0');
      }
    }
    return buffer.toString();
  }

  int _hammingDistance(String a, String b) {
    if (a.length != b.length) return 999;
    int dist = 0;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) dist++;
    }
    return dist;
  }

  Future<List<List<String>>> findDuplicates(List<String> paths) async {
    final hashes = <String, String>{};
    for (final path in paths) {
      hashes[path] = await computeHash(path);
    }
    final groups = <List<String>>[];
    final used = <String>{};

    for (int i = 0; i < paths.length; i++) {
      if (used.contains(paths[i])) continue;
      final group = [paths[i]];
      for (int j = i + 1; j < paths.length; j++) {
        if (used.contains(paths[j])) continue;
        if (_hammingDistance(hashes[paths[i]]!, hashes[paths[j]]!) <= 8) {
          group.add(paths[j]);
          used.add(paths[j]);
        }
      }
      if (group.length > 1) {
        groups.add(group);
        used.add(paths[i]);
      }
    }
    return groups;
  }
}
