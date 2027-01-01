import 'package:flutter/material.dart';

import '../../../core/formatting/ar.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/task_item.dart';
import '../../../design/widgets/primitives.dart';
import '../../../core/i18n/lang.dart';

/// One task row. The checkbox is custom so it can spring, strike through and
/// keep the row height stable while it does.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    this.dense = false,
    this.showProject = true,
    this.onLongPress,
  });

  final TaskItem task;
  final ValueChanged<bool> onToggle;
  final bool dense;
  final bool showProject;
  final VoidCallback? onLongPress;

  Color get _priorityColor => switch (task.priority) {
        TaskPriority.critical => AppColors.rose,
        TaskPriority.high => AppColors.amber,
        TaskPriority.normal => AppColors.cyan,
        TaskPriority.low => AppColors.textMuted,
      };

  String get _priorityLabel => switch (task.priority) {
        TaskPriority.critical => tr('عاجلة'),
        TaskPriority.high => tr('مهمة'),
        TaskPriority.normal => tr('عادية'),
        TaskPriority.low => tr('منخفضة'),
      };

  @override
  Widget build(BuildContext context) {
    final bool overdue = task.overdue;
    return InkWell(
      onTap: () => onToggle(!task.done),
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(Radii.sm),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: dense ? 8 : 11, horizontal: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _CheckBox(checked: task.done, color: _priorityColor, onTap: () => onToggle(!task.done)),
            const SizedBox(width: Gap.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  AnimatedDefaultTextStyle(
                    duration: Duration(milliseconds: 260),
                    style: AppText.titleMd.copyWith(
                      fontSize: dense ? 13.5 : 14.5,
                      color: task.done ? AppColors.textMuted : AppColors.text,
                      decoration: task.done ? TextDecoration.lineThrough : TextDecoration.none,
                      decorationColor: AppColors.textMuted,
                    ),
                    child: Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: <Widget>[
                      if (showProject) ...<Widget>[
                        Flexible(
                          child: Text(
                            task.project,
                            style: AppText.bodySm,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(width: 3, height: 3, decoration: BoxDecoration(color: AppColors.textMuted, shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                      ],
                      Icon(
                        overdue ? Icons.error_outline_rounded : Icons.schedule_rounded,
                        size: 12,
                        color: overdue ? AppColors.rose : AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        Ar.due(task.due),
                        style: AppText.bodySm.copyWith(
                          color: overdue ? AppColors.rose : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (!dense) ...<Widget>[
              const SizedBox(width: Gap.sm),
              StatusPill(label: _priorityLabel, color: _priorityColor, dense: true),
            ],
          ],
        ),
      ),
    );
  }
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.checked, required this.color, required this.onTap});

  final bool checked;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          width: 21,
          height: 21,
          margin: EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            color: checked ? color.withValues(alpha: 0.9) : Colors.transparent,
            border: Border.all(color: checked ? color : AppColors.strokeStrong, width: 1.4),
            boxShadow: <BoxShadow>[
              if (checked)
                BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12, spreadRadius: -2),
            ],
          ),
          child: AnimatedScale(
            duration: Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            scale: checked ? 1 : 0.4,
            child: Icon(Icons.check_rounded, size: 14, color: AppColors.bgDeep),
          ),
        ),
      ),
    );
  }
}
