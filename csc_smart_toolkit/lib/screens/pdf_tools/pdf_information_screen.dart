import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/pdf_service.dart';
import '../../utils/app_colors.dart';
import 'pdf_widgets.dart';

class PdfInformationScreen extends StatefulWidget {
  const PdfInformationScreen({super.key});
  @override
  State<PdfInformationScreen> createState() => _State();
}

class _State extends State<PdfInformationScreen> {
  String? _pdfPath;
  Map<String, String> _info = {};
  bool _loading = false;
  String? _error;

  Future<void> _loadInfo(String path) async {
    setState(() { _pdfPath = path; _loading = true; _info = {}; _error = null; });
    try {
      final info = await PdfService.instance.getPdfInfo(path);
      if (info.isEmpty) {
        setState(() => _error = 'Could not read PDF information.');
      } else {
        setState(() => _info = info);
      }
    } catch (e) {
      setState(() => _error = 'Error reading PDF: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _copyAll() {
    final text = _info.entries.map((e) => '${e.key}: ${e.value}').join('\n');
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Copied to clipboard'), duration: Duration(seconds: 2),
    ));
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
        title: Text('PDF Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        actions: [
          if (_info.isNotEmpty)
            IconButton(icon: const Icon(Icons.copy_rounded, size: 20), onPressed: _copyAll,
                tooltip: 'Copy all'),
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PdfUploadWidget(pdfPath: _pdfPath, label: 'Select PDF to inspect', onSingle: _loadInfo),
          const SizedBox(height: 16),

          if (_loading) ...[
            const Center(child: CircularProgressIndicator(color: kIndigo)),
            const SizedBox(height: 12),
            const Center(child: Text('Reading PDF…', style: TextStyle(fontSize: 13))),
          ],

          if (_error != null)
            Container(padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kRed.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kRed.withValues(alpha: 0.2))),
              child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 12))),

          if (_info.isNotEmpty) ...[
            // Big stats row
            Row(children: [
              _BigStat('Pages', _info['pages'] ?? '–', Icons.pages_rounded, kIndigo),
              const SizedBox(width: 10),
              _BigStat('File Size', _info['size'] ?? '–', Icons.storage_rounded, kBlue),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              _BigStat('Width', _info['width'] ?? '–', Icons.straighten_rounded, kGreen),
              const SizedBox(width: 10),
              _BigStat('Height', _info['height'] ?? '–', Icons.height_rounded, kAmber),
            ]),
            const SizedBox(height: 16),

            // Detail rows
            Container(
              decoration: BoxDecoration(
                color: c.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border),
              ),
              child: Column(children: [
                _InfoRow('File Name', _info['fileName'] ?? '–', c, first: true),
                _InfoRow('Total Pages', '${_info['pages']} page${_info['pages'] != '1' ? 's' : ''}', c),
                _InfoRow('File Size', _info['size'] ?? '–', c),
                _InfoRow('Page Width', _info['width'] ?? '–', c),
                _InfoRow('Page Height', _info['height'] ?? '–', c),
                if (_pdfPath != null) _InfoRow('Full Path', _pdfPath!, c, mono: true, last: true),
              ]),
            ),
            const SizedBox(height: 16),
            const PdfInfoCard(
              'Information is extracted by rendering the first page. '
              'For PDFs with mixed page sizes, dimensions show the first page only.',
              Icons.info_outline_rounded, kIndigo,
            ),
          ],
        ]),
      ),
    );
  }
}

class _BigStat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _BigStat(this.label, this.value, this.icon, this.color);
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Expanded(child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: c.mutedFg)),
      ]),
    ));
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  final dynamic c;
  final bool mono, first, last;
  const _InfoRow(this.label, this.value, this.c, {this.mono = false, this.first = false, this.last = false});
  @override
  Widget build(BuildContext context) => Column(children: [
    if (!first) Divider(height: 1, color: c.border),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 100, child: Text(label, style: TextStyle(fontSize: 12, color: c.mutedFg))),
        Expanded(child: Text(value, style: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, color: c.foreground,
          fontFamily: mono ? 'monospace' : null,
        ), textAlign: TextAlign.right)),
      ]),
    ),
  ]);
}
