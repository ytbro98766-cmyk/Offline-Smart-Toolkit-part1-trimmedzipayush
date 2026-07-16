import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../../providers/theme_provider.dart';
import '../../services/advanced_image_service.dart';
import '../../services/database_service.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';

enum _BgType { white, blue, red, gray, gradient, blur, custom }

class SmartBackgroundScreen extends StatefulWidget {
  const SmartBackgroundScreen({super.key});
  @override
  State<SmartBackgroundScreen> createState() => _SmartBackgroundScreenState();
}

class _SmartBackgroundScreenState extends State<SmartBackgroundScreen> {
  String? _inputPath, _resultPath;
  bool _processing = false;
  bool _showBefore = false;
  String? _error, _success;
  _BgType _type = _BgType.white;
  Color _customColor = Colors.white;
  Color _gradientEnd = const Color(0xFF0070C0);
  double _blurSigma = 6.0;

  static const _presets = [
    (_BgType.white,    'White',    Color(0xFFFFFFFF), 'Passport / ID Photos'),
    (_BgType.blue,     'Blue',     Color(0xFF0070C0), 'Passport Standard'),
    (_BgType.red,      'Red',      Color(0xFFDC1414), 'Document Photos'),
    (_BgType.gray,     'Gray',     Color(0xFF9CA3AF), 'Professional'),
    (_BgType.gradient, 'Gradient', Color(0xFF6366F1), 'Premium Look'),
    (_BgType.blur,     'Blur BG',  Color(0xFF64748B), 'Portrait / Social'),
    (_BgType.custom,   'Custom',   Color(0xFF10B981), 'Pick any color'),
  ];

  (int, int, int) get _rgb => switch (_type) {
    _BgType.white    => (255, 255, 255),
    _BgType.blue     => (0, 112, 192),
    _BgType.red      => (220, 20, 20),
    _BgType.gray     => (156, 163, 175),
    _BgType.custom   => (_customColor.red, _customColor.green, _customColor.blue),
    _BgType.gradient => (_customColor.red, _customColor.green, _customColor.blue),
    _BgType.blur     => (0, 0, 0),
  };

  String get _typeStr => switch (_type) {
    _BgType.blur     => 'blur',
    _BgType.gradient => 'gradient',
    _               => 'solid',
  };

  Future<void> _process() async {
    if (_inputPath == null) { setState(() => _error = 'Select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _resultPath = null; });
    final sw = Stopwatch()..start();
    try {
      final rgb = _rgb;
      final out = await AdvancedImageService.instance.applyBackground(
        _inputPath!,
        type: _typeStr,
        r: rgb.$1, g: rgb.$2, b: rgb.$3,
        r2: _gradientEnd.red, g2: _gradientEnd.green, b2: _gradientEnd.blue,
        blurSigma: _blurSigma,
      );
      sw.stop();
      await DatabaseService.instance.addProcessingHistory(
        toolId: 'smart-bg', toolName: 'Smart Background',
        operation: _type.name, inputFile: _inputPath, outputFile: out,
        processingTimeMs: sw.elapsedMilliseconds,
      );
      setState(() { _resultPath = out; _success = 'Background applied!'; });
    } catch (e) {
      setState(() => _error = 'Processing failed: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _pickCustomColor() {
    Color tmp = _customColor;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Pick Color'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: tmp,
            onColorChanged: (v) => tmp = v,
            pickerAreaHeightPercent: 0.7,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () { setState(() { _customColor = tmp; _resultPath = null; }); Navigator.pop(context); },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Smart Background',
      processLabel: 'Apply Background',
      onProcess: _process,
      onDownload: _resultPath != null
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Saved: $_resultPath'), backgroundColor: const Color(0xFF10B981)))
          : null,
      onReset: () => setState(() { _inputPath = _resultPath = _error = _success = null; _showBefore = false; }),
      processing: _processing,
      hasResult: _resultPath != null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (file) => setState(() { _inputPath = file.path; _resultPath = null; }),
          currentImage: _inputPath != null ? File(_inputPath!) : null,
        ),
        const SizedBox(height: 16),

        Text('Background Type',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.9,
          children: _presets.map((p) {
            final sel = _type == p.$1;
            return GestureDetector(
              onTap: () {
                setState(() { _type = p.$1; _resultPath = null; });
                if (p.$1 == _BgType.custom) _pickCustomColor();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                decoration: BoxDecoration(
                  color: p.$1 == _BgType.custom ? _customColor.withOpacity(0.15) : p.$3.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sel ? (p.$1 == _BgType.custom ? _customColor : p.$3) : c.border,
                    width: sel ? 2.5 : 1,
                  ),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: p.$1 == _BgType.custom ? _customColor : p.$3,
                      borderRadius: BorderRadius.circular(8),
                      border: p.$3 == const Color(0xFFFFFFFF) ? Border.all(color: Colors.grey.shade200) : null,
                    ),
                    child: p.$1 == _BgType.blur
                        ? const Icon(Icons.blur_on, size: 18, color: Colors.white)
                        : p.$1 == _BgType.gradient
                            ? const Icon(Icons.gradient, size: 18, color: Colors.white)
                            : p.$1 == _BgType.custom
                                ? const Icon(Icons.colorize, size: 18, color: Colors.white)
                                : null,
                  ),
                  const SizedBox(height: 4),
                  Text(p.$2, style: TextStyle(fontSize: 10, color: c.foreground, fontWeight: FontWeight.w500)),
                ]),
              ),
            );
          }).toList(),
        ),

