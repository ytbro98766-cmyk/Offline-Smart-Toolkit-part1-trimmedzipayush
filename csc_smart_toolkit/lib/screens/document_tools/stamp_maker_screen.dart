import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../providers/theme_provider.dart';
import '../../providers/app_provider.dart';
import '../../models/recent_file_model.dart';
import '../../utils/app_colors.dart';

class StampMakerScreen extends StatefulWidget {
  const StampMakerScreen({super.key});
  @override
  State<StampMakerScreen> createState() => _State();
}

class _State extends State<StampMakerScreen> {
  final _previewKey = GlobalKey();
  final _line1Ctrl  = TextEditingController(text: 'COMPANY NAME');
  final _line2Ctrl  = TextEditingController(text: 'Address Line 1, City');
  final _line3Ctrl  = TextEditingController(text: 'Ph: 9999999999');

  String _shape       = 'round';   // round | square
  Color  _inkColor    = const Color(0xFF1D4ED8);
  double _borderWidth = 6;
  bool   _processing  = false;
  String? _result;

  static const _presetColors = [
    Color(0xFF1D4ED8), // Blue
    Color(0xFF7C3AED), // Purple
    Color(0xFFDC2626), // Red
    Color(0xFF059669), // Green
    Color(0xFF0F172A), // Black
    Color(0xFFB45309), // Brown
    Color(0xFF0891B2), // Cyan
  ];

  @override
  void dispose() {
    _line1Ctrl.dispose(); _line2Ctrl.dispose(); _line3Ctrl.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    setState(() { _processing = true; _result = null; });
    try {
      await Future.delayed(const Duration(milliseconds: 80)); // let UI settle
      final boundary = _previewKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 4.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      final dir  = await getTemporaryDirectory();
      final path = p.join(dir.path, 'stamp_${DateTime.now().millisecondsSinceEpoch}.png');
      await File(path).writeAsBytes(bytes);
      setState(() => _result = path);
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(path),
            toolUsed: 'Stamp Maker',
            date: DateTime.now().toIso8601String().split('T')[0],
            status: 'Completed', filePath: path,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Export failed: $e')));
      }
    } finally {
      setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Stamp Maker',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [

            // ── Shape selector ───────────────────────────────────────────
            Text('Stamp Shape',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 8),
            Row(children: [
              for (final e in [('round', 'Round', Icons.circle_outlined),
                               ('square', 'Square', Icons.crop_square_rounded)])
                Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _ShapeChip(
                    label: e.$2, icon: e.$3,
                    selected: _shape == e.$1,
                    color: kRed,
                    onTap: () => setState(() => _shape = e.$1),
                  ),
                )),
            ]),
            const SizedBox(height: 20),

            // ── Text fields ──────────────────────────────────────────────
            Text('Stamp Text',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 8),
            _StampField('Top text (company/name)', _line1Ctrl, c, () => setState(() {})),
            const SizedBox(height: 8),
            _StampField('Middle text (address)', _line2Ctrl, c, () => setState(() {})),
            const SizedBox(height: 8),
            _StampField('Bottom text (phone/city)', _line3Ctrl, c, () => setState(() {})),
            const SizedBox(height: 20),

            // ── Ink color ────────────────────────────────────────────────
            Text('Ink Colour',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, children: _presetColors.map((col) => GestureDetector(
              onTap: () => setState(() => _inkColor = col),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: col, shape: BoxShape.circle,
                  border: Border.all(
                    color: _inkColor == col ? Colors.white : Colors.transparent,
                    width: 3,
                  ),
                  boxShadow: _inkColor == col
                      ? [BoxShadow(color: col.withValues(alpha: 0.5), blurRadius: 8)]
                      : null,
                ),
              ),
            )).toList()),
            const SizedBox(height: 20),

            // ── Border width ─────────────────────────────────────────────
            Row(children: [
              Text('Border Width',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
              const Spacer(),
              Text('${_borderWidth.round()} px',
                  style: TextStyle(fontSize: 13, color: kRed, fontWeight: FontWeight.w600)),
            ]),
            Slider(
              value: _borderWidth, min: 2, max: 16, divisions: 14,
              activeColor: kRed,
              onChanged: (v) => setState(() => _borderWidth = v),
            ),
            const SizedBox(height: 20),

            // ── Live Preview ─────────────────────────────────────────────
            Text('Preview',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 8),
            Center(
              child: RepaintBoundary(
                key: _previewKey,
                child: Container(
                  width: 260, height: 260, color: Colors.white,
                  child: _shape == 'round'
                      ? CustomPaint(
                          size: const Size(260, 260),
                          painter: _RoundStampPainter(
                            line1: _line1Ctrl.text,
                            line2: _line2Ctrl.text,
                            line3: _line3Ctrl.text,
                            color: _inkColor,
                            borderWidth: _borderWidth,
                          ),
                        )
                      : CustomPaint(
                          size: const Size(260, 260),
                          painter: _SquareStampPainter(
                            line1: _line1Ctrl.text,
                            line2: _line2Ctrl.text,
                            line3: _line3Ctrl.text,
                            color: _inkColor,
                            borderWidth: _borderWidth,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            if (_result != null)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kGreen.withValues(alpha: 0.3)),
                ),
                child: Row(children: [
                  const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Stamp exported successfully!',
                      style: TextStyle(color: kGreen, fontSize: 13))),
                  TextButton(
                    onPressed: () => OpenFilex.open(_result!),
                    child: const Text('Open', style: TextStyle(color: kGreen)),
                  ),
                ]),
              ),
            const SizedBox(height: 80),
          ]),
        )),

        // ── Bottom actions ───────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card,
              border: Border(top: BorderSide(color: c.border))),
          child: Row(children: [
            if (_result != null)
              OutlinedButton.icon(
                onPressed: () => setState(() => _result = null),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.mutedFg,
                  side: BorderSide(color: c.border),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            if (_result != null) const SizedBox(width: 10),
            Expanded(child: ElevatedButton.icon(
              onPressed: _processing ? null : _export,
              icon: _processing
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.download_rounded, size: 18),
              label: Text(_processing ? 'Exporting…' : 'Export Stamp PNG'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            )),
          ]),
        ),
      ]),
    );
  }
}

