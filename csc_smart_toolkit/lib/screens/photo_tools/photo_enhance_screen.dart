import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../services/image_processing_service.dart';
import '../../providers/theme_provider.dart';

class PhotoEnhanceScreen extends StatefulWidget {
  const PhotoEnhanceScreen({super.key});
  @override
  State<PhotoEnhanceScreen> createState() => _State();
}

class _State extends State<PhotoEnhanceScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  double _brightness = 0;
  double _contrast   = 0;
  double _saturation = 0;

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final out = await ImageProcessingService.instance.enhance(
        _input!.path,
        brightness: _brightness,
        contrast: _contrast,
        saturation: _saturation,
      );
      if (out != null) {
        setState(() { _result = out; _success = 'Enhancement applied!'; });
      } else {
        setState(() => _error = 'Processing failed.');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _autoEnhance() => setState(() {
    _brightness = 0.05;
    _contrast   = 0.1;
    _saturation = 0.1;
    _result = null;
  });

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
    _brightness = 0; _contrast = 0; _saturation = 0;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Photo Enhance',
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
        const SizedBox(height: 16),

        // Auto Enhance Button
        OutlinedButton.icon(
          onPressed: _autoEnhance,
          icon: const Icon(Icons.auto_awesome_rounded, size: 18),
          label: const Text('Auto Enhance'),
          style: OutlinedButton.styleFrom(
            foregroundColor: c.primary,
            side: BorderSide(color: c.primary.withOpacity(0.4)),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
        const SizedBox(height: 20),

        // Sliders
        _SliderRow(label: 'Brightness', value: _brightness, icon: Icons.brightness_6_outlined,
            color: const Color(0xFFF59E0B),
            onChanged: (v) => setState(() { _brightness = v; _result = null; }), c: c),
        _SliderRow(label: 'Contrast', value: _contrast, icon: Icons.contrast_rounded,
            color: const Color(0xFF6366F1),
            onChanged: (v) => setState(() { _contrast = v; _result = null; }), c: c),
        _SliderRow(label: 'Saturation', value: _saturation, icon: Icons.palette_outlined,
            color: const Color(0xFFEC4899),
            onChanged: (v) => setState(() { _saturation = v; _result = null; }), c: c),

        if (_result != null) ResultPreview(imagePath: _result!),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  final ValueChanged<double> onChanged;
  final dynamic c;

  const _SliderRow({
    required this.label, required this.value, required this.icon,
    required this.color, required this.onChanged, required this.c,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.foreground as Color)),
            const Spacer(),
            Text('${(value * 100).round() > 0 ? '+' : ''}${(value * 100).round()}%',
                style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w600)),
          ]),
          Slider(
            value: value, min: -0.5, max: 0.5, divisions: 20,
            activeColor: color,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
