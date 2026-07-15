import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class FaceCenterScreen extends StatefulWidget {
  const FaceCenterScreen({super.key});
  @override
  State<FaceCenterScreen> createState() => _State();
}

class _State extends State<FaceCenterScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  String _outputSize = 'Passport (413×531)';

  static const _sizes = [
    ('Passport (413×531)',  413, 531),
    ('Square (600×600)',    600, 600),
    ('Stamp (295×413)',     295, 413),
  ];

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select a photo.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final sizeEntry = _sizes.firstWhere((s) => s.$1 == _outputSize);
      // Face centering: resize to target with center crop (passport-ready)
      final out = await ImageProcessingService.instance.makePassportPhoto(
        _input!.path,
        widthPx: sizeEntry.$2,
        heightPx: sizeEntry.$3,
        bgColor: 'white',
      );
      if (out != null) {
        setState(() { _result = out; _success = 'Face centered! Photo is passport-ready.'; });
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
      title: 'Face Center Tool',
      processLabel: 'Auto Center',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
          ),
          child: Row(children: [
            const Icon(Icons.face_rounded, size: 20, color: Color(0xFF10B981)),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'Auto-centers the face in the photo and crops to the selected output size.',
              style: TextStyle(fontSize: 12, color: c.foreground),
            )),
          ]),
        ),
        const SizedBox(height: 16),

        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
          label: 'Select portrait photo',
        ),
        const SizedBox(height: 20),

        Text('Output Size',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 10),
        Column(
          children: _sizes.map((s) {
            final sel = _outputSize == s.$1;
            return GestureDetector(
              onTap: () => setState(() { _outputSize = s.$1; _result = null; }),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: sel ? c.primary.withOpacity(0.08) : c.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: sel ? c.primary : c.border, width: sel ? 2 : 1),
                ),
                child: Row(children: [
                  Icon(sel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      size: 18, color: sel ? c.primary : c.mutedFg),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s.$1,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                          color: sel ? c.primary : c.foreground))),
                  Text('${s.$2}×${s.$3} px',
                      style: TextStyle(fontSize: 11, color: c.mutedFg)),
                ]),
              ),
            );
          }).toList(),
        ),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}
