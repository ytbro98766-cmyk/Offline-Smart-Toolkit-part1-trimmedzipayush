import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/advanced_image_service.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';

class ImageInformationScreen extends StatefulWidget {
  const ImageInformationScreen({super.key});
  @override
  State<ImageInformationScreen> createState() => _ImageInformationScreenState();
}

class _ImageInformationScreenState extends State<ImageInformationScreen>
    with SingleTickerProviderStateMixin {
  String? _imagePath;
  Map<String, String> _info = {};
  bool _loading = false;
  late AnimationController _animCtrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _anim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() { _animCtrl.dispose(); super.dispose(); }

  Future<void> _loadInfo(String path) async {
    setState(() { _loading = true; _info = {}; _animCtrl.reset(); });
    try {
      final info = await AdvancedImageService.instance.getImageInfo(path);
      setState(() => _info = info);
      _animCtrl.forward();
    } catch (_) {} finally {
      setState(() => _loading = false);
    }
  }

  static const _infoKeys = [
    ('fileName',    'File Name',     Icons.insert_drive_file,     Color(0xFF3B82F6)),
    ('format',      'Format',        Icons.image,                 Color(0xFF10B981)),
    ('resolution',  'Resolution',    Icons.open_in_full,          Color(0xFF8B5CF6)),
    ('width',       'Width',         Icons.swap_horiz,            Color(0xFF06B6D4)),
    ('height',      'Height',        Icons.swap_vert,             Color(0xFFF59E0B)),
    ('aspectRatio', 'Aspect Ratio',  Icons.crop,                  Color(0xFFEF4444)),
    ('fileSize',    'File Size',     Icons.storage,               Color(0xFFF97316)),
    ('colorDepth',  'Color Depth',   Icons.palette,               Color(0xFFEC4899)),
    ('channels',    'Channels',      Icons.layers,                Color(0xFF6366F1)),
    ('hasAlpha',    'Transparency',  Icons.opacity,               Color(0xFF64748B)),
    ('modified',    'Last Modified', Icons.schedule,              Color(0xFF10B981)),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Image Information',
      onReset: () => setState(() { _imagePath = null; _info = {}; _animCtrl.reset(); }),
      children: [
        ImageUploadWidget(
          onImageSelected: (file) {
            setState(() { _imagePath = file.path; _info = {}; });
            _loadInfo(file.path);
          },
          currentImage: _imagePath != null ? File(_imagePath!) : null,
          label: 'Select image to analyze',
        ),
        const SizedBox(height: 16),

        if (_loading)
          Column(children: [
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text('Analyzing image…', style: TextStyle(color: c.mutedFg, fontSize: 13)),
            const SizedBox(height: 24),
          ])
        else if (_info.isNotEmpty) ...[
          // Preview with info overlay
          if (_imagePath != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(children: [
                Image.file(File(_imagePath!), fit: BoxFit.cover, width: double.infinity, height: 180),
                Positioned(bottom: 0, left: 0, right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter, end: Alignment.topCenter,
                        colors: [Colors.black87, Colors.transparent],
                      ),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Text(_info['fileName'] ?? '',
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text(_info['resolution'] ?? '',
                          style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ]),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // Info cards
          FadeTransition(
            opacity: _anim,
            child: Column(children: [
              // Quick stats row
              Row(children: [
                _QuickStat(label: 'Width',  value: _info['width']?.replaceAll(' px', '') ?? '-',  unit: 'px', color: const Color(0xFF06B6D4)),
                const SizedBox(width: 8),
                _QuickStat(label: 'Height', value: _info['height']?.replaceAll(' px', '') ?? '-', unit: 'px', color: const Color(0xFFF59E0B)),
                const SizedBox(width: 8),
                _QuickStat(label: 'Ratio',  value: _info['aspectRatio'] ?? '-', unit: '',         color: const Color(0xFF8B5CF6)),
              ]),
              const SizedBox(height: 12),

              // Detailed info table
              Container(
                decoration: BoxDecoration(
                  color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
                child: Column(
                  children: _infoKeys.asMap().entries.map((entry) {
                    final i = entry.key;
                    final k = entry.value;
                    final val = _info[k.$1];
                    if (val == null) return const SizedBox.shrink();
                    return Column(children: [
                      ListTile(
                        dense: true,
                        leading: Container(
                          width: 34, height: 34,
                          decoration: BoxDecoration(
                            color: k.$4.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                          child: Icon(k.$3, size: 18, color: k.$4),
                        ),
                        title: Text(k.$2,
                            style: TextStyle(fontSize: 12, color: c.mutedFg, fontWeight: FontWeight.w500)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          Flexible(
                            child: Text(val,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.foreground),
                                textAlign: TextAlign.right, overflow: TextOverflow.ellipsis),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: val));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Copied: ${k.$2}'), duration: const Duration(seconds: 1)));
                            },
                            child: Icon(Icons.copy, size: 14, color: c.mutedFg),
                          ),
                        ]),
                      ),
                      if (i < _infoKeys.length - 1)
                        Divider(height: 1, color: c.border, indent: 56, endIndent: 14),
                    ]);
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),

              // Copy all button
              GestureDetector(
                onTap: () {
                  final text = _info.entries.map((e) => '${e.key}: ${e.value}').join('\n');
                  Clipboard.setData(ClipboardData(text: text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All info copied!'), backgroundColor: Color(0xFF10B981)));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3)),
                  ),
                  alignment: Alignment.center,
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.copy_all, size: 18, color: Color(0xFF3B82F6)),
                    SizedBox(width: 8),
                    Text('Copy All Information',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF3B82F6))),
                  ]),
                ),
              ),
            ]),
          ),
        ] else if (_imagePath == null) ...[
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: c.muted, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
            child: Column(children: [
              Icon(Icons.image_search, size: 48, color: c.mutedFg),
              const SizedBox(height: 10),
              Text('Select an image to see its complete technical information',
                  style: TextStyle(color: c.mutedFg, fontSize: 13), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6,
                children: ['Width', 'Height', 'Format', 'File Size', 'Aspect Ratio', 'Color Depth', 'Transparency']
                    .map((t) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: c.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.border)),
                      child: Text(t, style: TextStyle(fontSize: 11, color: c.mutedFg)),
                    )).toList(),
              ),
            ]),
          ),
        ],
      ],
    );
  }
}

class _QuickStat extends StatelessWidget {
  final String label, value, unit;
  final Color color;
  const _QuickStat({required this.label, required this.value, required this.unit, required this.color});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(children: [
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
          Text(unit.isEmpty ? label : '$unit · $label',
              style: TextStyle(fontSize: 10, color: c.mutedFg), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
