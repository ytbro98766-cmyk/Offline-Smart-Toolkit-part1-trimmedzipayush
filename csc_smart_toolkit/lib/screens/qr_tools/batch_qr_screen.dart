import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import 'package:qr/qr.dart';
import '../../models/recent_file_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

class BatchQrScreen extends StatefulWidget {
  const BatchQrScreen({super.key});
  @override
  State<BatchQrScreen> createState() => _State();
}

class _State extends State<BatchQrScreen> {
  final _ctrl = TextEditingController();
  bool _processing = false;
  String? _result, _error, _success;
  String _export = 'pdf'; // pdf | pngs

  List<String> get _lines => _ctrl.text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

  // Render a QR as PNG bytes (using Canvas)
  Future<Uint8List> _renderQr(String data) async {
    const size = 200.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size, size));
    canvas.drawRect(const Rect.fromLTWH(0, 0, size, size), Paint()..color = Colors.white);

    final qrCode = QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M);
    final qrImage = QrImage(qrCode);
    final count = qrImage.moduleCount;
    final modSize = size / count;
    final paint = Paint()..color = Colors.black..style = PaintingStyle.fill;
    for (int r = 0; r < count; r++) {
      for (int col = 0; col < count; col++) {
        if (qrImage.isDark(r, col)) {
          canvas.drawRect(Rect.fromLTWH(col * modSize, r * modSize, modSize, modSize), paint);
        }
      }
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.round(), size.round());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<void> _generate() async {
    final lines = _lines;
    if (lines.isEmpty) { setState(() => _error = 'Enter at least one entry (one per line).'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final dir = await getTemporaryDirectory();
      if (_export == 'pdf') {
        final doc = pw.Document();
        for (final line in lines) {
          final pngBytes = await _renderQr(line);
          final pwImg = pw.MemoryImage(pngBytes);
          doc.addPage(pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (_) => pw.Center(child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
              pw.SizedBox(width: 200, height: 200, child: pw.Image(pwImg)),
              const pw.SizedBox(height: 12),
              pw.Text(line, style: const pw.TextStyle(fontSize: 14)),
            ])),
          ));
        }
        final outPath = p.join(dir.path, 'batch_qr_${DateTime.now().millisecondsSinceEpoch}.pdf');
        await File(outPath).writeAsBytes(await doc.save());
        setState(() { _result = outPath; _success = 'Generated ${lines.length} QR codes in PDF!'; });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(fileName: p.basename(outPath), toolUsed: 'Batch QR Generator',
                date: DateTime.now().toIso8601String().split('T')[0], status: 'Completed', filePath: outPath),
          );
        }
      } else {
        // Export as individual PNGs
        final outDir = p.join(dir.path, 'batch_qr_${DateTime.now().millisecondsSinceEpoch}');
        await Directory(outDir).create(recursive: true);
        for (int i = 0; i < lines.length; i++) {
          final pngBytes = await _renderQr(lines[i]);
          await File(p.join(outDir, 'qr_${i + 1}.png')).writeAsBytes(pngBytes);
        }
        setState(() { _result = outDir; _success = 'Generated ${lines.length} PNG files!'; });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(fileName: 'batch_qr (${lines.length} files)', toolUsed: 'Batch QR Generator',
                date: DateTime.now().toIso8601String().split('T')[0], status: 'Completed', filePath: outDir),
          );
        }
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final lines = _lines;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text('Batch QR Generator', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kGreen.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kGreen.withValues(alpha: 0.2))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline_rounded, color: kGreen, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text('One entry per line. Each line becomes a separate QR code.',
                    style: TextStyle(fontSize: 12, color: context.watch<ThemeProvider>().colors.foreground))),
              ])),
            const SizedBox(height: 12),

            TextField(
              controller: _ctrl,
              onChanged: (_) => setState(() { _result = null; }),
              style: TextStyle(color: c.foreground, fontSize: 13),
              maxLines: 8, minLines: 5,
              decoration: InputDecoration(
                hintText: 'https://example.com\nhttps://google.com\nSAMPLE TEXT\n…',
                hintStyle: TextStyle(color: c.mutedFg, fontSize: 12),
                filled: true, fillColor: c.card,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
              ),
            ),
            const SizedBox(height: 6),
            Text('${lines.length} QR code${lines.length == 1 ? '' : 's'} to generate',
                style: TextStyle(fontSize: 11, color: c.mutedFg)),
            const SizedBox(height: 14),

            // Export format
            Row(children: [
              Expanded(child: _ExportChip('PDF (all in one)', 'pdf', _export, (v) => setState(() => _export = v))),
              const SizedBox(width: 8),
              Expanded(child: _ExportChip('PNG files', 'pngs', _export, (v) => setState(() => _export = v))),
            ]),
            const SizedBox(height: 16),

            if (_processing) ...[
              const LinearProgressIndicator(color: kGreen),
              const SizedBox(height: 8),
              const Text('Generating QR codes…', style: TextStyle(fontSize: 12, color: kGreen), textAlign: TextAlign.center),
            ],
            if (_error != null)
              Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kRed.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kRed.withValues(alpha: 0.2))),
                child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 12))),
            if (_success != null)
              Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kGreen.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kGreen.withValues(alpha: 0.2))),
                child: Row(children: [
                  const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_success!, style: const TextStyle(color: kGreen, fontSize: 12))),
                  TextButton(onPressed: () => OpenFilex.open(_result!),
                      child: const Text('Open', style: TextStyle(color: kGreen, fontSize: 12))),
                ])),
            const SizedBox(height: 80),
          ]),
        )),

        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.border))),
          child: ElevatedButton.icon(
            onPressed: (_processing || lines.isEmpty) ? null : _generate,
            icon: _processing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.qr_code, size: 18),
            label: Text(_processing ? 'Generating…' : 'Generate ${lines.length} QR Codes'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kGreen, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _ExportChip extends StatelessWidget {
  final String label, value, selected;
  final ValueChanged<String> onTap;
  const _ExportChip(this.label, this.value, this.selected, this.onTap);
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final sel = selected == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: sel ? kGreen.withValues(alpha: 0.10) : c.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sel ? kGreen : c.border, width: sel ? 2 : 1),
        ),
        child: Center(child: Text(label, style: TextStyle(
          fontSize: 12, fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
          color: sel ? kGreen : c.mutedFg))),
      ),
    );
  }
}
