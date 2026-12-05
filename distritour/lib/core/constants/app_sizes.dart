import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Tailles, espaces et rayons réutilisables adaptés avec ScreenUtil
abstract class AppSizes {
  // Espacements Padding / Margin
  static double get p4 => 4.r;
  static double get p8 => 8.r;
  static double get p12 => 12.r;
  static double get p16 => 16.r;
  static double get p20 => 20.r;
  static double get p24 => 24.r;
  static double get p32 => 32.r;

  // Rayons de bordure (Border Radius)
  static double get r8 => 8.r;
  static double get r12 => 12.r;
  static double get r16 => 16.r;
  static double get r24 => 24.r;
  static double get rFull => 999.r;

  // Hauteur standard des boutons et champs
  static double get buttonHeight => 48.h;
  static double get inputHeight => 48.h;
}
