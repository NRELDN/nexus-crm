import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/lang.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../design/widgets/glass_field.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/primitives.dart';

class QuickField {
  const QuickField({required this.key, required this.label, this.numeric = false});

  final String key;
  final String label;
  final bool numeric;
}

/// A small glass form used by every "add" action. Returns the filled values, or
/// null when dismissed.
Future<Map<String, String>?> showQuickForm(
  BuildContext context, {
  required String title,
  required List<QuickField> fields,
  required String submitLabel,
  Map<String, String> initial = const <String, String>{},
  String? deleteLabel,
}) {
  final Map<String, TextEditingController> controllers = <String, TextEditingController>{
    for (final QuickField f in fields) f.key: TextEditingController(text: initial[f.key] ?? ''),
  };

  return showGeneralDialog<Map<String, String>>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('إغلاق'),
    barrierColor: AppColors.bgDeep.withValues(alpha: 0.7),
    transitionDuration: Duration(milliseconds: 200),
    pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) {
      return CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
        },
        child: Focus(
          autofocus: true,
          child: Center(
        child: Padding(
          padding: EdgeInsets.all(Gap.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 420),
            child: GlassSurface(
              glow: AppColors.cyan,
              blur: 26,
              padding: EdgeInsets.all(Gap.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  MixedText(title, style: AppText.titleMd),
                  const SizedBox(height: Gap.md),
                  for (final QuickField f in fields) ...<Widget>[
                    GlassField(
                      controller: controllers[f.key]!,
                      hint: f.label,
                      numeric: f.numeric,
                    ),
                    const SizedBox(height: Gap.sm),
                  ],
                  const SizedBox(height: Gap.xs),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: GradientButton(
                          label: submitLabel,
                          icon: Icons.check_rounded,
                          onTap: () {
                            final Map<String, String> out = <String, String>{
                              for (final QuickField f in fields) f.key: controllers[f.key]!.text.trim(),
                            };
                            Navigator.of(context).pop(out);
                          },
                        ),
                      ),
                      const SizedBox(width: Gap.sm),
                      GhostButton(label: tr('إلغاء'), onTap: () => Navigator.of(context).pop()),
                      if (deleteLabel != null) ...<Widget>[
                        const SizedBox(width: Gap.xs),
                        GhostButton(
                          label: deleteLabel,
                          icon: Icons.delete_outline_rounded,
                          onTap: () => Navigator.of(context).pop(<String, String>{'__delete': '1'}),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
        ),
      );
    },
  );
}
