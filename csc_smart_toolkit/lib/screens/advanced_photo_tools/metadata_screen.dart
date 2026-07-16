import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/advanced_image_service.dart';
import '../../services/database_service.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';

class MetadataScreen extends StatefulWidget {
  const MetadataScreen({super.key});
  @override
  State<MetadataScreen> createState() => _MetadataScreenState();
}

class _MetadataScreenState extends State<MetadataScreen> {
  String? _inputPath, _cleanedPath;
  bool _processing = false, _loadingMeta = false;
  String? _error, _success;
  Map<String, String> _meta = {};

  Future<void> _loadMeta(String path) async {
    setState(() { _loadingMeta = true; _meta = {}; });
    try {
      final info = await AdvancedImageService.instance.getImageInfo(path);
      setState(() => _meta = info);
    } catch (_) {} finally {
      setState(() => _loadingMeta = false);
    }
  }

  Future<void> _removeMeta() async {
    if (_inputPath == null) { setState(() => _error = 'Select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _cleanedPath = null; });
    try {
      final out = await AdvancedImageService.instance.removeMetadata(_inputPath!);
      await DatabaseService.instance.addProcessingHistory(
        toolId: 'metadata', toolName: 'Metadata Tool', operation: 'remove_metadata',
        inputFile: _inputPath, outputFile: out,
      );
      setState(() { _cleanedPath = out; _success = 'Metadata removed! Image re-encoded cleanly.'; });
    } catch (e) {
      setState(() => _error = 'Failed: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _copyAll() {
    final text = _meta.entries.map((e) => '${e.key}: ${e.value}').join('\n');
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Metadata copied to clipboard!'), backgroundColor: Color(0xFF10B981)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Image Metadata Tool',
      processLabel: 'Remove Metadata',
      onProcess: _removeMeta,
      onDownload: _cleanedPath != null
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Clean image: $_cleanedPath'), backgroundColor: const Color(0xFF10B981)))
          : null,
      onReset: () => setState(() { _inputPath = _cleanedPath = _error = _success = null; _meta = {}; }),
      processing: _processing,
      hasResult: _cleanedPath != null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (file) {
            setState(() { _inputPath = file.path; _cleanedPath = null; _meta = {}; });
            _loadMeta(file.path);
          },
          currentImage: _inputPath != null ? File(_inputPath!) : null,
          label: 'Select image to inspect',
        ),
        const SizedBox(height: 16),

        if (_loadingMeta)
          const Center(child: CircularProgressIndicator())
        else if (_meta.isNotEmpty) ...[
          Row(children: [
            Text('Image Metadata', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const Spacer(),
            GestureDetector(
              onTap: _copyAll,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3)),
                ),
                child: const Row(children: [
                  Icon(Icons.copy, size: 14, color: Color(0xFF3B82F6)),
                  SizedBox(width: 4),
                  Text('Copy All', style: TextStyle(fontSize: 11, color: Color(0xFF3B82F6), fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: c.card, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: _meta.entries.toList().asMap().entries.map((entry) {
                final i = entry.key;
                final e = entry.value;
                return Column(children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      Text(e.key, style: TextStyle(fontSize: 12, color: c.mutedFg, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(e.value,
                            style: TextStyle(fontSize: 12, color: c.foreground, fontWeight: FontWeight.w600),
                            textAlign: TextAlign.right),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => Clipboard.setData(ClipboardData(text: e.value)),
                        child: Icon(Icons.copy, size: 14, color: c.mutedFg),
                      ),
                    ]),
                  ),
                  if (i < _meta.length - 1)
                    Divider(height: 1, color: c.border, indent: 14, endIndent: 14),
                ]);
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Actions
          Text('Actions', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          _ActionCard(
            icon: Icons.delete_sweep,
            color: const Color(0xFFEF4444),
            title: 'Remove Metadata',
            desc: 'Strip all EXIF data and re-encode cleanly',
            onTap: _removeMeta,
            c: c,
          ),
          const SizedBox(height: 8),
          _ActionCard(
            icon: Icons.file_download_outlined,
            color: const Color(0xFF3B82F6),
            title: 'Export as Text',
            desc: 'Copy metadata report to clipboard',
            onTap: _copyAll,
            c: c,
          ),
        ],

        if (_inputPath == null)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.25)),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline, size: 16, color: Color(0xFFF59E0B)),
              SizedBox(width: 8),
              Expanded(
                child: Text('Select an image to view its metadata: file name, resolution, size, format, and more.',
                    style: TextStyle(fontSize: 11, color: Color(0xFFF59E0B))),
              ),
            ]),
          ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, desc;
  final VoidCallback onTap;
  final dynamic c;
  const _ActionCard({required this.icon, required this.color, required this.title,
      required this.desc, required this.onTap, required this.c});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          Text(desc, style: TextStyle(fontSize: 11, color: c.mutedFg)),
        ])),
        Icon(Icons.arrow_forward_ios, size: 14, color: c.mutedFg),
      ]),
    ),
  );
}
