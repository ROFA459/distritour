import 'package:flutter/material.dart';

/// DistriTour brand palette shared by both applications.
abstract class AppColors {
  static const Color orange = Color(0xFFFC5302);
  static const Color nightBrown = Color(0xFF1E1410);
  static const Color deliveryGreen = Color(0xFF0E7C6B);
  static const Color white = Color(0xFFFFFFFF);

  static const Color primary = orange;
  static const Color primaryDark = nightBrown;
  static const Color primaryLight = Color(0xFFFFB28C);
  static const Color softPeach = Color(0xFFFFE4D6);
  static const Color secondary = deliveryGreen;
  static const Color accent = orange;

  static const Color background = Color(0xFFFFF7F0);
  static const Color surface = white;
  static const Color cardBg = white;

  static const Color textPrimary = nightBrown;
  static const Color textSecondary = Color(0xFF74645D);
  static const Color textMuted = Color(0xFF958780);
  static const Color textOnPrimary = nightBrown;

  static const Color border = Color(0xFFEADFD8);
  static const Color divider = Color(0xFFF2E9E3);

  static const Color clientPrimary = orange;
  static const Color clientPrimaryDark = nightBrown;
  static const Color merchantPrimary = orange;
  static const Color merchantPrimaryDark = nightBrown;

  static const Color success = deliveryGreen;
  static const Color error = Color(0xFFB42318);
  static const Color warning = orange;
  static const Color info = deliveryGreen;
}
