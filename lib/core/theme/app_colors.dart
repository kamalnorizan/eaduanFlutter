import 'package:flutter/material.dart';

/// Palet warna e-Aduan berdasarkan mockup UI.
abstract final class AppColors {
  // Warna jenama
  static const Color navy = Color(0xFF0B2545);
  static const Color teal = Color(0xFF0B7A75);
  static const Color white = Color(0xFFFFFFFF);

  // Variasi jenama
  static const Color navyLight = Color(0xFF1C3A63);
  static const Color tealLight = Color(0xFFE3F2F1);

  // Neutral
  static const Color background = Color(0xFFF4F6FA);
  static const Color border = Color(0xFFD5DBE3);
  static const Color divider = Color(0xFFE6EAF0);
  static const Color textPrimary = navy;
  static const Color textSecondary = Color(0xFF5B6B7F);
  static const Color textHint = Color(0xFF8A97A8);

  // Semantik
  static const Color error = Color(0xFFC62828);

  // Status aduan (teks / latar)
  static const Color statusNew = Color(0xFF1D4ED8);
  static const Color statusNewBg = Color(0xFFE8EEFD);
  static const Color statusInProgress = Color(0xFFB45309);
  static const Color statusInProgressBg = Color(0xFFFDF0E3);
  static const Color statusResolved = teal;
  static const Color statusResolvedBg = tealLight;
}
