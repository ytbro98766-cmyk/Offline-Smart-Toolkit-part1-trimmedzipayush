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

class PanToolsScreen extends StatefulWidget {
  const PanToolsScreen({super.key});
  @override
  State<PanToolsScreen> createState() => _State();
}

class _State extends State<PanToolsScreen> {
  File?   _input;
  String? _result;
  bool    _processing = false;
  String? _error, _success;

  String _cropMode = 'auto';  // auto | manual
  bool   _enhance  = true;
  int    _copies   = 1;       // 1 2 4
  String _format   = 'jpg';

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      String current = _input!.path;
      if (_cropMode == 'auto') {
        current = await DocumentImageService.instance
            .cropToDocumentRatio(current, docType: 'pan') ?? current;
      }
      if (_enhance) {
        current = await DocumentImageService.instance
            .enhanceDocumentScan(current) ?? current;
      }
      if (_copies > 1) {
        current = await DocumentImageService.instance
            .generateMultiCopyLayout(current, copies: _copies) ?? current;
      }
      if (_format == 'pdf') {
        current = await DocumentImageService.instance
            .exportToPdf([current], title: 'PAN Card') ?? current;
      }
      setState(() {
        _result = current;
        _success = 'PAN card processed — ${_format.toUpperCase()} ready!';
      });
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(_input!.path),
            toolUsed: 'PAN Card Tools',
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
      title: 'PAN Card Tools',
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
          currentImage: _input, label: 'Select PAN card photo',
        ),
        const SizedBox(height: 20),

        const DocSectionTitle('Crop Mode'),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DocModeChip(
            label: 'Auto Crop', selected: _cropMode == 'auto', color: kCyan,
            onTap: () => setState(() { _cropMode = 'auto'; _result = null; }),
          )),
          const SizedBox(width: 8),
          Expanded(child: DocModeChip(
            label: 'Manual', selected: _cropMode == 'manual', color: kCyan,
            onTap: () => setState(() { _cropMode = 'manual'; _result = null; }),
          )),
        ]),
        if (_cropMode == 'auto') ...[
          const SizedBox(height: 8),
          const DocAiBadge('Auto crop uses AI model when available — falls back to centre crop'),
        ],
        const SizedBox(height: 16),

        const DocSectionTitle('Options'),
        const SizedBox(height: 8),
        DocToggleRow(
          label: 'Enhance Scan Quality', icon: Icons.tune_rounded,
          subtitle: 'Boost contrast for clearer print output',
          value: _enhance, color: kCyan,
          onChanged: (v) => setState(() { _enhance = v; _result = null; }),
        ),
        const SizedBox(height: 16),

        const DocSectionTitle('Print Copies'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8,
          children: [1, 2, 4].map((n) => DocCountChip(
            count: n, selected: _copies == n, color: kCyan,
            onTap: () => setState(() { _copies = n; _result = null; }),
          )).toList(),
        ),
        const SizedBox(height: 16),

        const DocSectionTitle('Output Format'),
        const SizedBox(height: 8),
        DocFormatSelector(format: _format, color: kCyan,
            onChanged: (f) => setState(() { _format = f; _result = null; })),
        const SizedBox(height: 16),

        const DocInfoCard(
          'PAN Card: 85.6 × 54 mm (standard credit card size) • Up to 4 copies on one A4 sheet',
          Icons.info_outline_rounded, kCyan,
        ),
      ],
    );
  }
}
