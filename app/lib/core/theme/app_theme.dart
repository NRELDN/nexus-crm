import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

ThemeData buildAppTheme() {
  final ThemeData base =
      AppColors.isLight ? ThemeData.light(useMaterial3: true) : ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    canvasColor: AppColors.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    dividerColor: AppColors.stroke,
    colorScheme: ColorScheme(
      brightness: AppColors.isLight ? Brightness.light : Brightness.dark,
      primary: AppColors.cyan,
      onPrimary: AppColors.onAccent,
      secondary: AppColors.violet,
      onSecondary: Colors.white,
      surface: AppColors.glass,
      onSurface: AppColors.text,
      error: AppColors.rose,
      onError: Colors.white,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: AppText.body,
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    iconTheme: IconThemeData(color: AppColors.textSoft, size: 20),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.glassHigh,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.stroke),
      ),
      textStyle: AppText.bodySm,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(6),
      thumbColor: WidgetStateProperty.all(AppColors.strokeStrong),
      radius: const Radius.circular(8),
    ),
  );
}
