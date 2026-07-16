import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/advanced_image_service.dart';
import '../../services/database_service.dart';
import '../../widgets/tool_scaffold.dart';
import '../../widgets/image_upload_widget.dart';

class AdvancedEnhanceScreen extends StatefulWidget {
  const AdvancedEnhanceScreen({super.key});
  @override
  State<AdvancedEnhanceScreen> createState() => _AdvancedEnhanceScreenState();
}

class _AdvancedEnhanceScreenState extends State<AdvancedEnhanceScreen> {
  String? _inputPath, _resultPath;
  bool _processing = false;
  bool _showComparison = false;
  String? _error, _success;

  // 15 enhancement parameters
  final Map<String, double> _params = {
    'brightness':     0.0,
    'contrast':       0.0,
    'saturation':     0.0,
    'sharpness':      0.0,
    'exposure':       0.0,
    'temperature':    0.0,
    'tint':           0.0,
    'highlights':     0.0,
    'shadows':        0.0,
    'clarity':        0.0,
    'noiseReduction': 0.0,
    'skinSmoothing':  0.0,
    'colorBoost':     0.0,
  };

  final _sliderConfig = const [
    _SC('brightness',     'Brightness',       Icons.brightness_6,    Color(0xFFF59E0B)),
    _SC('contrast',       'Contrast',         Icons.contrast,        Color(0xFF6366F1)),
    _SC('saturation',     'Saturation',       Icons.palette,         Color(0xFFEC4899)),
    _SC('sharpness',      'Sharpness',        Icons.details,         Color(0xFF10B981)),
    _SC('exposure',       'Exposure',         Icons.exposure,        Color(0xFFF97316)),
    _SC('temperature',    'Temperature',      Icons.thermostat,      Color(0xFFEF4444)),
    _SC('tint',           'Tint',             Icons.color_lens,      Color(0xFF8B5CF6)),
    _SC('highlights',     'Highlights',       Icons.light_mode,      Color(0xFFD97706)),
    _SC('shadows',        'Shadows',          Icons.dark_mode,       Color(0xFF64748B)),
    _SC('clarity',        'Clarity',          Icons.blur_on,         Color(0xFF06B6D4)),
    _SC('noiseReduction', 'Noise Reduction',  Icons.grain,           Color(0xFF3B82F6)),
    _SC('skinSmoothing',  'Skin Smoothing',   Icons.face,            Color(0xFFEC4899)),
    _SC('colorBoost',     'Color Boost',      Icons.auto_fix_high,   Color(0xFF10B981)),
  ];

  Future<void> _autoEnhance() {
    setState(() {
      _params['brightness']  = 0.05;
      _params['contrast']    = 0.10;
      _params['saturation']  = 0.10;
      _params['sharpness']   = 0.20;
      _params['noiseReduction'] = 0.10;
    });
    return Future.value();
  }

