import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import 'glass_surface.dart';
import '../../core/i18n/lang.dart';

/// Press feedback that matches the rest of the motion: a short spring dip.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.975,
    this.cursor = SystemMouseCursors.click,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final MouseCursor cursor;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.cursor,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          // Press wins over hover, and both settle with a small overshoot so the
          // surface feels pulled towards the pointer rather than switched.
          scale: _pressed ? widget.scale : (_hovered ? 1.012 : 1),
          duration: Duration(milliseconds: _pressed ? 130 : 220),
          curve: Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.dense = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: Radii.pillAll,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: dense ? 10 : 12, color: color),
            const SizedBox(width: 4),
          ] else ...<Widget>[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: AppText.bodySm.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: dense ? 10 : 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({
    super.key,
    required this.initials,
    this.size = 42,
    this.seed = 0,
    this.ring = true,
  });

  final String initials;
  final double size;
  final int seed;
  final bool ring;

  static List<List<Color>> _ramps = <List<Color>>[
    <Color>[Color(0xFF39E5FF), Color(0xFF2E6BFF)],
    <Color>[Color(0xFF7B5BFF), Color(0xFFFF4FA3)],
    <Color>[Color(0xFF4DF0B5), Color(0xFF39E5FF)],
    <Color>[Color(0xFFFFC24B), Color(0xFFFF5F7E)],
    <Color>[Color(0xFF5AA8FF), Color(0xFF7B5BFF)],
  ];

  @override
  Widget build(BuildContext context) {
    final List<Color> ramp = _ramps[seed.abs() % _ramps.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: ramp),
        border: ring ? Border.all(color: Colors.white.withValues(alpha: 0.18)) : null,
        boxShadow: <BoxShadow>[
          BoxShadow(color: ramp.first.withValues(alpha: 0.30), blurRadius: 16, spreadRadius: -4),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: AppText.titleMd.copyWith(
          color: Color(0xFF06111C),
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, required this.color, this.size = 36});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Icon(icon, size: size * 0.48, color: color),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        if (leading != null) ...<Widget>[leading!, SizedBox(width: Gap.sm)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppText.titleLg),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppText.bodySm),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 18,
          vertical: compact ? 9 : 12,
        ),
        decoration: BoxDecoration(
          borderRadius: Radii.pillAll,
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: <Color>[AppColors.cyan, AppColors.violet],
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.cyan.withValues(alpha: 0.30),
              blurRadius: 26,
              spreadRadius: -6,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: compact ? 15 : 17, color: AppColors.onAccent),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.label.copyWith(
                  color: AppColors.onAccent,
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 12 : 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, this.icon, this.onTap});

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: GlassSurface(
        radius: Radii.pill,
        blur: 12,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 15, color: AppColors.textSoft),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.label.copyWith(color: AppColors.textSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GlassTextField extends StatelessWidget {
  const GlassTextField({
    super.key,
    this.hint = 'ابحث',
    this.icon = Icons.search_rounded,
    this.onChanged,
    this.controller,
    this.width,
    this.height = 46,
  });

  final String hint;
  final IconData icon;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final double? width;

  /// Fixed height on purpose: a text field inside an unbounded Row will happily
  /// stretch to fill it, and a 46px search box is the contract.
  final double height;

  @override
  Widget build(BuildContext context) {
    // Presentational in this slice: Flutter web paints a native input element
    // over canvas text fields, which reads as a grey box over the glass. Real
    // search lands with the PHP API, where filtering happens server-side.
    return SizedBox(
      width: width,
      height: height,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.glass.withValues(alpha: 0.62),
          borderRadius: Radii.pillAll,
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 17, color: AppColors.textMuted),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                tr(hint),
                style: AppText.bodyMd.copyWith(color: AppColors.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiny mono label used above numbers and in column headers.
class MetaLabel extends StatelessWidget {
  const MetaLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppText.bodySm.copyWith(color: color ?? AppColors.textMuted));
  }
}

/// Renders an English sentence containing isolated Arabic spans (`\u2067...\u2069`)
/// as separate LTR/RTL runs inside a [Wrap], so CanvasKit never reorders words
/// across scripts or breaks Arabic glyph joining.
class MixedText extends StatelessWidget {
  const MixedText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (!isEnglish || !text.contains('\u2067')) {
      return Text(text.replaceAll('\u2067', '').replaceAll('\u2069', ''), style: style);
    }
    final RegExp pattern = RegExp(r'\u2067([^\u2069]+)\u2069');
    final List<Widget> runs = <Widget>[];
    int pos = 0;
    for (final RegExpMatch m in pattern.allMatches(text)) {
      if (m.start > pos) {
        runs.add(Directionality(
          textDirection: TextDirection.ltr,
          child: Text(text.substring(pos, m.start), style: style),
        ));
      }
      runs.add(Directionality(
        textDirection: TextDirection.rtl,
        child: Text(
          m.group(1)!,
          style: (style ?? const TextStyle()).copyWith(fontFamily: AppText.body),
        ),
      ));
      pos = m.end;
    }
    if (pos < text.length) {
      runs.add(Directionality(
        textDirection: TextDirection.ltr,
        child: Text(text.substring(pos), style: style),
      ));
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: runs,
    );
  }
}
