import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/advanced_image_service.dart';
import '../../widgets/tool_scaffold.dart';

class DuplicateImageScreen extends StatefulWidget {
  const DuplicateImageScreen({super.key});
  @override
  State<DuplicateImageScreen> createState() => _DuplicateImageScreenState();
}

class _DuplicateImageScreenState extends State<DuplicateImageScreen> {
  final List<String> _images = [];
  List<List<String>> _groups = [];
  final Set<String> _toDelete = {};
  bool _scanning = false;
  bool _scanned = false;
  String? _error;
  int _totalSaved = 0;

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage();
    if (picked.isEmpty) return;
    setState(() {
      _images.addAll(picked.map((f) => f.path));
      _groups.clear(); _toDelete.clear(); _scanned = false; _totalSaved = 0;
    });
  }

  Future<void> _scan() async {
    if (_images.length < 2) { setState(() => _error = 'Select at least 2 images to scan.'); return; }
    setState(() { _scanning = true; _error = null; _groups.clear(); _toDelete.clear(); _scanned = false; });
    try {
      final groups = await AdvancedImageService.instance.findDuplicates(_images);
      setState(() { _groups = groups; _scanned = true; });
      if (groups.isEmpty) setState(() => _error = 'No duplicate images found.');
    } catch (e) {
      setState(() => _error = 'Scan failed: $e');
    } finally {
      setState(() => _scanning = false);
    }
  }

  void _confirmDelete() {
    if (_toDelete.isEmpty) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Selected?'),
        content: Text('Delete ${_toDelete.length} image(s)? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () { Navigator.pop(context); _deleteSelected(); },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSelected() async {
    if (_toDelete.isEmpty) return;
    int saved = 0;
    for (final path in _toDelete) {
      try {
        final f = File(path);
        final size = (await f.stat()).size;
        await f.delete();
        saved += size;
        _images.remove(path);
      } catch (_) {}
    }
    setState(() {
      _totalSaved += saved;
      _toDelete.clear();
      _groups.clear();
      _scanned = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Deleted! Freed ${(saved / 1024).toStringAsFixed(0)} KB'),
        backgroundColor: const Color(0xFF10B981),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Duplicate Image Finder',
      processLabel: 'Scan for Duplicates',
      onProcess: _scan,
      onDownload: _toDelete.isNotEmpty ? _confirmDelete : null,
      onReset: () => setState(() {
        _images.clear(); _groups.clear(); _toDelete.clear();
        _scanned = false; _error = null; _totalSaved = 0;
      }),
      processing: _scanning,
      hasResult: _toDelete.isNotEmpty,
      errorMessage: _error,
      processLabel: 'Scan for Duplicates',
      children: [
        // Add images
        GestureDetector(
          onTap: _scanning ? null : _pickImages,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: c.muted, borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border),
            ),
            child: Column(children: [
              Icon(Icons.photo_library_outlined, size: 32, color: c.primary),
              const SizedBox(height: 6),
              Text('Select Images to Scan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.primary)),
              Text('${_images.length} images added · Min 2 required',
                  style: TextStyle(fontSize: 11, color: c.mutedFg)),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // Stats bar
        if (_totalSaved > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF10B981).withOpacity(0.25)),
            ),
            child: Row(children: [
              const Icon(Icons.savings, size: 18, color: Color(0xFF10B981)),
              const SizedBox(width: 8),
              Text('Storage freed: ${(_totalSaved / 1024).toStringAsFixed(0)} KB',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF10B981), fontWeight: FontWeight.w600)),
            ]),
          ),

        // Info box
        if (!_scanned && _images.isEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.muted, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
            child: Column(children: [
              Icon(Icons.content_copy, size: 48, color: c.mutedFg),
              const SizedBox(height: 10),
              Text('Add multiple images, then tap "Scan for Duplicates".',
                  style: TextStyle(fontSize: 13, color: c.mutedFg), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text('Uses perceptual hashing to detect similar images.',
                  style: TextStyle(fontSize: 11, color: c.mutedFg), textAlign: TextAlign.center),
            ]),
          ),

        // Selected images grid
        if (_images.isNotEmpty && !_scanned) ...[
          const SizedBox(height: 8),
          Text('${_images.length} Images Selected',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, crossAxisSpacing: 6, mainAxisSpacing: 6),
            itemCount: _images.length,
            itemBuilder: (_, i) => Stack(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(File(_images[i]), fit: BoxFit.cover, width: double.infinity, height: double.infinity),
              ),
              Positioned(top: 2, right: 2,
                child: GestureDetector(
                  onTap: () => setState(() => _images.removeAt(i)),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    child: const Icon(Icons.close, size: 10, color: Colors.white),
                  ),
                ),
              ),
            ]),
          ),
        ],

        // Duplicate groups
        if (_scanned && _groups.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFEF4444).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: Text('${_groups.length} duplicate group(s) found',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFEF4444))),
            ),
            const Spacer(),
            if (_toDelete.isNotEmpty)
              GestureDetector(
                onTap: () => setState(() => _toDelete.clear()),
                child: Text('Deselect all', style: TextStyle(fontSize: 11, color: c.primary)),
              ),
          ]),
          const SizedBox(height: 10),
          ..._groups.asMap().entries.map((g) => _DuplicateGroup(
            groupIndex: g.key,
            paths: g.value,
            toDelete: _toDelete,
            onToggle: (path) => setState(() {
              if (_toDelete.contains(path)) _toDelete.remove(path);
              else _toDelete.add(path);
            }),
            c: c,
          )),
        ],
      ],
    );
  }
}

class _DuplicateGroup extends StatelessWidget {
  final int groupIndex;
  final List<String> paths;
  final Set<String> toDelete;
  final ValueChanged<String> onToggle;
  final dynamic c;
  const _DuplicateGroup({required this.groupIndex, required this.paths,
      required this.toDelete, required this.onToggle, required this.c});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Group ${groupIndex + 1} — ${paths.length} similar',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.foreground)),
      const SizedBox(height: 8),
      SizedBox(
        height: 100,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: paths.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final sel = toDelete.contains(paths[i]);
            return GestureDetector(
              onTap: () => i > 0 ? onToggle(paths[i]) : null,
              child: Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(File(paths[i]), width: 100, height: 100, fit: BoxFit.cover,
                      color: sel ? Colors.red.withOpacity(0.4) : null,
                      colorBlendMode: sel ? BlendMode.srcOver : null),
                ),
                if (i == 0)
                  Positioned(bottom: 4, left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFF10B981), borderRadius: BorderRadius.circular(4)),
                      child: const Text('Keep', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                    ),
                  ),
                if (sel)
                  const Positioned(top: 4, right: 4,
                    child: Icon(Icons.delete, size: 20, color: Colors.white)),
                if (i > 0 && !sel)
                  Positioned(top: 4, right: 4,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(4)),
                      child: const Icon(Icons.delete_outline, size: 14, color: Colors.white),
                    ),
                  ),
              ]),
            );
          },
        ),
      ),
      const SizedBox(height: 6),
      Text('Tap image to mark for deletion. First image is kept automatically.',
          style: TextStyle(fontSize: 10, color: c.mutedFg)),
    ]),
  );
}
