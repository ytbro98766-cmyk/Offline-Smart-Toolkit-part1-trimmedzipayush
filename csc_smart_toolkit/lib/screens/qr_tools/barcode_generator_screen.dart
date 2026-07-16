import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../models/recent_file_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

/// Code39 barcode renderer — supports A-Z 0-9 and - . $ / + % SPACE
class BarcodeGeneratorScreen extends StatefulWidget {
  const BarcodeGeneratorScreen({super.key});
  @override
  State<BarcodeGeneratorScreen> createState() => _State();
}

class _State extends State<BarcodeGeneratorScreen> {
  final _ctrl = TextEditingController();
  final _bcKey = GlobalKey();
  String _input = '';
  bool _saving = false;
  String? _saved;
  String _format = 'code39'; // code39 | code93hint
  bool _showText = true;

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  bool get _isValid {
    if (_input.isEmpty) return false;
    if (_format == 'code39') return Code39.isValid(_input.toUpperCase());
    return _input.isNotEmpty;
  }

  Future<void> _export() async {
    if (!_isValid) return;
    setState(() { _saving = true; _saved = null; });
    try {
      final boundary = _bcKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final path = p.join(dir.path, 'barcode_${DateTime.now().millisecondsSinceEpoch}.png');
      await File(path).writeAsBytes(byteData.buffer.asUint8List());
      setState(() => _saved = path);
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(fileName: p.basename(path), toolUsed: 'Barcode Generator',
              date: DateTime.now().toIso8601String().split('T')[0], status: 'Completed', filePath: path),
        );
      }
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text('Barcode Generator', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Format
            Row(children: [
              _FmtChip('Code 39', 'code39', _format, (v) => setState(() { _format = v; _saved = null; })),
              const SizedBox(width: 8),
              _FmtChip('Code 93', 'code93', _format, (v) => setState(() { _format = v; _saved = null; })),
            ]),
            const SizedBox(height: 12),

            // Input
            TextField(
              controller: _ctrl,
              onChanged: (v) => setState(() { _input = v.trim().toUpperCase(); _saved = null; }),
              style: TextStyle(color: c.foreground, letterSpacing: 2),
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: _format == 'code39' ? 'A-Z, 0-9, - . \$ / + %' : 'Any printable text',
                hintStyle: TextStyle(color: c.mutedFg, letterSpacing: 0),
                filled: true, fillColor: c.card,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
                errorText: _input.isNotEmpty && !_isValid ? 'Invalid characters for $_format' : null,
                suffixIcon: _ctrl.text.isNotEmpty
                    ? IconButton(icon: Icon(Icons.clear_rounded, color: c.mutedFg, size: 18),
                        onPressed: () => setState(() { _ctrl.clear(); _input = ''; _saved = null; }))
                    : null,
              ),
            ),
            const SizedBox(height: 6),
            Text('Code 39 supports: A–Z, 0–9, - . \$ / + % and SPACE',
                style: TextStyle(fontSize: 11, color: c.mutedFg)),
            const SizedBox(height: 14),

