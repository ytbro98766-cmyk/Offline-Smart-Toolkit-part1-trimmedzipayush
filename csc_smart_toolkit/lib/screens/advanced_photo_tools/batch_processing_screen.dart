import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../providers/theme_provider.dart';
import '../../services/image_processing_service.dart';
import '../../services/advanced_image_service.dart';
import '../../services/database_service.dart';
import '../../widgets/tool_scaffold.dart';

enum _Op { resize, compress, convert, watermark }

class _QueueItem {
  final String path;
  String status;  // pending / processing / done / failed
  String? outputPath;
  _QueueItem(this.path) : status = 'pending';
  String get name => p.basename(path);
}

class BatchProcessingScreen extends StatefulWidget {
  const BatchProcessingScreen({super.key});
  @override
  State<BatchProcessingScreen> createState() => _BatchProcessingScreenState();
}

class _BatchProcessingScreenState extends State<BatchProcessingScreen> {
  final List<_QueueItem> _queue = [];
  bool _processing = false;
  int _done = 0, _failed = 0;
  String? _zipPath, _error, _success;
  String _prefix = 'csc_output';
  _Op _selectedOp = _Op.compress;
  int _quality = 80, _width = 800;
  String _format = 'jpg';
  String _watermarkText = 'CSC Toolkit';

  static const _ops = [
    ('Resize',     _Op.resize,    Icons.photo_size_select_large),
    ('Compress',   _Op.compress,  Icons.compress),
    ('Convert',    _Op.convert,   Icons.transform),
    ('Watermark',  _Op.watermark, Icons.branding_watermark),
  ];

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage();
    if (picked.isEmpty) return;
    setState(() {
      for (final f in picked) {
        _queue.add(_QueueItem(f.path));
      }
      _zipPath = null; _done = 0; _failed = 0;
    });
  }

  void _removeItem(int i) => setState(() => _queue.removeAt(i));
  void _clearQueue() => setState(() { _queue.clear(); _zipPath = null; _done = 0; _failed = 0; });

  Future<void> _process() async {
    if (_queue.isEmpty) { setState(() => _error = 'Add at least one image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _done = 0; _failed = 0; _zipPath = null; });

    final sw = Stopwatch()..start();
    for (final item in _queue) {
      setState(() => item.status = 'processing');
      try {
        String out;
        switch (_selectedOp) {
          case _Op.resize:
            out = await ImageProcessingService.instance.resize(item.path, _width, _width, maintainRatio: true) ?? item.path;
          case _Op.compress:
            out = await ImageProcessingService.instance.compress(item.path, _quality) ?? item.path;
          case _Op.convert:
            out = await ImageProcessingService.instance.convertFormat(item.path, _format) ?? item.path;
          case _Op.watermark:
            out = await AdvancedImageService.instance.applyWatermark(item.path, text: _watermarkText);
        }
        // Rename with prefix
        final dir = Directory(out).parent;
        final ext = p.extension(out);
        final renamed = p.join(dir.path, '${_prefix}_${_done + 1}$ext');
        await File(out).rename(renamed);
        setState(() { item.status = 'done'; item.outputPath = renamed; _done++; });
      } catch (_) {
        setState(() { item.status = 'failed'; _failed++; });
      }
    }

    // Build ZIP
    if (_done > 0) {
      try {
        final tmpDir = await getTemporaryDirectory();
        _zipPath = p.join(tmpDir.path, 'csc_batch_${DateTime.now().millisecondsSinceEpoch}.zip');
        final encoder = ZipFileEncoder();
        encoder.create(_zipPath!);
        for (final item in _queue.where((i) => i.outputPath != null)) {
          encoder.addFile(File(item.outputPath!));
        }
        encoder.close();
      } catch (_) {}
    }

    sw.stop();
    await DatabaseService.instance.addProcessingHistory(
      toolId: 'batch-proc', toolName: 'Batch Processing',
      operation: _selectedOp.name, processingTimeMs: sw.elapsedMilliseconds,
      outputFile: _zipPath, status: _failed == 0 ? 'completed' : 'partial',
    );
    setState(() {
      _processing = false;
      _success = '$_done processed • $_failed failed${_zipPath != null ? ' • ZIP ready' : ''}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final total = _queue.length;
    final progress = total == 0 ? 0.0 : (_done + _failed) / total;

    return ToolScaffold(
      title: 'Batch Processing',
      processLabel: 'Process All (${_queue.length})',
      onProcess: _process,
      onDownload: _zipPath != null
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('ZIP: $_zipPath'), backgroundColor: const Color(0xFF10B981)))
          : null,
      onReset: _clearQueue,
      processing: _processing,
      hasResult: _zipPath != null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        // Add images button
        GestureDetector(
          onTap: _processing ? null : _pickImages,
          child: Container(
            height: 80,
            decoration: BoxDecoration(
              color: c.muted,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border, style: BorderStyle.solid),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.add_photo_alternate_outlined, size: 28, color: c.primary),
              const SizedBox(width: 10),
              Text('Add Images (${_queue.length} selected)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.primary)),
            ]),
          ),
        ),
        const SizedBox(height: 16),

        // Operation selector
        Text('Operation', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: _ops.map((op) {
          final sel = _selectedOp == op.$2;
          return ChoiceChip(
            avatar: Icon(op.$3, size: 16, color: sel ? Colors.white : c.mutedFg),
            label: Text(op.$1),
            selected: sel,
            onSelected: (_) => setState(() => _selectedOp = op.$2),
            selectedColor: c.primary,
            labelStyle: TextStyle(color: sel ? Colors.white : c.foreground, fontSize: 12),
          );
        }).toList()),
        const SizedBox(height: 12),

        // Op-specific settings
        _OperationSettings(op: _selectedOp, c: c,
            quality: _quality, onQuality: (v) => setState(() => _quality = v),
            width: _width,   onWidth:   (v) => setState(() => _width = v),
            format: _format, onFormat:  (v) => setState(() => _format = v),
            watermark: _watermarkText, onWatermark: (v) => setState(() => _watermarkText = v),
            prefix: _prefix, onPrefix: (v) => setState(() => _prefix = v)),

        // Progress
        if (_processing || _done + _failed > 0) ...[
          const SizedBox(height: 16),
          Row(children: [
            Text('$_done done • $_failed failed',
                style: TextStyle(fontSize: 12, color: c.mutedFg)),
            const Spacer(),
            Text('${(progress * 100).round()}%',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.primary)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress, minHeight: 8,
              backgroundColor: c.border,
              valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Queue list
        if (_queue.isNotEmpty) ...[
          Text('Queue (${_queue.length} images)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          ..._queue.asMap().entries.map((e) => _QueueTile(
            item: e.value, index: e.key, c: c,
            onRemove: _processing ? null : () => _removeItem(e.key),
          )),
        ],
      ],
    );
  }
}

