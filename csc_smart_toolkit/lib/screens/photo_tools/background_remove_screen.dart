import 'dart:io';
import 'package:flutter/material.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';

class BackgroundRemoveScreen extends StatefulWidget {
  const BackgroundRemoveScreen({super.key});
  @override
  State<BackgroundRemoveScreen> createState() => _State();
}

class _State extends State<BackgroundRemoveScreen> {
  File? _input;
  String? _result;
  String _bgOption = 'transparent'; // transparent | white | blue | red | custom
  bool _processing = false;
  String? _error;
  String? _success;

  final _bgOptions = const [
    _BgOption('transparent', 'Transparent', Icons.crop_free_rounded,    Colors.grey),
    _BgOption('white',       'White',       Icons.circle,               Colors.white),
    _BgOption('blue',        'Blue',        Icons.circle,               Color(0xFF0070C0)),
    _BgOption('red',         'Red',         Icons.circle,               Colors.red),
  ];

  Future<void> _process() async {
    if (_input == null) {
      setState(() => _error = 'Please select an image first.');
      return;
    }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.removeBackground(
          _input!.path, outputBg: _bgOption);
      if (out != null) {
        setState(() { _result = out; _success = 'Background removed! Tap Download to save.'; });
      } else {
        setState(() => _error = 'Processing failed. Try a different image.');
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
      title: 'Background Remove',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        // Upload
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
          label: 'Select photo to remove background',
        ),
        const SizedBox(height: 20),

        // Background Option
        Text('Output Background',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _bgOptions.map((opt) {
            final isSelected = _bgOption == opt.value;
            return GestureDetector(
              onTap: () => setState(() { _bgOption = opt.value; _result = null; }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? c.primary.withOpacity(0.1) : c.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isSelected ? c.primary : c.border, width: isSelected ? 2 : 1),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 16, height: 16,
                    decoration: BoxDecoration(
                      color: opt.previewColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.border),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(opt.label,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected ? c.primary : c.foreground)),
                ]),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),

        // Info Card
        _InfoCard(
          icon: Icons.info_outline_rounded,
          text: 'Uses edge-detection to remove solid-color backgrounds. Works best on photos with a plain background.',
          c: c,
        ),

        // Result
        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}

class _BgOption {
  final String value, label;
  final IconData icon;
  final Color previewColor;
  const _BgOption(this.value, this.label, this.icon, this.previewColor);
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String text;
  final dynamic c;
  const _InfoCard({required this.icon, required this.text, required this.c});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: (c.accent as Color),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 18, color: c.primary as Color),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: c.foreground as Color))),
    ]),
  );
}
