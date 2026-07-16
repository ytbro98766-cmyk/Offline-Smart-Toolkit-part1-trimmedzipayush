import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../services/ai/model_manager.dart';

/// Animated AI processing overlay shown over tool screens during inference.
/// Shows model name, step description, progress bar, and elapsed time.
class AiProcessingOverlay extends StatefulWidget {
  final AiModel model;
  final String currentStep;
  final double progress;        // 0.0 – 1.0
  final bool visible;
  final VoidCallback? onCancel; // soft cancel callback

  const AiProcessingOverlay({
    super.key,
    required this.model,
    required this.currentStep,
    required this.progress,
    required this.visible,
    this.onCancel,
  });

  @override
  State<AiProcessingOverlay> createState() => _AiProcessingOverlayState();
}

class _AiProcessingOverlayState extends State<AiProcessingOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _opacity;
  late Timer _timer;
  int _elapsed = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.visible) setState(() => _elapsed++);
    });
    if (widget.visible) _ctrl.forward();
  }

  @override
  void didUpdateWidget(covariant AiProcessingOverlay old) {
    super.didUpdateWidget(old);
    if (widget.visible && !old.visible) {
      _elapsed = 0;
      _ctrl.forward();
    } else if (!widget.visible && old.visible) {
      _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  String get _elapsedStr {
    if (_elapsed < 60) return '${_elapsed}s';
    return '${_elapsed ~/ 60}m ${_elapsed % 60}s';
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible && _ctrl.isDismissed) return const SizedBox.shrink();
    final c = context.watch<ThemeProvider>().colors;

    return FadeTransition(
      opacity: _opacity,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.35)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8B5CF6).withOpacity(0.12),
              blurRadius: 16, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header row
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF8B5CF6).withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: _PulsingIcon(visible: widget.visible),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.model.displayName,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
              Text('AI Processing', style: TextStyle(fontSize: 11, color: c.mutedFg)),
            ])),
            // Elapsed time
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: c.muted, borderRadius: BorderRadius.circular(8)),
              child: Text(_elapsedStr,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                      color: c.mutedFg, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ]),
          const SizedBox(height: 14),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: widget.progress),
              duration: const Duration(milliseconds: 400),
              builder: (_, v, __) => LinearProgressIndicator(
                value: v == 0 ? null : v,
                minHeight: 8,
                backgroundColor: c.border,
                valueColor: const AlwaysStoppedAnimation(Color(0xFF8B5CF6)),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Step description row
          Row(children: [
            Icon(Icons.circle, size: 6, color: const Color(0xFF8B5CF6)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                widget.currentStep,
                style: TextStyle(fontSize: 12, color: c.mutedFg),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.progress > 0)
              Text('${(widget.progress * 100).round()}%',
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: Color(0xFF8B5CF6))),
          ]),

          // Model size info
          const SizedBox(height: 10),
          Row(children: [
            Icon(Icons.memory, size: 12, color: c.mutedFg),
            const SizedBox(width: 4),
            Text('Model: ${widget.model.sizeLabel}',
                style: TextStyle(fontSize: 10, color: c.mutedFg)),
            const Spacer(),
            Icon(Icons.wifi_off, size: 12, color: const Color(0xFF10B981)),
            const SizedBox(width: 4),
            const Text('100% Offline',
                style: TextStyle(fontSize: 10, color: Color(0xFF10B981))),
          ]),
        ]),
      ),
    );
  }
}

class _PulsingIcon extends StatefulWidget {
  final bool visible;
  const _PulsingIcon({required this.visible});
  @override
  State<_PulsingIcon> createState() => _PulsingIconState();
}

class _PulsingIconState extends State<_PulsingIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }
  @override void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, __) => Icon(
      Icons.smart_toy_outlined,
      size: 20,
      color: Color.lerp(const Color(0xFF8B5CF6),
          const Color(0xFFC4B5FD), _c.value),
    ),
  );
}

// ── AI Mode Toggle Chip ──────────────────────────────────────────────────────

/// A chip that toggles between "AI Mode" and "Classic Mode".
class AiModeToggle extends StatelessWidget {
  final bool aiEnabled;
  final bool modelAvailable;  // false → show "Model Missing" warning
  final ValueChanged<bool> onChanged;

  const AiModeToggle({
    super.key,
    required this.aiEnabled,
    required this.modelAvailable,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final active = aiEnabled && modelAvailable;

    return GestureDetector(
      onTap: () => onChanged(!aiEnabled),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF8B5CF6).withOpacity(0.1)
              : modelAvailable
                  ? c.muted
                  : const Color(0xFFF59E0B).withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? const Color(0xFF8B5CF6)
                : modelAvailable
                    ? c.border
                    : const Color(0xFFF59E0B).withOpacity(0.4),
            width: active ? 2 : 1,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(
            active ? Icons.smart_toy : Icons.smart_toy_outlined,
            size: 18,
            color: active
                ? const Color(0xFF8B5CF6)
                : modelAvailable
                    ? c.mutedFg
                    : const Color(0xFFF59E0B),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              active ? 'AI Mode: ON' : 'AI Mode: OFF',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active
                    ? const Color(0xFF8B5CF6)
                    : c.foreground,
              ),
            ),
            Text(
              modelAvailable
                  ? (active ? 'Tap to use Classic mode' : 'Tap to use AI mode')
                  : 'Model not installed — using Classic mode',
              style: TextStyle(
                  fontSize: 10,
                  color: modelAvailable ? c.mutedFg : const Color(0xFFF59E0B)),
            ),
          ]),
          const Spacer(),
          Switch(
            value: active,
            onChanged: modelAvailable ? onChanged : null,
            activeColor: const Color(0xFF8B5CF6),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ]),
      ),
    );
  }
}

// ── Model status info card ───────────────────────────────────────────────────

/// Shows the status of a specific AI model with download instructions.
class ModelStatusCard extends StatelessWidget {
  final AiModel model;
  final ModelStatus status;

  const ModelStatusCard({super.key, required this.model, required this.status});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;

    final (color, icon, label) = switch (status) {
      ModelStatus.ready       => (const Color(0xFF10B981), Icons.check_circle,     'Ready'),
      ModelStatus.loading     => (const Color(0xFF3B82F6), Icons.hourglass_top,    'Loading…'),
      ModelStatus.unavailable => (const Color(0xFFF59E0B), Icons.download_outlined, 'Model Missing'),
      ModelStatus.failed      => (const Color(0xFFEF4444), Icons.error_outline,    'Failed'),
      ModelStatus.notLoaded   => (c.mutedFg as Color,     Icons.circle_outlined,   'Not Loaded'),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(model.displayName,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.foreground)),
          Text('${model.sizeLabel} · ${model.assetPath.split('/').last}',
              style: TextStyle(fontSize: 10, color: c.mutedFg)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
          child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
        ),
      ]),
    );
  }
}
