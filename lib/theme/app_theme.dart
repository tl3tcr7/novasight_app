import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  // ── Colors ────────────────────────────────────────────────────────────────
  static const Color background      = Color(0xFF050A0F);
  static const Color foreground      = Color(0xFFF0F4F8);
  static const Color card            = Color(0xFF0D1520);
  static const Color cardForeground  = Color(0xFFE8EDF2);
  static const Color primary         = Color(0xFF00D4FF);
  static const Color primaryFg       = Color(0xFF050A0F);
  static const Color secondary       = Color(0xFF0F1E2E);
  static const Color secondaryFg     = Color(0xFFA0B4C8);
  static const Color muted           = Color(0xFF101C28);
  static const Color mutedForeground = Color(0xFF6B8499);
  static const Color accent          = Color(0xFF00FFB3);
  static const Color accentFg        = Color(0xFF050A0F);
  static const Color border          = Color(0x1F00D4FF);
  static const Color danger          = Color(0xFFFF4D4D);
  static const Color warning         = Color(0xFFFFB800);

  // ── Layout ────────────────────────────────────────────────────────────────
  static const double radius = 12.0;
  static const double padding = 20.0;
  static const double cardPadding = 16.0;

  // ── Reusable Widgets ──────────────────────────────────────────────────────
  static const BorderSide borderSide = BorderSide(color: border);

  static const BoxShadow glowShadow = BoxShadow(
    color: Color(0x4000D4FF),
    blurRadius: 40,
    spreadRadius: 0,
  );

  static const BoxShadow subtleShadow = BoxShadow(
    color: Color(0x20000000),
    blurRadius: 8,
    spreadRadius: 0,
  );
}