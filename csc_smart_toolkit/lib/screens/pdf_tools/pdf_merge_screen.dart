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

class PdfMergeScreen extends StatefulWidget {
  const PdfMergeScreen({super.key});
  @override
  State<PdfMergeScreen> createState() => _State();
}

class _State extends State<PdfMergeScreen> {
  final List<String> _paths = [];
  String? _result;
  bool _processing = false;
  String? _error, _success;
  String _progressMsg = '';
  double _progress = 0;

  Future<void> _addPdfs() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
    );
    if (result != null) {
      setState(() {
        _paths.addAll(result.paths.whereType<String>());
        _result = null;
      });
    }
  }

  Future<void> _merge() async {
    if (_paths.length < 2) {
      setState(() => _error = 'Please add at least 2 PDF files to merge.');
      return;
    }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _progress = 0; });
    try {
      final out = await PdfService.instance.mergePdfs(
        _paths,
        onProgress: (msg, prog) => setState(() { _progressMsg = msg; _progress = prog; }),
      );
      if (out != null) {
        setState(() { _result = out; _success = 'Merged ${_paths.length} PDFs successfully!'; });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(
              fileName: p.basename(out),
              toolUsed: 'PDF Merge',
              date: DateTime.now().toIso8601String().split('T')[0],
              status: 'Completed', filePath: out,
            ),
          );
        }
      } else {
        setState(() => _error = 'Merge failed. Ensure files are valid PDFs.');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _reset() => setState(() { _paths.clear(); _result = null; _error = null; _success = null; });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('PDF Merge', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Info
            const PdfInfoCard(
              'Select 2 or more PDFs to combine. Pages are added in the order shown — drag to reorder.',
              Icons.merge_type, kRed,
            ),
            const SizedBox(height: 16),

            // File list
            const PdfSectionTitle('Selected PDFs'),
            const SizedBox(height: 8),
            if (_paths.isEmpty)
              GestureDetector(
                onTap: _addPdfs,
                child: Container(
                  height: 100,
                  decoration: BoxDecoration(
                    color: c.muted, borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.border),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.picture_as_pdf_outlined, color: c.mutedFg, size: 32),
                    const SizedBox(height: 8),
                    Text('Tap to add PDF files', style: TextStyle(color: c.mutedFg, fontSize: 13)),
                  ]),
                ),
              )
            else
              MultiPdfList(
                paths: _paths,
                color: kRed,
                onRemove: (i) => setState(() { _paths.removeAt(i); _result = null; }),
                onAdd: _addPdfs,
              ),
            const SizedBox(height: 16),

            // Progress
            if (_processing) ...[
              PdfProgressRow(message: _progressMsg, progress: _progress, color: kRed),
              const SizedBox(height: 16),
            ],

            // Error / Success
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kRed.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kRed.withValues(alpha: 0.2)),
                ),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: kRed, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 12))),
                ]),
              ),
            if (_success != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kGreen.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kGreen.withValues(alpha: 0.2)),
                ),
                child: Row(children: [
                  const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_success!, style: const TextStyle(color: kGreen, fontSize: 12))),
                  TextButton(
                    onPressed: () => OpenFilex.open(_result!),
                    child: const Text('Open', style: TextStyle(color: kGreen, fontSize: 12)),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 80),
          ]),
        )),

        // Bottom actions
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.border))),
          child: Row(children: [
            if (_paths.isNotEmpty)
              OutlinedButton.icon(
                onPressed: _processing ? null : _reset,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.mutedFg, side: BorderSide(color: c.border),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            if (_paths.isNotEmpty) const SizedBox(width: 10),
            Expanded(child: ElevatedButton.icon(
              onPressed: _processing || _paths.length < 2 ? null : _merge,
              icon: _processing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.merge_type, size: 18),
              label: Text(_processing ? 'Merging…' : 'Merge ${_paths.length} PDFs'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kRed, foregroundColor: Colors.white,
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
