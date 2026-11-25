import 'package:flutter/material.dart';

/// Central color palette for the TutorTime application.
abstract final class AppColors {
  // Brand colors.
  static const Color primary = Color(0xFF2457C5);
  static const Color primaryDark = Color(0xFF173B8C);
  static const Color primaryLight = Color(0xFF91B4FF);
  static const Color secondary = Color(0xFF0D9488);
  static const Color secondaryDark = Color(0xFF08756C);
  static const Color secondaryLight = Color(0xFF65D6C8);
  static const Color accent = Color(0xFF14B8A6);

  // Background and surface colors.
  static const Color backgroundLight = Color(0xFFF6F8FC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color backgroundDark = Color(0xFF101827);
  static const Color surfaceDark = Color(0xFF1B2638);

  // Text colors.
  static const Color textPrimary = Color(0xFF172033);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnDark = Color(0xFFFFFFFF);
  static const Color textDisabled = Color(0xFF94A3B8);

  // Semantic colors.
  static const Color success = Color(0xFF16845B);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF2563EB);

  // Disabled and border colors.
  static const Color disabled = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderDark = Color(0xFF334155);
}
