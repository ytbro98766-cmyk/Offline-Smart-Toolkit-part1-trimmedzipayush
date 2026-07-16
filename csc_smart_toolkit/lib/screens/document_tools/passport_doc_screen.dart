import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../providers/app_provider.dart';
import '../../models/recent_file_model.dart';
import '../../services/document_image_service.dart';
import '../../utils/app_colors.dart';
import 'doc_widgets.dart';

class PassportDocScreen extends StatefulWidget {
  const PassportDocScreen({super.key});
  @override
  State<PassportDocScreen> createState() => _State();
}

class _State extends State<PassportDocScreen> {
  File?   _input;
  String? _result;
  bool    _processing = false;
  String? _error, _success;

  String _cropType = 'document';  // document | photo
  bool   _enhance  = true;
  int    _copies   = 1;
  String _format   = 'jpg';

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      // Passport page 125×88mm; passport photo (biometric) 35×45mm ≈ Aadhaar ratio
      final docType = _cropType == 'photo' ? 'aadhaar' : 'passport';
      String current = await DocumentImageService.instance
          .cropToDocumentRatio(_input!.path, docType: docType) ?? _input!.path;
      if (_enhance) current = await DocumentImageService.instance
          .enhanceDocumentScan(current) ?? current;
      if (_copies > 1) current = await DocumentImageService.instance
          .generateMultiCopyLayout(current, copies: _copies) ?? current;
      if (_format == 'pdf') current = await DocumentImageService.instance
          .exportToPdf([current], title: 'Passport') ?? current;

      setState(() { _result = current; _success = 'Passport processed — ${_format.toUpperCase()} ready!'; });
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(_input!.path),
            toolUsed: 'Passport Tools',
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
      title: 'Passport Tools',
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
          currentImage: _input, label: 'Select passport image',
        ),
        const SizedBox(height: 20),

        const DocSectionTitle('Crop Type'),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DocModeChip(
            label: 'Document Page', selected: _cropType == 'document', color: kIndigo,
            onTap: () => setState(() { _cropType = 'document'; _result = null; }),
          )),
          const SizedBox(width: 8),
          Expanded(child: DocModeChip(
            label: 'Passport Photo', selected: _cropType == 'photo', color: kIndigo,
            onTap: () => setState(() { _cropType = 'photo'; _result = null; }),
          )),
        ]),
        const SizedBox(height: 8),
        DocInfoCard(
          _cropType == 'photo'
              ? 'Passport Photo: 35 × 45 mm — print-ready biometric size'
              : 'Passport Document Page: 125 × 88 mm — booklet data page',
          Icons.crop_rounded, kIndigo,
        ),
        const SizedBox(height: 16),

        const DocSectionTitle('Options'),
        const SizedBox(height: 8),
        DocToggleRow(
          label: 'Enhance Quality', icon: Icons.tune_rounded,
          subtitle: 'Boost contrast and sharpness',
          value: _enhance, color: kIndigo,
          onChanged: (v) => setState(() { _enhance = v; _result = null; }),
        ),
        const SizedBox(height: 8),
        const DocAiBadge('Auto detection uses AI model when available'),
        const SizedBox(height: 16),

        const DocSectionTitle('Print Copies'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8,
          children: [1, 2, 4, 6].map((n) => DocCountChip(
            count: n, selected: _copies == n, color: kIndigo,
            onTap: () => setState(() { _copies = n; _result = null; }),
          )).toList(),
        ),
        const SizedBox(height: 16),

        const DocSectionTitle('Output Format'),
        const SizedBox(height: 8),
        DocFormatSelector(format: _format, color: kIndigo,
            onChanged: (f) => setState(() { _format = f; _result = null; })),
      ],
    );
  }
}
