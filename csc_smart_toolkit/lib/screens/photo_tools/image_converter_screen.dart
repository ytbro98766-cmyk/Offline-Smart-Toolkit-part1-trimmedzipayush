import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class ImageConverterScreen extends StatefulWidget {
  const ImageConverterScreen({super.key});
  @override
  State<ImageConverterScreen> createState() => _State();
}

class _State extends State<ImageConverterScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  String _targetFormat = 'png';
  double _quality = 90;

  static const _formats = ['png', 'jpg', 'bmp', 'gif'];

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.convertFormat(
        _input!.path, _targetFormat, quality: _quality.round(),
      );
      if (out != null) {
        setState(() { _result = out; _success = 'Converted to ${_targetFormat.toUpperCase()}!'; });
      } else {
        setState(() => _error = 'Processing failed.');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _reset() => setState(() { _input = null; _result = null; _error = null; _success = null; });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Image Format Converter',
      processLabel: 'Convert',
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

        Text('Target Format',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 12),

        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.5,
          children: _formats.map((fmt) {
            final sel = _targetFormat == fmt;
            return GestureDetector(
              onTap: () => setState(() { _targetFormat = fmt; _result = null; }),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel ? c.primary.withOpacity(0.1) : c.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: sel ? c.primary : c.border, width: sel ? 2 : 1),
                ),
                child: Text(
                  fmt.toUpperCase(),
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: sel ? c.primary : c.foreground),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),

        if (_targetFormat == 'jpg') ...[
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Quality', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
            Text('${_quality.round()}%', style: TextStyle(fontSize: 13, color: c.primary, fontWeight: FontWeight.w700)),
          ]),
          Slider(
            value: _quality, min: 10, max: 100, divisions: 9,
            activeColor: c.primary,
            onChanged: (v) => setState(() { _quality = v; _result = null; }),
          ),
        ],

        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.muted,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(children: [
            Icon(Icons.info_outline_rounded, size: 16, color: c.mutedFg),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'WEBP and TIFF support requires additional packages. PNG and JPG provide the best compatibility.',
              style: TextStyle(fontSize: 11, color: c.mutedFg),
            )),
          ]),
        ),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}
