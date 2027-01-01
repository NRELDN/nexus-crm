import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/i18n/lang.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/activity.dart';

/// Compact trend line for KPI cards. Animated left-to-right on first paint.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    this.height = 34,
    this.duration = const Duration(milliseconds: 1200),
  });

  final List<double> values;
  final Color color;
  final double height;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return SizedBox(height: height);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double progress, Widget? _) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _SparklinePainter(values: values, color: color, progress: progress),
          ),
        );
      },
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.values, required this.color, required this.progress});

  final List<double> values;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final double min = values.reduce(math.min);
    final double max = values.reduce(math.max);
    final double span = (max - min) == 0 ? 1 : (max - min);
    final double stepX = size.width / (values.length - 1);

    Offset pointAt(int index) {
      final double x = stepX * index;
      final double y = size.height - ((values[index] - min) / span) * (size.height - 6) - 3;
      return Offset(x, y);
    }

    final Path line = Path();
    for (int i = 0; i < values.length; i++) {
      final Offset p = pointAt(i);
      if (i == 0) {
        line.moveTo(p.dx, p.dy);
      } else {
        final Offset prev = pointAt(i - 1);
        final double cx = (prev.dx + p.dx) / 2;
        line.cubicTo(cx, prev.dy, cx, p.dy, p.dx, p.dy);
      }
    }

    final Path fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: <Color>[color.withValues(alpha: 0.35), color],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.progress != progress || old.values != values || old.color != color;
}

/// Circular progress with a gradient sweep, used for lead score and task
/// completion.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 54,
    this.thickness = 5,
    this.colors,
    this.child,
    this.duration = const Duration(milliseconds: 1400),
  });

  /// 0-1.
  final double value;
  final double size;
  final double thickness;
  final List<Color>? colors;
  final Widget? child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final List<Color> ring = colors ?? <Color>[AppColors.cyan, AppColors.violet];
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double animated, Widget? child) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(value: animated, thickness: thickness, colors: ring),
            child: Center(child: child),
          ),
        );
      },
      child: child,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.thickness, required this.colors});

  final double value;
  final double thickness;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset(thickness / 2, thickness / 2) &
        Size(size.width - thickness, size.height - thickness);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..color = AppColors.stroke,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: colors,
          transform: GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value;
}

/// Revenue against target. Bars for actual, a dashed line for target, drawn
/// right-to-left so it reads correctly in Arabic.
class RevenueChart extends StatelessWidget {
  const RevenueChart({
    super.key,
    required this.points,
    this.height = 240,
    this.duration = const Duration(milliseconds: 1500),
  });

  final List<RevenuePoint> points;
  final double height;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double progress, Widget? _) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: _RevenuePainter(points: points, progress: progress, en: isEnglish)),
        );
      },
    );
  }
}

class _RevenuePainter extends CustomPainter {
  _RevenuePainter({required this.points, required this.progress, required this.en});

  final List<RevenuePoint> points;
  final double progress;
  final bool en;

  static const double _axisPad = 44; // value labels (right side in RTL, left side in LTR)
  static const double _bottomPad = 26;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final double plotX0 = en ? _axisPad : 0;
    final double plotW = size.width - _axisPad - 8;
    final double plotX1 = plotX0 + plotW;
    final double plotH = size.height - _bottomPad - 10;
    final double maxValue = points
        .map((RevenuePoint p) => math.max(p.actual, p.target))
        .reduce(math.max);
    final double top = (maxValue * 1.18).ceilToDouble();
    final double slot = plotW / points.length;
    final double barW = math.min(slot * 0.42, 22);

