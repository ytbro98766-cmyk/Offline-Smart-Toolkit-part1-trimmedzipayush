/// Shared UI helpers for all Document Tool screens.
/// All classes are public so they can be imported by sibling screens.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

// ── Section Title ──────────────────────────────────────────────────────────

class DocSectionTitle extends StatelessWidget {
  final String text;
  const DocSectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Text(text,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground));
  }
}

// ── Mode Chip ──────────────────────────────────────────────────────────────

class DocModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const DocModeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : c.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? color : c.border, width: selected ? 2 : 1),
        ),
        child: Center(child: Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? color : c.mutedFg,
            ))),
      ),
    );
  }
}

// ── Count Chip ─────────────────────────────────────────────────────────────

class DocCountChip extends StatelessWidget {
  final int count;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const DocCountChip({
    super.key,
    required this.count,
    required this.selected,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final label = count == 1 ? '1 Copy' : '$count Copies';
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : c.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? color : c.border, width: selected ? 2 : 1),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? color : c.foreground,
            )),
      ),
    );
  }
}

// ── Format Selector ────────────────────────────────────────────────────────

class DocFormatSelector extends StatelessWidget {
  final String format;
  final Color color;
  final ValueChanged<String> onChanged;
  const DocFormatSelector({
    super.key,
    required this.format,
    required this.color,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Row(children: [
      for (final f in ['jpg', 'png', 'pdf'])
        Expanded(child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => onChanged(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: format == f ? color.withValues(alpha: 0.12) : c.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: format == f ? color : c.border,
                    width: format == f ? 2 : 1),
              ),
              child: Center(child: Text(f.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: format == f ? color : c.mutedFg,
                  ))),
            ),
          ),
        )),
    ]);
  }
}

// ── Toggle Row ─────────────────────────────────────────────────────────────

class DocToggleRow extends StatelessWidget {
  final String label, subtitle;
  final IconData icon;
  final bool value;
  final Color color;
  final ValueChanged<bool> onChanged;
  const DocToggleRow({
    super.key,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.color,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Icon(icon, size: 20, color: value ? color : c.mutedFg),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground)),
          Text(subtitle, style: TextStyle(fontSize: 11, color: c.mutedFg)),
        ])),
        Switch(
          value: value, onChanged: onChanged, activeColor: color,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ]),
    );
  }
}

// ── Info Card ──────────────────────────────────────────────────────────────

class DocInfoCard extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  const DocInfoCard(this.text, this.icon, this.color, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text,
            style: TextStyle(fontSize: 12, color: c.foreground, height: 1.5))),
      ]),
    );
  }
}

// ── AI Badge ──────────────────────────────────────────────────────────────

class DocAiBadge extends StatelessWidget {
  final String text;
  const DocAiBadge(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFF8B5CF6).withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.2)),
    ),
    child: Row(children: [
      const Icon(Icons.smart_toy_outlined, size: 14, color: Color(0xFF8B5CF6)),
      const SizedBox(width: 8),
      Expanded(child: Text(text,
          style: const TextStyle(fontSize: 11, color: Color(0xFF8B5CF6)))),
    ]),
  );
}
