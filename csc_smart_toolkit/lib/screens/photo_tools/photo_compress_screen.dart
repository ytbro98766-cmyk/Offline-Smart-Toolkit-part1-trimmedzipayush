import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class PhotoCompressScreen extends StatefulWidget {
  const PhotoCompressScreen({super.key});
  @override
  State<PhotoCompressScreen> createState() => _State();
}

class _State extends State<PhotoCompressScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  double _quality = 80;
  int? _originalSize;
  int? _compressedSize;

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _compressedSize = null; });
    try {
      _originalSize = await _input!.length();
      final out = await ImageProcessingService.instance.compress(
          _input!.path, _quality.round());
      if (out != null) {
        _compressedSize = await File(out).length();
        final saved = _originalSize! - _compressedSize!;
        final pct = (saved / _originalSize! * 100).round();
        setState(() {
          _result = out;
          _success = 'Compressed! Saved ${_fmtSize(saved)} ($pct%)';
        });
      } else {
        setState(() => _error = 'Processing failed.');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  String _fmtSize(int bytes) {
    if (bytes > 1024 * 1024) return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    if (bytes > 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
    _originalSize = null; _compressedSize = null;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Photo Compress',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (f) => setState(() {
            _input = f; _result = null; _originalSize = null; _compressedSize = null;
          }),
          currentImage: _input,
        ),
        const SizedBox(height: 20),

        // Quality Slider
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Quality',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: c.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('${_quality.round()}%',
                style: TextStyle(fontSize: 13, color: c.primary, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 8),
        Slider(
          value: _quality,
          min: 10, max: 100, divisions: 9,
          activeColor: c.primary,
          onChanged: (v) => setState(() { _quality = v; _result = null; }),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('10% (Smallest)', style: TextStyle(fontSize: 11, color: c.mutedFg)),
          Text('100% (Highest)', style: TextStyle(fontSize: 11, color: c.mutedFg)),
        ]),
        const SizedBox(height: 16),

        // Preset quick buttons
        Wrap(spacing: 8, runSpacing: 8, children: [20, 40, 60, 80].map((q) {
          final sel = _quality.round() == q;
          return GestureDetector(
            onTap: () => setState(() { _quality = q.toDouble(); _result = null; }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: sel ? c.primary.withOpacity(0.1) : c.muted,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? c.primary : c.border),
              ),
              child: Text('$q%', style: TextStyle(
                  color: sel ? c.primary : c.foreground,
                  fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 13)),
            ),
          );
        }).toList()),
        const SizedBox(height: 16),

        // Size info
        if (_originalSize != null || _compressedSize != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.border),
            ),
            child: Row(children: [
              _SizeInfo(label: 'Original', value: _originalSize != null ? _fmtSize(_originalSize!) : '—', c: c),
              Expanded(child: Icon(Icons.arrow_forward_rounded, color: c.mutedFg)),
              _SizeInfo(label: 'Compressed', value: _compressedSize != null ? _fmtSize(_compressedSize!) : '—', c: c),
            ]),
          ),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}

class _SizeInfo extends StatelessWidget {
  final String label, value;
  final dynamic c;
  const _SizeInfo({required this.label, required this.value, required this.c});
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground as Color)),
    Text(label, style: TextStyle(fontSize: 11, color: c.mutedFg as Color)),
  ]);
}
