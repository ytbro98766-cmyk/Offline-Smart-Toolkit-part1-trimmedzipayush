import 'dart:io';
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

class PdfSplitScreen extends StatefulWidget {
  const PdfSplitScreen({super.key});
  @override
  State<PdfSplitScreen> createState() => _State();
}

class _State extends State<PdfSplitScreen> {
  String? _pdfPath;
  int _pageCount = 0;
  int _splitEvery = 1;
  List<String> _outputs = [];
  bool _processing = false;
  String? _error, _success;
  String _progressMsg = '';
  double _progress = 0;

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom, allowedExtensions: ['pdf'],
    );
    if (result?.files.single.path != null) {
      final path = result!.files.single.path!;
      setState(() { _pdfPath = path; _outputs = []; _error = null; _success = null; });
      final count = await PdfService.instance.getPageCount(path);
      setState(() { _pageCount = count; _splitEvery = (count / 2).ceil().clamp(1, count); });
    }
  }

  Future<void> _split() async {
    if (_pdfPath == null) { setState(() => _error = 'Please select a PDF first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _outputs = []; _progress = 0; });
    try {
      final outs = await PdfService.instance.splitPdf(
        _pdfPath!, _splitEvery,
        onProgress: (msg, prog) => setState(() { _progressMsg = msg; _progress = prog; }),
      );
      if (outs != null && outs.isNotEmpty) {
        setState(() { _outputs = outs; _success = 'Split into ${outs.length} PDF files!'; });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(
              fileName: p.basename(_pdfPath!),
              toolUsed: 'PDF Split',
              date: DateTime.now().toIso8601String().split('T')[0],
              status: 'Completed', filePath: outs.first,
            ),
          );
        }
      } else {
        setState(() => _error = 'Split failed. Please try a different PDF.');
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
    final parts = _pageCount > 0 ? (_pageCount / _splitEvery).ceil() : 0;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('PDF Split', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PdfUploadWidget(
              pdfPath: _pdfPath, label: 'Select PDF to split',
              onSingle: (path) async {
                setState(() { _pdfPath = path; _outputs = []; });
                final count = await PdfService.instance.getPageCount(path);
                setState(() { _pageCount = count; _splitEvery = (count / 2).ceil().clamp(1, count); });
              },
            ),
            const SizedBox(height: 16),

            if (_pdfPath != null) ...[
              // Stats row
              Row(children: [
                _StatChip('Total Pages', '$_pageCount', kAmber),
                const SizedBox(width: 8),
                _StatChip('Output Files', '$parts', kOrange),
              ]),
              const SizedBox(height: 16),

              // Split every N pages
              Row(children: [
                const PdfSectionTitle('Split every'),
                const Spacer(),
                Text('$_splitEvery pages → $parts files',
                    style: TextStyle(fontSize: 12, color: kAmber, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 8),
              Slider(
                value: _splitEvery.toDouble(),
                min: 1, max: _pageCount.toDouble().clamp(1, 100),
                divisions: (_pageCount - 1).clamp(1, 99),
                activeColor: kAmber,
                label: '$_splitEvery',
                onChanged: (v) => setState(() => _splitEvery = v.round()),
              ),
              const SizedBox(height: 8),
              const PdfInfoCard(
                'Each output file will contain the selected number of pages. '
                'The last file may contain fewer pages.',
                Icons.info_outline_rounded, kAmber,
              ),
            ],
            const SizedBox(height: 16),

            if (_processing)
              PdfProgressRow(message: _progressMsg, progress: _progress, color: kAmber),

            if (_error != null)
              _Banner(_error!, isError: true),

            if (_success != null) ...[
              _Banner(_success!, isError: false),
              const SizedBox(height: 8),
              ..._outputs.asMap().entries.map((e) => GestureDetector(
                onTap: () => OpenFilex.open(e.value),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: c.card, borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.border),
                  ),
                  child: Row(children: [
                    const Icon(Icons.picture_as_pdf, color: kAmber, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Part ${e.key + 1}: ${p.basename(e.value)}',
                        style: TextStyle(fontSize: 12, color: c.foreground))),
                    const Icon(Icons.open_in_new_rounded, size: 14, color: kAmber),
                  ]),
                ),
              )),
            ],
            const SizedBox(height: 80),
          ]),
        )),

        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.border))),
          child: ElevatedButton.icon(
            onPressed: _processing || _pdfPath == null ? null : _split,
            icon: _processing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.content_cut, size: 18),
            label: Text(_processing ? 'Splitting…' : 'Split PDF'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kAmber, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatChip(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: TextStyle(fontSize: 10, color: c.mutedFg)),
      ]),
    ));
  }
}

class _Banner extends StatelessWidget {
  final String text;
  final bool isError;
  const _Banner(this.text, {required this.isError});
  @override
  Widget build(BuildContext context) {
    final color = isError ? kRed : kGreen;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        Icon(isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: color, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(color: color, fontSize: 12))),
      ]),
    );
  }
}
