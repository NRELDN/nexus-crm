import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Arabic-first type ramp. Alexandria carries headings, IBM Plex Sans Arabic
/// carries body copy, JetBrains Mono carries tabular numbers and micro labels.
abstract final class AppText {
  static const String display = 'Alexandria';
  static const String body = 'PlexArabic';
  static const String mono = 'JetBrainsMono';

  static TextStyle get displayXl => TextStyle(
    fontFamily: display,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.22,
    color: AppColors.text,
  );

  static TextStyle get displayLg => TextStyle(
    fontFamily: display,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: AppColors.text,
  );

  static TextStyle get displayMd => TextStyle(
    fontFamily: display,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.text,
  );

  static TextStyle get titleLg => TextStyle(
    fontFamily: body,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: AppColors.text,
  );

  static TextStyle get titleMd => TextStyle(
    fontFamily: body,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.45,
    color: AppColors.text,
  );

  static TextStyle get bodyLg => TextStyle(
    fontFamily: body,
    fontSize: 14.5,
    fontWeight: FontWeight.w400,
    height: 1.6,
    color: AppColors.textSoft,
  );

  static TextStyle get bodyMd => TextStyle(
    fontFamily: body,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.55,
    color: AppColors.textSoft,
  );

  static TextStyle get bodySm => TextStyle(
    fontFamily: body,
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textMuted,
  );

  static TextStyle get label => TextStyle(
    fontFamily: body,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textSoft,
  );

  static TextStyle get metricXl => TextStyle(
    fontFamily: display,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    height: 1.1,
    color: AppColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextStyle get metricLg => TextStyle(
    fontFamily: display,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.15,
    color: AppColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextStyle get monoMd => TextStyle(
    fontFamily: mono,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.textSoft,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextStyle get monoSm => TextStyle(
    fontFamily: mono,
    fontSize: 10.5,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.textMuted,
    letterSpacing: 0.4,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
