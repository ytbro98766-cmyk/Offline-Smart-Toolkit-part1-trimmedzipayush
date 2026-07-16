import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../widgets/ai_processing_overlay.dart';
import '../../widgets/before_after_viewer.dart';
import '../../services/ai/face_restore_ai.dart';
import '../../services/ai/model_manager.dart';
import '../../providers/theme_provider.dart';

class FaceRestoreScreen extends StatefulWidget {
  const FaceRestoreScreen({super.key});
  @override
  State<FaceRestoreScreen> createState() => _State();
}

class _State extends State<FaceRestoreScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  bool _modelAvailable = false;
  String? _error, _success;
  String _aiStep = '';
  double _aiProgress = 0;
  int _facesRestored = 0;

  @override
  void initState() {
    super.initState();
    _checkModel();
  }

  Future<void> _checkModel() async {
    final ok = await ModelManager.instance.isModelAvailable(AiModel.gfpgan);
    if (mounted) setState(() => _modelAvailable = ok);
  }

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _aiStep = ''; _aiProgress = 0; });

    try {
      final res = await FaceRestoreAI.instance.restoreFaces(
        _input!.path,
        onProgress: (step, prog) => setState(() { _aiStep = step; _aiProgress = prog; }),
      );
      setState(() {
        _result = res.outputPath;
        _facesRestored = res.facesRestored;
        if (res.usedAiModel) {
          _success = 'GFPGAN restored $_facesRestored face${res.facesRestored != 1 ? 's' : ''} in ${res.processingMs}ms!';
        } else if (res.facesRestored == 0) {
          _success = 'No faces detected. Applied sharpness enhancement as fallback.';
        } else {
          _success = 'Enhancement applied (classical fallback — model not loaded).';
        }
      });
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() { _processing = false; _aiStep = ''; _aiProgress = 0; });
    }
  }

  void _reset() => setState(() {
    _input = null; _result = null; _error = null; _success = null;
    _aiStep = ''; _aiProgress = 0; _facesRestored = 0;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Face Restore (GFPGAN)',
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
          label: 'Select photo with faces to restore',
        ),
        const SizedBox(height: 16),

        // Model status card
        ModelStatusCard(
          model: AiModel.gfpgan,
          status: ModelManager.instance.statusOf(AiModel.gfpgan),
        ),
        const SizedBox(height: 12),

        // How it works
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1).withOpacity(0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.2)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.face_retouching_natural, size: 16, color: Color(0xFF6366F1)),
              const SizedBox(width: 8),
              Text('GFPGAN Face Restoration',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            ]),
            const SizedBox(height: 8),
            _Step(n: '1', text: 'MediaPipe detects faces offline', c: c),
            _Step(n: '2', text: 'Each face is cropped to 512×512', c: c),
            _Step(n: '3', text: 'GFPGAN restores fine facial details', c: c),
            _Step(n: '4', text: 'Restored faces blended back seamlessly', c: c),
          ]),
        ),
        const SizedBox(height: 12),

        // Processing overlay
        AiProcessingOverlay(
          model: AiModel.gfpgan,
          currentStep: _aiStep,
          progress: _aiProgress,
          visible: _processing,
        ),

        // Use cases
        const SizedBox(height: 4),
        Text('Best For',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8,
          children: [
            'Old / scanned photos',
            'Blurry faces',
            'Low resolution portraits',
            'Damaged ID photos',
            'Screenshot portraits',
          ].map((t) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: c.muted,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border),
            ),
            child: Text(t, style: TextStyle(fontSize: 11, color: c.foreground)),
          )).toList(),
        ),

        // Before/After result
        if (_result != null) ...[
          const SizedBox(height: 20),
          BeforeAfterViewer(
            beforePath: _input!.path,
            afterPath: _result!,
            beforeLabel: 'Before',
            afterLabel: 'GFPGAN Restored',
            aiEnhanced: true,
            height: 280,
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  final String n, text;
  final dynamic c;
  const _Step({required this.n, required this.text, required this.c});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Row(children: [
      Container(
        width: 20, height: 20,
        decoration: const BoxDecoration(
          color: Color(0xFF6366F1), shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Text(n, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
      ),
      const SizedBox(width: 8),
      Text(text, style: TextStyle(fontSize: 12, color: c.mutedFg as Color)),
    ]),
  );
}
