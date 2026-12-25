import 'package:flutter/material.dart';

/// Palet warna flat minimalist cozy untuk aplikasi SakuTA.
abstract final class AppColors {
  // Background & Surface
  static const Color background = Color(0xFFFAF8F0); // Warm Cream
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFFDFCF7); // Soft Off-White Input
  static const Color welcomeHeaderBlue = Color(0xFF6E8CA8); // Slate Blue (Welcome)

  // Brand / Accent
  static const Color primary = Color(0xFF7BA3C4); // Soft Pastel Blue
  static const Color primaryTint = Color(0xFFDCEAF7); // Light Pastel Blue (Hero Card)
  static const Color infoCardBlue = Color(0xFFC8DDF0); // Auto-Capture Info Card
  static const Color infoCardBorder = Color(0xFFAEC0D0);
  static const Color primaryBorder = Color(0xFF6D8FAB);

  // Typography & Dark Elements
  static const Color textPrimary = Color(0xFF1C1C1E); // Dark Charcoal
  static const Color textSecondary = Color(0xFF57575C); // Muted Charcoal

  // Status
  static const Color safeGreen = Color(0xFF7FB088); // Sage Green
  static const Color safeGreenTint = Color(0xFFE1E9DB); // Auto-Capture Active Banner
  static const Color safeGreenBorder = Color(0xFF6C9373);
  static const Color alertCoral = Color(0xFFE57373); // Soft Coral

  // Borders & Dividers
  static const Color border = Color(0xFFE6E2D6);
  static const Color waveBorder = Color(0xFFD5D0C0);
  static const Color alertPillBg = Color(0xFFEAE6D7);
  static const Color cashBadgeBg = Color(0xFFF2EFE4);
  static const Color navInactiveIcon = Color(0xFFB7B6B1);

  // Mascot Accents
  static const Color mascotBody = background;
  static const Color mascotCap = primary;
  static const Color mascotCapTop = Color(0xFFC8DDF0);
  static const Color mascotBlush = Color(0xFFD9E7F0);
}
