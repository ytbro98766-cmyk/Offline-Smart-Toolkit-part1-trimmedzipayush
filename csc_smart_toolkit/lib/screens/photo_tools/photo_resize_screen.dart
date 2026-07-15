import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class PhotoResizeScreen extends StatefulWidget {
  const PhotoResizeScreen({super.key});
  @override
  State<PhotoResizeScreen> createState() => _State();
}

class _State extends State<PhotoResizeScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  bool _maintainRatio = true;

  final _wCtrl = TextEditingController(text: '800');
  final _hCtrl = TextEditingController(text: '600');

  static const _presets = {
    'Passport (413×531)': (413, 531),
    'PAN Card (400×300)': (400, 300),
    'Aadhaar (827×591)': (827, 591),
    'Instagram Square (1080×1080)': (1080, 1080),
    'Facebook Cover (851×315)': (851, 315),
    'YouTube Thumbnail (1280×720)': (1280, 720),
  };

  @override
  void dispose() { _wCtrl.dispose(); _hCtrl.dispose(); super.dispose(); }

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    final w = int.tryParse(_wCtrl.text) ?? 0;
    final h = int.tryParse(_hCtrl.text) ?? 0;
    if (w <= 0 || h <= 0) { setState(() => _error = 'Enter valid width and height.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.resize(
          _input!.path, w, h, maintainRatio: _maintainRatio);
      if (out != null) {
        setState(() { _result = out; _success = 'Image resized successfully!'; });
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
      title: 'Photo Resize',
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

        // Preset Sizes
        Text('Preset Sizes',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _presets.entries.map((e) => GestureDetector(
            onTap: () {
              setState(() {
                _wCtrl.text = e.value.$1.toString();
                _hCtrl.text = e.value.$2.toString();
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: c.muted,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.border),
              ),
              child: Text(e.key, style: TextStyle(fontSize: 11, color: c.foreground)),
            ),
          )).toList(),
        ),
        const SizedBox(height: 20),

        // Custom dimensions
        Text('Custom Dimensions',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _DimField(ctrl: _wCtrl, label: 'Width (px)', c: c)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.close, size: 16, color: c.mutedFg)),
          Expanded(child: _DimField(ctrl: _hCtrl, label: 'Height (px)', c: c)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Checkbox(
            value: _maintainRatio,
            onChanged: (v) => setState(() => _maintainRatio = v ?? true),
            activeColor: c.primary,
          ),
          Text('Maintain aspect ratio', style: TextStyle(fontSize: 13, color: c.foreground)),
        ]),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}

class _DimField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final dynamic c;
  const _DimField({required this.ctrl, required this.label, required this.c});
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(
      labelText: label,
      labelStyle: TextStyle(fontSize: 12, color: c.mutedFg as Color),
      filled: true, fillColor: c.muted as Color,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    style: TextStyle(color: c.foreground as Color),
  );
}
