import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';
import '../../models/recent_file_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/pdf_service.dart';
import '../../utils/app_colors.dart';
import 'pdf_widgets.dart';

class ImageToPdfScreen extends StatefulWidget {
  const ImageToPdfScreen({super.key});
  @override
  State<ImageToPdfScreen> createState() => _State();
}

class _State extends State<ImageToPdfScreen> {
  final List<String> _images = [];
  String? _result;
  bool _processing = false;
  String? _error, _success;
  double _progress = 0;
  String _progressMsg = '';

  String _pageSize = 'a4';
  int _quality = 90;

  static const _pageSizes = {
    'a4':     (PdfPageFormat.a4,     'A4',     '210 × 297 mm'),
    'letter': (PdfPageFormat.letter, 'Letter', '216 × 279 mm'),
    'legal':  (PdfPageFormat.legal,  'Legal',  '216 × 356 mm'),
  };

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage(imageQuality: 95);
    if (picked.isNotEmpty) {
      setState(() { _images.addAll(picked.map((x) => x.path)); _result = null; });
    }
  }

  Future<void> _convert() async {
    if (_images.isEmpty) { setState(() => _error = 'Add at least one image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _progress = 0; });
    try {
      final fmt = _pageSizes[_pageSize]!.$1;
      final out = await PdfService.instance.imagesToPdf(
        _images,
        pageFormat: fmt,
        quality: _quality,
        onProgress: (msg, prog) => setState(() { _progressMsg = msg; _progress = prog; }),
      );
      if (out != null) {
        setState(() { _result = out; _success = 'Created PDF with ${_images.length} pages!'; });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(
              fileName: p.basename(out),
              toolUsed: 'Image to PDF',
              date: DateTime.now().toIso8601String().split('T')[0],
              status: 'Completed', filePath: out,
            ),
          );
        }
      } else {
        setState(() => _error = 'Conversion failed.');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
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
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Image to PDF', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [

            // Add images button
            GestureDetector(
              onTap: _pickImages,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: kCyan.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kCyan.withValues(alpha: 0.3)),
                ),
                child: Column(children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: kCyan.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.add_photo_alternate_outlined, color: kCyan, size: 26),
                  ),
                  const SizedBox(height: 8),
                  Text('Add Images (JPG / PNG / WEBP)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground)),
                  const SizedBox(height: 2),
                  Text('${_images.length} image${_images.length == 1 ? '' : 's'} selected',
                      style: TextStyle(fontSize: 11, color: c.mutedFg)),
                ]),
              ),
            ),
            const SizedBox(height: 12),

            // Image preview grid
            if (_images.isNotEmpty) ...[
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const PdfSectionTitle('Images'),
                TextButton(
                  onPressed: () => setState(() { _images.clear(); _result = null; }),
                  child: const Text('Clear all', style: TextStyle(color: kRed, fontSize: 12)),
                ),
              ]),
              GridView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                itemCount: _images.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, crossAxisSpacing: 6, mainAxisSpacing: 6, childAspectRatio: 1,
                ),
                itemBuilder: (_, i) => Stack(fit: StackFit.expand, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(File(_images[i]), fit: BoxFit.cover),
                  ),
                  Positioned(top: 4, right: 4,
                    child: GestureDetector(
                      onTap: () => setState(() { _images.removeAt(i); _result = null; }),
                      child: Container(
                        width: 22, height: 22,
                        decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle),
                        child: const Icon(Icons.close, color: Colors.white, size: 14),
                      ),
                    )),
                  Positioned(bottom: 4, left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
                      child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 10)),
                    )),
                ]),
              ),
              const SizedBox(height: 14),
            ],

            // Page size
            const PdfSectionTitle('Page Size'),
            const SizedBox(height: 8),
            Row(children: _pageSizes.entries.map((e) => Expanded(child: Padding(
              padding: EdgeInsets.only(right: e.key != 'legal' ? 8 : 0),
              child: PdfModeChip(
                label: e.value.$2,
                selected: _pageSize == e.key,
                color: kCyan,
                onTap: () => setState(() => _pageSize = e.key),
              ),
            ))).toList()),
            const SizedBox(height: 2),
            Text(_pageSizes[_pageSize]!.$3, style: TextStyle(fontSize: 11, color: c.mutedFg)),
            const SizedBox(height: 14),

            // Quality
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const PdfSectionTitle('Image Quality'),
              Text('$_quality%', style: const TextStyle(fontSize: 12, color: kCyan, fontWeight: FontWeight.w700)),
            ]),
            Slider(
              value: _quality.toDouble(), min: 30, max: 100, divisions: 14,
              activeColor: kCyan, label: '$_quality%',
              onChanged: (v) => setState(() => _quality = v.round()),
            ),
            const SizedBox(height: 12),

            if (_processing) PdfProgressRow(message: _progressMsg, progress: _progress, color: kCyan),
            if (_error != null)
              Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kRed.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10), border: Border.all(color: kRed.withValues(alpha: 0.2))),
                child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 12))),
            if (_success != null)
              Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kGreen.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10), border: Border.all(color: kGreen.withValues(alpha: 0.2))),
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
            onPressed: _processing || _images.isEmpty ? null : _convert,
            icon: _processing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf, size: 18),
            label: Text(_processing ? 'Converting…' : 'Create PDF'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kCyan, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}
