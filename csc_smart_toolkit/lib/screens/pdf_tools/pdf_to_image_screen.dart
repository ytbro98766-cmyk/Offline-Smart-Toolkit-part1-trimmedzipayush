import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../../models/recent_file_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/pdf_service.dart';
import '../../utils/app_colors.dart';
import 'pdf_widgets.dart';

class PdfToImageScreen extends StatefulWidget {
  const PdfToImageScreen({super.key});
  @override
  State<PdfToImageScreen> createState() => _State();
}

class _State extends State<PdfToImageScreen> {
  String? _pdfPath;
  int _pageCount = 0;
  String _format = 'jpg'; // jpg | png
  double _dpi = 150;
  String _pages = 'all'; // all | custom
  final _pagesCtrl = TextEditingController();
  List<String> _outputs = [];
  bool _processing = false;
  String? _error, _success;
  double _progress = 0;
  String _progressMsg = '';

  @override
  void dispose() { _pagesCtrl.dispose(); super.dispose(); }

  Future<void> _loadPdf(String path) async {
    setState(() { _pdfPath = path; _outputs = []; _error = null; _success = null; });
    final count = await PdfService.instance.getPageCount(path);
    setState(() { _pageCount = count; });
  }

  Future<void> _convert() async {
    if (_pdfPath == null) { setState(() => _error = 'Please select a PDF.'); return; }
    List<int>? pageNums;
    if (_pages == 'custom' && _pagesCtrl.text.isNotEmpty) {
      pageNums = parsePdfPageRange(_pagesCtrl.text, _pageCount);
      if (pageNums.isEmpty) { setState(() => _error = 'Enter valid page numbers.'); return; }
    }

    setState(() { _processing = true; _error = null; _success = null; _outputs = []; _progress = 0; });
    try {
      final outs = await PdfService.instance.pdfToImages(
        _pdfPath!, format: _format, dpi: _dpi, pageNumbers: pageNums,
        onProgress: (msg, prog) => setState(() { _progressMsg = msg; _progress = prog; }),
      );
      if (outs != null && outs.isNotEmpty) {
        setState(() { _outputs = outs; _success = 'Exported ${outs.length} image${outs.length > 1 ? 's' : ''}!'; });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(
              fileName: p.basename(_pdfPath!),
              toolUsed: 'PDF to Image',
              date: DateTime.now().toIso8601String().split('T')[0],
              status: 'Completed', filePath: outs.first,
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
        title: Text('PDF to Image', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PdfUploadWidget(pdfPath: _pdfPath, label: 'Select PDF to convert', onSingle: _loadPdf),
            const SizedBox(height: 16),

            if (_pdfPath != null) ...[
              // Stats
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _Stat('Pages', '$_pageCount', kPurple),
                  _Stat('Format', _format.toUpperCase(), kBlue),
                  _Stat('DPI', '${_dpi.round()}', kGreen),
                ]),
              ),
              const SizedBox(height: 14),

              // Format
              const PdfSectionTitle('Output Format'),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: PdfModeChip(label: 'JPG', selected: _format == 'jpg', color: kPurple,
                    onTap: () => setState(() => _format = 'jpg'))),
                const SizedBox(width: 10),
                Expanded(child: PdfModeChip(label: 'PNG', selected: _format == 'png', color: kPurple,
                    onTap: () => setState(() => _format = 'png'))),
              ]),
              const SizedBox(height: 14),

              // DPI
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const PdfSectionTitle('Resolution'),
                Text('${_dpi.round()} DPI', style: const TextStyle(fontSize: 12, color: kPurple, fontWeight: FontWeight.w700)),
              ]),
              Slider(
                value: _dpi, min: 72, max: 300, divisions: 8,
                activeColor: kPurple, label: '${_dpi.round()}',
                onChanged: (v) => setState(() => _dpi = v.roundToDouble()),
              ),
              const SizedBox(height: 10),

              // Pages
              const PdfSectionTitle('Pages to Convert'),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: PdfModeChip(label: 'All Pages', selected: _pages == 'all', color: kPurple,
                    onTap: () => setState(() => _pages = 'all'))),
                const SizedBox(width: 10),
                Expanded(child: PdfModeChip(label: 'Custom Range', selected: _pages == 'custom', color: kPurple,
                    onTap: () => setState(() => _pages = 'custom'))),
              ]),
              if (_pages == 'custom') ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _pagesCtrl,
                  style: TextStyle(color: c.foreground, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'e.g. 1-3, 5, 7',
                    hintStyle: TextStyle(color: c.mutedFg),
                    filled: true, fillColor: c.card,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),

            if (_processing) PdfProgressRow(message: _progressMsg, progress: _progress, color: kPurple),
            if (_error != null)
              Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kRed.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kRed.withValues(alpha: 0.2))),
                child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 12))),
            if (_success != null) ...[
              Container(padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kGreen.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kGreen.withValues(alpha: 0.2))),
                child: Row(children: [
                  const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 16),
                  const SizedBox(width: 8),
                  Text(_success!, style: const TextStyle(color: kGreen, fontSize: 12)),
                ])),
              const SizedBox(height: 8),
              // Image thumbnails
              GridView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                itemCount: _outputs.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, crossAxisSpacing: 6, mainAxisSpacing: 6, childAspectRatio: 0.75,
                ),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => OpenFilex.open(_outputs[i]),
                  child: Stack(fit: StackFit.expand, children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(File(_outputs[i]), fit: BoxFit.cover),
                    ),
                    Positioned(bottom: 0, left: 0, right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(8), bottomRight: Radius.circular(8)),
                        ),
                        child: Text('Page ${i + 1}', textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 10)),
                      )),
                  ]),
                ),
              ),
            ],
            const SizedBox(height: 80),
          ]),
        )),

        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.border))),
          child: ElevatedButton.icon(
            onPressed: _processing || _pdfPath == null ? null : _convert,
            icon: _processing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.photo_library, size: 18),
            label: Text(_processing ? 'Exporting…' : 'Export as ${_format.toUpperCase()}'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kPurple, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Stat(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
    Text(label, style: TextStyle(fontSize: 10, color: context.watch<ThemeProvider>().colors.mutedFg)),
  ]);
}