  Future<void> _process() async {
    if (_inputPath == null) { setState(() => _error = 'Select an image first.'); return; }
    setState(() { _processing = true; _error = null; _success = null; });
    final sw = Stopwatch()..start();
    try {
      final out = await AdvancedImageService.instance
          .advancedEnhance(_inputPath!, Map.from(_params));
      sw.stop();
      await DatabaseService.instance.addProcessingHistory(
        toolId: 'adv-enhance', toolName: 'Advanced Enhance',
        operation: 'enhance', inputFile: _inputPath, outputFile: out,
        processingTimeMs: sw.elapsedMilliseconds,
      );
      setState(() { _resultPath = out; _success = 'Enhanced! Tap download to save.'; });
    } catch (e) {
      setState(() => _error = 'Enhancement failed: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  void _reset() => setState(() {
    _inputPath = _resultPath = _error = _success = null;
    _showComparison = false;
    for (final k in _params.keys) { _params[k] = 0.0; }
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return ToolScaffold(
      title: 'Advanced Enhance',
      processLabel: 'Apply Enhancement',
      onProcess: _process,
      onDownload: _resultPath != null
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Saved: $_resultPath'), backgroundColor: const Color(0xFF10B981)))
          : null,
      onReset: _reset,
      processing: _processing,
      hasResult: _resultPath != null,
      errorMessage: _error,
      successMessage: _success,
      children: [
        // Upload
        ImageUploadWidget(
          onImageSelected: (file) => setState(() { _inputPath = file.path; _resultPath = null; }),
          currentImage: _inputPath != null ? File(_inputPath!) : null,
        ),
        const SizedBox(height: 16),

        // Auto-enhance + comparison toggle
        if (_inputPath != null) ...[
          Row(children: [
            Expanded(
              child: _ActionChip(
                icon: Icons.auto_awesome, label: 'Auto Enhance',
                color: const Color(0xFF8B5CF6),
                onTap: _autoEnhance,
              ),
            ),
            const SizedBox(width: 8),
            if (_resultPath != null)
              Expanded(
                child: _ActionChip(
                  icon: _showComparison ? Icons.view_agenda : Icons.compare,
                  label: _showComparison ? 'Single View' : 'Compare',
                  color: const Color(0xFF06B6D4),
                  onTap: () => setState(() => _showComparison = !_showComparison),
                ),
              ),
          ]),
          const SizedBox(height: 16),
        ],

        // Preview / Comparison
        if (_resultPath != null) ...[
          _showComparison
              ? _ComparisonView(before: _inputPath!, after: _resultPath!)
              : ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(File(_resultPath!), fit: BoxFit.cover, width: double.infinity, height: 220),
                ),
          const SizedBox(height: 20),
        ],

        // Sliders
        _SectionHeader(label: 'Tone & Color', c: c),
        ..._sliderConfig.take(7).map((s) => _ParamSlider(
          config: s, value: _params[s.key]!,
          onChanged: (v) { setState(() { _params[s.key] = v; _resultPath = null; }); },
          c: c,
        )),
        const SizedBox(height: 8),
        _SectionHeader(label: 'Detail & Clarity', c: c),
        ..._sliderConfig.skip(7).map((s) => _ParamSlider(
          config: s, value: _params[s.key]!,
          onChanged: (v) { setState(() { _params[s.key] = v; _resultPath = null; }); },
          c: c,
        )),

        // AI-ready note
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF8B5CF6).withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.25)),
          ),
          child: const Row(children: [
            Icon(Icons.smart_toy_outlined, size: 16, color: Color(0xFF8B5CF6)),
            SizedBox(width: 8),
            Expanded(
              child: Text('AI-Ready Architecture: Enhancement parameters are designed to plug in ML models seamlessly in future versions.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF8B5CF6))),
            ),
          ]),
        ),
      ],
    );
  }
}

class _SC {
  final String key, label;
  final IconData icon;
  final Color color;
  const _SC(this.key, this.label, this.icon, this.color);
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final dynamic c;
  const _SectionHeader({required this.label, required this.c});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
  );
}

class _ParamSlider extends StatelessWidget {
  final _SC config;
  final double value;
  final ValueChanged<double> onChanged;
  final dynamic c;
  const _ParamSlider({required this.config, required this.value, required this.onChanged, required this.c});

  @override
  Widget build(BuildContext context) {
    final pct = (value * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        SizedBox(
          width: 28, height: 28,
          child: DecoratedBox(
            decoration: BoxDecoration(color: config.color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
            child: Icon(config.icon, size: 16, color: config.color),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(config.label, style: TextStyle(fontSize: 12, color: c.foreground, fontWeight: FontWeight.w500)),
              const Spacer(),
              Text('${pct > 0 ? '+' : ''}$pct', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: config.color)),
            ]),
            SliderTheme(
              data: SliderThemeData(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                activeTrackColor: config.color,
                inactiveTrackColor: config.color.withOpacity(0.2),
                thumbColor: config.color,
                overlayColor: config.color.withOpacity(0.12),
              ),
              child: Slider(
                min: -1, max: 1, divisions: 40,
                value: value, onChanged: onChanged,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionChip({required this.icon, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      ]),
    ),
  );
}

class _ComparisonView extends StatefulWidget {
  final String before, after;
  const _ComparisonView({required this.before, required this.after});
  @override
  State<_ComparisonView> createState() => _ComparisonViewState();
}

class _ComparisonViewState extends State<_ComparisonView> {
  double _split = 0.5;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: 240,
        child: GestureDetector(
          onHorizontalDragUpdate: (d) => setState(() {
            final w = context.size?.width ?? 300;
            _split = (_split + d.delta.dx / w).clamp(0.05, 0.95);
          }),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(children: [
              Positioned.fill(child: Image.file(File(widget.after), fit: BoxFit.cover)),
              ClipRect(
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: _split,
                  child: Image.file(File(widget.before), fit: BoxFit.cover,
                      width: double.infinity, height: 240),
                ),
              ),
              Positioned(
                left: 0, right: 0, top: 0, bottom: 0,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _split,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      width: 2, color: Colors.white,
                      child: Center(
                        child: Container(
                          width: 28, height: 28,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.drag_indicator, size: 16, color: Colors.black54),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(left: 8, bottom: 8,
                  child: _Label('Before')),
              const Positioned(right: 8, bottom: 8,
                  child: _Label('After')),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 6),
      const Text('← Drag to compare →',
          style: TextStyle(fontSize: 11, color: Colors.grey)),
    ]);
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}
