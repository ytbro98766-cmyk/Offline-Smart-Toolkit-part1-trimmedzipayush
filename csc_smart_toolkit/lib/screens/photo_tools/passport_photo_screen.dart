import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';
import '../../widgets/ai_processing_overlay.dart';
import '../../widgets/before_after_viewer.dart';
import '../../services/image_processing_service.dart';
import '../../services/ai/face_detection_ai.dart';
import '../../services/ai/model_manager.dart';
import '../../providers/theme_provider.dart';

class PassportPhotoScreen extends StatefulWidget {
  const PassportPhotoScreen({super.key});
  @override
  State<PassportPhotoScreen> createState() => _State();
}

class _State extends State<PassportPhotoScreen> {
  File? _input;
  String? _result;
  bool _processing = false;
  bool _faceDetectMode = true;
  bool _resultIsAi = false;
  String? _error, _success;
  String _aiStep = '';
  double _aiProgress = 0;
  int _facesFound = 0;

  String _selectedSize   = 'Passport (35×45 mm)';
  String _selectedBg     = 'white';
  String _selectedCopies = '1';

  static const _sizes = [
    ('Passport (35×45 mm)',   413, 531),
    ('Stamp Size (25×35 mm)', 295, 413),
    ('Visa Photo (2×2 inch)', 600, 600),
    ('50×50 mm',              591, 591),
  ];
  static const _bgOptions   = ['white', 'blue', 'red', 'original'];
  static const _copyOptions = ['1', '2', '4', '6', '8'];

  (int, int) get _dims {
    for (final s in _sizes) {
      if (s.$1 == _selectedSize) return (s.$2, s.$3);
    }
    return (413, 531);
  }

