import 'package:flutter/material.dart';

import '../../core/state/crm_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/app_user.dart';
import '../../data/models/task_item.dart';
import '../../data/users/user_store.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/primitives.dart';
import 'quick_form.dart';
import '../../core/i18n/lang.dart';

/// The two primary create actions, in one place so the header button, the
/// floating action and the command palette all run exactly the same flow.
Future<void> addUnitFlow(BuildContext context) async {
  final CrmStore store = CrmScope.of(context);
  final Map<String, String>? values = await showQuickForm(
    context,
    title: tr('وحدة جديدة'),
    fields: <QuickField>[
      QuickField(key: 'title', label: tr('اسم الوحدة (مثال: شقة 3 غرف — بالم جاردنز)')),
      QuickField(key: 'compound', label: tr('الكمبوند أو المنطقة')),
      QuickField(key: 'value', label: tr('السعر بالجنيه'), numeric: true),
    ],
    submitLabel: tr('أضف الوحدة'),
  );
  if (values == null) return;
  final String title = values['title'] ?? '';
  if (title.isEmpty) return;
  final double value = double.tryParse((values['value'] ?? '').replaceAll(',', '')) ?? 0;
  await store.addUnit(title: title, compound: values['compound'] ?? '', value: value);
}

Future<void> addContactFlow(BuildContext context) async {
  final CrmStore store = CrmScope.of(context);
  final Map<String, String>? values = await showQuickForm(
    context,
    title: tr('عميل جديد'),
    fields: <QuickField>[
      QuickField(key: 'name', label: tr('الاسم')),
      QuickField(key: 'city', label: tr('المدينة أو المنطقة')),
      QuickField(key: 'phone', label: tr('الموبايل')),
    ],
    submitLabel: tr('أضف العميل'),
  );
  if (values == null) return;
  final String name = values['name'] ?? '';
  if (name.isEmpty) return;
  await store.addContact(name: name, city: values['city'] ?? '', phone: values['phone'] ?? '');
}


/// Create a task with a due date, a priority and an assignee. Used by the tasks
/// screen and by a lead ("تذكير"), so both paths write the same row and send the
/// same notification.
Future<void> addTaskFlow(BuildContext context, {String leadName = ''}) async {
  final CrmStore store = CrmScope.of(context);
  final List<AppUser> users = UserStore().load();
  final String me = store.currentUserId;
  final DateTime now = DateTime.now();
  final Map<String, String>? values = await showQuickForm(
    context,
    title: leadName.isEmpty
        ? tr('مهمة جديدة')
        : (isEnglish ? 'Reminder to follow up \u2067$leadName\u2069' : 'تذكير لمتابعة $leadName'),
    fields: <QuickField>[
      QuickField(key: 'title', label: tr('المهمة')),
      QuickField(
        key: 'date',
        label: '${tr('التاريخ')} (${now.year}-${now.month}-${now.day})',
      ),
      QuickField(key: 'time', label: tr('الساعة (مثال 10:30)')),
      QuickField(key: 'priority', label: tr('الأولوية: عالي / متوسط / منخفض')),
    ],
    initial: <String, String>{
      'title': leadName.isEmpty
          ? ''
          : (isEnglish ? 'Follow up \u2067$leadName\u2069' : 'متابعة $leadName'),
      'date': '${now.year}-${now.month}-${now.day}',
      'time': '10:00',
      'priority': tr('متوسط'),
    },
    submitLabel: tr('التالي: المسؤول'),
  );
  if (values == null || !context.mounted) return;
  final String title = (values['title'] ?? '').trim();
  if (title.isEmpty) return;

  final DateTime due = _parseDue(values['date'] ?? '', values['time'] ?? '') ??
      DateTime(now.year, now.month, now.day, 10);
  final String priorityText = (values['priority'] ?? '').trim().toLowerCase();
  final TaskPriority priority = switch (priorityText) {
    'عالي' || 'عالية' || 'high' => TaskPriority.high,
    'منخفض' || 'منخفضة' || 'low' => TaskPriority.low,
    'عاجل' || 'عاجلة' || 'critical' => TaskPriority.critical,
    _ => TaskPriority.normal,
  };

  final AppUser? assignee = await _pickAssignee(context, users, me);
  if (assignee == null || !context.mounted) return;
  await store.addTask(title: title, due: due, priority: priority, ownerId: assignee.id);
}

DateTime? _parseDue(String date, String time) {
  final List<String> d = date.trim().split(RegExp(r'[-/]'));
  if (d.length != 3) return null;
  final int? year = int.tryParse(d[0]);
  final int? month = int.tryParse(d[1]);
  final int? day = int.tryParse(d[2]);
  if (year == null || month == null || day == null) return null;
  int hour = 10;
  int minute = 0;
  final List<String> t = time.trim().split(':');
  if (t.isNotEmpty) hour = int.tryParse(t[0]) ?? 10;
  if (t.length > 1) minute = int.tryParse(t[1]) ?? 0;
  return DateTime(year, month, day, hour, minute);
}

/// Assignee chips: everyone on the team, with the current user first.
Future<AppUser?> _pickAssignee(BuildContext context, List<AppUser> users, String me) {
  final List<AppUser> ordered = <AppUser>[
    ...users.where((AppUser u) => u.id == me),
    ...users.where((AppUser u) => u.id != me && u.active),
  ];
  return showGeneralDialog<AppUser>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('إغلاق'),
    barrierColor: AppColors.bgDeep.withValues(alpha: 0.72),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(Gap.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: GlassSurface(
              glow: AppColors.cyan,
              blur: 24,
              padding: EdgeInsets.all(Gap.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(tr('المسؤول عن المهمة'), style: AppText.titleMd),
                  const SizedBox(height: Gap.sm),
                  for (final AppUser u in ordered)
                    Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Pressable(
                        onTap: () => Navigator.of(context).pop(u),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 11),
                          decoration: BoxDecoration(
                            borderRadius: Radii.mdAll,
                            color: u.id == me
                                ? AppColors.cyan.withValues(alpha: 0.12)
                                : AppColors.fill,
                            border: Border.all(color: AppColors.stroke),
                          ),
                          child: Row(
                            children: <Widget>[
                              AvatarBadge(
                                initials: u.name.characters.first,
                                size: 26,
                                seed: u.id.hashCode,
                              ),
                              const SizedBox(width: Gap.sm),
                              Expanded(
                                child: Text(u.name,
                                    style: AppText.titleMd.copyWith(fontSize: 13)),
                              ),
                              Text(u.id == me ? tr('أنا') : u.roleLabel(en: isEnglish),
                                  style: AppText.label.copyWith(
                                      color: AppColors.textMuted, fontSize: 10)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
