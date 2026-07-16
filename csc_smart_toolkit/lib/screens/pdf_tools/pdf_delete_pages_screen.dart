import 'package:file_picker/file_picker.dart';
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

class PdfDeletePagesScreen extends StatefulWidget {
  const PdfDeletePagesScreen({super.key});
  @override
  State<PdfDeletePagesScreen> createState() => _State();
}

class _State extends State<PdfDeletePagesScreen> {
  String? _pdfPath;
  int _pageCount = 0;
  final _rangeCtrl = TextEditingController();
  String? _result;
  bool _processing = false;
  String? _error, _success;
  double _progress = 0;
  String _progressMsg = '';

  @override
  void dispose() { _rangeCtrl.dispose(); super.dispose(); }

  Future<void> _loadPdf(String path) async {
    setState(() { _pdfPath = path; _result = null; _error = null; });
    final count = await PdfService.instance.getPageCount(path);
    setState(() { _pageCount = count; });
  }

  Future<void> _delete() async {
    if (_pdfPath == null) { setState(() => _error = 'Please select a PDF.'); return; }
    final pages = parsePdfPageRange(_rangeCtrl.text, _pageCount);
    if (pages.isEmpty) { setState(() => _error = 'Enter valid page numbers to delete.'); return; }
    if (pages.length >= _pageCount) { setState(() => _error = 'Cannot delete all pages.'); return; }

    setState(() { _processing = true; _error = null; _success = null; _result = null; _progress = 0; });
    try {
      final out = await PdfService.instance.deletePages(
        _pdfPath!, pages,
        onProgress: (msg, prog) => setState(() { _progressMsg = msg; _progress = prog; }),
      );
      if (out != null) {
        final remaining = _pageCount - pages.length;
        setState(() { _result = out; _success = 'Deleted ${pages.length} pages. $remaining pages remaining.'; });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(
              fileName: p.basename(_pdfPath!),
              toolUsed: 'Delete PDF Pages',
              date: DateTime.now().toIso8601String().split('T')[0],
              status: 'Completed', filePath: out,
            ),
          );
        }
      } else {
        setState(() => _error = 'Page deletion failed.');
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
        title: Text('Delete PDF Pages', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PdfUploadWidget(pdfPath: _pdfPath, label: 'Select PDF to edit', onSingle: _loadPdf),
            const SizedBox(height: 16),

            if (_pdfPath != null) ...[
              Row(children: [
                const PdfSectionTitle('Total Pages: '),
                Text('$_pageCount', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kPink)),
              ]),
              const SizedBox(height: 12),
              const PdfSectionTitle('Pages to Delete'),
              const SizedBox(height: 8),
              TextField(
                controller: _rangeCtrl,
                style: TextStyle(color: c.foreground, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'e.g. 2, 4-6, 8',
                  hintStyle: TextStyle(color: c.mutedFg),
                  filled: true, fillColor: c.card,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: c.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: c.border)),
                ),
              ),
              const SizedBox(height: 8),
              const PdfInfoCard(
                'These pages will be REMOVED from the output PDF. '
                'All other pages are kept in their original order.',
                Icons.warning_amber_rounded, kPink,
              ),
            ],
            const SizedBox(height: 16),

            if (_processing) PdfProgressRow(message: _progressMsg, progress: _progress, color: kPink),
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
            onPressed: _processing || _pdfPath == null ? null : _delete,
            icon: _processing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.delete_outline, size: 18),
            label: Text(_processing ? 'Processing…' : 'Delete Pages'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kPink, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}
