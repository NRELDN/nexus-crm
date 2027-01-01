import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Ambient background: three slowly drifting colour fields over a fine grid.
/// Cheap to paint (gradients only, no blur filters), and it is the layer that
/// makes every glass surface above it look like glass.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(seconds: 34),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion && _controller.isAnimating) {
      _controller.stop();
    } else if (!reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
    return ColoredBox(
      color: AppColors.bgDeep,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              key: ValueKey<bool>(AppColors.isLight),
              painter: _GridPainter(),
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) {
                final double t = _controller.value * math.pi * 2;
                return Stack(
                  children: <Widget>[
                    _Blob(
                      alignment: Alignment(
                        -0.75 + math.sin(t) * 0.22,
                        -0.85 + math.cos(t * 0.8) * 0.16,
                      ),
                      color: AppColors.cyan,
                      size: 620,
                      opacity: AppColors.blobs[0],
                    ),
                    _Blob(
                      alignment: Alignment(
                        0.85 + math.cos(t * 0.7) * 0.18,
                        -0.35 + math.sin(t * 1.1) * 0.20,
                      ),
                      color: AppColors.violet,
                      size: 560,
                      opacity: AppColors.blobs[1],
                    ),
                    _Blob(
                      alignment: Alignment(
                        0.15 + math.sin(t * 0.55 + 1.2) * 0.30,
                        0.95 + math.cos(t * 0.9) * 0.10,
                      ),
                      color: Color(0xFFFF4FA3),
                      size: 460,
                      opacity: AppColors.blobs[2],
                    ),
                  ],
                );
              },
            ),
          ),
          // Light field: a restrained drift of particles over the blobs. Count is
          // budgeted for a mid-range phone and the whole layer is ignored by the
          // hit tester.
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, Widget? child) =>
                      CustomPaint(painter: _LightFieldPainter(_controller.value)),
                ),
              ),
            ),
          ),
          // Grain: painted once, never repainted.
          Positioned.fill(
            child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    key: ValueKey<bool>(AppColors.isLight),
                    painter: _GrainPainter(),
                  ),
                ),
              ),
          ),
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.alignment,
    required this.color,
    required this.size,
    required this.opacity,
  });

  final Alignment alignment;
  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: <Color>[color.withValues(alpha: opacity), color.withValues(alpha: 0)],
              stops: <double>[0, 1],
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.gridInk
      ..strokeWidth = 1;
    double step = 56;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    // Vignette so the edges fall away.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          colors: <Color>[Colors.transparent, AppColors.vignette],
          stops: <double>[0.55, 1],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A slow field of soft points. Deterministic from the index, so it costs one
/// sin/cos per particle per frame and nothing else.
class _LightFieldPainter extends CustomPainter {
  _LightFieldPainter(this.t);

  final double t;

  static int _count = 42;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final Paint paint = Paint();
    for (int i = 0; i < _count; i++) {
      final double seed = i * 12.9898;
      final double baseX = (math.sin(seed) * 0.5 + 0.5) * size.width;
      final double baseY = (math.cos(seed * 1.7) * 0.5 + 0.5) * size.height;
      final double phase = t * math.pi * 2 + i;
      final double x = baseX + math.sin(phase * 0.35) * 18;
      final double y = baseY + math.cos(phase * 0.28) * 26;
      final double pulse = 0.5 + 0.5 * math.sin(phase * 1.6);
      final double radius = 0.8 + (i % 3) * 0.7;
      final Color color = i % 4 == 0 ? AppColors.violet : AppColors.cyan;
      paint.color = color.withValues(alpha: 0.05 + pulse * 0.10);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LightFieldPainter oldDelegate) => oldDelegate.t != t;
}

/// Fine grain so the gradients never band. Static: drawn once, cached.
class _GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final math.Random random = math.Random(7);
    final Paint paint = Paint()..color = AppColors.grainInk;
    final int dots = (size.width * size.height / 2200).clamp(0, 1600).toInt();
    for (int i = 0; i < dots; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * size.width, random.nextDouble() * size.height),
        random.nextDouble() < 0.8 ? 0.6 : 1.0,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
