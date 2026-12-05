import 'package:flutter/material.dart';

/// Palette de couleurs globale pour les applications DistriTour (Client & Commerçant)
abstract class AppColors {
  // Couleurs Client (Bleu Roi)
  static const Color clientPrimary = Color(0xFF2563EB);
  static const Color clientPrimaryDark = Color(0xFF1E40AF);

  // Couleurs Commerçant (Indigo / Teal Moderne)
  static const Color merchantPrimary = Color(0xFF4F46E5);
  static const Color merchantPrimaryDark = Color(0xFF3730A3);

  // Couleurs génériques (valeur par défaut)
  static const Color primary = clientPrimary;
  static const Color primaryDark = clientPrimaryDark;
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color secondary = Color(0xFF10B981); // Vert Émeraude / Succès
  static const Color accent = Color(0xFFF59E0B); // Ambre / Attention

  // Neutres & Arrière-plans
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardBg = Color(0xFFFFFFFF);

  // Textes
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Bordures & Séparateurs
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);

  // États
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);
}
