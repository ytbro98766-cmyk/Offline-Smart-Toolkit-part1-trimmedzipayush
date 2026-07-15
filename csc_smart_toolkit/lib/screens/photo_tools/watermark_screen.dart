import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class WatermarkScreen extends StatefulWidget {
  const WatermarkScreen({super.key});
  @override
  State<WatermarkScreen> createState() => _State();
}

class _State extends State<WatermarkScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  final _textCtrl = TextEditingController(text: '© CSC Smart Toolkit');
  double _opacity = 0.5;

  @override
  void dispose() { _textCtrl.dispose(); super.dispose(); }

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    if (_textCtrl.text.trim().isEmpty) { setState(() => _error = 'Please enter watermark text.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.watermark(
        _input!.path, _textCtrl.text.trim(), opacity: _opacity,
      );
      if (out != null) {
        setState(() { _result = out; _success = 'Watermark added!'; });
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
      title: 'Watermark Tool',
      processLabel: 'Add Watermark',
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

        Text('Watermark Text',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 8),
        TextField(
          controller: _textCtrl,
          decoration: InputDecoration(
            hintText: 'Enter watermark text…',
            hintStyle: TextStyle(color: c.mutedFg),
            filled: true, fillColor: c.muted,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          style: TextStyle(color: c.foreground),
          onChanged: (_) => setState(() => _result = null),
        ),
        const SizedBox(height: 20),

        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Opacity', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
          Text('${(_opacity * 100).round()}%',
              style: TextStyle(fontSize: 13, color: c.primary, fontWeight: FontWeight.w700)),
        ]),
        Slider(
          value: _opacity, min: 0.1, max: 1.0, divisions: 9,
          activeColor: c.primary,
          onChanged: (v) => setState(() { _opacity = v; _result = null; }),
        ),

        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: c.muted, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(Icons.info_outline_rounded, size: 16, color: c.mutedFg),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'Watermark is placed at center of image. Image watermark overlay coming in a future update.',
              style: TextStyle(fontSize: 11, color: c.mutedFg),
            )),
          ]),
        ),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}
