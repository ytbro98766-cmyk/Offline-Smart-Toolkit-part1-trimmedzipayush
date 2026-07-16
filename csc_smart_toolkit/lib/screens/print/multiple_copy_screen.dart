import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../models/recent_file_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';
import '../pdf_tools/pdf_widgets.dart';

class MultipleCopyScreen extends StatefulWidget {
  const MultipleCopyScreen({super.key});
  @override
  State<MultipleCopyScreen> createState() => _State();
}

class _State extends State<MultipleCopyScreen> {
  String? _imgPath;
  int _cols = 2;
  int _rows = 2;
  String _paper = 'a4';
  double _gapMm = 3;
  bool _processing = false;
  String? _result, _error, _success;

  static const _papers = {
    'a4':     (PdfPageFormat.a4,     'A4'),
    'letter': (PdfPageFormat.letter, 'Letter'),
    'legal':  (PdfPageFormat.legal,  'Legal'),
  };

  int get _totalCopies => _cols * _rows;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (picked != null) setState(() { _imgPath = picked.path; _result = null; });
  }

  Future<void> _generate() async {
    if (_imgPath == null) { setState(() => _error = 'Select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final rawBytes = await File(_imgPath!).readAsBytes();
      final decoded = img.decodeImage(rawBytes);
      final jpgBytes = decoded != null
          ? Uint8List.fromList(img.encodeJpg(decoded, quality: 95))
          : Uint8List.fromList(rawBytes);
      final pwImg = pw.MemoryImage(jpgBytes);

      final fmt = _papers[_paper]!.$1;
      final gapPt = _gapMm * PdfPageFormat.mm;
      const marginPt = 10 * PdfPageFormat.mm;
      final cellW = (fmt.availableWidth  - marginPt * 2 - gapPt * (_cols - 1)) / _cols;
      final cellH = (fmt.availableHeight - marginPt * 2 - gapPt * (_rows - 1)) / _rows;

      final doc = pw.Document();
      doc.addPage(pw.Page(
        pageFormat: fmt,
        margin: pw.EdgeInsets.all(marginPt),
        build: (_) => pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.start,
          children: List.generate(_rows, (r) => pw.Padding(
            padding: pw.EdgeInsets.only(bottom: r < _rows - 1 ? gapPt : 0),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.start,
              children: List.generate(_cols, (c) => pw.Padding(
                padding: pw.EdgeInsets.only(right: c < _cols - 1 ? gapPt : 0),
                child: pw.SizedBox(
                  width: cellW, height: cellH,
                  child: pw.Image(pwImg, fit: pw.BoxFit.contain),
                ),
              )),
            ),
          )),
        ),
      ));

      final dir = await getTemporaryDirectory();
      final outPath = p.join(dir.path, 'multi_copy_${_totalCopies}_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await File(outPath).writeAsBytes(await doc.save());
      setState(() { _result = outPath; _success = '$_totalCopies copies arranged on ${_papers[_paper]!.$2}!'; });

      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(outPath), toolUsed: 'Multiple Copies',
            date: DateTime.now().toIso8601String().split('T')[0],
            status: 'Completed', filePath: outPath,
          ),
        );
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  Future<void> _printDirect() async {
    if (_result == null) return;
    final bytes = await File(_result!).readAsBytes();
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Multiple Copies', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Image picker
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: _imgPath != null ? 160 : 110,
                decoration: BoxDecoration(
                  color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border),
                ),
                child: _imgPath != null
                    ? ClipRRect(borderRadius: BorderRadius.circular(14),
                        child: Stack(fit: StackFit.expand, children: [
                          Image.file(File(_imgPath!), fit: BoxFit.contain),
                          Positioned(top: 8, right: 8,
                            child: GestureDetector(
                              onTap: _pickImage,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                                child: const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                              ),
                            )),
                        ]))
                    : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.add_photo_alternate_outlined, color: c.mutedFg, size: 28),
                        const SizedBox(height: 6),
                        Text('Select Image', style: TextStyle(color: c.mutedFg, fontSize: 13)),
                      ]),
              ),
            ),
            const SizedBox(height: 16),

            // Paper size
            const PdfSectionTitle('Paper Size'),
            const SizedBox(height: 8),
            Row(children: _papers.entries.map((e) => Expanded(child: Padding(
              padding: EdgeInsets.only(right: e.key != 'legal' ? 8 : 0),
              child: PdfModeChip(label: e.value.$2, selected: _paper == e.key, color: kGreen,
                  onTap: () => setState(() => _paper = e.key)),
            ))).toList()),
            const SizedBox(height: 14),

            // Grid layout
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const PdfSectionTitle('Grid Layout'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: kGreen.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Text('$_totalCopies copies', style: const TextStyle(fontSize: 12, color: kGreen, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _SpinBox(label: 'Columns', value: _cols, min: 1, max: 6,
                  color: kGreen, onChanged: (v) => setState(() { _cols = v; _result = null; }))),
              const SizedBox(width: 12),
              Expanded(child: _SpinBox(label: 'Rows', value: _rows, min: 1, max: 6,
                  color: kGreen, onChanged: (v) => setState(() { _rows = v; _result = null; }))),
            ]),
            const SizedBox(height: 14),

            // Gap
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const PdfSectionTitle('Gap between copies'),
              Text('${_gapMm.round()} mm', style: const TextStyle(fontSize: 12, color: kGreen, fontWeight: FontWeight.w700)),
            ]),
            Slider(
              value: _gapMm, min: 0, max: 10, divisions: 10,
              activeColor: kGreen, label: '${_gapMm.round()} mm',
              onChanged: (v) => setState(() => _gapMm = v),
            ),
            const SizedBox(height: 16),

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
                      child: const Text('Save', style: TextStyle(color: kGreen, fontSize: 12))),
                  TextButton(onPressed: _printDirect,
                      child: const Text('Print', style: TextStyle(color: kIndigo, fontSize: 12))),
                ])),
            const SizedBox(height: 80),
          ]),
        )),

        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.border))),
          child: ElevatedButton.icon(
            onPressed: _processing || _imgPath == null ? null : _generate,
            icon: _processing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.copy_all_rounded, size: 18),
            label: Text(_processing ? 'Generating…' : 'Generate $_totalCopies Copies'),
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

class _SpinBox extends StatelessWidget {
  final String label;
  final int value, min, max;
  final Color color;
  final ValueChanged<int> onChanged;
  const _SpinBox({required this.label, required this.value, required this.min,
      required this.max, required this.color, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
      child: Column(children: [
        Text(label, style: TextStyle(fontSize: 11, color: c.mutedFg)),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          GestureDetector(
            onTap: value > min ? () => onChanged(value - 1) : null,
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: Icon(Icons.remove_rounded, size: 16, color: value > min ? color : c.mutedFg),
            ),
          ),
          Text('$value', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          GestureDetector(
            onTap: value < max ? () => onChanged(value + 1) : null,
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: Icon(Icons.add_rounded, size: 16, color: value < max ? color : c.mutedFg),
            ),
          ),
        ]),
      ]),
    );
  }
}
