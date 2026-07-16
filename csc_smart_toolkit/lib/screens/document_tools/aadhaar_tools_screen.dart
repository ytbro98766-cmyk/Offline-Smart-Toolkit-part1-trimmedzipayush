import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../providers/theme_provider.dart';
import '../../providers/app_provider.dart';
import '../../models/recent_file_model.dart';
import '../../services/document_image_service.dart';
import '../../utils/app_colors.dart';
import 'doc_widgets.dart';

class AadhaarToolsScreen extends StatefulWidget {
  const AadhaarToolsScreen({super.key});
  @override
  State<AadhaarToolsScreen> createState() => _State();
}

class _State extends State<AadhaarToolsScreen> {
  File?   _input;
  String? _result;
  bool    _processing = false;
  String? _error, _success;

  String _cropMode        = 'front';  // front | back | manual
  bool   _colorCorrection = true;
  int    _copies          = 1;        // 1 2 4 6 8
  String _format          = 'jpg';    // jpg | png | pdf

  static const _copyOptions = [1, 2, 4, 6, 8];

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      String current = _input!.path;

      if (_cropMode != 'manual') {
        current = await DocumentImageService.instance
            .cropToDocumentRatio(current, docType: 'aadhaar') ?? current;
      }
      if (_colorCorrection) {
        current = await DocumentImageService.instance
            .enhanceDocumentScan(current) ?? current;
      }
      if (_copies > 1) {
        current = await DocumentImageService.instance
            .generateMultiCopyLayout(current, copies: _copies) ?? current;
      }
      if (_format == 'pdf') {
        current = await DocumentImageService.instance
            .exportToPdf([current],
                title: 'Aadhaar — $_copies cop${_copies == 1 ? 'y' : 'ies'}') ?? current;
      }

      setState(() {
        _result = current;
        _success = 'Aadhaar processed — ${_format.toUpperCase()} ready!';
      });
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(_input!.path),
            toolUsed: 'Aadhaar Tools',
            date: DateTime.now().toIso8601String().split('T')[0],
            status: 'Completed', filePath: _result,
          ),
        );
      }
    } catch (e) {
      setState(() => _error = 'Processing failed: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
  });

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: 'Aadhaar Tools',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
          label: 'Select Aadhaar card photo',
        ),
        const SizedBox(height: 20),

        // ── Crop Mode ───────────────────────────────────────────────────────
        const DocSectionTitle('Crop Mode'),
        const SizedBox(height: 8),
        Row(children: [
          for (final e in [
            ('front',  'Front Auto'),
            ('back',   'Back Auto'),
            ('manual', 'Manual'),
          ])
            Expanded(child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DocModeChip(
                label: e.$2,
                selected: _cropMode == e.$1,
                color: kOrange,
                onTap: () => setState(() { _cropMode = e.$1; _result = null; }),
              ),
            )),
        ]),
        if (_cropMode != 'manual') ...[
          const SizedBox(height: 8),
          const DocAiBadge('Auto crop uses AI model when available — falls back to centre crop'),
        ],
        const SizedBox(height: 16),

        // ── Color Correction ────────────────────────────────────────────────
        const DocSectionTitle('Options'),
        const SizedBox(height: 8),
        DocToggleRow(
          label: 'Color Correction',
          subtitle: 'Boost contrast & brightness for scanned cards',
          icon: Icons.tune_rounded,
          value: _colorCorrection,
          color: kOrange,
          onChanged: (v) => setState(() { _colorCorrection = v; _result = null; }),
        ),
        const SizedBox(height: 16),

        // ── Copy Count ──────────────────────────────────────────────────────
        const DocSectionTitle('Print Copies (A4 Layout)'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8,
          children: _copyOptions.map((n) => DocCountChip(
            count: n, selected: _copies == n, color: kOrange,
            onTap: () => setState(() { _copies = n; _result = null; }),
          )).toList(),
        ),
        const SizedBox(height: 16),

        // ── Output Format ───────────────────────────────────────────────────
        const DocSectionTitle('Output Format'),
        const SizedBox(height: 8),
        DocFormatSelector(
          format: _format, color: kOrange,
          onChanged: (f) => setState(() { _format = f; _result = null; }),
        ),
        const SizedBox(height: 16),

        const DocInfoCard(
          'Standard Aadhaar: 85.6 × 54 mm • Up to 8 copies on one A4 sheet • '
          'PDF output includes title page',
          Icons.info_outline_rounded, kOrange,
        ),
      ],
    );
  }
}
