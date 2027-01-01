import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/insight/insight_engine.dart';
import '../../core/state/crm_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/contact.dart';
import '../../data/models/deal.dart';
import '../../design/widgets/glass_field.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/primitives.dart';
import '../../core/i18n/lang.dart';

/// One control centre: search the CRM in Arabic or run an action.
/// Everything it shows comes from the loaded snapshot; actions go through
/// [CrmStore], so they hit the same API the screens use.
class CommandPalette extends StatefulWidget {
  const CommandPalette({super.key});

  static Future<void> open(BuildContext context) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: tr('إغلاق'),
      barrierColor: AppColors.bgDeep.withValues(alpha: 0.72),
      transitionDuration: Duration(milliseconds: 220),
      pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) => CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
        },
        child: Focus(autofocus: true, child: CommandPalette()),
      ),
      transitionBuilder: (BuildContext context, Animation<double> a, Animation<double> b, Widget child) {
        final CurvedAnimation curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(scale: Tween<double>(begin: 0.96, end: 1).animate(curved), child: child),
        );
      },
    );
  }

  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CrmStore store = CrmScope.of(context);
    final QueryFilter filter = ArabicQuery.parse(_query);
    final Map<String, PipelineStage> stages = <String, PipelineStage>{
      for (final PipelineStage s in store.stages) s.id: s,
    };

    final List<Deal> deals = filter.isEmpty
        ? store.deals.take(4).toList()
        : store.deals.where((Deal d) => filter.matchesDeal(d, stages[d.stageId])).take(6).toList();
    final List<Contact> contacts = filter.isEmpty
        ? <Contact>[]
        : store.contacts.where(filter.matchesContact).take(4).toList();

    return Center(
      child: Padding(
        padding: EdgeInsets.all(Gap.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 620,
            // On a phone the panel stops above the floating nav and the action
            // button instead of running underneath them.
            maxHeight: MediaQuery.sizeOf(context).height < 700
                ? MediaQuery.sizeOf(context).height - 220
                : 560,
          ),
          child: GlassSurface(
            glow: AppColors.violet,
            blur: 26,
            padding: EdgeInsets.all(Gap.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                GlassField(
                  controller: _controller,
                  hint: tr('دوّر أو نفّذ: وحدات فوق 5 مليون في الشيخ زايد'),
                  icon: Icons.bolt_rounded,
                  autofocus: true,
                  onChanged: (String v) => setState(() => _query = v),
                  onSubmitted: (_) => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: Gap.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final String sample in <String>[
                      tr('فوق 5 مليون'),
                      tr('الشيخ زايد'),
                      tr('معاينة'),
                      tr('تحت 2 مليون'),
                    ])
                      Pressable(
                        onTap: () {
                          _controller.text = sample;
                          setState(() => _query = sample);
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            borderRadius: Radii.pillAll,
                            border: Border.all(color: AppColors.strokeStrong),
                            color: AppColors.fill,
                          ),
                          child: Text(sample, style: AppText.label.copyWith(color: AppColors.textSoft, fontSize: 10.5)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Gap.sm),
                if (filter.isEmpty) ..._actions(context, store),
                if (filter.isEmpty) ...<Widget>[
                  const SizedBox(height: Gap.sm),
                  Text(tr('أقرب وحدات'), style: AppText.label.copyWith(color: AppColors.textMuted)),
                ],
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: <Widget>[
                      for (final Deal d in deals)
                        _Row(
                          icon: Icons.apartment_rounded,
                          title: d.title,
                          subtitle: '${d.company} · ${_money(d.value)} · ${tr(stages[d.stageId]?.name ?? '')}',
                          onTap: () {
                            Navigator.of(context).maybePop();
                            store.moveDeal(d.id, _nextStage(store, d.stageId));
                          },
                          trailing: MediaQuery.sizeOf(context).width < Breaks.phone ? tr('انقل') : tr('انقل للمرحلة الجاية'),
                        ),
                      for (final Contact c in contacts)
                        _Row(
                          icon: Icons.person_outline_rounded,
                          title: c.name,
                          subtitle: '${tr(c.city)} · ${tr(c.stage)} · ${_money(c.value)}',
                          onTap: () => Navigator.of(context).maybePop(),
                          trailing: c.phone,
                        ),
                      if (deals.isEmpty && contacts.isEmpty)
                        Padding(
                          padding: EdgeInsets.all(Gap.md),
                          child: Text(tr('مفيش نتايج مطابقة. جرّب اسم مشروع أو مدينة أو رقم.'), style: AppText.bodySm),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Gap.xs),
                Text(
                  MediaQuery.sizeOf(context).width < Breaks.phone
                      ? tr('كل الأرقام من بياناتك')
                      : tr('Enter للإغلاق · Esc للخروج · كل الأرقام من بياناتك'),
                  style: AppText.label.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, CrmStore store) {
    final int coldLeads = store.contacts.where((Contact c) => c.score < 65).length;
    final int overdueTasks = store.tasks.where((t) => t.overdue).length;
    return <Widget>[
      _Row(
        icon: Icons.view_kanban_rounded,
        title: tr('افتح المسار'),
        subtitle: tr('شوف كل الوحدات على البورد'),
        onTap: () => Navigator.of(context).maybePop(),
        trailing: tr('المسار'),
      ),
      _Row(
        icon: Icons.groups_2_outlined,
        title: tr('العملاء اللي محتاجين متابعة'),
        subtitle: isEnglish
            ? '$coldLeads ${coldLeads == 1 ? 'lead' : 'leads'} under 65 points'
            : '$coldLeads عميل تحت 65 نقطة',
        onTap: () => Navigator.of(context).maybePop(),
        trailing: tr('العملاء'),
      ),
      _Row(
        icon: Icons.auto_awesome_rounded,
        title: tr('المهام المتأخرة'),
        subtitle: isEnglish
            ? '$overdueTasks ${overdueTasks == 1 ? 'task' : 'tasks'} past due date'
            : '$overdueTasks مهمة عدّى ميعادها',
        onTap: () => Navigator.of(context).maybePop(),
        trailing: tr('المهام'),
      ),
    ];
  }

  String _nextStage(CrmStore store, String current) {
    final int i = store.stages.indexWhere((PipelineStage s) => s.id == current);
    if (i == -1 || i >= store.stages.length - 1) return current;
    return store.stages[i + 1].id;
  }

  static String _money(double v) {
    if (isEnglish) {
      if (v >= 1000000) return 'EGP ${(v / 1000000).toStringAsFixed(1)}M';
      if (v >= 1000) return 'EGP ${(v / 1000).round()}K';
      return 'EGP ${v.round()}';
    }
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)} مليون ج.م';
    if (v >= 1000) return '${(v / 1000).round()} ألف ج.م';
    return '${v.round()} ج.م';
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.99,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 10),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 17, color: AppColors.cyan),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: AppText.bodyMd, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(subtitle, style: AppText.label.copyWith(color: AppColors.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: Gap.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(
                trailing,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppText.label.copyWith(color: AppColors.textSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