    // Horizontal grid.
    final Paint grid = Paint()
      ..color = AppColors.fill
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final double y = 6 + plotH * (i / 4);
      canvas.drawLine(Offset(plotX0, y), Offset(plotX1, y), grid);
      final double value = top * (1 - i / 4);
      // The card states the chart is in millions and the data arrives in
      // millions, so the axis prints the value directly.
      _text(
        canvas,
        value.toStringAsFixed(1),
        Offset(en ? 4 : plotX1 + 8, y - 7),
        AppText.monoSm,
      );
    }

    // Month labels are placed by measurement in both languages: walk the bars
    // in reading order and take a label only when it clears the previous one,
    // then make sure the highlighted (latest) bar keeps its label by dropping
    // whichever neighbours would run into it.
    final Set<int> labelIdx = <int>{};
    if (points.isNotEmpty) {
      final List<double> xs = <double>[];
      final List<double> ws = <double>[];
      for (int i = 0; i < points.length; i++) {
        xs.add(en ? (plotX0 + slot * (i + 0.5)) : (plotX1 - slot * (i + 0.5)));
        ws.add(_measure(tr(points[i].label), AppText.bodySm));
      }
      if (en) {
        double cursor = double.negativeInfinity;
        for (int i = 0; i < points.length; i++) {
          final double left = xs[i] - ws[i] / 2;
          if (left >= cursor) {
            labelIdx.add(i);
            cursor = left + ws[i] + 8;
          }
        }
      } else {
        // Arabic reads right-to-left, so the labels march leftwards.
        double cursor = double.infinity;
        for (int i = 0; i < points.length; i++) {
          final double right = xs[i] + ws[i] / 2;
          if (right <= cursor) {
            labelIdx.add(i);
            cursor = right - ws[i] - 8;
          }
        }
      }
      final int lastIdx = points.length - 1;
      if (!labelIdx.contains(lastIdx)) {
        final double lastLeft = xs[lastIdx] - ws[lastIdx] / 2;
        final double lastRight = lastLeft + ws[lastIdx];
        labelIdx.removeWhere((int i) {
          final double left = xs[i] - ws[i] / 2;
          final double right = left + ws[i];
          return right + 8 > lastLeft && left < lastRight + 8;
        });
        labelIdx.add(lastIdx);
      }
    }

    // Bars, left-to-right in English and right-to-left in Arabic.
    for (int i = 0; i < points.length; i++) {
      final RevenuePoint p = points[i];
      final double cx = en ? (plotX0 + slot * (i + 0.5)) : (plotX1 - slot * (i + 0.5));
      final double fullH = (p.actual / top) * plotH;
      final double h = fullH * progress.clamp(0.0, 1.0);
      final Rect bar = Rect.fromLTWH(cx - barW / 2, 6 + plotH - h, barW, h);
      final bool last = i == points.length - 1;
      final Color color = last ? AppColors.cyan : AppColors.cyan.withValues(alpha: 0.32);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bar, Radius.circular(6)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[color, color.withValues(alpha: 0.10)],
          ).createShader(bar),
      );
      if (last) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(bar, Radius.circular(6)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = AppColors.cyan,
        );
      }
      // Month labels. Arabic keeps its every-other-bar rhythm; English labels
      // are measured and any that would touch the previous one are skipped, so
      // the axis stays readable at phone width.
      if (labelIdx.contains(i)) {
        final String monthLabel = tr(p.label);
        final double w = _measure(monthLabel, AppText.bodySm);
        _text(canvas, monthLabel, Offset(cx - w / 2, size.height - _bottomPad + 6), AppText.bodySm);
      }
    }

    // Target line, drawn as the chart sweeps in.
    final Path target = Path();
    for (int i = 0; i < points.length; i++) {
      final double cx = en ? (plotX0 + slot * (i + 0.5)) : (plotX1 - slot * (i + 0.5));
      final double y = 6 + plotH - (points[i].target / top) * plotH;
      if (i == 0) {
        target.moveTo(cx, y);
      } else {
        target.lineTo(cx, y);
      }
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(plotX0, 0, plotW * progress.clamp(0.0, 1.0), size.height));
    canvas.drawPath(
      target,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = AppColors.violet.withValues(alpha: 0.85)
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  double _measure(String text, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: en ? TextDirection.ltr : TextDirection.rtl,
    )..layout();
    return painter.width;
  }

  void _text(Canvas canvas, String text, Offset at, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: en ? TextDirection.ltr : TextDirection.rtl,
    )..layout();
    painter.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _RevenuePainter old) =>
      old.progress != progress || old.points != points || old.en != en;
}
