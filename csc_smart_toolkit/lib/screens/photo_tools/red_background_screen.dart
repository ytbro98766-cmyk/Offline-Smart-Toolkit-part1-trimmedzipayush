import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class RedBackgroundScreen extends StatefulWidget {
  const RedBackgroundScreen({super.key});
  @override
  State<RedBackgroundScreen> createState() => _State();
}

class _State extends State<RedBackgroundScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.replaceBackground(
          _input!.path, 220, 20, 20);
      if (out != null) {
        setState(() { _result = out; _success = 'Red background applied!'; });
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
      title: 'Red Background',
      processLabel: 'Add Red Background',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        Container(
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFFDC1414),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(
            child: Text('Red Background (RGB: 220, 20, 20)',
                style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ),
        const SizedBox(height: 16),
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.2)),
          ),
          child: Row(children: [
            const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFFEF4444)),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'Replaces background with red. Used for certain government IDs and document photos.',
              style: TextStyle(fontSize: 12, color: c.foreground),
            )),
          ]),
        ),
        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}
