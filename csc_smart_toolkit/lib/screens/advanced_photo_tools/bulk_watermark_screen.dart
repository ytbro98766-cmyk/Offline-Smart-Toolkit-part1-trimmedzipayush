import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../providers/theme_provider.dart';
import '../../services/advanced_image_service.dart';
import '../../services/database_service.dart';
import '../../widgets/tool_scaffold.dart';

class BulkWatermarkScreen extends StatefulWidget {
  const BulkWatermarkScreen({super.key});
  @override
  State<BulkWatermarkScreen> createState() => _BulkWatermarkScreenState();
}

class _BulkWatermarkScreenState extends State<BulkWatermarkScreen> {
  final List<String> _images = [];
  final List<String> _results = [];
  final _textCtrl = TextEditingController(text: '© CSC Toolkit');
  bool _processing = false;
  int _processed = 0;
  double _opacity = 0.5;
  int _position = 0; // 0=center,1=topLeft,2=topRight,3=botLeft,4=botRight
  double _rotation = 0;
  String? _zipPath, _error, _success;

  static const _positions = [
    (0, 'Center',       Icons.center_focus_strong),
    (1, 'Top Left',     Icons.north_west),
    (2, 'Top Right',    Icons.north_east),
    (3, 'Bottom Left',  Icons.south_west),
    (4, 'Bottom Right', Icons.south_east),
  ];

