import 'package:flutter/material.dart';

// ─── Light Theme Colors ────────────────────────────────────────────────────
const Color kLightBackground     = Color(0xFFFFFFFF);
const Color kLightCard           = Color(0xFFF8FAFC);
const Color kLightBorder         = Color(0xFFE2E8F0);
const Color kLightForeground     = Color(0xFF0F172A);
const Color kLightPrimary        = Color(0xFF1D4ED8);
const Color kLightPrimaryFg      = Color(0xFFFFFFFF);
const Color kLightMuted          = Color(0xFFF1F5F9);
const Color kLightMutedFg        = Color(0xFF64748B);
const Color kLightAccent         = Color(0xFFEFF6FF);
const Color kLightAccentFg       = Color(0xFF1D4ED8);

// ─── Dark Theme Colors ─────────────────────────────────────────────────────
const Color kDarkBackground      = Color(0xFF0F172A);
const Color kDarkCard            = Color(0xFF1E293B);
const Color kDarkBorder          = Color(0xFF334155);
const Color kDarkForeground      = Color(0xFFF8FAFC);
const Color kDarkPrimary         = Color(0xFF3B82F6);
const Color kDarkPrimaryFg       = Color(0xFFFFFFFF);
const Color kDarkMuted           = Color(0xFF1E293B);
const Color kDarkMutedFg         = Color(0xFF94A3B8);
const Color kDarkAccent          = Color(0xFF172554);
const Color kDarkAccentFg        = Color(0xFF93C5FD);

// ─── Tool / Category Colors ────────────────────────────────────────────────
const Color kGreen    = Color(0xFF10B981);
const Color kGreenDk  = Color(0xFF059669);
const Color kBlue     = Color(0xFF3B82F6);
const Color kBlueDk   = Color(0xFF2563EB);
const Color kRed      = Color(0xFFEF4444);
const Color kRedDk    = Color(0xFFDC2626);
const Color kOrange   = Color(0xFFF97316);
const Color kOrangeDk = Color(0xFFEA580C);
const Color kCyan     = Color(0xFF06B6D4);
const Color kCyanDk   = Color(0xFF0891B2);
const Color kPurple   = Color(0xFF8B5CF6);
const Color kPurpleDk = Color(0xFF7C3AED);
const Color kPink     = Color(0xFFEC4899);
const Color kPinkDk   = Color(0xFFDB2777);
const Color kAmber    = Color(0xFFF59E0B);
const Color kAmberDk  = Color(0xFFD97706);
const Color kIndigo   = Color(0xFF6366F1);
const Color kIndigoDk = Color(0xFF4F46E5);
const Color kSlate    = Color(0xFF64748B);
const Color kSlateDk  = Color(0xFF475569);

/// Holds the resolved color set for the current brightness.
class AppColors {
  final Color background;
  final Color card;
  final Color border;
  final Color foreground;
  final Color primary;
  final Color primaryFg;
  final Color muted;
  final Color mutedFg;
  final Color accent;
  final Color accentFg;

  const AppColors({
    required this.background,
    required this.card,
    required this.border,
    required this.foreground,
    required this.primary,
    required this.primaryFg,
    required this.muted,
    required this.mutedFg,
    required this.accent,
    required this.accentFg,
  });

  static const AppColors light = AppColors(
    background: kLightBackground,
    card: kLightCard,
    border: kLightBorder,
    foreground: kLightForeground,
    primary: kLightPrimary,
    primaryFg: kLightPrimaryFg,
    muted: kLightMuted,
    mutedFg: kLightMutedFg,
    accent: kLightAccent,
    accentFg: kLightAccentFg,
  );

  static const AppColors dark = AppColors(
    background: kDarkBackground,
    card: kDarkCard,
    border: kDarkBorder,
    foreground: kDarkForeground,
    primary: kDarkPrimary,
    primaryFg: kDarkPrimaryFg,
    muted: kDarkMuted,
    mutedFg: kDarkMutedFg,
    accent: kDarkAccent,
    accentFg: kDarkAccentFg,
  );
}
