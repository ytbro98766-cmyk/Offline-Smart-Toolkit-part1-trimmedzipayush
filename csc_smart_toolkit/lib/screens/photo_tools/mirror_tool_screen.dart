import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class MirrorToolScreen extends StatefulWidget {
  const MirrorToolScreen({super.key});
  @override
  State<MirrorToolScreen> createState() => _State();
}

class _State extends State<MirrorToolScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  bool _horizontal = true;

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.rotateFlip(
        _input!.path,
        flipH: _horizontal,
        flipV: !_horizontal,
      );
      if (out != null) {
        setState(() { _result = out; _success = 'Mirror applied!'; });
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
      title: 'Mirror Tool',
      processLabel: 'Apply Mirror',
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

        Text('Mirror Direction',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 12),

        Row(children: [
          Expanded(
            child: _MirrorOptionCard(
              icon: Icons.flip_rounded,
              label: 'Horizontal Mirror',
              sublabel: 'Left ↔ Right',
              selected: _horizontal,
              onTap: () => setState(() { _horizontal = true; _result = null; }),
              c: c,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _MirrorOptionCard(
              icon: Icons.flip_camera_android_rounded,
              label: 'Vertical Mirror',
              sublabel: 'Top ↕ Bottom',
              selected: !_horizontal,
              onTap: () => setState(() { _horizontal = false; _result = null; }),
              c: c,
            ),
          ),
        ]),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}

class _MirrorOptionCard extends StatelessWidget {
  final IconData icon;
  final String label, sublabel;
  final bool selected;
  final VoidCallback onTap;
  final dynamic c;
  const _MirrorOptionCard({
    required this.icon, required this.label, required this.sublabel,
    required this.selected, required this.onTap, required this.c,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: selected ? (c.primary as Color).withOpacity(0.08) : c.card as Color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected ? c.primary as Color : c.border as Color, width: selected ? 2 : 1),
      ),
      child: Column(children: [
        Icon(icon, size: 36, color: selected ? c.primary as Color : c.mutedFg as Color),
        const SizedBox(height: 10),
        Text(label, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                color: selected ? c.primary as Color : c.foreground as Color)),
        const SizedBox(height: 4),
        Text(sublabel, style: TextStyle(fontSize: 11, color: c.mutedFg as Color)),
      ]),
    ),
  );
}
