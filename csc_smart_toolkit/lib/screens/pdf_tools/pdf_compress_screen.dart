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

class PdfCompressScreen extends StatefulWidget {
  const PdfCompressScreen({super.key});
  @override
  State<PdfCompressScreen> createState() => _State();
}

class _State extends State<PdfCompressScreen> {
  String? _pdfPath;
  String? _result;
  bool _processing = false;
  String? _error, _success;
  String _progressMsg = '';
  double _progress = 0;

  // low=high quality, high=smallest file
  String _level = 'medium'; // low | medium | high
  static const _levels = {
    'low':    (85, 'Low Compression',    'Best quality, modest size reduction',  kGreen),
    'medium': (65, 'Medium Compression', 'Balanced quality and size',            kAmber),
    'high':   (40, 'High Compression',   'Smallest size, reduced quality',       kOrange),
  };

  int get _quality => _levels[_level]!.$1;

  int _origSize = 0;
  int _newSize  = 0;

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom, allowedExtensions: ['pdf'],
    );
    if (result?.files.single.path != null) {
      final path = result!.files.single.path!;
      setState(() { _pdfPath = path; _result = null; _newSize = 0; });
      _origSize = await File(path).length();
      setState(() {});
    }
  }

  Future<void> _compress() async {
    if (_pdfPath == null) { setState(() => _error = 'Please select a PDF first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _progress = 0; });
    try {
      final out = await PdfService.instance.compressPdf(
        _pdfPath!, _quality,
        onProgress: (msg, prog) => setState(() { _progressMsg = msg; _progress = prog; }),
      );
      if (out != null) {
        _newSize = await File(out).length();
        final saved = _origSize - _newSize;
        final pct = _origSize > 0 ? (saved / _origSize * 100).round() : 0;
        setState(() {
          _result = out;
          _success = 'Compressed! Saved ${_fmtBytes(saved)} ($pct%)';
        });
        if (mounted) {
          await Provider.of<AppProvider>(context, listen: false).addRecentFile(
            RecentFileModel(
              fileName: p.basename(_pdfPath!),
              toolUsed: 'PDF Compress',
              date: DateTime.now().toIso8601String().split('T')[0],
              status: 'Completed', filePath: out,
            ),
          );
        }
      } else {
        setState(() => _error = 'Compression failed.');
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
    final lvl = _levels[_level]!;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('PDF Compress', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PdfUploadWidget(pdfPath: _pdfPath, label: 'Select PDF to compress', onSingle: (path) async {
              setState(() { _pdfPath = path; _result = null; });
              _origSize = await File(path).length();
              setState(() {});
            }),
            const SizedBox(height: 16),

            // Compression level
            const PdfSectionTitle('Compression Level'),
            const SizedBox(height: 8),
            ..._levels.entries.map((e) => GestureDetector(
              onTap: () => setState(() { _level = e.key; _result = null; }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _level == e.key ? e.value.$4.withValues(alpha: 0.10) : c.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _level == e.key ? e.value.$4 : c.border,
                    width: _level == e.key ? 2 : 1,
                  ),
                ),
                child: Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: e.value.$4.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.compress, color: e.value.$4, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.value.$2, style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700,
                        color: _level == e.key ? e.value.$4 : c.foreground)),
                    Text(e.value.$3, style: TextStyle(fontSize: 11, color: c.mutedFg)),
                  ])),
                  if (_level == e.key)
                    Icon(Icons.check_circle_rounded, color: e.value.$4, size: 20),
                ]),
              ),
            )),

            // Size stats
            if (_pdfPath != null || _result != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                _SizeCard('Original', _fmtBytes(_origSize), kRed),
                if (_newSize > 0) ...[
                  const SizedBox(width: 8),
                  _SizeCard('Compressed', _fmtBytes(_newSize), kGreen),
                  const SizedBox(width: 8),
                  _SizeCard('Saved',
                      _origSize > 0 ? '${((_origSize - _newSize) / _origSize * 100).round()}%' : '–',
                      kOrange),
                ],
              ]),
            ],
            const SizedBox(height: 16),

            if (_processing)
              PdfProgressRow(message: _progressMsg, progress: _progress, color: lvl.$4),

            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: kRed.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kRed.withValues(alpha: 0.2))),
                child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 12)),
              ),
            if (_success != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: kGreen.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kGreen.withValues(alpha: 0.2))),
                child: Row(children: [
                  const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_success!, style: const TextStyle(color: kGreen, fontSize: 12))),
                  TextButton(onPressed: () => OpenFilex.open(_result!),
                      child: const Text('Open', style: TextStyle(color: kGreen, fontSize: 12))),
                ]),
              ),
            const SizedBox(height: 80),
          ]),
        )),

        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.border))),
          child: ElevatedButton.icon(
            onPressed: _processing || _pdfPath == null ? null : _compress,
            icon: _processing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.compress, size: 18),
            label: Text(_processing ? 'Compressing…' : 'Compress PDF'),
            style: ElevatedButton.styleFrom(
              backgroundColor: lvl.$4, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }

  static String _fmtBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }
}

class _SizeCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _SizeCard(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: TextStyle(fontSize: 10, color: c.mutedFg)),
      ]),
    ));
  }
}
