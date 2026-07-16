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

class PdfRotateScreen extends StatefulWidget {
  const PdfRotateScreen({super.key});
  @override
  State<PdfRotateScreen> createState() => _State();
}

class _State extends State<PdfRotateScreen> {
  String? _pdfPath;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  String _progressMsg = '';
  double _progress = 0;
  int _degrees = 90;

  static const _rotations = [
    (90,  'Rotate 90° Right',  Icons.rotate_right_rounded),
    (270, 'Rotate 90° Left',   Icons.rotate_left_rounded),
    (180, 'Rotate 180°',       Icons.screen_rotation_rounded),
  ];

  Future<void> _rotate() async {
    if (_pdfPath == null) { setState(() => _error = 'Please select a PDF first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _progress = 0; });
    try {
      final out = await PdfService.instance.rotatePdf(
        _pdfPath!, _degrees,
        onProgress: (msg, prog) => setState(() { _progressMsg = msg; _progress = prog; }),
      );
      if (out != null) {
        setState(() { _result = out; _success = 'PDF rotated $_degrees° successfully!'; });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(
              fileName: p.basename(_pdfPath!),
              toolUsed: 'PDF Rotate',
              date: DateTime.now().toIso8601String().split('T')[0],
              status: 'Completed', filePath: out,
            ),
          );
        }
      } else {
        setState(() => _error = 'Rotation failed.');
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
        title: Text('PDF Rotate', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PdfUploadWidget(
              pdfPath: _pdfPath, label: 'Select PDF to rotate',
              onSingle: (path) => setState(() { _pdfPath = path; _result = null; }),
            ),
            const SizedBox(height: 16),

            const PdfSectionTitle('Rotation'),
            const SizedBox(height: 8),
            ..._rotations.map((r) => GestureDetector(
              onTap: () => setState(() { _degrees = r.$1; _result = null; }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _degrees == r.$1 ? kBlue.withValues(alpha: 0.10) : c.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _degrees == r.$1 ? kBlue : c.border, width: _degrees == r.$1 ? 2 : 1),
                ),
                child: Row(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: kBlue.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(r.$3, color: kBlue, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Text(r.$2, style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600,
                      color: _degrees == r.$1 ? kBlue : c.foreground)),
                  const Spacer(),
                  if (_degrees == r.$1)
                    const Icon(Icons.check_circle_rounded, color: kBlue, size: 20),
                ]),
              ),
            )),

            const PdfInfoCard(
              'Applies the selected rotation to ALL pages of the PDF. '
              'The output PDF preserves the original content at the new orientation.',
              Icons.info_outline_rounded, kBlue,
            ),
            const SizedBox(height: 16),

            if (_processing) PdfProgressRow(message: _progressMsg, progress: _progress, color: kBlue),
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
            onPressed: _processing || _pdfPath == null ? null : _rotate,
            icon: _processing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.rotate_right, size: 18),
            label: Text(_processing ? 'Rotating…' : 'Rotate PDF'),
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
