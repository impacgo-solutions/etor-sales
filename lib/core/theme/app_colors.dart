import 'package:flutter/material.dart';

/// Etor Sales design tokens — mirrors `etor_sales_mobile_design_system/DESIGN.md`.
abstract final class AppColors {
  // Brand / primary
  static const primary = Color(0xFF006B32);
  static const primaryContainer = Color(0xFF068641);
  static const primaryBright = Color(0xFF108A44);
  static const primaryTint = Color(0xFFE8F5EE);
  static const primaryFixed = Color(0xFF8DF9A6);
  static const primaryFixedDim = Color(0xFF71DC8C);
  static const onPrimaryFixedVariant = Color(0xFF005225);
  static const primarySoft = Color(0xFFEFFBF3);

  // Surfaces
  static const canvas = Color(0xFFF9F9FF);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceLow = Color(0xFFF0F3FF);
  static const surfaceContainer = Color(0xFFE7EEFE);
  static const surfaceHigh = Color(0xFFE2E8F8);
  static const surfaceHighest = Color(0xFFDCE2F3);
  static const divider = Color(0xFFE5E7EB);

  // Text
  static const textPrimary = Color(0xFF151C27);
  static const textSecondary = Color(0xFF55615C);
  static const textMuted = Color(0xFF6B7280);
  static const textPlaceholder = Color(0xFF9CA3AF);
  static const inverseSurface = Color(0xFF2A313D);

  // Feedback
  static const error = Color(0xFFBA1A1A);
  static const errorTint = Color(0xFFFFDAD6);

  // Lead temperature tokens
  static const hot = Color(0xFFEF4444);
  static const hotTint = Color(0xFFFEE2E2);
  static const hotText = Color(0xFFB91C1C);
  static const warm = Color(0xFFF59E0B);
  static const warmTint = Color(0xFFFEF3C7);
  static const warmText = Color(0xFFB45309);
  static const cold = Color(0xFF3B82F6);
  static const coldTint = Color(0xFFEFF6FF);
  static const coldText = Color(0xFF1D4ED8);

  // Channels
  static const facebook = Color(0xFF1877F2);
  static const youtube = Color(0xFFFF0000);
  static const instagram = Color(0xFFE1306C);
  static const whatsapp = Color(0xFF25D366);
  static const whatsappDeep = Color(0xFF128C4B);

  static const instagramGradient = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [Color(0xFFFCB045), Color(0xFFFD1D1D), Color(0xFF833AB4)],
  );

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A9A4B), Color(0xFF006B32)],
  );

  // Elevation (ambient, Apple-like)
  static const shadowL1 = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 20, offset: Offset(0, 4)),
  ];
  static const shadowL2 = [
    BoxShadow(color: Color(0x14000000), blurRadius: 30, offset: Offset(0, 8)),
  ];
  static const shadowPrimary = [
    BoxShadow(color: Color(0x40006B32), blurRadius: 16, offset: Offset(0, 4)),
  ];
}

abstract final class AppRadius {
  static const card = 20.0;
  static const button = 14.0;
  static const input = 14.0;
  static const chip = 999.0;
  static const sheet = 28.0;
}

abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const margin = 16.0;
}
