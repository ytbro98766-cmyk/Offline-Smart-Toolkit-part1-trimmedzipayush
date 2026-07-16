import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:qr/qr.dart';
import '../../models/recent_file_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

class QrGeneratorScreen extends StatefulWidget {
  const QrGeneratorScreen({super.key});
  @override
  State<QrGeneratorScreen> createState() => _State();
}

class _State extends State<QrGeneratorScreen> {
  final _ctrl = TextEditingController();
  final _qrKey = GlobalKey();
  String _qrData = '';
  String _type = 'text'; // text | url | phone | email | sms | wifi
  bool _saving = false;
  String? _saved;
  Color _fgColor = Colors.black;
  Color _bgColor = Colors.white;
  int _qrSize = 280;

  static const _types = [
    ('text',  'Free Text',    Icons.text_fields_rounded),
    ('url',   'URL / Link',   Icons.link_rounded),
    ('phone', 'Phone Number', Icons.phone_rounded),
    ('email', 'Email',        Icons.email_rounded),
    ('sms',   'SMS',          Icons.sms_rounded),
    ('wifi',  'Wi-Fi',        Icons.wifi_rounded),
  ];

  String _buildQrPayload() {
    final v = _ctrl.text.trim();
    return switch (_type) {
      'url'   => v.startsWith('http') ? v : 'https://$v',
      'phone' => 'tel:$v',
      'email' => 'mailto:$v',
      'sms'   => 'sms:$v',
      'wifi'  => 'WIFI:T:WPA;S:$v;P:;;',
      _       => v,
    };
  }

  String get _placeholder => switch (_type) {
    'url'   => 'example.com',
    'phone' => '+91 98765 43210',
    'email' => 'name@example.com',
    'sms'   => '+91 98765 43210',
    'wifi'  => 'Network Name',
    _       => 'Enter any text…',
  };

