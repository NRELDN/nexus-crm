import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Constrained 3D: the surface tips a few degrees toward the pointer and
/// settles back on a spring. Never more than [maxTilt], never on a child that
/// contains text the user is reading for long, because motion like this is
/// seasoning, not the meal.
class Tilt3D extends StatefulWidget {
  const Tilt3D({
    super.key,
    required this.child,
    this.maxTilt = 0.075,
    this.radius = 24,
    this.highlight = true,
    this.enabled = true,
  });

  final Widget child;

  /// Radians. 0.075 ≈ 4.3°.
  final double maxTilt;
  final double radius;
  final bool highlight;
  final bool enabled;

  @override
  State<Tilt3D> createState() => _Tilt3DState();
}

class _Tilt3DState extends State<Tilt3D> {
  Offset _target = Offset.zero;
  bool _hovering = false;

  void _handleHover(PointerHoverEvent event, Size size) {
    if (!widget.enabled || size.isEmpty) return;
    final double dx = (event.localPosition.dx / size.width) * 2 - 1;
    final double dy = (event.localPosition.dy / size.height) * 2 - 1;
    setState(() {
      _hovering = true;
      _target = Offset(dx.clamp(-1.0, 1.0), dy.clamp(-1.0, 1.0));
    });
  }

  void _reset() {
    if (!_hovering) return;
    setState(() {
      _hovering = false;
      _target = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        return MouseRegion(
          onHover: (PointerHoverEvent event) => _handleHover(event, size),
          onExit: (_) => _reset(),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween<Offset>(begin: Offset.zero, end: _target),
            duration: _hovering ? Duration(milliseconds: 140) : Duration(milliseconds: 620),
            curve: _hovering ? Curves.easeOut : Curves.easeOutBack,
            builder: (BuildContext context, Offset tilt, Widget? child) {
              final Matrix4 transform = Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateX(-tilt.dy * widget.maxTilt)
                ..rotateY(tilt.dx * widget.maxTilt);
              return Transform(
                alignment: Alignment.center,
                transform: transform,
                child: Stack(
                  children: <Widget>[
                    child!,
                    if (widget.highlight)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            duration: Duration(milliseconds: 220),
                            opacity: _hovering ? 1 : 0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(widget.radius),
                                gradient: RadialGradient(
                                  center: Alignment(tilt.dx, tilt.dy),
                                  radius: 1.1,
                                  colors: <Color>[
                                    AppColors.fill,
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
            child: widget.child,
          ),
        );
      },
    );
  }
}
