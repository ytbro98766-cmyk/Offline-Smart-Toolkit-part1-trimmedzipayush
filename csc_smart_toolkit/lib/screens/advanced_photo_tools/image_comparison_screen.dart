import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/tool_scaffold.dart';

class ImageComparisonScreen extends StatefulWidget {
  const ImageComparisonScreen({super.key});
  @override
  State<ImageComparisonScreen> createState() => _ImageComparisonScreenState();
}

class _ImageComparisonScreenState extends State<ImageComparisonScreen> {
  String? _beforePath, _afterPath;
  double _split = 0.5;
  bool _fullscreen = false;
  double _zoom = 1.0;
  final TransformationController _transformCtrl = TransformationController();

  @override
  void dispose() { _transformCtrl.dispose(); super.dispose(); }

  Future<void> _pickImage(bool isBefore) async {
    final picker = ImagePicker();
    final f = await picker.pickImage(source: ImageSource.gallery);
    if (f == null) return;
    setState(() {
      if (isBefore) _beforePath = f.path;
      else _afterPath = f.path;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final hasImages = _beforePath != null && _afterPath != null;

    if (_fullscreen && hasImages) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
            onPressed: () => setState(() => _fullscreen = false),
          ),
          title: const Text('Comparison', style: TextStyle(color: Colors.white)),
          actions: [
            IconButton(
              icon: const Icon(Icons.fullscreen_exit, color: Colors.white),
              onPressed: () => setState(() => _fullscreen = false),
            ),
          ],
        ),
        body: _ComparisonSlider(
          before: _beforePath!, after: _afterPath!,
          split: _split, onSplitChange: (v) => setState(() => _split = v),
          height: MediaQuery.of(context).size.height - 100,
        ),
      );
    }

    return ToolScaffold(
      title: 'Image Comparison',
      onReset: () => setState(() {
        _beforePath = _afterPath = null; _split = 0.5; _zoom = 1.0;
        _transformCtrl.value = Matrix4.identity();
      }),
      children: [
        // Image pickers row
        Row(children: [
          Expanded(child: _ImagePicker(
            label: 'Before',
            path: _beforePath,
            color: const Color(0xFF3B82F6),
            onPick: () => _pickImage(true),
            c: c,
          )),
          const SizedBox(width: 10),
          Expanded(child: _ImagePicker(
            label: 'After',
            path: _afterPath,
            color: const Color(0xFF10B981),
            onPick: () => _pickImage(false),
            c: c,
          )),
        ]),
        const SizedBox(height: 16),

        // Comparison view
        if (hasImages) ...[
          Row(children: [
            Text('Comparison View', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const Spacer(),
            IconButton(
              icon: Icon(Icons.fullscreen, color: c.primary),
              onPressed: () => setState(() => _fullscreen = true),
              tooltip: 'Fullscreen',
            ),
          ]),
          const SizedBox(height: 8),
          _ComparisonSlider(
            before: _beforePath!, after: _afterPath!,
            split: _split, onSplitChange: (v) => setState(() => _split = v),
            height: 300,
          ),
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.swipe, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text('Drag divider to compare · Pinch to zoom',
                style: TextStyle(fontSize: 11, color: c.mutedFg)),
          ]),

          // Zoom slider
          const SizedBox(height: 16),
          Row(children: [
            Icon(Icons.zoom_out, size: 18, color: c.mutedFg),
            Expanded(
              child: Slider(
                min: 1, max: 4, value: _zoom,
                onChanged: (v) {
                  setState(() => _zoom = v);
                  final s = v;
                  _transformCtrl.value = Matrix4.identity()..scale(s, s);
                },
                activeColor: c.primary,
              ),
            ),
            Icon(Icons.zoom_in, size: 18, color: c.mutedFg),
          ]),

          // Separate side-by-side
          const SizedBox(height: 16),
          Text('Side by Side', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          InteractiveViewer(
            transformationController: _transformCtrl,
            maxScale: 4, minScale: 1,
            child: Row(children: [
              Expanded(child: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Before', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(File(_beforePath!), fit: BoxFit.cover, width: double.infinity, height: 160),
                ),
              ])),
              const SizedBox(width: 8),
              Expanded(child: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('After', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(File(_afterPath!), fit: BoxFit.cover, width: double.infinity, height: 160),
                ),
              ])),
            ]),
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: c.muted, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
            child: Column(children: [
              Icon(Icons.compare, size: 48, color: c.mutedFg),
              const SizedBox(height: 10),
              Text('Select two images to compare', style: TextStyle(fontSize: 14, color: c.mutedFg)),
              const SizedBox(height: 4),
              Text('Drag the divider slider to reveal before/after', style: TextStyle(fontSize: 11, color: c.mutedFg)),
            ]),
          ),
        ],
      ],
    );
  }
}

class _ImagePicker extends StatelessWidget {
  final String label;
  final String? path;
  final Color color;
  final VoidCallback onPick;
  final dynamic c;
  const _ImagePicker({required this.label, this.path, required this.color, required this.onPick, required this.c});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onPick,
    child: Container(
      height: 120,
      decoration: BoxDecoration(
        color: path != null ? null : c.muted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: path != null ? color : c.border, width: path != null ? 2 : 1),
        image: path != null ? DecorationImage(image: FileImage(File(path!)), fit: BoxFit.cover) : null,
      ),
      child: path == null
          ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.add_photo_alternate_outlined, size: 28, color: color),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
              Text('Tap to select', style: TextStyle(fontSize: 10, color: c.mutedFg)),
            ])
          : Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                margin: const EdgeInsets.all(6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
                child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
    ),
  );
}

class _ComparisonSlider extends StatelessWidget {
  final String before, after;
  final double split, height;
  final ValueChanged<double> onSplitChange;
  const _ComparisonSlider({required this.before, required this.after,
      required this.split, required this.onSplitChange, required this.height});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onHorizontalDragUpdate: (d) {
      final w = context.size?.width ?? 300;
      onSplitChange((split + d.delta.dx / w).clamp(0.05, 0.95));
    },
    child: SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(children: [
          Positioned.fill(child: Image.file(File(after), fit: BoxFit.cover)),
          ClipRect(
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: split,
              child: SizedBox(width: double.infinity, height: height,
                  child: Image.file(File(before), fit: BoxFit.cover)),
            ),
          ),
          // Divider
          Positioned.fill(
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: split,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: 2, color: Colors.white,
                  child: Center(
                    child: Container(
                      width: 30, height: 30,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)],
                      ),
                      child: const Icon(Icons.drag_indicator, size: 18, color: Colors.black54),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Labels
          const Positioned(left: 10, top: 10,
              child: _FloatLabel('Before', Color(0xFF3B82F6))),
          const Positioned(right: 10, top: 10,
              child: _FloatLabel('After', Color(0xFF10B981))),
        ]),
      ),
    ),
  );
}

class _FloatLabel extends StatelessWidget {
  final String text;
  final Color color;
  const _FloatLabel(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
  );
}
