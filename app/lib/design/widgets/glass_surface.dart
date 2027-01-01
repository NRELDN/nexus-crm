import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The single glass primitive the whole app is built from.
///
/// Frosted blur, a translucent gradient fill, a hairline border and a lit top
/// edge. One implementation means every surface refracts the same way, and
/// tuning the look happens in one file.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.md + 4),
    this.radius = Radii.lg,
    this.blur = 22,
    this.tint,
    this.glow,
    this.borderColor,
    this.fillOpacity = 0.55,
    this.clip = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final Color? tint;
  final Color? glow;
  final Color? borderColor;
  final double fillOpacity;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final Color base = tint ?? AppColors.glass;

    final Widget content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[
            base.withValues(alpha: fillOpacity + 0.16),
            base.withValues(alpha: fillOpacity - 0.12),
          ],
        ),
        border: Border.all(color: borderColor ?? AppColors.stroke, width: 1),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    Colors.transparent,
                    (glow ?? AppColors.cyan).withValues(alpha: 0.42),
                    AppColors.topEdge,
                    (glow ?? AppColors.violet).withValues(alpha: 0.30),
                    Colors.transparent,
                  ],
                  stops: <double>[0, 0.28, 0.5, 0.72, 1],
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: <BoxShadow>[
          if (glow != null)
            BoxShadow(
              color: glow!.withValues(alpha: 0.16),
              blurRadius: 46,
              spreadRadius: -10,
              offset: Offset(0, 10),
            ),
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 30,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: clip ? content : OverflowBox(maxWidth: double.infinity, child: content),
        ),
      ),
    );
  }
}