  Future<void> _process() async {
    if (_input == null) { setState(() => _error = 'Please select an image.'); return; }
    setState(() { _processing = true; _error = null; _success = null; _result = null; _aiStep = ''; _aiProgress = 0; _facesFound = 0; });

    try {
      final (w, h) = _dims;

      if (_faceDetectMode) {
        setState(() { _aiStep = 'Detecting face with MediaPipe…'; _aiProgress = 0.2; });
        final faceResult = await FaceDetectionAI.instance.cropPassportFace(
          _input!.path,
          targetWidth: w, targetHeight: h,
          onProgress: (s) => setState(() { _aiStep = s; _aiProgress = 0.5; }),
        );

        if (faceResult != null) {
          // Check face detection result
          final detection = await FaceDetectionAI.instance.detectFaces(_input!.path);
          setState(() { _facesFound = detection.faces.length; });

          // Apply background if needed
          String out = faceResult;
          if (_selectedBg != 'original') {
            setState(() { _aiStep = 'Applying background…'; _aiProgress = 0.8; });
            final bgOut = await ImageProcessingService.instance.makePassportPhoto(
              faceResult, widthPx: w, heightPx: h, bgColor: _selectedBg,
            );
            out = bgOut ?? faceResult;
          }
          setState(() {
            _result = out;
            _resultIsAi = true;
            _success = 'Face detected & centered! ($_facesFound face${_facesFound != 1 ? 's' : ''} found) · Tap Download to save.';
          });
        } else {
          // No face detected — fall back to classical
          setState(() { _aiStep = 'No face detected, using center-crop…'; _aiProgress = 0.7; });
          final out = await ImageProcessingService.instance
              .makePassportPhoto(_input!.path, widthPx: w, heightPx: h, bgColor: _selectedBg);
          setState(() {
            _result = out;
            _resultIsAi = false;
            _success = out != null
                ? 'Passport photo created (center-crop). No face detected for auto-align.'
                : null;
            _error = out == null ? 'Processing failed.' : null;
          });
        }
      } else {
        // Classical mode
        setState(() { _aiStep = 'Creating passport photo…'; _aiProgress = 0.5; });
        final out = await ImageProcessingService.instance
            .makePassportPhoto(_input!.path, widthPx: w, heightPx: h, bgColor: _selectedBg);
        setState(() {
          _result = out;
          _resultIsAi = false;
          _success = out != null ? 'Passport photo created! Tap Download to save.' : null;
          _error  = out == null ? 'Processing failed.' : null;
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
    _resultIsAi = false; _facesFound = 0; _aiStep = ''; _aiProgress = 0;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Passport Photo Maker',
      processing: _processing,
      hasResult: _result != null,
      onProcess: _process,
      onReset: _reset,
      onDownload: _result != null ? () => OpenFilex.open(_result!) : null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        ImageUploadWidget(
          onImageSelected: (f) => setState(() { _input = f; _result = null; _facesFound = 0; }),
          currentImage: _input,
          label: 'Select your photo',
        ),
        const SizedBox(height: 16),

        // Face detection toggle
        GestureDetector(
          onTap: () => setState(() { _faceDetectMode = !_faceDetectMode; _result = null; }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _faceDetectMode
                  ? const Color(0xFF10B981).withOpacity(0.08)
                  : c.muted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _faceDetectMode
                    ? const Color(0xFF10B981)
                    : c.border,
                width: _faceDetectMode ? 2 : 1,
              ),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.face_retouching_natural,
                    size: 20, color: Color(0xFF10B981)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('MediaPipe Face Detection',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700,
                        color: _faceDetectMode ? const Color(0xFF10B981) : c.foreground)),
                Text('Auto-detect & center face • Works offline',
                    style: TextStyle(fontSize: 11, color: c.mutedFg)),
              ])),
              Switch(
                value: _faceDetectMode,
                onChanged: (v) => setState(() { _faceDetectMode = v; _result = null; }),
                activeColor: const Color(0xFF10B981),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // AI processing overlay (face detection)
        AiProcessingOverlay(
          model: AiModel.u2net, // placeholder model for display
          currentStep: _aiStep,
          progress: _aiProgress,
          visible: _processing,
        ),

        // Size selector
        _Label('Photo Size', c),
        const SizedBox(height: 8),
        ...(_sizes.map((s) => _RadioTile(
          title: s.$1, subtitle: '${s.$2}×${s.$3} px',
          selected: _selectedSize == s.$1,
          onTap: () => setState(() => _selectedSize = s.$1), c: c,
        ))),

        const SizedBox(height: 16),
        _Label('Background Color', c),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _bgOptions.map((bg) => _Chip(
            label: bg[0].toUpperCase() + bg.substring(1),
            selected: _selectedBg == bg,
            onTap: () => setState(() => _selectedBg = bg), c: c,
          )).toList(),
        ),

        const SizedBox(height: 16),
        _Label('Print Copies', c),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _copyOptions.map((n) => _Chip(
            label: '$n ${n == '1' ? 'copy' : 'copies'}',
            selected: _selectedCopies == n,
            onTap: () => setState(() => _selectedCopies = n), c: c,
          )).toList(),
        ),

        // Before/After result
        if (_result != null) ...[
          const SizedBox(height: 4),
          BeforeAfterViewer(
            beforePath: _input!.path,
            afterPath: _result!,
            beforeLabel: 'Original',
            afterLabel: _resultIsAi ? 'AI Centred' : 'Cropped',
            aiEnhanced: _resultIsAi,
            height: 240,
          ),
        ],
      ],
    );
  }
}

class _Label extends StatelessWidget {
  final String text; final dynamic c;
  const _Label(this.text, this.c);
  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground as Color));
}

class _RadioTile extends StatelessWidget {
  final String title, subtitle; final bool selected;
  final VoidCallback onTap; final dynamic c;
  const _RadioTile({required this.title, required this.subtitle, required this.selected, required this.onTap, required this.c});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? (c.primary as Color).withOpacity(0.08) : c.card as Color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: selected ? c.primary as Color : c.border as Color, width: selected ? 2 : 1),
      ),
      child: Row(children: [
        Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            size: 18, color: selected ? c.primary as Color : c.mutedFg as Color),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.foreground as Color))),
        Text(subtitle, style: TextStyle(fontSize: 11, color: c.mutedFg as Color)),
      ]),
    ),
  );
}

class _Chip extends StatelessWidget {
  final String label; final bool selected;
  final VoidCallback onTap; final dynamic c;
  const _Chip({required this.label, required this.selected, required this.onTap, required this.c});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? (c.primary as Color).withOpacity(0.1) : c.card as Color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? c.primary as Color : c.border as Color, width: selected ? 2 : 1),
      ),
      child: Text(label, style: TextStyle(
          fontSize: 13, fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? c.primary as Color : c.foreground as Color)),
    ),
  );
}