// ── Stamp text field ───────────────────────────────────────────────────────

class _StampField extends StatelessWidget {
  final String hint;
  final TextEditingController ctrl;
  final dynamic c;
  final VoidCallback onChanged;
  const _StampField(this.hint, this.ctrl, this.c, this.onChanged);
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    onChanged: (_) => onChanged(),
    textCapitalization: TextCapitalization.characters,
    style: TextStyle(color: c.foreground as Color, fontSize: 13),
    decoration: InputDecoration(
      hintText: hint, hintStyle: TextStyle(color: c.mutedFg as Color, fontSize: 13),
      filled: true, fillColor: c.card as Color,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c.border as Color),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c.border as Color),
      ),
    ),
  );
}

// ── Shape chip ─────────────────────────────────────────────────────────────

class _ShapeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _ShapeChip({required this.label, required this.icon, required this.selected,
      required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : c.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? color : c.border, width: selected ? 2 : 1),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 18, color: selected ? color : c.mutedFg),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(
              fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? color : c.foreground)),
        ]),
      ),
    );
  }
}

// ── Round Stamp CustomPainter ──────────────────────────────────────────────

class _RoundStampPainter extends CustomPainter {
  final String line1, line2, line3;
  final Color color;
  final double borderWidth;
  const _RoundStampPainter({required this.line1, required this.line2,
      required this.line3, required this.color, required this.borderWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width  / 2;
    final cy = size.height / 2;
    final outerR = size.width * 0.44;
    final innerR = outerR - borderWidth - 6;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    // Outer circle
    canvas.drawCircle(Offset(cx, cy), outerR, paint);
    // Inner ring
    canvas.drawCircle(Offset(cx, cy), innerR, paint..strokeWidth = 2);

    // Line 1 — text along top arc
    _drawArcText(canvas, line1.toUpperCase(), Offset(cx, cy), innerR - 10,
        startFrac: 0.25, sweepFrac: 0.5,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
            color: color, letterSpacing: 1.5));

    // Line 2 — centre text
    _drawCentred(canvas, line2, Offset(cx, cy - 6),
        TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color));

    // Line 3 — below centre
    _drawCentred(canvas, line3, Offset(cx, cy + 14),
        TextStyle(fontSize: 9, color: color));
  }

  void _drawArcText(Canvas canvas, String text, Offset centre, double radius,
      {required double startFrac, required double sweepFrac, required TextStyle style}) {
    final total = 2 * math.pi * sweepFrac;
    final charW = total / (text.length == 0 ? 1 : text.length);
    final start = -math.pi / 2 - total / 2;
    for (int i = 0; i < text.length; i++) {
      final angle = start + i * charW + charW / 2;
      final x = centre.dx + radius * math.cos(angle);
      final y = centre.dy + radius * math.sin(angle);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle + math.pi / 2);
      final tp = TextPainter(
        text: TextSpan(text: text[i], style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  void _drawCentred(Canvas canvas, String text, Offset centre, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 120);
    tp.paint(canvas, Offset(centre.dx - tp.width / 2, centre.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(_RoundStampPainter old) =>
      old.line1 != line1 || old.line2 != line2 || old.line3 != line3 ||
      old.color != color || old.borderWidth != borderWidth;
}

// ── Square Stamp CustomPainter ─────────────────────────────────────────────

class _SquareStampPainter extends CustomPainter {
  final String line1, line2, line3;
  final Color color;
  final double borderWidth;
  const _SquareStampPainter({required this.line1, required this.line2,
      required this.line3, required this.color, required this.borderWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final pad = borderWidth + 6;
    final outer = Rect.fromLTWH(
      size.width * 0.07, size.height * 0.07,
      size.width * 0.86, size.height * 0.86,
    );
    final inner = outer.deflate(pad);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    canvas.drawRect(outer, paint);
    canvas.drawRect(inner, paint..strokeWidth = 2);

    // Divider lines
    final divY1 = inner.top + inner.height * 0.35;
    final divY2 = inner.top + inner.height * 0.65;
    final divPaint = Paint()..color = color..strokeWidth = 1.5;
    canvas.drawLine(Offset(inner.left, divY1), Offset(inner.right, divY1), divPaint);
    canvas.drawLine(Offset(inner.left, divY2), Offset(inner.right, divY2), divPaint);

    void drawLine(String text, double centreY, TextStyle style) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: inner.width - 8);
      tp.paint(canvas, Offset(
        inner.left + (inner.width - tp.width) / 2,
        centreY - tp.height / 2,
      ));
    }

    drawLine(line1.toUpperCase(), inner.top + inner.height * 0.18,
        TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color, letterSpacing: 1));
    drawLine(line2, inner.top + inner.height * 0.50,
        TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color));
    drawLine(line3, inner.top + inner.height * 0.82,
        TextStyle(fontSize: 9, color: color));
  }

  @override
  bool shouldRepaint(_SquareStampPainter old) =>
      old.line1 != line1 || old.line2 != line2 || old.line3 != line3 ||
      old.color != color || old.borderWidth != borderWidth;
}
