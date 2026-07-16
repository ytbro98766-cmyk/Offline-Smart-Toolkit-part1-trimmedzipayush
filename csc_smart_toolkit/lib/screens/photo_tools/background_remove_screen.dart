import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../widgets/ai_processing_overlay.dart';
import '../../widgets/before_after_viewer.dart';
import '../../services/image_processing_service.dart';
import '../../services/ai/background_remove_ai.dart';
import '../../services/ai/model_manager.dart';
import '../../providers/theme_provider.dart';

class BackgroundRemoveScreen extends StatefulWidget {
  const BackgroundRemoveScreen({super.key});
  @override
  State<BackgroundRemoveScreen> createState() => _State();
}

class _State extends State<BackgroundRemoveScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  bool _aiMode = true;
  bool _modelAvailable = false;
  bool _resultIsAi = false;
  String _bgOption = 'transparent';
  String? _error, _success;
  String _aiStep = '';
  double _aiProgress = 0;

  final _bgOptions = const [
    _BgOption('transparent', 'Transparent', Colors.grey),
    _BgOption('white',       'White',       Colors.white),
    _BgOption('blue',        'Blue',        Color(0xFF0070C0)),
    _BgOption('red',         'Red',         Colors.red),
  ];

  @override
  void initState() {
    super.initState();
    _checkModel();
  }

  Future<void> _checkModel() async {
    final ok = await ModelManager.instance.isModelAvailable(AiModel.u2net);
    if (mounted) setState(() => _modelAvailable = ok);
  }

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _aiStep = ''; _aiProgress = 0; });

    try {
      if (_aiMode && _modelAvailable) {
        final res = await BackgroundRemoveAI.instance.removeBackground(
          _input!.path,
          outputBg: _bgOption,
          onProgress: (step, prog) => setState(() { _aiStep = step; _aiProgress = prog; }),
        );
        setState(() {
          _result = res.outputPath;
          _resultIsAi = res.usedAiModel;
          _success = res.usedAiModel
              ? 'U2-Net AI removed background in ${res.processingMs}ms!'
              : 'Classical processing used (model not loaded). Tap Download to save.';
        });
      } else {
        // Classical mode
        setState(() { _aiStep = 'Edge-detection processing…'; _aiProgress = 0.5; });
        final out = await ImageProcessingService.instance
            .removeBackground(_input!.path, outputBg: _bgOption);
        setState(() {
          _result = out;
          _resultIsAi = false;
          _success = out != null ? 'Background removed! Tap Download to save.' : null;
          _error = out == null ? 'Processing failed. Try a different image.' : null;
        });
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() { _processing = false; _aiStep = ''; _aiProgress = 0; });
    }
  }

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
    _resultIsAi = false; _aiStep = ''; _aiProgress = 0;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Background Remove',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        // Upload
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; }),
          currentImage: _input,
          label: 'Select photo to remove background',
        ),
        const SizedBox(height: 16),

        // AI Mode Toggle
        AiModeToggle(
          aiEnabled: _aiMode,
          modelAvailable: _modelAvailable,
          onChanged: (v) => setState(() { _aiMode = v; _result = null; }),
        ),
        const SizedBox(height: 12),

        // Model status card
        if (!_modelAvailable)
          ModelStatusCard(
            model: AiModel.u2net,
            status: ModelManager.instance.statusOf(AiModel.u2net),
          ),
        if (!_modelAvailable) const SizedBox(height: 12),

        // AI Processing overlay
        AiProcessingOverlay(
          model: AiModel.u2net,
          currentStep: _aiStep,
          progress: _aiProgress,
          visible: _processing,
        ),

        // Background options
        Text('Output Background',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _bgOptions.map((opt) {
            final sel = _bgOption == opt.value;
            return GestureDetector(
              onTap: () => setState(() { _bgOption = opt.value; _result = null; }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: sel ? c.primary.withOpacity(0.1) : c.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: sel ? c.primary : c.border, width: sel ? 2 : 1),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 16, height: 16,
                    decoration: BoxDecoration(
                      color: opt.previewColor, shape: BoxShape.circle,
                      border: Border.all(color: c.border),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(opt.label, style: TextStyle(
                      fontSize: 13,
                      fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                      color: sel ? c.primary : c.foreground)),
                ]),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Info card
        _InfoCard(
          icon: _aiMode && _modelAvailable
              ? Icons.smart_toy_outlined
              : Icons.info_outline_rounded,
          text: _aiMode && _modelAvailable
              ? 'U2-Net AI model precisely separates subject from background. Best results on portrait photos.'
              : 'Uses edge-detection to remove solid-color backgrounds. Works best on photos with a plain background.',
          color: _aiMode && _modelAvailable
              ? const Color(0xFF8B5CF6)
              : c.primary as Color,
          c: c,
        ),

        // Before/After result
        if (_result != null) ...[
          const SizedBox(height: 20),
          BeforeAfterViewer(
            beforePath: _input!.path,
            afterPath: _result!,
            beforeLabel: 'Original',
            afterLabel: _resultIsAi ? 'AI Removed' : 'Processed',
            aiEnhanced: _resultIsAi,
            height: 260,
          ),
        ],
      ],
    );
  }
}

class _BgOption {
  final String value, label;
  final Color previewColor;
  const _BgOption(this.value, this.label, this.previewColor);
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final dynamic c;
  const _InfoCard({required this.icon, required this.text, required this.color, required this.c});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withOpacity(0.07),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: c.foreground as Color))),
    ]),
  );
}
