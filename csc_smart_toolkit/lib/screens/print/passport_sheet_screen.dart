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

class PassportSheetScreen extends StatefulWidget {
  const PassportSheetScreen({super.key});
  @override
  State<PassportSheetScreen> createState() => _State();
}

class _State extends State<PassportSheetScreen> {
  String? _imgPath;
  int _copies = 4; // 2 | 4 | 6 | 8
  bool _processing = false;
  String? _result, _error, _success;

  // Passport photo: 35 × 45 mm standard
  static const double _photoW = 35 * PdfPageFormat.mm;
  static const double _photoH = 45 * PdfPageFormat.mm;
  static const double _gap    = 3  * PdfPageFormat.mm;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (picked != null) setState(() { _imgPath = picked.path; _result = null; });
  }

  Future<void> _generate() async {
    if (_imgPath == null) { setState(() => _error = 'Select a passport photo first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      final rawBytes = await File(_imgPath!).readAsBytes();

      // Re-encode as JPEG for reliable pw.MemoryImage support
      final decoded = img.decodeImage(rawBytes);
      final jpgBytes = decoded != null
          ? Uint8List.fromList(img.encodeJpg(decoded, quality: 95))
          : Uint8List.fromList(rawBytes);
      final pwImg = pw.MemoryImage(jpgBytes);

      final doc = pw.Document();
      // Calculate grid on A4
      const fmt = PdfPageFormat.a4;
      const margin = 10 * PdfPageFormat.mm;
      final cols = ((fmt.availableWidth - margin * 2 + _gap) / (_photoW + _gap)).floor().clamp(1, 4);
      final rows = ((_copies + cols - 1) ~/ cols);

      doc.addPage(pw.Page(
        pageFormat: fmt,
        margin: pw.EdgeInsets.all(margin),
        build: (_) => pw.Wrap(
          spacing: _gap, runSpacing: _gap,
          children: List.generate(_copies, (_) => pw.SizedBox(
            width: _photoW, height: _photoH,
            child: pw.Image(pwImg, fit: pw.BoxFit.cover),
          )),
        ),
      ));
      final dir = await getTemporaryDirectory();
      final outPath = p.join(dir.path, 'passport_sheet_${_copies}_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await File(outPath).writeAsBytes(await doc.save());
      setState(() { _result = outPath; _success = '$_copies passport photos arranged on A4!'; });

      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(outPath), toolUsed: 'Passport Sheet',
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
        title: Text('Passport Sheet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const PdfInfoCard(
              'Standard passport photo size: 35 × 45 mm. '
              'Select a well-cropped, front-facing photo for best results.',
              Icons.portrait_rounded, kBlue,
            ),
            const SizedBox(height: 14),

            // Photo picker
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 200,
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
                        Container(
                          width: 56, height: 56,
                          decoration: BoxDecoration(color: kBlue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.portrait_rounded, color: kBlue, size: 28),
                        ),
                        const SizedBox(height: 10),
                        Text('Select Passport Photo', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground)),
                        const SizedBox(height: 4),
                        Text('JPG / PNG — front facing', style: TextStyle(fontSize: 11, color: c.mutedFg)),
                      ]),
              ),
            ),
            const SizedBox(height: 16),

            // Copies
            const PdfSectionTitle('Number of Photos per Sheet'),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.2,
              children: [2, 4, 6, 8].map((n) => GestureDetector(
                onTap: () => setState(() { _copies = n; _result = null; }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    color: _copies == n ? kBlue.withValues(alpha: 0.12) : c.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _copies == n ? kBlue : c.border, width: _copies == n ? 2 : 1),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('$n', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800,
                        color: _copies == n ? kBlue : c.foreground)),
                    Text('photos', style: TextStyle(fontSize: 10, color: c.mutedFg)),
                  ]),
                ),
              )).toList(),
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
                      child: const Text('Print', style: TextStyle(color: kBlue, fontSize: 12))),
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
                : const Icon(Icons.grid_view_rounded, size: 18),
            label: Text(_processing ? 'Generating…' : 'Generate $_copies-Photo Sheet'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kBlue, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}
