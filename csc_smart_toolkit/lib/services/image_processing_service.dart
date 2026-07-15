// ignore_for_file: depend_on_referenced_packages
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

/// All image processing runs via [compute] to keep the UI thread free.
class ImageProcessingService {
  ImageProcessingService._();
  static final ImageProcessingService instance = ImageProcessingService._();

  // ── Helpers ──────────────────────────────────────────────────────────────

  Future<String> _outputDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'csc_output'));
    await dir.create(recursive: true);
    return dir.path;
  }

  String _filename(String prefix, String ext) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    return '${prefix}_$ts.$ext';
  }

  // ── Resize ───────────────────────────────────────────────────────────────

  Future<String?> resize(String inputPath, int width, int height, {bool maintainRatio = true}) async {
    return compute(_resizeIsolate, {
      'path': inputPath, 'width': width, 'height': height, 'ratio': maintainRatio,
    });
  }

  // ── Crop ─────────────────────────────────────────────────────────────────

  Future<String?> crop(String inputPath, int x, int y, int width, int height) async {
    return compute(_cropIsolate, {
      'path': inputPath, 'x': x, 'y': y, 'width': width, 'height': height,
    });
  }

  // ── Compress ─────────────────────────────────────────────────────────────

  Future<String?> compress(String inputPath, int quality) async {
    return compute(_compressIsolate, {'path': inputPath, 'quality': quality});
  }

  // ── Enhance ──────────────────────────────────────────────────────────────

  Future<String?> enhance(String inputPath, {
    double brightness = 0,
    double contrast = 0,
    double saturation = 0,
    double sharpness = 0,
  }) async {
    return compute(_enhanceIsolate, {
      'path': inputPath,
      'brightness': brightness,
      'contrast': contrast,
      'saturation': saturation,
      'sharpness': sharpness,
    });
  }

  // ── Rotate & Flip ─────────────────────────────────────────────────────────

  Future<String?> rotateFlip(String inputPath, {int rotateDeg = 0, bool flipH = false, bool flipV = false}) async {
    return compute(_rotateFlipIsolate, {
      'path': inputPath, 'rotate': rotateDeg, 'flipH': flipH, 'flipV': flipV,
    });
  }

  // ── Convert Format ────────────────────────────────────────────────────────

  Future<String?> convertFormat(String inputPath, String targetFormat, {int quality = 90}) async {
    return compute(_convertIsolate, {
      'path': inputPath, 'format': targetFormat, 'quality': quality,
    });
  }

  // ── Remove Background (threshold-based flood fill) ────────────────────────

  Future<String?> removeBackground(String inputPath, {String outputBg = 'transparent'}) async {
    return compute(_bgRemoveIsolate, {'path': inputPath, 'bg': outputBg});
  }

  // ── Replace Background with solid color ───────────────────────────────────

  Future<String?> replaceBackground(String inputPath, int r, int g, int b) async {
    return compute(_bgReplaceIsolate, {'path': inputPath, 'r': r, 'g': g, 'b': b});
  }

  // ── Watermark ─────────────────────────────────────────────────────────────

  Future<String?> watermark(String inputPath, String text, {
    double opacity = 0.5,
    double scale = 0.1,
    int positionX = -1,
    int positionY = -1,
  }) async {
    return compute(_watermarkIsolate, {
      'path': inputPath,
      'text': text,
      'opacity': opacity,
      'scale': scale,
      'posX': positionX,
      'posY': positionY,
    });
  }

  // ── Passport Photo ────────────────────────────────────────────────────────

  Future<String?> makePassportPhoto(String inputPath, {
    int widthPx = 413,
    int heightPx = 531,
    String bgColor = 'white',
  }) async {
    return compute(_passportIsolate, {
      'path': inputPath,
      'width': widthPx,
      'height': heightPx,
      'bg': bgColor,
    });
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Isolate-safe static functions (no closures, only basic types in params)
// ──────────────────────────────────────────────────────────────────────────────

Future<String?> _resizeIsolate(Map<String, dynamic> params) async {
  try {
    final bytes = await File(params['path'] as String).readAsBytes();
    final src   = img.decodeImage(bytes);
    if (src == null) return null;
    final w = params['width'] as int;
    final h = params['height'] as int;
    final ratio = params['ratio'] as bool;
    final out = ratio
        ? img.copyResize(src, width: w, interpolation: img.Interpolation.linear)
        : img.copyResize(src, width: w, height: h, interpolation: img.Interpolation.linear);
    return _save(out, params['path'] as String, 'resized', 'jpg');
  } catch (_) { return null; }
}

Future<String?> _cropIsolate(Map<String, dynamic> p) async {
  try {
    final bytes = await File(p['path'] as String).readAsBytes();
    final src   = img.decodeImage(bytes);
    if (src == null) return null;
    final out = img.copyCrop(src,
        x: p['x'] as int, y: p['y'] as int,
        width: p['width'] as int, height: p['height'] as int);
    return _save(out, p['path'] as String, 'cropped', 'png');
  } catch (_) { return null; }
}

Future<String?> _compressIsolate(Map<String, dynamic> p) async {
  try {
    final bytes = await File(p['path'] as String).readAsBytes();
    final src   = img.decodeImage(bytes);
    if (src == null) return null;
    final q = p['quality'] as int;
    final encoded = img.encodeJpg(src, quality: q);
    final outPath = await _outPath(p['path'] as String, 'compressed', 'jpg');
    await File(outPath).writeAsBytes(encoded);
    return outPath;
  } catch (_) { return null; }
}

Future<String?> _enhanceIsolate(Map<String, dynamic> params) async {
  try {
    final bytes = await File(params['path'] as String).readAsBytes();
    var src = img.decodeImage(bytes);
    if (src == null) return null;

    final brightness = (params['brightness'] as double).toDouble();
    final contrast   = (params['contrast']   as double).toDouble();
    final saturation = (params['saturation'] as double).toDouble();

    if (brightness != 0) {
      src = img.adjustColor(src,
        brightness: 1.0 + brightness,
      );
    }
    if (contrast != 0) {
      src = img.adjustColor(src, contrast: 1.0 + contrast);
    }
    if (saturation != 0) {
      src = img.adjustColor(src, saturation: 1.0 + saturation);
    }
    return _save(src!, params['path'] as String, 'enhanced', 'jpg');
  } catch (_) { return null; }
}

Future<String?> _rotateFlipIsolate(Map<String, dynamic> p) async {
  try {
    final bytes = await File(p['path'] as String).readAsBytes();
    var src = img.decodeImage(bytes);
    if (src == null) return null;
    final deg = p['rotate'] as int;
    if (deg != 0) src = img.copyRotate(src, angle: deg.toDouble());
    if (p['flipH'] as bool) src = img.flipHorizontal(src!);
    if (p['flipV'] as bool) src = img.flipVertical(src!);
    return _save(src!, p['path'] as String, 'rotated', 'png');
  } catch (_) { return null; }
}

Future<String?> _convertIsolate(Map<String, dynamic> p) async {
  try {
    final bytes  = await File(p['path'] as String).readAsBytes();
    final src    = img.decodeImage(bytes);
    if (src == null) return null;
    final fmt    = (p['format'] as String).toLowerCase();
    final q      = p['quality'] as int;
    final Uint8List encoded;
    switch (fmt) {
      case 'png':  encoded = Uint8List.fromList(img.encodePng(src)); break;
      case 'bmp':  encoded = Uint8List.fromList(img.encodeBmp(src)); break;
      case 'gif':  encoded = Uint8List.fromList(img.encodeGif(src)); break;
      default:     encoded = Uint8List.fromList(img.encodeJpg(src, quality: q));
    }
    final outPath = await _outPath(p['path'] as String, 'converted', fmt);
    await File(outPath).writeAsBytes(encoded);
    return outPath;
  } catch (_) { return null; }
}

Future<String?> _bgRemoveIsolate(Map<String, dynamic> p) async {
  try {
    final bytes = await File(p['path'] as String).readAsBytes();
    final src   = img.decodeImage(bytes);
    if (src == null) return null;

    // Simple corner-sample flood fill: assume background = corner pixel color
    final bgR = src.getPixel(0, 0).r.toInt();
    final bgG = src.getPixel(0, 0).g.toInt();
    final bgB = src.getPixel(0, 0).b.toInt();
    const threshold = 40;

    final out = img.Image(width: src.width, height: src.height,
        numChannels: 4, format: img.Format.uint8);

    final bg = p['bg'] as String;
    int fillR = 0, fillG = 0, fillB = 0, fillA = 0;
    if (bg == 'white') { fillR = 255; fillG = 255; fillB = 255; fillA = 255; }
    else if (bg == 'blue') { fillR = 0; fillG = 112; fillB = 192; fillA = 255; }
    else if (bg == 'red') { fillR = 255; fillG = 0; fillB = 0; fillA = 255; }

    for (int y = 0; y < src.height; y++) {
      for (int x = 0; x < src.width; x++) {
        final px = src.getPixel(x, y);
        final dr = (px.r.toInt() - bgR).abs();
        final dg = (px.g.toInt() - bgG).abs();
        final db = (px.b.toInt() - bgB).abs();
        if (dr + dg + db < threshold * 3) {
          out.setPixelRgba(x, y, fillR, fillG, fillB, fillA);
        } else {
          out.setPixelRgba(x, y, px.r.toInt(), px.g.toInt(), px.b.toInt(), 255);
        }
      }
    }
    final outPath = await _outPath(p['path'] as String, 'bg_removed', 'png');
    await File(outPath).writeAsBytes(Uint8List.fromList(img.encodePng(out)));
    return outPath;
  } catch (_) { return null; }
}

Future<String?> _bgReplaceIsolate(Map<String, dynamic> p) async {
  try {
    final bytes = await File(p['path'] as String).readAsBytes();
    final src   = img.decodeImage(bytes);
    if (src == null) return null;
    final r = p['r'] as int, g = p['g'] as int, b = p['b'] as int;

    final bgR = src.getPixel(0, 0).r.toInt();
    final bgG = src.getPixel(0, 0).g.toInt();
    final bgB = src.getPixel(0, 0).b.toInt();
    const threshold = 40;

    final out = img.Image(width: src.width, height: src.height);
    for (int y = 0; y < src.height; y++) {
      for (int x = 0; x < src.width; x++) {
        final px = src.getPixel(x, y);
        final dr = (px.r.toInt() - bgR).abs();
        final dg = (px.g.toInt() - bgG).abs();
        final db = (px.b.toInt() - bgB).abs();
        if (dr + dg + db < threshold * 3) {
          out.setPixelRgb(x, y, r, g, b);
        } else {
          out.setPixelRgb(x, y, px.r.toInt(), px.g.toInt(), px.b.toInt());
        }
      }
    }
    return _save(out, p['path'] as String, 'bg_replaced', 'jpg');
  } catch (_) { return null; }
}

Future<String?> _watermarkIsolate(Map<String, dynamic> p) async {
  try {
    final bytes = await File(p['path'] as String).readAsBytes();
    final src   = img.decodeImage(bytes);
    if (src == null) return null;
    // Draw text watermark using drawString
    final font = img.arial24;
    final text = p['text'] as String;
    final posX = p['posX'] as int < 0 ? src.width ~/ 2 - 60 : p['posX'] as int;
    final posY = p['posY'] as int < 0 ? src.height ~/ 2 : p['posY'] as int;
    img.drawString(src, text, font: font, x: posX, y: posY,
        color: img.ColorRgba8(255, 255, 255, ((p['opacity'] as double) * 255).toInt()));
    return _save(src, p['path'] as String, 'watermarked', 'jpg');
  } catch (_) { return null; }
}

Future<String?> _passportIsolate(Map<String, dynamic> p) async {
  try {
    final bytes = await File(p['path'] as String).readAsBytes();
    final src   = img.decodeImage(bytes);
    if (src == null) return null;
    final w = p['width'] as int;
    final h = p['height'] as int;
    final resized = img.copyResize(src, width: w, height: h,
        interpolation: img.Interpolation.linear);
    return _save(resized, p['path'] as String, 'passport', 'jpg');
  } catch (_) { return null; }
}

// ── Shared helpers (top-level for isolates) ───────────────────────────────────

Future<String> _outPath(String inputPath, String prefix, String ext) async {
  final base   = await getApplicationDocumentsDirectory();
  final outDir = Directory('${base.path}/csc_output');
  await outDir.create(recursive: true);
  final ts = DateTime.now().millisecondsSinceEpoch;
  return '${outDir.path}/${prefix}_$ts.$ext';
}

Future<String?> _save(img.Image image, String inputPath, String prefix, String ext) async {
  final outPath = await _outPath(inputPath, prefix, ext);
  final Uint8List encoded;
  if (ext == 'png') {
    encoded = Uint8List.fromList(img.encodePng(image));
  } else {
    encoded = Uint8List.fromList(img.encodeJpg(image, quality: 92));
  }
  await File(outPath).writeAsBytes(encoded);
  return outPath;
}
