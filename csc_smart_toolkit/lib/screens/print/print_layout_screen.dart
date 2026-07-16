import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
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

class PrintLayoutScreen extends StatefulWidget {
  const PrintLayoutScreen({super.key});
  @override
  State<PrintLayoutScreen> createState() => _State();
}

class _State extends State<PrintLayoutScreen> {
  String? _imgPath;
  String _paper = 'a4';
  String _margin = 'medium';
  bool _center = true;
  bool _processing = false;
  String? _result, _error, _success;

  static const _papers = {
    'a4':     (PdfPageFormat.a4,     'A4',     '210 × 297 mm'),
    'letter': (PdfPageFormat.letter, 'Letter', '216 × 279 mm'),
    'legal':  (PdfPageFormat.legal,  'Legal',  '216 × 356 mm'),
  };

  static const _margins = {
    'none':   (0.0,  'No margin'),
    'small':  (10.0, 'Small (10 mm)'),
    'medium': (20.0, 'Medium (20 mm)'),
    'large':  (30.0, 'Large (30 mm)'),
  };

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (picked != null) setState(() { _imgPath = picked.path; _result = null; });
  }

  Future<void> _generate() async {
    if (_imgPath == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final rawBytes = await File(_imgPath!).readAsBytes();
      final fmt = _papers[_paper]!.$1;
      final marginMm = _margins[_margin]!.$1;
      final marginPt = marginMm * PdfPageFormat.mm;

      final doc = pw.Document();
      final pwImg = pw.MemoryImage(Uint8List.fromList(rawBytes));
      doc.addPage(pw.Page(
        pageFormat: fmt,
        margin: pw.EdgeInsets.all(marginPt),
        build: (_) => _center
            ? pw.Center(child: pw.Image(pwImg, fit: pw.BoxFit.contain))
            : pw.Image(pwImg, fit: pw.BoxFit.contain),
      ));

      final outDir = await getTemporaryDirectory();
      final outPath = p.join(outDir.path, 'print_layout_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await File(outPath).writeAsBytes(await doc.save());
      setState(() { _result = outPath; _success = 'Print layout PDF ready!'; });

      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(outPath), toolUsed: 'Print Layout',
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
        title: Text('Print Layout', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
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
                height: _imgPath != null ? 180 : 120,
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
                        Icon(Icons.add_photo_alternate_outlined, color: c.mutedFg, size: 32),
                        const SizedBox(height: 8),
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
              child: PdfModeChip(label: e.value.$2, selected: _paper == e.key, color: kIndigo,
                  onTap: () => setState(() => _paper = e.key)),
            ))).toList()),
            const SizedBox(height: 3),
            Text(_papers[_paper]!.$3, style: TextStyle(fontSize: 11, color: c.mutedFg)),
            const SizedBox(height: 14),

            // Margin
            const PdfSectionTitle('Margin'),
            const SizedBox(height: 8),
            Row(children: _margins.entries.map((e) => Expanded(child: Padding(
              padding: EdgeInsets.only(right: e.key != 'large' ? 8 : 0),
              child: PdfModeChip(label: e.value.$2.split(' ').first, selected: _margin == e.key, color: kIndigo,
                  onTap: () => setState(() => _margin = e.key)),
            ))).toList()),
            const SizedBox(height: 14),

            // Center toggle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border),
              ),
              child: Row(children: [
                const Icon(Icons.center_focus_strong_rounded, size: 20, color: kIndigo),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Auto Center', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground)),
                  Text('Center image on the page', style: TextStyle(fontSize: 11, color: c.mutedFg)),
                ])),
                Switch(value: _center, onChanged: (v) => setState(() => _center = v), activeColor: kIndigo),
              ]),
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
                : const Icon(Icons.picture_as_pdf, size: 18),
            label: Text(_processing ? 'Generating…' : 'Generate Print Layout'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kIndigo, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}