        // Blur sigma
        if (_type == _BgType.blur) ...[
          const SizedBox(height: 12),
          Row(children: [
            Text('Blur Intensity', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.foreground)),
            const Spacer(),
            Text(_blurSigma.round().toString(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.primary)),
          ]),
          Slider(
            min: 2, max: 15, value: _blurSigma,
            onChanged: (v) => setState(() { _blurSigma = v; _resultPath = null; }),
            activeColor: c.primary,
          ),
        ],

        // Gradient end color
        if (_type == _BgType.gradient) ...[
          const SizedBox(height: 12),
          Text('Gradient Colors', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          Row(children: [
            _ColorBox(color: _customColor, label: 'Start', onTap: _pickCustomColor),
            const SizedBox(width: 12),
            const Icon(Icons.arrow_forward, size: 20, color: Colors.grey),
            const SizedBox(width: 12),
            _ColorBox(color: _gradientEnd, label: 'End', onTap: () {
              Color tmp = _gradientEnd;
              showDialog(context: context, builder: (_) => AlertDialog(
                title: const Text('End Color'),
                content: SingleChildScrollView(child: ColorPicker(pickerColor: tmp, onColorChanged: (v) => tmp = v)),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  ElevatedButton(onPressed: () {
                    setState(() { _gradientEnd = tmp; _resultPath = null; }); Navigator.pop(context);
                  }, child: const Text('Apply')),
                ],
              ));
            }),
          ]),
        ],

        // Before / After
        if (_resultPath != null) ...[
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _PreviewTab(label: 'After', active: !_showBefore, onTap: () => setState(() => _showBefore = false))),
            const SizedBox(width: 8),
            Expanded(child: _PreviewTab(label: 'Before', active: _showBefore, onTap: () => setState(() => _showBefore = true))),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(_showBefore ? _inputPath! : _resultPath!),
              fit: BoxFit.cover, width: double.infinity, height: 220,
            ),
          ),
        ],
      ],
    );
  }
}

class _ColorBox extends StatelessWidget {
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _ColorBox({required this.color, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(children: [
      Container(
        width: 48, height: 48,
        decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Icon(Icons.edit, size: 18, color: Colors.white70),
      ),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 11)),
    ]),
  );
}

class _PreviewTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _PreviewTab({required this.label, required this.active, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? primary : Colors.grey.shade300),
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600,
          color: active ? Colors.white : Colors.grey,
        )),
      ),
    );
  }
}
