import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../widgets/ai_processing_overlay.dart';
import '../../services/ai/ocr_service.dart';
import '../../services/ai/model_manager.dart';
import '../../providers/theme_provider.dart';

class OcrScreen extends StatefulWidget {
  const OcrScreen({super.key});
  @override
  State<OcrScreen> createState() => _State();
}

class _State extends State<OcrScreen> {
  File? _input;
  OcrResult? _result;
  bool _processing = false;
  bool _detModelAvail = false, _recModelAvail = false;
  String? _error, _success;
  String _aiStep = '';
  double _aiProgress = 0;
  bool _showBoxes = true;

  @override
  void initState() {
    super.initState();
    _checkModels();
  }

  Future<void> _checkModels() async {
    final d = await ModelManager.instance.isModelAvailable(AiModel.paddleOcrDet);
    final r = await ModelManager.instance.isModelAvailable(AiModel.paddleOcrRec);
    if (mounted) setState(() { _detModelAvail = d; _recModelAvail = r; });
  }

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _aiStep = ''; _aiProgress = 0; });

    try {
      final res = await OcrService.instance.recognise(
        _input!.path,
        onProgress: (step, prog) => setState(() { _aiStep = step; _aiProgress = prog; }),
      );
      setState(() {
        _result = res;
        if (res.hasText) {
          _success = 'Found ${res.words.length} text region${res.words.length != 1 ? 's' : ''} in ${res.processingMs}ms';
        } else if (res.error != null) {
          _error = res.error;
        } else {
          _error = 'No text detected in the image.';
        }
      });
    } catch (e) {
      setState(() => _error = 'OCR failed: $e');
    } finally {
      setState(() { _processing = false; _aiStep = ''; _aiProgress = 0; });
    }
  }

  void _copyText() {
    if (_result?.fullText.isNotEmpty == true) {
      Clipboard.setData(ClipboardData(text: _result!.fullText));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Text copied to clipboard!'),
            backgroundColor: Color(0xFF10B981)));
    }
  }

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
    _aiStep = ''; _aiProgress = 0;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final modelsReady = _detModelAvail && _recModelAvail;

    return ToolScaffold(
      title: 'OCR — Text Extractor',
      processLabel: 'Extract Text',
      processing: _processing,
      hasResult: _result?.hasText == true,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result?.hasText == true ? _copyText : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
          label: 'Select image with text (Aadhaar, PAN, document…)',
        ),
        const SizedBox(height: 16),

        // Model status cards
        ModelStatusCard(model: AiModel.paddleOcrDet,
            status: ModelManager.instance.statusOf(AiModel.paddleOcrDet)),
        const SizedBox(height: 6),
        ModelStatusCard(model: AiModel.paddleOcrRec,
            status: ModelManager.instance.statusOf(AiModel.paddleOcrRec)),
        const SizedBox(height: 12),

        // Architecture info
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF3B82F6).withOpacity(0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.2)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.document_scanner, size: 16, color: Color(0xFF3B82F6)),
              const SizedBox(width: 8),
              Text('PaddleOCR v3 Architecture',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _ModelPill('Detection', 'DB Text Detector', '2.3 MB',
                  const Color(0xFF3B82F6), _detModelAvail)),
              const SizedBox(width: 8),
              Expanded(child: _ModelPill('Recognition', 'SVTR-LCNet', '10 MB',
                  const Color(0xFF8B5CF6), _recModelAvail)),
            ]),
            if (!modelsReady) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.3)),
                ),
                child: const Row(children: [
                  Icon(Icons.info_outline, size: 14, color: Color(0xFFF59E0B)),
                  SizedBox(width: 6),
                  Expanded(child: Text(
                    'Place models in assets/models/ to enable OCR. See MODEL_README.md for download links.',
                    style: TextStyle(fontSize: 11, color: Color(0xFFF59E0B)),
                  )),
                ]),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 12),

        // Processing overlay
        AiProcessingOverlay(
          model: AiModel.paddleOcrDet,
          currentStep: _aiStep,
          progress: _aiProgress,
          visible: _processing,
        ),

        // OCR Result
        if (_result != null && _result!.hasText) ...[
          const SizedBox(height: 4),
          Row(children: [
            Text('Extracted Text (${_result!.words.length} regions)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const Spacer(),
            Row(children: [
              Text('Show boxes', style: TextStyle(fontSize: 11, color: c.mutedFg)),
              const SizedBox(width: 4),
              Switch(
                value: _showBoxes,
                onChanged: (v) => setState(() => _showBoxes = v),
                activeColor: c.primary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ]),
          ]),
          const SizedBox(height: 8),

          // Full text block
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.muted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Text(
              _result!.fullText,
              style: TextStyle(fontSize: 13, color: c.foreground, height: 1.6),
            ),
          ),
          const SizedBox(height: 8),

          // Copy button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _copyText,
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy All Text'),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.primary,
                side: BorderSide(color: c.primary.withOpacity(0.4)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Word-level results
          Text('Word Regions',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
          const SizedBox(height: 8),
          ...(_result!.words.asMap().entries.map((e) {
            final word = e.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: c.card, borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.border),
              ),
              child: Row(children: [
                Container(
                  width: 24, height: 24,
                  decoration: BoxDecoration(
                    color: c.primary.withOpacity(0.1), shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text('${e.key + 1}',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: c.primary)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(word.text,
                      style: TextStyle(fontSize: 13, color: c.foreground, fontWeight: FontWeight.w500)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('${(word.confidence * 100).round()}%',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF10B981))),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => Clipboard.setData(ClipboardData(text: word.text)),
                  child: Icon(Icons.copy, size: 14, color: c.mutedFg),
                ),
              ]),
            );
          })),
        ],

        // Use cases
        const SizedBox(height: 4),
        Text('Supported Use Cases',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8,
          children: ['Aadhaar Card', 'PAN Card', 'Documents', 'Invoices',
              'Handwritten Notes', 'Street Signs', 'Product Labels']
              .map((t) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: c.muted, borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.border),
                ),
                child: Text(t, style: TextStyle(fontSize: 11, color: c.foreground)),
              )).toList(),
        ),
      ],
    );
  }
}

class _ModelPill extends StatelessWidget {
  final String type, name, size;
  final Color color;
  final bool available;
  const _ModelPill(this.type, this.name, this.size, this.color, this.available);
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(type, style: TextStyle(fontSize: 10, color: c.mutedFg)),
          const Spacer(),
          Icon(available ? Icons.check_circle : Icons.download,
              size: 12, color: available ? const Color(0xFF10B981) : color),
        ]),
        const SizedBox(height: 2),
        Text(name, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        Text(size, style: TextStyle(fontSize: 10, color: c.mutedFg)),
      ]),
    );
  }
}
