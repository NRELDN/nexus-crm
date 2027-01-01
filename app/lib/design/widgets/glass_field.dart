import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// A text field in the app's glass language.
///
/// The visible field is a real [TextField], not a painting with a hidden input
/// behind it. An earlier version drew the text with a CustomPaint and kept a
/// 1x1 transparent native field in the corner to raise the keyboard; on a phone
/// that field never took focus, so the form could not be typed into at all.
/// Everything here is therefore the editable itself: focus, caret, selection,
/// IME and the browser's own hit testing are Flutter's, and only the chrome
/// (fill, hairline border, focus glow, trailing icon) is ours.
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

class _GlassFieldState extends State<GlassField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool focused = _focus.hasFocus;

    return SizedBox(
      height: widget.height,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: Radii.mdAll,
          color: const Color(0x12FFFFFF),
          border: Border.all(
            color: focused ? AppColors.cyan.withValues(alpha: 0.55) : AppColors.fill,
          ),
          boxShadow: focused
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.cyan.withValues(alpha: 0.18),
                    blurRadius: 22,
                    spreadRadius: -6,
                  ),
                ]
              : const <BoxShadow>[],
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: 14,
                  end: widget.icon == null ? 14 : 4,
                ),
                child: Center(
                  child: Material(
                    type: MaterialType.transparency,
                    child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    autofocus: widget.autofocus,
                    keyboardType:
                        widget.numeric ? TextInputType.number : TextInputType.text,
                    obscureText: widget.obscure,
                    textInputAction: TextInputAction.done,
                    onSubmitted: widget.onSubmitted,
                    onChanged: widget.onChanged,
                    style: AppText.bodyMd.copyWith(fontSize: 15, color: AppColors.text),
                    cursorColor: AppColors.cyan,
                    cursorWidth: 1.6,
                    cursorRadius: const Radius.circular(1),
                    maxLines: 1,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      fillColor: Colors.transparent,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      hintText: widget.hint,
                      hintStyle: AppText.bodySm.copyWith(color: AppColors.textSoft),
                    ),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.icon != null)
              Padding(
                padding: EdgeInsets.only(left: 12, right: 12),
                child: Icon(
                  widget.icon,
                  size: 16,
                  color: focused ? AppColors.cyan : AppColors.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