  Future<void> _export() async {
    if (_qrData.isEmpty) return;
    setState(() { _saving = true; _saved = null; });
    try {
      final boundary = _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final path = p.join(dir.path, 'qr_${DateTime.now().millisecondsSinceEpoch}.png');
      await File(path).writeAsBytes(byteData.buffer.asUint8List());
      setState(() => _saved = path);
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(fileName: p.basename(path), toolUsed: 'QR Generator',
              date: DateTime.now().toIso8601String().split('T')[0], status: 'Completed', filePath: path),
        );
      }
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final payload = _qrData.isNotEmpty ? _buildQrPayload() : '';
    final hasQr = payload.isNotEmpty;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text('QR Generator', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Type selector
            SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, children: _types.map((t) {
              final sel = _type == t.$1;
              return GestureDetector(
                onTap: () => setState(() { _type = t.$1; _qrData = ''; _ctrl.clear(); _saved = null; }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: sel ? kPurple.withValues(alpha: 0.12) : c.card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: sel ? kPurple : c.border, width: sel ? 2 : 1),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(t.$3, size: 16, color: sel ? kPurple : c.mutedFg),
                    const SizedBox(width: 6),
                    Text(t.$2, style: TextStyle(fontSize: 12, fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        color: sel ? kPurple : c.mutedFg)),
                  ]),
                ),
              );
            }).toList())),
            const SizedBox(height: 14),

            // Input
            TextField(
              controller: _ctrl,
              onChanged: (v) => setState(() { _qrData = v.trim(); _saved = null; }),
              style: TextStyle(color: c.foreground),
              maxLines: 3, minLines: 1,
              decoration: InputDecoration(
                hintText: _placeholder, hintStyle: TextStyle(color: c.mutedFg),
                filled: true, fillColor: c.card,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
                suffixIcon: _ctrl.text.isNotEmpty
                    ? IconButton(icon: Icon(Icons.clear_rounded, color: c.mutedFg, size: 18),
                        onPressed: () => setState(() { _ctrl.clear(); _qrData = ''; _saved = null; }))
                    : null,
              ),
            ),
            const SizedBox(height: 16),

            // QR Preview
            if (hasQr) ...[
              Center(child: RepaintBoundary(
                key: _qrKey,
                child: Container(
                  width: _qrSize.toDouble(), height: _qrSize.toDouble(),
                  color: _bgColor,
                  padding: const EdgeInsets.all(12),
                  child: CustomPaint(
                    painter: _QrPainter(data: payload, fgColor: _fgColor, bgColor: _bgColor),
                  ),
                ),
              )),
              const SizedBox(height: 12),

              // Color pickers
              Row(children: [
                Expanded(child: _ColorRow('QR Color', _fgColor, c,
                    onChanged: (col) => setState(() => _fgColor = col))),
                const SizedBox(width: 8),
                Expanded(child: _ColorRow('Background', _bgColor, c,
                    onChanged: (col) => setState(() => _bgColor = col))),
              ]),
              const SizedBox(height: 10),

              // Size
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Size', style: TextStyle(fontSize: 12, color: c.mutedFg)),
                Text('$_qrSize px', style: const TextStyle(fontSize: 12, color: kPurple, fontWeight: FontWeight.w700)),
              ]),
              Slider(value: _qrSize.toDouble(), min: 150, max: 400, divisions: 5,
                  activeColor: kPurple, label: '$_qrSize px',
                  onChanged: (v) => setState(() => _qrSize = v.round())),

              if (_saved != null)
                Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: kGreen.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kGreen.withValues(alpha: 0.2))),
                  child: Row(children: [
                    const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Saved as ${p.basename(_saved!)}', style: const TextStyle(color: kGreen, fontSize: 12))),
                    TextButton(onPressed: () => OpenFilex.open(_saved!),
                        child: const Text('Open', style: TextStyle(color: kGreen, fontSize: 12))),
                  ])),
            ] else
              Container(height: 200, decoration: BoxDecoration(color: c.muted, borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.border)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.qr_code_rounded, size: 56, color: c.mutedFg.withValues(alpha: 0.3)),
                  const SizedBox(height: 10),
                  Text('Enter text above to generate QR', style: TextStyle(color: c.mutedFg, fontSize: 13)),
                ])),
            const SizedBox(height: 80),
          ]),
        )),

        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.border))),
          child: Row(children: [
            Expanded(child: ElevatedButton.icon(
              onPressed: (!hasQr || _saving) ? null : _export,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.download_rounded, size: 18),
              label: Text(_saving ? 'Saving…' : 'Export PNG'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kPurple, foregroundColor: Colors.white,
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

// ── QR Custom Painter ─────────────────────────────────────────────────────

class _QrPainter extends CustomPainter {
  final String data;
  final Color fgColor, bgColor;
  const _QrPainter({required this.data, required this.fgColor, required this.bgColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    try {
      final qrCode = QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M);
      final qrImage = QrImage(qrCode);
      final count = qrImage.moduleCount;
      final modSize = size.width / count;
      final paint = Paint()..color = fgColor..style = PaintingStyle.fill;
      for (int r = 0; r < count; r++) {
        for (int col = 0; col < count; col++) {
          if (qrImage.isDark(r, col)) {
            canvas.drawRect(Rect.fromLTWH(col * modSize, r * modSize, modSize, modSize), paint);
          }
        }
      }
    } catch (_) {}
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data || old.fgColor != fgColor || old.bgColor != bgColor;
}

// ── Color Row ─────────────────────────────────────────────────────────────

class _ColorRow extends StatelessWidget {
  final String label;
  final Color color;
  final dynamic c;
  final ValueChanged<Color> onChanged;
  const _ColorRow(this.label, this.color, this.c, {required this.onChanged});

  static const _palette = [
    Colors.black, Colors.white, Colors.red, Colors.blue, Colors.green,
    Colors.purple, Colors.orange, Colors.brown,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 11, color: c.mutedFg)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: _palette.map((col) => GestureDetector(
          onTap: () => onChanged(col),
          child: Container(
            width: 24, height: 24,
            decoration: BoxDecoration(
              color: col, shape: BoxShape.circle,
              border: Border.all(
                color: color == col ? kPurple : Colors.grey.withValues(alpha: 0.3),
                width: color == col ? 2.5 : 1,
              ),
            ),
          ),
        )).toList()),
      ]),
    );
  }
}
