import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class RotateFlipScreen extends StatefulWidget {
  const RotateFlipScreen({super.key});
  @override
  State<RotateFlipScreen> createState() => _State();
}

class _State extends State<RotateFlipScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  int _rotateDeg = 0;
  bool _flipH = false, _flipV = false;

  Future<void> _apply() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.rotateFlip(
        _input!.path, rotateDeg: _rotateDeg, flipH: _flipH, flipV: _flipV,
      );
      if (out != null) {
        setState(() { _result = out; _success = 'Applied! Tap Download to save.'; });
      } else {
        setState(() => _error = 'Processing failed.');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
    _rotateDeg = 0; _flipH = false; _flipV = false;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Rotate & Flip',
      processLabel: 'Apply',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _apply,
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

        Text('Rotate', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 10),
        Row(children: [
          _ActionBtn(label: '↺ Left 90°',  onTap: () => setState(() { _rotateDeg = (_rotateDeg - 90) % 360; _result = null; }), c: c),
          const SizedBox(width: 8),
          _ActionBtn(label: '↻ Right 90°', onTap: () => setState(() { _rotateDeg = (_rotateDeg + 90) % 360; _result = null; }), c: c),
          const SizedBox(width: 8),
          _ActionBtn(label: '↕ 180°',      onTap: () => setState(() { _rotateDeg = (_rotateDeg + 180) % 360; _result = null; }), c: c),
        ]),
        if (_rotateDeg != 0) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Current rotation: $_rotateDeg°',
              style: TextStyle(fontSize: 12, color: c.primary)),
        ),
        const SizedBox(height: 20),

        Text('Flip', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 10),
        Row(children: [
          _ToggleBtn(
            label: '⇔ Horizontal',
            active: _flipH,
            onTap: () => setState(() { _flipH = !_flipH; _result = null; }),
            c: c,
          ),
          const SizedBox(width: 8),
          _ToggleBtn(
            label: '⇕ Vertical',
            active: _flipV,
            onTap: () => setState(() { _flipV = !_flipV; _result = null; }),
            c: c,
          ),
        ]),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final dynamic c;
  const _ActionBtn({required this.label, required this.onTap, required this.c});
  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: c.card as Color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.border as Color),
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontSize: 12, color: c.foreground as Color, fontWeight: FontWeight.w500)),
      ),
    ),
  );
}

class _ToggleBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  final dynamic c;
  const _ToggleBtn({required this.label, required this.active, required this.onTap, required this.c});
  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? (c.primary as Color).withOpacity(0.1) : c.card as Color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? c.primary as Color : c.border as Color, width: active ? 2 : 1),
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: active ? c.primary as Color : c.foreground as Color)),
      ),
    ),
  );
}
