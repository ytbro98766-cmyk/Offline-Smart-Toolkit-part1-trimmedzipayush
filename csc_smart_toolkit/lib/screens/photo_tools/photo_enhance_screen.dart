import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../widgets/ai_processing_overlay.dart';
import '../../widgets/before_after_viewer.dart';
import '../../services/image_processing_service.dart';
import '../../services/ai/photo_enhance_ai.dart';
import '../../services/ai/model_manager.dart';
import '../../providers/theme_provider.dart';

class PhotoEnhanceScreen extends StatefulWidget {
  const PhotoEnhanceScreen({super.key});
  @override
  State<PhotoEnhanceScreen> createState() => _State();
}

class _State extends State<PhotoEnhanceScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  bool _aiMode = false;           // off by default (ESRGAN is large)
  bool _modelAvailable = false;
  bool _resultIsAi = false;
  String? _error, _success;
  String _aiStep = '';
  double _aiProgress = 0;

  double _brightness = 0;
  double _contrast   = 0;
  double _saturation = 0;

  @override
  void initState() {
    super.initState();
    _checkModel();
  }

  Future<void> _checkModel() async {
    final ok = await ModelManager.instance.isModelAvailable(AiModel.realEsrgan);
    if (mounted) setState(() => _modelAvailable = ok);
  }

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _aiStep = ''; _aiProgress = 0; });

    try {
      if (_aiMode && _modelAvailable) {
        final res = await PhotoEnhanceAI.instance.enhance(
          _input!.path,
          brightness: _brightness,
          contrast:   _contrast,
          saturation: _saturation,
          onProgress: (step, prog) => setState(() { _aiStep = step; _aiProgress = prog; }),
        );
        setState(() {
          _result = res.outputPath;
          _resultIsAi = res.usedAiModel;
          final scaleLabel = res.usedAiModel ? ' (${res.scaleFactor}× upscaled)' : '';
          _success = 'Enhancement complete$scaleLabel — ${res.processingMs}ms';
        });
      } else {
        setState(() { _aiStep = 'Applying adjustments…'; _aiProgress = 0.5; });
        final out = await ImageProcessingService.instance.enhance(
          _input!.path,
          brightness: _brightness,
          contrast:   _contrast,
          saturation: _saturation,
        );
        setState(() {
          _result = out;
          _resultIsAi = false;
          _success = out != null ? 'Enhancement applied!' : null;
          _error  = out == null ? 'Processing failed.' : null;
        });
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() { _processing = false; _aiStep = ''; _aiProgress = 0; });
    }
  }

  void _autoEnhance() => setState(() {
    _brightness = 0.05; _contrast = 0.1; _saturation = 0.1; _result = null;
  });

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
    _brightness = 0; _contrast = 0; _saturation = 0;
    _resultIsAi = false; _aiStep = ''; _aiProgress = 0;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Photo Enhance',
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
        ),
        const SizedBox(height: 16),

        // AI Mode toggle (Real-ESRGAN)
        AiModeToggle(
          aiEnabled: _aiMode,
          modelAvailable: _modelAvailable,
          onChanged: (v) => setState(() { _aiMode = v; _result = null; }),
        ),

        // AI info banner
        if (_aiMode && _modelAvailable) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.2)),
            ),
            child: Row(children: [
              const Icon(Icons.upgrade_rounded, size: 16, color: Color(0xFF8B5CF6)),
              const SizedBox(width: 8),
              Expanded(child: Text(
                'Real-ESRGAN will upscale image 4× using AI super-resolution. '
                'Tone sliders are applied on top.',
                style: TextStyle(fontSize: 11, color: c.mutedFg),
              )),
            ]),
          ),
        ],
        if (!_modelAvailable && _aiMode) ...[
          const SizedBox(height: 8),
          ModelStatusCard(
            model: AiModel.realEsrgan,
            status: ModelManager.instance.statusOf(AiModel.realEsrgan),
          ),
        ],
        const SizedBox(height: 16),

        // AI Processing overlay
        AiProcessingOverlay(
          model: AiModel.realEsrgan,
          currentStep: _aiStep,
          progress: _aiProgress,
          visible: _processing && (_aiMode && _modelAvailable),
        ),

        // Tone controls (always visible)
        Row(children: [
          Text('Tone Adjustments',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: _autoEnhance,
            icon: const Icon(Icons.auto_awesome_rounded, size: 15),
            label: const Text('Auto', style: TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              foregroundColor: c.primary,
              side: BorderSide(color: c.primary.withOpacity(0.4)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ]),
        const SizedBox(height: 8),
        _SliderRow(label: 'Brightness', value: _brightness, icon: Icons.brightness_6_outlined,
            color: const Color(0xFFF59E0B),
            onChanged: (v) => setState(() { _brightness = v; _result = null; }), c: c),
        _SliderRow(label: 'Contrast', value: _contrast, icon: Icons.contrast_rounded,
            color: const Color(0xFF6366F1),
            onChanged: (v) => setState(() { _contrast = v; _result = null; }), c: c),
        _SliderRow(label: 'Saturation', value: _saturation, icon: Icons.palette_outlined,
            color: const Color(0xFFEC4899),
            onChanged: (v) => setState(() { _saturation = v; _result = null; }), c: c),

        // Before/After result
        if (_result != null) ...[
          BeforeAfterViewer(
            beforePath: _input!.path,
            afterPath: _result!,
            beforeLabel: 'Original',
            afterLabel: _resultIsAi ? 'AI 4× Enhanced' : 'Enhanced',
            aiEnhanced: _resultIsAi,
            height: 260,
          ),
        ],
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  final ValueChanged<double> onChanged;
  final dynamic c;
  const _SliderRow({required this.label, required this.value, required this.icon,
      required this.color, required this.onChanged, required this.c});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(children: [
      Row(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.foreground as Color)),
        const Spacer(),
        Text('${(value * 100).round() > 0 ? '+' : ''}${(value * 100).round()}%',
            style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w600)),
      ]),
      Slider(
        value: value, min: -0.5, max: 0.5, divisions: 20,
        activeColor: color, onChanged: onChanged,
      ),
    ]),
  );
}
