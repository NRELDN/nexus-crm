import 'package:flutter/material.dart';

/// One transition language for the whole app: fade, a short rise, and a hair of
/// scale. Long enough to read as expensive (620ms in, 420ms out), short enough
/// that it never blocks the tap.
Route<T> appPageRoute<T>({required Widget page}) {
  return PageRouteBuilder<T>(
    transitionDuration: Duration(milliseconds: 620),
    reverseTransitionDuration: Duration(milliseconds: 420),
    pageBuilder: (BuildContext context, Animation<double> animation, Animation<double> secondary) => page,
    transitionsBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondary,
      Widget child,
    ) {
      final CurvedAnimation curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: Offset(0, 0.035), end: Offset.zero).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.988, end: 1).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Page content that arrives in sequence: each block fades and rises slightly
/// after the one before it. This is what makes a screen feel composed rather
/// than dumped.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.step = const Duration(milliseconds: 70),
    this.duration = const Duration(milliseconds: 620),
    this.offset = const Offset(0, 0.10),
  });

  final Widget child;
  final int index;
  final Duration step;
  final Duration duration;
  final Offset offset;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance> with SingleTickerProviderStateMixin {
  late final Duration _delay = widget.step * widget.index;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _delay + widget.duration,
  )..forward();

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _delay.inMilliseconds / (_delay + widget.duration).inMilliseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (BuildContext context, Widget? child) {
        final double t = _curve.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * widget.offset.dy * 100),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Tab-to-tab transition. Keeps the old screen in place while the new one
/// arrives, so the shell never flashes empty.
class TabSwitcher extends StatelessWidget {
  const TabSwitcher({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedSwitcher(
      duration: Duration(milliseconds: 520),
      reverseDuration: Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(rtl ? -0.03 : 0.03, 0.012),
              end: Offset.zero,
            ).animate(animation),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.992, end: 1).animate(animation),
              child: child,
            ),
          ),
        );
      },
      child: KeyedSubtree(key: ValueKey<int>(index), child: child),
    );
  }
}
