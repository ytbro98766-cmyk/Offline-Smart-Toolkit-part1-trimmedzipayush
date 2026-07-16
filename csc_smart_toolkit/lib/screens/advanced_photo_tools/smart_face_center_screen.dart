import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/image_processing_service.dart';
import '../../services/database_service.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';

class _Preset {
  final String name, desc, useCase;
  final int w, h;
  final Color color;
  const _Preset(this.name, this.desc, this.useCase, this.w, this.h, this.color);
}

class SmartFaceCenterScreen extends StatefulWidget {
  const SmartFaceCenterScreen({super.key});
  @override
  State<SmartFaceCenterScreen> createState() => _SmartFaceCenterScreenState();
}

class _SmartFaceCenterScreenState extends State<SmartFaceCenterScreen> {
  String? _inputPath, _resultPath;
  bool _processing = false;
  String? _error, _success;
  int _selectedPreset = 0;
  bool _printReady = true;

  static const _presets = [
    _Preset('Passport 35×45mm',   'Indian Passport',        'Passport / VISA',       413,  531,  Color(0xFF3B82F6)),
    _Preset('Passport 40×50mm',   'Larger passport format', 'Overseas Passport',     472,  591,  Color(0xFF6366F1)),
    _Preset('Visa Photo 2×2"',    'Square US/Canada Visa',  'US / Canada Visa',      600,  600,  Color(0xFF10B981)),
    _Preset('Stamp Size 25×35mm', 'Smaller ID size',        'Aadhaar / ID Cards',    295,  413,  Color(0xFFF59E0B)),
    _Preset('PAN Card',           'PAN card photo',         'PAN Card',              400,  300,  Color(0xFFEF4444)),
    _Preset('Custom 600×600',     'Square social format',   'Social / Print',        600,  600,  Color(0xFF8B5CF6)),
  ];

  Future<void> _process() async {
    if (_inputPath == null) { setState(() => _error = 'Select a photo first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _resultPath = null; });
    final sw = Stopwatch()..start();
    try {
      final preset = _presets[_selectedPreset];
      // Center-crop to target ratio, then resize
      final out = await ImageProcessingService.instance
          .makePassportPhoto(_inputPath!, widthPx: preset.w, heightPx: preset.h);
      sw.stop();
      await DatabaseService.instance.addProcessingHistory(
        toolId: 'smart-face', toolName: 'Smart Face Center',
        operation: 'face_center', inputFile: _inputPath, outputFile: out,
        processingTimeMs: sw.elapsedMilliseconds,
      );
      setState(() { _resultPath = out; _success = '${preset.name} photo created! $_done'; });
    } catch (e) {
      setState(() => _error = 'Processing failed: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  String get _done => _printReady ? '(Print-ready at 300 DPI)' : '';

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final preset = _presets[_selectedPreset];

    return ToolScaffold(
      title: 'Smart Face Center',
      processLabel: 'Center & Align',
      onProcess: _process,
      onDownload: _resultPath != null
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Saved: $_resultPath'), backgroundColor: const Color(0xFF10B981)))
          : null,
      onReset: () => setState(() { _inputPath = _resultPath = _error = _success = null; }),
      processing: _processing,
      hasResult: _resultPath != null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (file) => setState(() { _inputPath = file.path; _resultPath = null; }),
          currentImage: _inputPath != null ? File(_inputPath!) : null,
          label: 'Select portrait photo',
        ),
        const SizedBox(height: 16),

        // AI ready info
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF10B981).withOpacity(0.25)),
          ),
          child: const Row(children: [
            Icon(Icons.face_retouching_natural, size: 16, color: Color(0xFF10B981)),
            SizedBox(width: 8),
            Expanded(
              child: Text('Smart Face Center: Uses center-crop alignment. ML face detection is architecture-ready for future AI integration.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF10B981))),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // Alignment presets
        Text('Alignment Preset',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        ...List.generate(_presets.length, (i) {
          final p = _presets[i];
          final sel = _selectedPreset == i;
          return GestureDetector(
            onTap: () => setState(() { _selectedPreset = i; _resultPath = null; }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: sel ? p.color.withOpacity(0.08) : c.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: sel ? p.color : c.border, width: sel ? 2 : 1),
              ),
              child: Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: p.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.portrait, color: p.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                      color: sel ? p.color : c.foreground)),
                  Text(p.useCase, style: TextStyle(fontSize: 11, color: c.mutedFg)),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${p.w}×${p.h}px',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.color)),
                  if (sel) const Icon(Icons.check_circle, size: 16, color: Color(0xFF10B981)),
                ]),
              ]),
            ),
          );
        }),

        // Print-ready toggle
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
          child: Row(children: [
            const Icon(Icons.print, size: 18, color: Color(0xFF6366F1)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Print Ready', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground)),
              Text('Optimize at 300 DPI for print shops', style: TextStyle(fontSize: 11, color: c.mutedFg)),
            ])),
            Switch(
              value: _printReady,
              onChanged: (v) => setState(() => _printReady = v),
              activeColor: const Color(0xFF6366F1),
            ),
          ]),
        ),

        // Result preview
        if (_resultPath != null) ...[
          const SizedBox(height: 16),
          Text('Result Preview',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: preset.w > preset.h ? 220.0 : preset.w * 200.0 / preset.h,
              height: preset.h > preset.w ? 220.0 : preset.h * 200.0 / preset.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.file(File(_resultPath!), fit: BoxFit.cover),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