  @override
  void dispose() { _textCtrl.dispose(); super.dispose(); }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage();
    if (picked.isEmpty) return;
    setState(() {
      _images.addAll(picked.map((f) => f.path));
      _zipPath = null; _results.clear(); _processed = 0;
    });
  }

  Future<void> _process() async {
    if (_images.isEmpty) { setState(() => _error = 'Add at least one image.'); return; }
    if (_textCtrl.text.trim().isEmpty) { setState(() => _error = 'Enter watermark text.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _results.clear(); _processed = 0; _zipPath = null; });
    final sw = Stopwatch()..start();
    for (final img in _images) {
      try {
        final out = await AdvancedImageService.instance.applyWatermark(
          img, text: _textCtrl.text.trim(), opacity: _opacity, position: _position,
        );
        setState(() { _results.add(out); _processed++; });
      } catch (_) { setState(() => _processed++); }
    }
    // ZIP
    try {
      final tmpDir = await getTemporaryDirectory();
      _zipPath = p.join(tmpDir.path, 'csc_wm_${DateTime.now().millisecondsSinceEpoch}.zip');
      final enc = ZipFileEncoder();
      enc.create(_zipPath!);
      for (final r in _results) { enc.addFile(File(r)); }
      enc.close();
    } catch (_) {}
    sw.stop();
    await DatabaseService.instance.addProcessingHistory(
      toolId: 'bulk-wm', toolName: 'Bulk Watermark', operation: 'bulk_watermark',
      processingTimeMs: sw.elapsedMilliseconds, outputFile: _zipPath,
    );
    setState(() {
      _processing = false;
      _success = '${_results.length}/${_images.length} watermarked${_zipPath != null ? ' · ZIP ready' : ''}';
    });
  }

  void _reset() => setState(() {
    _images.clear(); _results.clear(); _zipPath = null;
    _processed = 0; _error = null; _success = null;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final progress = _images.isEmpty ? 0.0 : _processed / _images.length;

    return ToolScaffold(
      title: 'Bulk Watermark',
      processLabel: 'Apply to ${_images.length} Images',
      onProcess: _process,
      onDownload: _zipPath != null
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('ZIP: $_zipPath'), backgroundColor: const Color(0xFF10B981)))
          : null,
      onReset: _reset,
      processing: _processing,
      hasResult: _zipPath != null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        // Pick images
        GestureDetector(
          onTap: _processing ? null : _pickImages,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: c.muted, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border, style: BorderStyle.solid),
            ),
            child: Column(children: [
              Icon(Icons.add_photo_alternate_outlined, size: 32, color: c.primary),
              const SizedBox(height: 6),
              Text('Add Images', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.primary)),
              Text('${_images.length} selected',
                  style: TextStyle(fontSize: 11, color: c.mutedFg)),
            ]),
          ),
        ),
        const SizedBox(height: 16),

        // Text watermark config
        Text('Watermark Text', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        TextField(
          controller: _textCtrl,
          style: TextStyle(color: c.foreground, fontSize: 14),
          decoration: InputDecoration(
            hintText: '© Your Name / CSC Toolkit',
            hintStyle: TextStyle(color: c.mutedFg),
            filled: true, fillColor: c.muted,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            prefixIcon: Icon(Icons.text_fields, color: c.mutedFg, size: 18),
          ),
        ),
        const SizedBox(height: 16),

        // Opacity
        Row(children: [
          Text('Opacity', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const Spacer(),
          Text('${(_opacity * 100).round()}%',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.primary)),
        ]),
        SliderTheme(
          data: SliderThemeData(trackHeight: 4, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10), activeTrackColor: c.primary,
              inactiveTrackColor: c.border, thumbColor: c.primary),
          child: Slider(min: 0.1, max: 1, divisions: 18, value: _opacity,
              onChanged: (v) => setState(() => _opacity = v)),
        ),
        const SizedBox(height: 8),

        // Rotation
        Row(children: [
          Text('Rotation', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const Spacer(),
          Text('${_rotation.round()}°',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.primary)),
        ]),
        SliderTheme(
          data: SliderThemeData(trackHeight: 4, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10), activeTrackColor: c.primary,
              inactiveTrackColor: c.border, thumbColor: c.primary),
          child: Slider(min: -90, max: 90, divisions: 36, value: _rotation,
              onChanged: (v) => setState(() => _rotation = v)),
        ),
        const SizedBox(height: 8),

        // Position grid
        Text('Position', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        _PositionGrid(selected: _position, onSelect: (i) => setState(() => _position = i), c: c),
        const SizedBox(height: 16),

        // Progress
        if (_processing || _processed > 0) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress, minHeight: 8,
              backgroundColor: c.border,
              valueColor: const AlwaysStoppedAnimation(Color(0xFFF97316)),
            ),
          ),
          const SizedBox(height: 6),
          Text('$_processed / ${_images.length} processed',
              style: TextStyle(fontSize: 12, color: c.mutedFg)),
          const SizedBox(height: 12),
        ],

        // Thumbnails
        if (_results.isNotEmpty) ...[
          Text('Watermarked Results (${_results.length})',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          SizedBox(
            height: 80,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _results.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(File(_results[i]), width: 80, height: 80, fit: BoxFit.cover),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PositionGrid extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  final dynamic c;
  static const _pos = [
    (1, 'TL', Icons.north_west),
    (2, 'TR', Icons.north_east),
    (0, 'C',  Icons.center_focus_strong),
    (3, 'BL', Icons.south_west),
    (4, 'BR', Icons.south_east),
  ];
  const _PositionGrid({required this.selected, required this.onSelect, required this.c});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.muted, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border)),
      child: GridView.count(
        crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 6, mainAxisSpacing: 6, childAspectRatio: 2,
        children: [
          _posBtn(1, Icons.north_west, 'Top Left'),
          _posBtn(2, Icons.north_east, 'Top Right'),
          const SizedBox(),
          _posBtn(0, Icons.center_focus_strong, 'Center'),
          const SizedBox(),
          const SizedBox(),
          _posBtn(3, Icons.south_west, 'Bot Left'),
          _posBtn(4, Icons.south_east, 'Bot Right'),
          const SizedBox(),
        ],
      ),
    );
  }

  Widget _posBtn(int idx, IconData icon, String label) {
    final sel = selected == idx;
    return GestureDetector(
      onTap: () => onSelect(idx),
      child: Container(
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFF97316).withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: sel ? const Color(0xFFF97316) : Colors.transparent, width: 1.5),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: sel ? const Color(0xFFF97316) : c.mutedFg),
        ]),
      ),
    );
  }
}
