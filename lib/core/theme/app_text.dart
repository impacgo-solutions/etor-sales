import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography scale from DESIGN.md (Inter, tight tracking on headlines).
/// Inter is bundled in assets/fonts so text renders correctly offline.
abstract final class AppText {
  static const family = 'Inter';

  static TextStyle _inter(double size, FontWeight w, double height, double tracking,
          [Color color = AppColors.textPrimary]) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: w,
        height: height / size,
        letterSpacing: tracking * size,
        color: color,
      );

  static final display = _inter(30, FontWeight.w800, 36, -0.03);
  static final headlineLg = _inter(24, FontWeight.w700, 32, -0.02);
  static final headlineMd = _inter(20, FontWeight.w600, 26, -0.015);
  static final headlineSm = _inter(17, FontWeight.w600, 22, -0.01);
  static final bodyLg = _inter(15, FontWeight.w500, 22, -0.005);
  static final bodyMd = _inter(15, FontWeight.w400, 22, -0.005);
  static final labelMd = _inter(13, FontWeight.w500, 18, 0);
  static final labelSm = _inter(12, FontWeight.w600, 16, 0.02);
  static final caption = _inter(11, FontWeight.w400, 14, 0.01, AppColors.textSecondary);
  static final overline = _inter(11, FontWeight.w700, 14, 0.08, AppColors.textSecondary);
}

extension TextStyleX on TextStyle {
  TextStyle c(Color color) => copyWith(color: color);
  TextStyle w(FontWeight weight) => copyWith(fontWeight: weight);
  TextStyle s(double size) => copyWith(fontSize: size);
}
