import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';

/// Drag-to-reveal before/after comparison widget.
/// Can be embedded inline or shown fullscreen.
class BeforeAfterViewer extends StatefulWidget {
  final String beforePath;
  final String afterPath;
  final String beforeLabel;
  final String afterLabel;
  final double height;
  final bool showFullscreenButton;
  final bool aiEnhanced;     // shows AI badge on after side

  const BeforeAfterViewer({
    super.key,
    required this.beforePath,
    required this.afterPath,
    this.beforeLabel = 'Original',
    this.afterLabel  = 'Processed',
    this.height      = 280,
    this.showFullscreenButton = true,
    this.aiEnhanced  = false,
  });

  @override
  State<BeforeAfterViewer> createState() => _BeforeAfterViewerState();
}

class _BeforeAfterViewerState extends State<BeforeAfterViewer>
    with SingleTickerProviderStateMixin {
  double _split = 0.5;
  bool _dragging = false;
  late AnimationController _hint;
  late Animation<double> _hintAnim;

  @override
  void initState() {
    super.initState();
    // Animate the divider back and forth on first show to hint at interaction
    _hint = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _hintAnim = Tween<double>(begin: 0.5, end: 0.35)
        .chain(CurveTween(curve: Curves.easeInOut))
        .animate(_hint);
    _hintAnim.addListener(() => setState(() => _split = _hintAnim.value));
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _hint.forward().then((_) => _hint.reverse());
    });
  }

  @override
  void dispose() { _hint.dispose(); super.dispose(); }

  void _onFullscreen() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _FullscreenViewer(
        beforePath: widget.beforePath,
        afterPath:  widget.afterPath,
        beforeLabel: widget.beforeLabel,
        afterLabel:  widget.afterLabel,
        aiEnhanced: widget.aiEnhanced,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Header
      Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            const Icon(Icons.compare, size: 14, color: Color(0xFF10B981)),
            const SizedBox(width: 5),
            Text('Before / After',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF10B981))),
          ]),
        ),
        if (widget.aiEnhanced) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(children: [
              Icon(Icons.smart_toy, size: 12, color: Color(0xFF8B5CF6)),
              SizedBox(width: 4),
              Text('AI Enhanced', style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF8B5CF6))),
            ]),
          ),
        ],
        const Spacer(),
        if (widget.showFullscreenButton)
          IconButton(
            icon: Icon(Icons.fullscreen, size: 22, color: c.mutedFg),
            onPressed: _onFullscreen,
            tooltip: 'Fullscreen',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
      ]),
      const SizedBox(height: 8),

      // Comparison widget
      SizedBox(
        height: widget.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: LayoutBuilder(builder: (ctx, constraints) {
            final totalW = constraints.maxWidth;
            return GestureDetector(
              onHorizontalDragStart: (_) => setState(() => _dragging = true),
              onHorizontalDragEnd:   (_) => setState(() => _dragging = false),
              onHorizontalDragUpdate: (d) {
                if (_hint.isAnimating) _hint.stop();
                setState(() => _split = (_split + d.delta.dx / totalW).clamp(0.05, 0.95));
              },
              onTapDown: (d) {
                if (_hint.isAnimating) _hint.stop();
                setState(() => _split = (d.localPosition.dx / totalW).clamp(0.05, 0.95));
              },
              child: Stack(children: [
                // After (full width behind)
                Positioned.fill(
                  child: Image.file(File(widget.afterPath), fit: BoxFit.cover),
                ),
                // Before (clipped to split)
                Positioned.fill(
                  child: ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: _split,
                      child: SizedBox(
                        width: totalW,
                        child: Image.file(File(widget.beforePath), fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),
                // Divider line + handle
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _split,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _Divider(dragging: _dragging),
                    ),
                  ),
                ),
                // Before label
                Positioned(left: 10, top: 10,
                    child: _FloatTag(widget.beforeLabel, const Color(0xFF1E293B))),
                // After label
                Positioned(right: 10, top: 10,
                    child: _FloatTag(
                        widget.afterLabel,
                        widget.aiEnhanced ? const Color(0xFF8B5CF6) : const Color(0xFF10B981))),
                // Hint text
                const Positioned(
                  bottom: 10, left: 0, right: 0,
                  child: Center(
                    child: Text('← drag to compare →',
                        style: TextStyle(color: Colors.white60, fontSize: 11)),
                  ),
                ),
              ]),
            );
          }),
        ),
      ),
    ]);
  }
}

class _Divider extends StatelessWidget {
  final bool dragging;
  const _Divider({required this.dragging});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 36,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Expanded(child: Center(
        child: Container(width: 2.5, color: Colors.white),
      )),
      AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: dragging ? 36 : 30,
        height: dragging ? 36 : 30,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 8)],
        ),
        child: const Icon(Icons.drag_indicator, size: 18, color: Colors.black54),
      ),
      Expanded(child: Center(
        child: Container(width: 2.5, color: Colors.white),
      )),
    ]),
  );
}

class _FloatTag extends StatelessWidget {
  final String text;
  final Color color;
  const _FloatTag(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.85),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(text, style: const TextStyle(
        color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
  );
}

// ── Fullscreen viewer ─────────────────────────────────────────────────────────

class _FullscreenViewer extends StatefulWidget {
  final String beforePath, afterPath, beforeLabel, afterLabel;
  final bool aiEnhanced;
  const _FullscreenViewer({
    required this.beforePath,
    required this.afterPath,
    required this.beforeLabel,
    required this.afterLabel,
    required this.aiEnhanced,
  });
  @override
  State<_FullscreenViewer> createState() => _FullscreenViewerState();
}

class _FullscreenViewerState extends State<_FullscreenViewer> {
  double _split = 0.5;
  bool _showBefore = true;  // alternate tap-to-flip mode
  bool _compareMode = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.aiEnhanced
            ? '${widget.beforeLabel} vs AI Enhanced'
            : '${widget.beforeLabel} vs ${widget.afterLabel}'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _compareMode = !_compareMode),
            child: Text(_compareMode ? 'Flip View' : 'Compare',
                style: const TextStyle(color: Colors.white70)),
          ),
        ],
      ),
      body: _compareMode
          ? GestureDetector(
              onHorizontalDragUpdate: (d) {
                final w = MediaQuery.of(context).size.width;
                setState(() => _split = (_split + d.delta.dx / w).clamp(0.05, 0.95));
              },
              child: Stack(children: [
                Positioned.fill(child: Image.file(File(widget.afterPath), fit: BoxFit.contain)),
                Positioned.fill(
                  child: ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: _split,
                      child: SizedBox(
                        width: MediaQuery.of(context).size.width,
                        child: Image.file(File(widget.beforePath), fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _split,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _Divider(dragging: false),
                    ),
                  ),
                ),
                Positioned(left: 16, top: 16,
                    child: _FloatTag(widget.beforeLabel, Colors.black54)),
                Positioned(right: 16, top: 16,
                    child: _FloatTag(widget.afterLabel,
                        widget.aiEnhanced ? const Color(0xFF8B5CF6) : Colors.green)),
              ]),
            )
          : InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: GestureDetector(
                  onTap: () => setState(() => _showBefore = !_showBefore),
                  child: Image.file(
                    File(_showBefore ? widget.beforePath : widget.afterPath),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
    );
  }
}
