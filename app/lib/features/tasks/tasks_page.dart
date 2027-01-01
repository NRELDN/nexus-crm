import 'package:flutter/material.dart';

import '../../core/formatting/ar.dart';
import '../../core/state/crm_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/task_item.dart';
import '../../design/widgets/charts.dart';
import '../common/undo.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/page_transitions.dart';
import '../../design/widgets/primitives.dart';
import '../../design/widgets/spring_switch.dart';
import 'widgets/task_tile.dart';
import '../../core/i18n/lang.dart';

/// Tasks grouped by urgency, with a spring toggle for completed work.
class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  bool _showDone = true;
  String _filter = 'الكل';

  static const List<String> _filters = <String>['الكل', 'النهاردة', 'متأخرة', 'قادمة', 'مكتملة'];

  @override
  Widget build(BuildContext context) {
    final CrmStore store = CrmScope.of(context);
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    final List<TaskItem> all = store.tasks;
    final List<TaskItem> overdue = <TaskItem>[];
    final List<TaskItem> dueToday = <TaskItem>[];
    final List<TaskItem> upcoming = <TaskItem>[];
    final List<TaskItem> done = <TaskItem>[];

    for (final TaskItem task in all) {
      if (task.done) {
        done.add(task);
        continue;
      }
      final DateTime due = DateTime(task.due.year, task.due.month, task.due.day);
      if (due.isBefore(today)) {
        overdue.add(task);
      } else if (due == today) {
        dueToday.add(task);
      } else {
        upcoming.add(task);
      }
    }

    bool keep(List<TaskItem> list) => switch (_filter) {
          'النهاردة' => identical(list, dueToday),
          'متأخرة' => identical(list, overdue),
          'قادمة' => identical(list, upcoming),
          'مكتملة' => identical(list, done),
          _ => true,
        };

    final int completed = done.length;
    final double progress = all.isEmpty ? 0 : completed / all.length;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth < Breaks.phone;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(compact ? Gap.md : Gap.lg, Gap.xs, compact ? Gap.md : Gap.lg, 176),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  StaggeredEntrance(
                    index: 0,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(tr('المهام والمعاينات'), style: AppText.displayLg),
                              const SizedBox(height: 3),
                              Text(
                                isEnglish
                                    ? '$completed of ${all.length} done · ${overdue.length} overdue'
                                    : '$completed من ${all.length} خلصوا · ${overdue.length} متأخرة',
                                style: AppText.bodyMd,
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: <Widget>[
                            Text(tr('إظهار المكتمل'), style: AppText.bodySm),
                            const SizedBox(width: 8),
                            SpringSwitch(
                              value: _showDone,
                              onChanged: (bool value) => setState(() => _showDone = value),
                              label: tr('إظهار المكتمل'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Gap.md),
                  StaggeredEntrance(
                    index: 1,
                    child: GlassSurface(
                      padding: EdgeInsets.all(Gap.md),
                      glow: AppColors.mint,
                      child: Row(
                        children: <Widget>[
                          ProgressRing(
                            value: progress,
                            size: 62,
                            thickness: 6,
                            colors: <Color>[AppColors.mint, AppColors.cyan],
                            child: Text(
                              '${(progress * 100).round()}%',
                              style: AppText.monoSm.copyWith(color: AppColors.text, fontSize: 10),
                            ),
                          ),
                          const SizedBox(width: Gap.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(tr('إنجاز الأسبوع'), style: AppText.titleMd),
                                const SizedBox(height: 3),
                                Text(
                                  isEnglish
                                      ? '$completed of ${all.length} done · ${all.length - completed} left. Most viewings land after noon.'
                                      : 'خلصت ${Ar.count(completed, one: 'مهمة واحدة', two: 'مهمتين', few: 'مهام', many: 'مهمة')}، وفاضل ${all.length - completed}. أغلب المعاينات بتبقى بعد الضهر.',
                                  style: AppText.bodySm,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (!compact)
                            StatusPill(label: tr('الأسبوع الحالي'), color: AppColors.mint, icon: Icons.bolt_rounded),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Gap.md),
                  StaggeredEntrance(
                    index: 2,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: <Widget>[
                          const SizedBox(width: Gap.xs),
                          ..._filters.map((String filter) {
                          final bool active = filter == _filter;
                          return Padding(
                            padding: EdgeInsetsDirectional.only(end: 6),
                            child: Pressable(
                              onTap: () => setState(() => _filter = filter),
                              child: AnimatedContainer(
                                duration: Duration(milliseconds: 240),
                                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  borderRadius: Radii.pillAll,
                                  gradient: active
                                      ? LinearGradient(colors: <Color>[AppColors.cyan, AppColors.violet])
                                      : null,
                                  color: active ? null : AppColors.glass.withValues(alpha: 0.5),
                                  border: Border.all(color: active ? Colors.transparent : AppColors.stroke),
                                ),
                                child: Text(
                                  tr(filter),
                                  style: AppText.label.copyWith(
                                    color: active ? AppColors.onAccent : AppColors.textSoft,
                                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          );
                          }),
                          const SizedBox(width: Gap.sm),
                          const SizedBox(width: Gap.xs),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Gap.md),
                  StaggeredEntrance(
                    index: 3,
                    child: Column(
                      children: <Widget>[
                        if (!keep(overdue) || (overdue.isEmpty && dueToday.isEmpty && upcoming.isEmpty && done.isEmpty))
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 36),
                            child: Center(
                              child: Text(
                                tr('مفيش مهام في الفلتر ده. جرّب "الكل" أو أضف مهمة جديدة.'),
                                style: AppText.bodyMd,
                              ),
                            ),
                          ),
                        if (keep(overdue) && overdue.isNotEmpty)
                          _TaskGroup(title: tr('متأخرة'), color: AppColors.rose, tasks: overdue, store: store),
                        if (keep(dueToday) && dueToday.isNotEmpty)
                          _TaskGroup(title: tr('النهاردة'), color: AppColors.cyan, tasks: dueToday, store: store),
                        if (keep(upcoming) && upcoming.isNotEmpty)
                          _TaskGroup(title: tr('قادمة'), color: AppColors.violet, tasks: upcoming, store: store),
                        if (_showDone && keep(done) && done.isNotEmpty)
                          _TaskGroup(title: tr('مكتملة'), color: AppColors.textMuted, tasks: done, store: store),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TaskGroup extends StatelessWidget {
  const _TaskGroup({
    required this.title,
    required this.color,
    required this.tasks,
    required this.store,
  });

  final String title;
  final Color color;
  final List<TaskItem> tasks;
  final CrmStore store;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: Gap.md),
      child: GlassSurface(
        padding: EdgeInsets.all(Gap.sm + 2),
        fillOpacity: 0.42,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  Text(title, style: AppText.label.copyWith(color: color)),
                  const SizedBox(width: 6),
                  Text('${tasks.length}', style: AppText.bodySm),
                ],
              ),
            ),
            ...tasks.map(
              (TaskItem task) => TaskTile(
                task: task,
                onLongPress: () => _deleteTask(context, task),
                onToggle: (_) => store.toggleTask(task.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _deleteTask(BuildContext context, TaskItem task) async {
  final CrmStore store = CrmScope.of(context);
  await store.deleteTask(task.id);
  if (!context.mounted) return;
  showUndoToast(
    context,
    message: isEnglish ? 'Deleted "\u2067${task.title}\u2069"' : '${tr('اتحذفت')} "${task.title}"',
    onUndo: () => store.undoDelete(),
  );
}
