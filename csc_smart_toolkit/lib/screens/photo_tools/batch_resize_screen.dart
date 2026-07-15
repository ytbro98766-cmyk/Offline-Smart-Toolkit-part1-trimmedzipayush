import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/tool_scaffold.dart';

class BatchResizeScreen extends StatefulWidget {
  const BatchResizeScreen({super.key});
  @override
  State<BatchResizeScreen> createState() => _State();
}

class _State extends State<BatchResizeScreen> {
  final _picker = ImagePicker();
  List<File> _images = [];
  String? _zipPath;
  bool _processing = false;
  double _progress = 0;
  String? _error, _success;
  final _wCtrl = TextEditingController(text: '800');
  final _hCtrl = TextEditingController(text: '600');
  bool _maintainRatio = true;

  @override
  void dispose() { _wCtrl.dispose(); _hCtrl.dispose(); super.dispose(); }

  Future<void> _pickImages() async {
    final files = await _picker.pickMultiImage(imageQuality: 95);
    if (files.isNotEmpty) {
      setState(() { _images = files.map((f) => File(f.path)).toList(); _zipPath = null; });
    }
  }

  Future<void> _process() async {
    if (_images.isEmpty) { setState(() => _error = 'Select at least one image.'); return; }
    final w = int.tryParse(_wCtrl.text) ?? 0;
    final h = int.tryParse(_hCtrl.text) ?? 0;
    if (w <= 0 || h <= 0) { setState(() => _error = 'Enter valid dimensions.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _zipPath = null; _progress = 0; });
    try {
      final outPaths = <String>[];
      for (int i = 0; i < _images.length; i++) {
        final out = await ImageProcessingService.instance.resize(
            _images[i].path, w, h, maintainRatio: _maintainRatio);
        if (out != null) outPaths.add(out);
        setState(() => _progress = (i + 1) / _images.length);
      }
      // Create ZIP
      final base = await getApplicationDocumentsDirectory();
      final zipPath = '${base.path}/csc_output/batch_resized_${DateTime.now().millisecondsSinceEpoch}.zip';
      final encoder = ZipFileEncoder()..create(zipPath);
      for (final p in outPaths) encoder.addFile(File(p));
      encoder.close();
      setState(() {
        _zipPath = zipPath;
        _success = 'Resized ${outPaths.length}/${_images.length} images. ZIP ready!';
      });
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _reset() => setState(() {
    _images = []; _zipPath = null; _error = null; _success = null; _progress = 0;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Batch Resize',
      processLabel: 'Resize All (${_images.length})',
      processing: _processing,
      hasResult: _zipPath != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _zipPath != null ? () => OpenFilex.open(_zipPath!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        // Pick multiple images
        GestureDetector(
          onTap: _pickImages,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.muted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Column(children: [
              Icon(Icons.photo_library_outlined, size: 40, color: c.primary),
              const SizedBox(height: 10),
              Text('Tap to select multiple images',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.foreground)),
              const SizedBox(height: 4),
              Text('${_images.length} selected',
                  style: TextStyle(fontSize: 12, color: c.mutedFg)),
            ]),
          ),
        ),

        if (_images.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _images.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(_images[i], width: 80, height: 80, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),

        Row(children: [
          Expanded(child: _Field(ctrl: _wCtrl, label: 'Width (px)', c: c)),
          const SizedBox(width: 8),
          Expanded(child: _Field(ctrl: _hCtrl, label: 'Height (px)', c: c)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Checkbox(value: _maintainRatio, onChanged: (v) => setState(() => _maintainRatio = v ?? true), activeColor: c.primary),
          Text('Maintain aspect ratio', style: TextStyle(fontSize: 13, color: c.foreground)),
        ]),

        if (_processing) ...[
          const SizedBox(height: 16),
          LinearProgressIndicator(value: _progress, backgroundColor: c.border, color: c.primary),
          const SizedBox(height: 6),
          Text('${(_progress * 100).round()}% — processing…',
              style: TextStyle(fontSize: 12, color: c.mutedFg)),
        ],
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final dynamic c;
  const _Field({required this.ctrl, required this.label, required this.c});
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(
      labelText: label, labelStyle: TextStyle(fontSize: 12, color: c.mutedFg as Color),
      filled: true, fillColor: c.muted as Color,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    style: TextStyle(color: c.foreground as Color),
  );
}
