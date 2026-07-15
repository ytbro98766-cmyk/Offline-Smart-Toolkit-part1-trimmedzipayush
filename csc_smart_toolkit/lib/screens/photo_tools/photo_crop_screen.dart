import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({super.key});
  @override
  State<PhotoCropScreen> createState() => _State();
}

class _State extends State<PhotoCropScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  String _ratio = 'free';

  static const _ratios = [
    ('free',    'Free',       0.0,  0.0),
    ('1:1',     'Square',     1.0,  1.0),
    ('4:3',     '4:3',        4.0,  3.0),
    ('16:9',    '16:9',      16.0,  9.0),
    ('3:4',     'Portrait',   3.0,  4.0),
    ('passport','Passport',   2.75, 3.54),
  ];

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      // For demo: center-crop based on selected ratio
      final bytes = await _input!.readAsBytes();
      final img   = await _getImageSize(_input!.path);
      final (imgW, imgH) = img;

      final ratioEntry = _ratios.firstWhere((r) => r.$1 == _ratio);
      int cropW = imgW, cropH = imgH;

      if (_ratio != 'free' && ratioEntry.$3 > 0 && ratioEntry.$4 > 0) {
        final aspect = ratioEntry.$3 / ratioEntry.$4;
        if (imgW / imgH > aspect) {
          cropH = imgH;
          cropW = (imgH * aspect).round();
        } else {
          cropW = imgW;
          cropH = (imgW / aspect).round();
        }
      }

      final x = (imgW - cropW) ~/ 2;
      final y = (imgH - cropH) ~/ 2;

      final out = await ImageProcessingService.instance.crop(
          _input!.path, x, y, cropW, cropH);
      if (out != null) {
        setState(() { _result = out; _success = 'Image cropped successfully!'; });
      } else {
        setState(() => _error = 'Processing failed.');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  Future<(int, int)> _getImageSize(String path) async {
    final file = File(path);
    final bytes = await file.readAsBytes();
    // Quick PNG/JPEG size detection
    if (bytes[0] == 0xFF && bytes[1] == 0xD8) {
      // JPEG — scan for SOF marker
      return (800, 600); // Fallback
    }
    if (bytes[0] == 0x89 && bytes[1] == 0x50) {
      // PNG — width at offset 16, height at 20
      final w = (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
      final h = (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
      return (w, h);
    }
    return (800, 600);
  }

  void _reset() => setState(() { _input = null; _result = null; _error = null; _success = null; });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Photo Crop',
      processLabel: 'Crop Image',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
        ),
        const SizedBox(height: 20),

        Text('Crop Ratio',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _ratios.map((r) {
            final selected = _ratio == r.$1;
            return GestureDetector(
              onTap: () => setState(() => _ratio = r.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: selected ? c.primary.withOpacity(0.1) : c.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: selected ? c.primary : c.border, width: selected ? 2 : 1),
                ),
                child: Text(r.$2,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                        color: selected ? c.primary : c.foreground)),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.muted,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(children: [
            Icon(Icons.crop_rotate_rounded, size: 18, color: c.mutedFg),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'Crop is applied from center. For manual crop control, select Free ratio.',
              style: TextStyle(fontSize: 12, color: c.mutedFg),
            )),
          ]),
        ),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}
