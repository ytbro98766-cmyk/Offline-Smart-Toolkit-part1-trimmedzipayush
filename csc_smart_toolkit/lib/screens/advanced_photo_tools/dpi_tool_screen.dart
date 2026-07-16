import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/advanced_image_service.dart';
import '../../services/database_service.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';

class _DpiPreset {
  final int dpi;
  final String label, desc;
  final IconData icon;
  final Color color;
  const _DpiPreset(this.dpi, this.label, this.desc, this.icon, this.color);
}

class DpiToolScreen extends StatefulWidget {
  const DpiToolScreen({super.key});
  @override
  State<DpiToolScreen> createState() => _DpiToolScreenState();
}

class _DpiToolScreenState extends State<DpiToolScreen> {
  String? _inputPath, _resultPath;
  bool _processing = false;
  String? _error, _success;
  int _selectedDpi = 300;

  static const _presets = [
    _DpiPreset(72,  '72 DPI',  'Web / Screen display',           Icons.monitor,       Color(0xFF64748B)),
    _DpiPreset(150, '150 DPI', 'Draft print / home printer',     Icons.print_outlined, Color(0xFF06B6D4)),
    _DpiPreset(200, '200 DPI', 'Standard print quality',         Icons.print,          Color(0xFF10B981)),
    _DpiPreset(300, '300 DPI', 'Passport / PAN / Aadhaar print', Icons.document_scanner, Color(0xFF3B82F6)),
    _DpiPreset(600, '600 DPI', 'Professional print shops',       Icons.photo_camera,   Color(0xFF8B5CF6)),
  ];

  static const _useCases = [
    _UseCase('Passport Photo', 300, Icons.portrait,          Color(0xFF3B82F6)),
    _UseCase('PAN Card',       300, Icons.credit_card,       Color(0xFFEF4444)),
    _UseCase('Aadhaar Card',   200, Icons.badge,             Color(0xFFF97316)),
    _UseCase('Print Shop',     600, Icons.local_printshop,   Color(0xFF8B5CF6)),
    _UseCase('Web Upload',      72, Icons.language,          Color(0xFF06B6D4)),
    _UseCase('Document',       150, Icons.description,       Color(0xFF10B981)),
  ];

  Future<void> _process() async {
    if (_inputPath == null) { setState(() => _error = 'Select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _resultPath = null; });
    final sw = Stopwatch()..start();
    try {
      final out = await AdvancedImageService.instance.convertDpi(_inputPath!, _selectedDpi);
      sw.stop();
      await DatabaseService.instance.addProcessingHistory(
        toolId: 'dpi-tool', toolName: 'DPI Converter',
        operation: 'dpi_$_selectedDpi', inputFile: _inputPath, outputFile: out,
        processingTimeMs: sw.elapsedMilliseconds,
      );
      // Get output dimensions to show
      final file = File(out);
      final size = (await file.stat()).size;
      setState(() {
        _resultPath = out;
        _success = 'Converted to $_selectedDpi DPI — ${(size / 1024).toStringAsFixed(0)} KB';
      });
    } catch (e) {
      setState(() => _error = 'Conversion failed: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'DPI Converter',
      processLabel: 'Convert to $_selectedDpi DPI',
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
          label: 'Select image to convert DPI',
        ),
        const SizedBox(height: 16),

        // DPI Presets
        Text('Select DPI', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        ..._presets.map((p) {
          final sel = _selectedDpi == p.dpi;
          return GestureDetector(
            onTap: () => setState(() { _selectedDpi = p.dpi; _resultPath = null; }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: sel ? p.color.withOpacity(0.08) : c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: sel ? p.color : c.border, width: sel ? 2 : 1),
              ),
              child: Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: p.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(p.icon, color: p.color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.label, style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700,
                      color: sel ? p.color : c.foreground)),
                  Text(p.desc, style: TextStyle(fontSize: 11, color: c.mutedFg)),
                ])),
                if (sel)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: p.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Selected',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.color)),
                  ),
              ]),
            ),
          );
        }),

        // Quick use-case selector
        const SizedBox(height: 8),
        Text('Quick Select by Use Case',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.6,
          children: _useCases.map((u) => GestureDetector(
            onTap: () => setState(() { _selectedDpi = u.dpi; _resultPath = null; }),
            child: Container(
              decoration: BoxDecoration(
                color: u.color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: u.color.withOpacity(0.25)),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(u.icon, size: 18, color: u.color),
                const SizedBox(height: 3),
                Text(u.name, style: TextStyle(fontSize: 9, color: c.foreground, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
                Text('${u.dpi} DPI', style: TextStyle(fontSize: 9, color: u.color)),
              ]),
            ),
          )).toList(),
        ),

        // Result
        if (_resultPath != null) ...[
          const SizedBox(height: 16),
          Text('Result Preview', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(File(_resultPath!), fit: BoxFit.cover, width: double.infinity, height: 220),
          ),
        ],
      ],
    );
  }
}

class _UseCase {
  final String name;
  final int dpi;
  final IconData icon;
  final Color color;
  const _UseCase(this.name, this.dpi, this.icon, this.color);
}
