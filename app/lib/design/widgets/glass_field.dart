import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// A text field drawn entirely by Flutter.
///
/// Flutter web puts a real browser input over canvas text fields, and every
/// browser paints its own chrome there. So the field you see is a CustomPaint:
/// glass fill, hairline border, RTL text, blinking caret. A 1x1 transparent
/// native field sits in the corner purely to raise the keyboard and handle IME,
/// and nothing it paints can reach the design.
class GlassField extends StatefulWidget {
  const GlassField({
    super.key,
    required this.controller,
    this.hint = '',
    this.obscure = false,
    this.numeric = false,
    this.onSubmitted,
    this.icon,
    this.height = 52,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final bool numeric;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final IconData? icon;
  final double height;
  final bool autofocus;

  @override
  State<GlassField> createState() => _GlassFieldState();
}

class _GlassFieldState extends State<GlassField> with SingleTickerProviderStateMixin {
  final FocusNode _focus = FocusNode();
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 820),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    widget.controller.addListener(_onText);
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
    }
  }

  void _onText() {
    widget.onChanged?.call(widget.controller.text);
    setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _blink.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool focused = _focus.hasFocus;
    final String text = widget.controller.text;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focus.requestFocus(),
      child: SizedBox(
        height: widget.height,
        child: AnimatedBuilder(
          animation: _blink,
          builder: (BuildContext context, Widget? child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: Radii.mdAll,
                color: Color(0x12FFFFFF),
                border: Border.all(
                  color: focused ? AppColors.cyan.withValues(alpha: 0.55) : AppColors.fill,
                ),
                boxShadow: focused
                    ? <BoxShadow>[
                        BoxShadow(color: AppColors.cyan.withValues(alpha: 0.18), blurRadius: 22, spreadRadius: -6),
                      ]
                    : <BoxShadow>[],
              ),
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: CustomPaint(
                        painter: _FieldPainter(
                          text: text,
                          hint: widget.hint,
                          obscure: widget.obscure,
                          caret: focused && _blink.value > 0.45,
                          icon: widget.icon,
                        ),
                      ),
                    ),
                  ),
                  // Keyboard/IME only: one invisible pixel in the corner.
                  Positioned(
                    right: 0,
                    top: 0,
                    child: SizedBox(
                      width: 1,
                      height: 1,
                      child: Opacity(
                        opacity: 0.01,
                        child: TextField(
                          controller: widget.controller,
                          focusNode: _focus,
                          keyboardType: widget.numeric ? TextInputType.number : TextInputType.text,
                          obscureText: widget.obscure,
                          textInputAction: TextInputAction.done,
                          style: TextStyle(color: Colors.transparent, fontSize: 1),
                          cursorColor: Colors.transparent,
                          cursorWidth: 0.5,
                          decoration: InputDecoration.collapsed(hintText: ''),
                          onSubmitted: widget.onSubmitted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FieldPainter extends CustomPainter {
  _FieldPainter({
    required this.text,
    required this.hint,
    required this.obscure,
    required this.caret,
    required this.icon,
  });

  final String text;
  final String hint;
  final bool obscure;
  final bool caret;
  final IconData? icon;

  @override
  void paint(Canvas canvas, Size size) {
    double iconWidth = 26;
    final double left = size.width - 8;
    final double right = icon != null ? iconWidth : 0;
    final double maxWidth = math.max(10, left - right);

    if (icon != null) {
      final TextPainter ip = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon!.codePoint),
          style: TextStyle(
            fontFamily: icon!.fontFamily,
            package: icon!.fontPackage,
            fontSize: 16,
            color: AppColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      ip.paint(canvas, Offset(right + 4, (size.height - ip.height) / 2));
    }

    final String display = obscure ? '•' * text.length : text;
    final bool empty = display.isEmpty;

    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: empty ? hint : display,
        style: empty
            ? AppText.bodySm.copyWith(color: AppColors.textSoft)
            : AppText.bodyMd,
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

    final double y = (size.height - tp.height) / 2;
    // RTL: text hugs the right edge of the available box.
    tp.paint(canvas, Offset(left - tp.width, y));

    if (caret && !empty) {
      final Paint paint = Paint()
        ..color = AppColors.cyan
        ..strokeWidth = 1.6;
      final double cx = left - tp.width - 1.5;
      canvas.drawLine(Offset(cx, y + 2), Offset(cx, y + tp.height - 2), paint);
    } else if (caret && empty) {
      final Paint paint = Paint()
        ..color = AppColors.cyan
        ..strokeWidth = 1.6;
      canvas.drawLine(Offset(left, y + 2), Offset(left, y + tp.height - 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FieldPainter old) =>
      old.text != text || old.caret != caret || old.hint != hint || old.obscure != obscure;
}