class _QueueTile extends StatelessWidget {
  final _QueueItem item;
  final int index;
  final dynamic c;
  final VoidCallback? onRemove;
  const _QueueTile({required this.item, required this.index, required this.c, this.onRemove});

  Color get _statusColor => switch (item.status) {
    'done'       => const Color(0xFF10B981),
    'failed'     => const Color(0xFFEF4444),
    'processing' => const Color(0xFF3B82F6),
    _            => const Color(0xFF94A3B8),
  };

  IconData get _statusIcon => switch (item.status) {
    'done'       => Icons.check_circle,
    'failed'     => Icons.error,
    'processing' => Icons.hourglass_top,
    _            => Icons.schedule,
  };

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: c.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: c.border),
    ),
    child: Row(children: [
      Icon(_statusIcon, size: 18, color: _statusColor),
      const SizedBox(width: 10),
      Expanded(
        child: Text(item.name,
            style: TextStyle(fontSize: 12, color: c.foreground),
            overflow: TextOverflow.ellipsis),
      ),
      if (onRemove != null)
        GestureDetector(
          onTap: onRemove,
          child: Icon(Icons.close, size: 16, color: c.mutedFg),
        ),
    ]),
  );
}

class _OperationSettings extends StatelessWidget {
  final _Op op;
  final dynamic c;
  final int quality, width;
  final String format, watermark, prefix;
  final ValueChanged<int> onQuality, onWidth;
  final ValueChanged<String> onFormat, onWatermark, onPrefix;
  const _OperationSettings({
    required this.op, required this.c,
    required this.quality, required this.onQuality,
    required this.width,   required this.onWidth,
    required this.format,  required this.onFormat,
    required this.watermark, required this.onWatermark,
    required this.prefix,  required this.onPrefix,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Rename prefix always shown
      Text('Output Prefix', style: TextStyle(fontSize: 12, color: c.foreground, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      _Field(value: prefix, hint: 'e.g. csc_output', onChanged: onPrefix, c: c),
      const SizedBox(height: 12),
      if (op == _Op.resize) ...[
        Text('Target Width (px)', style: TextStyle(fontSize: 12, color: c.foreground, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        _Field(value: '$width', hint: '800', keyboardType: TextInputType.number,
            onChanged: (v) { final n = int.tryParse(v); if (n != null) onWidth(n); }, c: c),
      ],
      if (op == _Op.compress) ...[
        Row(children: [
          Text('Quality', style: TextStyle(fontSize: 12, color: c.foreground, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text('$quality%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.primary)),
        ]),
        Slider(
          min: 10, max: 100, divisions: 9, value: quality.toDouble(),
          onChanged: (v) => onQuality(v.round()),
          activeColor: c.primary,
        ),
      ],
      if (op == _Op.convert) ...[
        Text('Output Format', style: TextStyle(fontSize: 12, color: c.foreground, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: ['jpg', 'png', 'webp'].map((f) {
          final sel = format == f;
          return ChoiceChip(
            label: Text(f.toUpperCase()),
            selected: sel,
            onSelected: (_) => onFormat(f),
            selectedColor: c.primary,
            labelStyle: TextStyle(color: sel ? Colors.white : c.foreground, fontSize: 12),
          );
        }).toList()),
      ],
      if (op == _Op.watermark) ...[
        Text('Watermark Text', style: TextStyle(fontSize: 12, color: c.foreground, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        _Field(value: watermark, hint: 'e.g. © CSC Toolkit', onChanged: onWatermark, c: c),
      ],
    ]);
  }
}

class _Field extends StatelessWidget {
  final String value, hint;
  final ValueChanged<String> onChanged;
  final dynamic c;
  final TextInputType keyboardType;
  const _Field({required this.value, required this.hint, required this.onChanged, required this.c,
      this.keyboardType = TextInputType.text});
  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: value,
    onChanged: onChanged,
    keyboardType: keyboardType,
    style: TextStyle(color: c.foreground, fontSize: 13),
    decoration: InputDecoration(
      hintText: hint, hintStyle: TextStyle(color: c.mutedFg, fontSize: 13),
      filled: true, fillColor: c.muted,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
  );
}