            // Show text toggle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
              child: Row(children: [
                Icon(Icons.text_fields_rounded, size: 18, color: kIndigoDk),
                const SizedBox(width: 10),
                Expanded(child: Text('Show text below barcode', style: TextStyle(fontSize: 13, color: c.foreground))),
                Switch(value: _showText, onChanged: (v) => setState(() => _showText = v), activeColor: kIndigoDk),
              ]),
            ),
            const SizedBox(height: 16),

            // Barcode preview
            if (_isValid)
              RepaintBoundary(
                key: _bcKey,
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(children: [
                    SizedBox(
                      height: 80,
                      child: CustomPaint(
                        painter: _Code39Painter(_input.isEmpty ? 'SAMPLE' : _input),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    if (_showText) ...[
                      const SizedBox(height: 6),
                      Text(_input.isEmpty ? 'SAMPLE' : _input,
                          style: const TextStyle(fontSize: 14, letterSpacing: 3, color: Colors.black,
                              fontFamily: 'monospace')),
                    ],
                  ]),
                ),
              )
            else
              Container(height: 140, decoration: BoxDecoration(color: c.muted, borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.border)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.barcode_reader, size: 48, color: c.mutedFg.withValues(alpha: 0.3)),
                  const SizedBox(height: 8),
                  Text('Enter text to generate barcode', style: TextStyle(color: c.mutedFg, fontSize: 13)),
                ])),

            if (_saved != null)
              Container(margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kGreen.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kGreen.withValues(alpha: 0.2))),
                child: Row(children: [
                  const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Saved: ${p.basename(_saved!)}', style: const TextStyle(color: kGreen, fontSize: 12))),
                  TextButton(onPressed: () => OpenFilex.open(_saved!),
                      child: const Text('Open', style: TextStyle(color: kGreen, fontSize: 12))),
                ])),
            const SizedBox(height: 80),
          ]),
        )),

        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.border))),
          child: ElevatedButton.icon(
            onPressed: (!_isValid || _saving) ? null : _export,
            icon: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.download_rounded, size: 18),
            label: Text(_saving ? 'Saving…' : 'Export PNG'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kIndigoDk, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _FmtChip extends StatelessWidget {
  final String label, value, selected;
  final ValueChanged<String> onTap;
  const _FmtChip(this.label, this.value, this.selected, this.onTap);
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final sel = selected == value;
    return Expanded(child: GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: sel ? kIndigoDk.withValues(alpha: 0.10) : c.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sel ? kIndigoDk : c.border, width: sel ? 2 : 1),
        ),
        child: Center(child: Text(label, style: TextStyle(
          fontSize: 13, fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
          color: sel ? kIndigoDk : c.mutedFg))),
      ),
    ));
  }
}

// ── Code39 Painter ────────────────────────────────────────────────────────

class Code39 {
  static const _chars = {
    '0': '000110100', '1': '100100001', '2': '001100001', '3': '101100000',
    '4': '000110001', '5': '100110000', '6': '001110000', '7': '000100101',
    '8': '100100100', '9': '001100100', 'A': '100001001', 'B': '001001001',
    'C': '101001000', 'D': '000011001', 'E': '100011000', 'F': '001011000',
    'G': '000001101', 'H': '100001100', 'I': '001001100', 'J': '000011100',
    'K': '100000011', 'L': '001000011', 'M': '101000010', 'N': '000010011',
    'O': '100010010', 'P': '001010010', 'Q': '000000111', 'R': '100000110',
    'S': '001000110', 'T': '000010110', 'U': '110000001', 'V': '011000001',
    'W': '111000000', 'X': '010010001', 'Y': '110010000', 'Z': '011010000',
    '-': '010000101', '.': '110000100', ' ': '011000100',
    '\$': '010101000', '/': '010100010', '+': '010001010', '%': '000101010',
    '*': '010010100',
  };

  static bool isValid(String s) => s.toUpperCase().split('').every((c) => _chars.containsKey(c));

  static List<bool> encode(String input) {
    final bars = <bool>[];
    void addChar(String ch) {
      final p = _chars[ch]!;
      for (int i = 0; i < 9; i++) {
        final wide = p[i] == '1';
        bars.addAll(List.filled(wide ? 3 : 1, i % 2 == 0)); // even = bar, odd = space
      }
      bars.addAll([false]); // inter-char gap (narrow space)
    }
    addChar('*');
    for (final c in input.toUpperCase().split('')) addChar(c);
    addChar('*');
    return bars;
  }
}

class _Code39Painter extends CustomPainter {
  final String data;
  const _Code39Painter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final input = data.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z\-\. \$/+%]'), '');
    if (input.isEmpty) return;
    final bars = Code39.encode(input);
    final totalUnits = bars.length;
    if (totalUnits == 0) return;
    final unitW = size.width / totalUnits;
    final paint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < bars.length; i++) {
      paint.color = bars[i] ? Colors.black : Colors.white;
      canvas.drawRect(Rect.fromLTWH(i * unitW, 0, math.max(unitW, 1), size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_Code39Painter old) => old.data != data;
}
