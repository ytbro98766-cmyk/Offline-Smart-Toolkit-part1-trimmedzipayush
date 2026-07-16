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

class DrivingLicenseScreen extends StatefulWidget {
  const DrivingLicenseScreen({super.key});
  @override
  State<DrivingLicenseScreen> createState() => _State();
}

class _State extends State<DrivingLicenseScreen> {
  File?   _inputFront;
  File?   _inputBack;
  String? _result;
  bool    _processing = false;
  String? _error, _success;

  String _side    = 'front'; // front | back | both
  bool   _enhance = true;
  int    _copies  = 1;
  String _format  = 'jpg';

  Future<void> _process() async {
    final hasFront = _inputFront != null;
    final hasBack  = _inputBack  != null;
    if (_side == 'front' && !hasFront) { setState(() => _error = 'Please select the front image.'); return; }
    if (_side == 'back'  && !hasBack)  { setState(() => _error = 'Please select the back image.');  return; }
    if (_side == 'both'  && (!hasFront || !hasBack)) {
      setState(() => _error = 'Please select both front and back images.'); return;
    }

    setState(() { _processing = true; _error = null; _success = null; _result = null; });
    try {
      Future<String> process(String path) async {
        String cur = await DocumentImageService.instance
            .cropToDocumentRatio(path, docType: 'driving') ?? path;
        if (_enhance) cur = await DocumentImageService.instance.enhanceDocumentScan(cur) ?? cur;
        return cur;
      }

      String current;
      if (_side == 'both') {
        final front = await process(_inputFront!.path);
        final back  = await process(_inputBack!.path);
        current = _format == 'pdf'
            ? await DocumentImageService.instance.exportToPdf(
                [front, back], title: 'Driving License') ?? front
            : await DocumentImageService.instance
                .generateMultiCopyLayout(front, copies: 2) ?? front;
      } else {
        final path = _side == 'front' ? _inputFront!.path : _inputBack!.path;
        current = await process(path);
        if (_copies > 1) current = await DocumentImageService.instance
            .generateMultiCopyLayout(current, copies: _copies) ?? current;
        if (_format == 'pdf') current = await DocumentImageService.instance
            .exportToPdf([current]) ?? current;
      }

      setState(() {
        _result = current;
        _success = 'Driving License processed — ${_format.toUpperCase()} ready!';
      });
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(_side == 'back'
                ? (_inputBack?.path ?? '') : (_inputFront?.path ?? '')),
            toolUsed: 'Driving License Tools',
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
    _inputFront = null; _inputBack = null; _result = null; _error = null; _success = null;
  });

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      title: 'Driving License',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        const DocSectionTitle('Select Side'),
        const SizedBox(height: 8),
        Row(children: [
          for (final e in [('front', 'Front'), ('back', 'Back'), ('both', 'Both')])
            Expanded(child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DocModeChip(
                label: e.$2, selected: _side == e.$1, color: kBlue,
                onTap: () => setState(() { _side = e.$1; _result = null; }),
              ),
            )),
        ]),
        const SizedBox(height: 16),

        if (_side == 'front' || _side == 'both')
          ImageUploadWidget(
            onImageSelected: (f) => setState(() { _inputFront = f; _result = null; }),
            currentImage: _inputFront, label: 'Select DL — Front',
          ),
        if (_side == 'both') const SizedBox(height: 12),
        if (_side == 'back' || _side == 'both')
          ImageUploadWidget(
            onImageSelected: (f) => setState(() { _inputBack = f; _result = null; }),
            currentImage: _inputBack, label: 'Select DL — Back',
          ),
        const SizedBox(height: 16),

        const DocSectionTitle('Options'),
        const SizedBox(height: 8),
        DocToggleRow(
          label: 'Enhance Scan Quality', icon: Icons.tune_rounded,
          subtitle: 'Improve contrast and sharpness',
          value: _enhance, color: kBlue,
          onChanged: (v) => setState(() { _enhance = v; _result = null; }),
        ),
        const SizedBox(height: 8),
        const DocAiBadge('Front/Back auto-detection uses AI model when available'),

        if (_side != 'both') ...[
          const SizedBox(height: 16),
          const DocSectionTitle('Print Copies'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8,
            children: [1, 2, 4].map((n) => DocCountChip(
              count: n, selected: _copies == n, color: kBlue,
              onTap: () => setState(() { _copies = n; _result = null; }),
            )).toList(),
          ),
        ],
        const SizedBox(height: 16),

        const DocSectionTitle('Output Format'),
        const SizedBox(height: 8),
        DocFormatSelector(format: _format, color: kBlue,
            onChanged: (f) => setState(() { _format = f; _result = null; })),
        const SizedBox(height: 16),

        const DocInfoCard(
          'DL: 85.6 × 54 mm (credit card size) • "Both" exports front + back together',
          Icons.info_outline_rounded, kBlue,
        ),
      ],
    );
  }
}
