import 'package:flutter/material.dart';

/// Count-up number. Runs once on first paint and re-animates from its current
/// value whenever the value changes, which is what makes a dashboard feel alive
/// without any noise.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    this.format,
    this.style,
    this.duration = const Duration(milliseconds: 1500),
    this.curve = Curves.easeOutExpo,
    this.align = TextAlign.start,
  });

  final double value;
  final String Function(double value)? format;
  final TextStyle? style;
  final Duration duration;
  final Curve curve;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: curve,
      builder: (BuildContext context, double animated, Widget? _) {
        final String text = format?.call(animated) ?? animated.round().toString();
        return Text(text, style: style, textAlign: align, maxLines: 1, overflow: TextOverflow.ellipsis);
      },
    );
  }
}
