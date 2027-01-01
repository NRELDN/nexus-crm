import 'package:flutter/material.dart';

/// One set of names, two palettes. Every surface in the app reads
/// `AppColors.*`, so a theme switch is: swap the values here, rebuild the tree.
///
/// The design language is the same in both modes - frosted glass over a drifting
/// colour field, a lit top edge, deep shadows - only the values change. Light
/// mode is not an inversion: the glass turns white, the ink turns navy, the
/// accents darken enough to hold contrast on a pale background, and the ambient
/// field drops its opacity so it stays a whisper instead of a wash.
class _Palette {
  const _Palette({
    required this.bg,
    required this.bgDeep,
    required this.glass,
    required this.glassHigh,
    required this.stroke,
    required this.strokeStrong,
    required this.cyan,
    required this.violet,
    required this.mint,
    required this.amber,
    required this.rose,
    required this.text,
    required this.textSoft,
    required this.textMuted,
    required this.fill,
    required this.topEdge,
    required this.shadow,
    required this.gridInk,
    required this.grainInk,
    required this.vignette,
    required this.onAccent,
    required this.blobs,
    required this.stageRamp,
  });

  final Color bg;
  final Color bgDeep;
  final Color glass;
  final Color glassHigh;
  final Color stroke;
  final Color strokeStrong;
  final Color cyan;
  final Color violet;
  final Color mint;
  final Color amber;
  final Color rose;
  final Color text;
  final Color textSoft;
  final Color textMuted;
  final Color fill;
  final Color topEdge;
  final Color shadow;
  final Color gridInk;
  final Color grainInk;
  final Color vignette;
  final Color onAccent;
  final List<double> blobs;
  final List<Color> stageRamp;
}

abstract final class AppColors {
  static const _Palette _dark = _Palette(
    bg: Color(0xFF05070F),
    bgDeep: Color(0xFF02040A),
    glass: Color(0xFF0D1424),
    glassHigh: Color(0xFF151F36),
    stroke: Color(0x1FFFFFFF),
    strokeStrong: Color(0x3DFFFFFF),
    cyan: Color(0xFF39E5FF),
    violet: Color(0xFF7B5BFF),
    mint: Color(0xFF4DF0B5),
    amber: Color(0xFFFFC24B),
    rose: Color(0xFFFF5F7E),
    text: Color(0xFFF3F6FF),
    textSoft: Color(0xFFA9B4D0),
    textMuted: Color(0xFF6B7694),
    fill: Color(0x0AFFFFFF),
    topEdge: Color(0x77FFFFFF),
    shadow: Color(0x59000000),
    gridInk: Color(0x05FFFFFF),
    grainInk: Color(0x05FFFFFF),
    vignette: Color(0xD902040A),
    onAccent: Color(0xFF02121A),
    blobs: <double>[0.16, 0.20, 0.10],
    stageRamp: <Color>[
      Color(0xFF39E5FF),
      Color(0xFF5AA8FF),
      Color(0xFF7B5BFF),
      Color(0xFFFFC24B),
      Color(0xFF4DF0B5),
    ],
  );

  static const _Palette _light = _Palette(
    bg: Color(0xFFF3F6FD),
    bgDeep: Color(0xFFE8EEFA),
    glass: Color(0xFFFFFFFF),
    glassHigh: Color(0xFFFFFFFF),
    stroke: Color(0x1A12203A),
    strokeStrong: Color(0x3312203A),
    cyan: Color(0xFF0B7FA8),
    violet: Color(0xFF5B3BE0),
    mint: Color(0xFF0A8F6B),
    amber: Color(0xFFB07400),
    rose: Color(0xFFD22F52),
    text: Color(0xFF0B1220),
    textSoft: Color(0xFF41506E),
    textMuted: Color(0xFF74809A),
    fill: Color(0x0D12203A),
    topEdge: Color(0xCCFFFFFF),
    shadow: Color(0x1A12203A),
    gridInk: Color(0x0A12203A),
    grainInk: Color(0x0812203A),
    vignette: Color(0x66E8EEFA),
    onAccent: Color(0xFFFFFFFF),
    blobs: <double>[0.10, 0.13, 0.07],
    stageRamp: <Color>[
      Color(0xFF0B7FA8),
      Color(0xFF2F6FE0),
      Color(0xFF5B3BE0),
      Color(0xFFB07400),
      Color(0xFF0A8F6B),
    ],
  );

  static bool isLight = false;

  static Color bg = _dark.bg;
  static Color bgDeep = _dark.bgDeep;
  static Color glass = _dark.glass;
  static Color glassHigh = _dark.glassHigh;
  static Color stroke = _dark.stroke;
  static Color strokeStrong = _dark.strokeStrong;

  static Color cyan = _dark.cyan;
  static Color violet = _dark.violet;
  static Color mint = _dark.mint;
  static Color amber = _dark.amber;
  static Color rose = _dark.rose;

  static Color text = _dark.text;
  static Color textSoft = _dark.textSoft;
  static Color textMuted = _dark.textMuted;

  static Color fill = _dark.fill;
  static Color topEdge = _dark.topEdge;
  static Color shadow = _dark.shadow;
  static Color gridInk = _dark.gridInk;
  static Color grainInk = _dark.grainInk;
  static Color vignette = _dark.vignette;
  static Color onAccent = _dark.onAccent;

  static List<double> blobs = _dark.blobs;

  static const List<Color> auroraA = <Color>[Color(0xFF39E5FF), Color(0xFF2E6BFF)];
  static const List<Color> auroraB = <Color>[Color(0xFF7B5BFF), Color(0xFFFF4FA3)];
  static const List<Color> auroraC = <Color>[Color(0xFF4DF0B5), Color(0xFF39E5FF)];

  static List<Color> stageRamp = _dark.stageRamp;

  /// Swap every value. Call once at boot and on every toggle, then rebuild.
  static void apply(bool light) {
    isLight = light;
    final _Palette p = light ? _light : _dark;
    bg = p.bg;
    bgDeep = p.bgDeep;
    glass = p.glass;
    glassHigh = p.glassHigh;
    stroke = p.stroke;
    strokeStrong = p.strokeStrong;
    cyan = p.cyan;
    violet = p.violet;
    mint = p.mint;
    amber = p.amber;
    rose = p.rose;
    text = p.text;
    textSoft = p.textSoft;
    textMuted = p.textMuted;
    fill = p.fill;
    topEdge = p.topEdge;
    shadow = p.shadow;
    gridInk = p.gridInk;
    grainInk = p.grainInk;
    vignette = p.vignette;
    onAccent = p.onAccent;
    blobs = p.blobs;
    stageRamp = p.stageRamp;
  }

  static Color stageColor(int index) => stageRamp[index % stageRamp.length];
}
