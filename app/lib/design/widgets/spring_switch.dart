import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../core/theme/app_colors.dart';

/// A switch driven by a real spring simulation, not a fixed-duration curve.
/// The thumb overshoots slightly and settles, which is the detail that makes a
/// toggle feel physical. Mirrors itself in RTL.
class SpringSwitch extends StatefulWidget {
  const SpringSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.width = 54,
    this.height = 30,
    this.activeColor,
    this.label,
  });

  final bool value;

  final ValueChanged<bool> onChanged;
  final double width;
  final double height;
  final Color? activeColor;
  final String? label;

  @override
  State<SpringSwitch> createState() => _SpringSwitchState();
}

class _SpringSwitchState extends State<SpringSwitch> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 600),
    value: widget.value ? 1 : 0,
  );

  static SpringDescription _spring = SpringDescription(
    mass: 1,
    stiffness: 460,
    damping: 24,
  );

  @override
  void didUpdateWidget(covariant SpringSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.animateWith(
        SpringSimulation(_spring, _controller.value, widget.value ? 1 : 0, 0),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final double inset = 3;
    final double thumb = widget.height - inset * 2;
    final double travel = widget.width - thumb - inset * 2;

    return Semantics(
      toggled: widget.value,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onChanged(!widget.value),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? _) {
              final double t = _controller.value.clamp(0.0, 1.0);
              final Color active = widget.activeColor ?? AppColors.cyan;
              final Color track = Color.lerp(
                AppColors.glassHigh.withValues(alpha: 0.9),
                active.withValues(alpha: 0.85),
                t,
              )!;
              return Container(
                width: widget.width,
                height: widget.height,
                decoration: BoxDecoration(
                  color: track,
                  borderRadius: BorderRadius.circular(widget.height),
                  border: Border.all(
                    color: Color.lerp(AppColors.strokeStrong, active, t)!,
                    width: 1,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: active.withValues(alpha: 0.35 * t),
                      blurRadius: 18,
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      top: inset,
                      left: rtl ? null : inset + travel * t,
                      right: rtl ? inset + travel * t : null,
                      child: Container(
                        width: thumb,
                        height: thumb,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[Colors.white, Color(0xFFD8E4FF)],
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
