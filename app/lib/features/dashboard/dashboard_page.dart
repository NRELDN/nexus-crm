import 'package:flutter/material.dart';

import '../../core/formatting/ar.dart';
import '../../core/insight/insight_engine.dart';
import '../../core/export/csv_files.dart';
import '../../core/state/crm_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/activity.dart';
import '../../data/models/crm_snapshot.dart';
import '../../data/models/deal.dart';
import '../../data/models/task_item.dart';
import '../../design/widgets/animated_counter.dart';
import '../common/add_actions.dart';
import '../shell/app_shell.dart';
import '../../design/widgets/charts.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/page_transitions.dart';
import '../../design/widgets/primitives.dart';
import '../tasks/widgets/task_tile.dart';
import 'widgets/kpi_card.dart';
import '../../core/i18n/lang.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, this.userName = ''});

  /// Filled from the loaded session. Empty until the session is read, so the
  /// greeting never shows someone else's name for a frame.
  final String userName;

  @override
  Widget build(BuildContext context) {
    final CrmStore store = CrmScope.of(context);
    final CrmSnapshot? snapshot = store.snapshot;
    if (snapshot == null) return SizedBox.shrink();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool twoColumn = constraints.maxWidth >= 1080;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.lg, 176),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 1480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  StaggeredEntrance(index: 0, child: _DashboardHeader(userName: userName)),
                  const SizedBox(height: Gap.md),
                  StaggeredEntrance(index: 1, child: _BriefingCard(snapshot: snapshot)),
                  const SizedBox(height: Gap.lg),
                  StaggeredEntrance(index: 1, child: _KpiGrid(kpis: snapshot.kpis)),
                  const SizedBox(height: Gap.lg),
                  StaggeredEntrance(
                    index: 2,
                    child: twoColumn
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(flex: 7, child: _RevenueCard(points: snapshot.revenue)),
                              const SizedBox(width: Gap.md),
                              Expanded(flex: 4, child: _TodayCard(store: store)),
                            ],
                          )
                        : Column(
                            children: <Widget>[
                              _RevenueCard(points: snapshot.revenue),
                              const SizedBox(height: Gap.md),
                              _TodayCard(store: store),
                            ],
                          ),
                  ),
                  const SizedBox(height: Gap.md),
                  StaggeredEntrance(
                    index: 3,
                    child: twoColumn
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(child: _TopDealsCard(store: store)),
                              const SizedBox(width: Gap.md),
                              Expanded(child: _ActivityCard(activities: snapshot.activities)),
                            ],
                          )
                        : Column(
                            children: <Widget>[
                              _TopDealsCard(store: store),
                              const SizedBox(height: Gap.md),
                              _ActivityCard(activities: snapshot.activities),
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

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({this.userName = ''});

  final String userName;

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (userName.isEmpty)
                Text(tr('مساء الخير'), style: AppText.displayLg)
              else
                // The greeting and the name are separate runs: an Arabic name
                // inside an English sentence needs its own RTL direction, or its
                // letters lose their joins and render as loose glyphs.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text('${tr('مساء الخير')}${isEnglish ? ', ' : '، '}', style: AppText.displayLg),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      // The Latin display family cannot shape Arabic; the name
                      // run keeps the Arabic body family at display size.
                      child: Text(userName, style: AppText.displayLg.copyWith(fontFamily: AppText.body)),
                    ),
                  ],
                ),
              const SizedBox(height: 4),
              Text(
                '${Ar.fullDate(now)} · ${tr('عندك 3 معاينات محتاجة متابعة النهاردة')}',
                style: AppText.bodyMd,
              ),
            ],
          ),
        ),
        if (MediaQuery.sizeOf(context).width >= Breaks.phone) ...<Widget>[
          GradientButton(
            label: tr('وحدة جديدة'),
            icon: Icons.add_rounded,
            onTap: () => addUnitFlow(context),
          ),
          const SizedBox(width: Gap.sm),
          GhostButton(
            label: tr('تصدير'),
            icon: Icons.ios_share_rounded,
            onTap: () => _exportLeads(context),
          ),
        ],
      ],
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.kpis});

  final List<Kpi> kpis;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 1180
            ? 4
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        double gap = Gap.md;
        final double width =
            (constraints.maxWidth - gap * (columns - 1)) / columns - 0.5;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: List<Widget>.generate(kpis.length, (int i) {
            return SizedBox(width: width, child: KpiCard(kpi: kpis[i], index: i));
          }),
        );
      },
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.points});

  final List<RevenuePoint> points;

  @override
  Widget build(BuildContext context) {
    final double total = points.fold<double>(0, (double sum, RevenuePoint p) => sum + p.actual);
    final double target = points.fold<double>(0, (double sum, RevenuePoint p) => sum + p.target);
    final RevenuePoint best = points.reduce((RevenuePoint a, RevenuePoint b) => a.actual >= b.actual ? a : b);
    // In Arabic the leading '+' of a signed number gets reordered to the end
    // by bidi ("18.6%+"), so the Arabic form carries an explicit LTR run.
    final String growth = isEnglish ? '+18.6%' : '\u202A+18.6%\u202C';

    return GlassSurface(
      padding: EdgeInsets.all(Gap.lg - 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(tr('قيمة المبيعات الشهرية'), style: AppText.titleLg),
                    const SizedBox(height: 2),
                    Text(tr('آخر 12 شهر · بالمليون جنيه'), style: AppText.bodySm),
                  ],
                ),
              ),
              _Legend(color: AppColors.cyan, label: tr('المبيعات')),
              const SizedBox(width: Gap.sm),
              _Legend(color: AppColors.violet, label: tr('المستهدف'), dashed: true),
            ],
          ),
          const SizedBox(height: Gap.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              AnimatedCounter(
                value: total,
                // Millions with one decimal - the same rule the chart axis
                // uses, because the label beside it says millions.
                format: (double v) => v.toStringAsFixed(1),
                style: AppText.metricXl.copyWith(fontSize: 34),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text(isEnglish ? 'EGP millions' : tr('مليون ج.م'), style: AppText.bodySm),
              ),
              const Spacer(),
              StatusPill(
                label: '${((total / target) * 100).toStringAsFixed(0)}% ${tr('من المستهدف')}',
                color: AppColors.mint,
                icon: Icons.bolt_rounded,
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          RevenueChart(points: points, height: 226),
          const SizedBox(height: Gap.md),
          // On phone width the floating "+ New unit" button sits over this
          // corner of the card, so English stacks the three stats down the
          // start edge where nothing covers them. Arabic keeps the row.
          if (isEnglish)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _MiniStat(
                  stacked: true,
                  label: tr('أفضل شهر'),
                  value: '${tr(best.label)} · ${best.actual.toStringAsFixed(1)}',
                ),
                const SizedBox(height: 8),
                _MiniStat(stacked: true, label: tr('نمو سنوي'), value: growth),
                const SizedBox(height: 8),
                _MiniStat(stacked: true, label: tr('متوسط سعر الوحدة'), value: 'EGP 4.1M'),
              ],
            )
          else
            Row(
              children: <Widget>[
                _MiniStat(
                  label: tr('أفضل شهر'),
                  value: '${tr(best.label)} · ${best.actual.toStringAsFixed(1)}',
                ),
                _MiniStat(label: tr('نمو سنوي'), value: growth),
                _MiniStat(label: tr('متوسط سعر الوحدة'), value: '4.1 مليون ج.م'),
              ],
            ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.dashed = false});

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: dashed ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(2),
            border: dashed ? Border.all(color: color, width: 1.4) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppText.bodySm),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.stacked = false});

  final String label;
  final String value;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppText.bodySm),
        const SizedBox(height: 2),
        Text(value, style: AppText.titleMd.copyWith(fontSize: 13.5)),
      ],
    );
    if (stacked) return body;
    return Expanded(child: body);
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.store});

  final CrmStore store;

  @override
  Widget build(BuildContext context) {
    final List<TaskItem> open = store.tasks.where((TaskItem t) => !t.done).toList()
      ..sort((TaskItem a, TaskItem b) => a.due.compareTo(b.due));
    final List<TaskItem> shown = open.take(4).toList();
    final int done = store.tasks.where((TaskItem t) => t.done).length;
    final double progress = store.tasks.isEmpty ? 0 : done / store.tasks.length;

    return GlassSurface(
      padding: EdgeInsets.all(Gap.lg - 4),
      glow: AppColors.violet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(tr('معاينات ومهام النهاردة'), style: AppText.titleLg),
                    const SizedBox(height: 2),
                    Text(
                      isEnglish
                          ? (open.length == 1
                              ? '1 open viewing or task'
                              : '${open.length} open viewings and tasks')
                          : '${open.length} ${tr('معاينات ومهام لسه مفتوحة')}',
                      style: AppText.bodySm,
                    ),
                  ],
                ),
              ),
              ProgressRing(
                value: progress,
                size: 52,
                thickness: 5,
                colors: <Color>[AppColors.mint, AppColors.cyan],
                child: Text(
                  '$done/${store.tasks.length}',
                  style: AppText.monoSm.copyWith(color: AppColors.text, fontSize: 9.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          ...shown.map(
            (TaskItem task) => TaskTile(
              task: task,
              dense: true,
              showProject: false,
              onToggle: (_) => store.toggleTask(task.id),
            ),
          ),
          const SizedBox(height: Gap.sm),
          Row(
            children: <Widget>[
              GhostButton(
                label: tr('كل المهام'),
                icon: Icons.arrow_forward_rounded,
                onTap: () => ShellNav.of(context)?.goTo(3),
              ),
              const Spacer(),
              Text('${tr('آخر تحديث')} ${Ar.clock(DateTime.now())}', style: AppText.bodySm),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopDealsCard extends StatelessWidget {
  const _TopDealsCard({required this.store});

  final CrmStore store;

  @override
  Widget build(BuildContext context) {
    final List<Deal> top = store.deals.where((Deal d) => d.stageId != 'w').toList()
      ..sort((Deal a, Deal b) => b.value.compareTo(a.value));
    final List<Deal> shown = top.take(4).toList();

    return GlassSurface(
      padding: EdgeInsets.all(Gap.lg - 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: tr('أغلى الوحدات'),
            subtitle: tr('مرتبة حسب سعر الوحدة'),
            trailing: GhostButton(
              label: tr('المسار'),
              icon: Icons.view_kanban_rounded,
              onTap: () => ShellNav.of(context)?.goTo(1),
            ),
          ),
          const SizedBox(height: Gap.sm),
          ...shown.map((Deal deal) => _DealRow(deal: deal, stageName: _stageName(deal.stageId))),
        ],
      ),
    );
  }

  String _stageName(String id) {
    for (final PipelineStage stage in store.stages) {
      if (stage.id == id) return stage.name;
    }
    return '';
  }
}

class _DealRow extends StatelessWidget {
  const _DealRow({required this.deal, required this.stageName});

  final Deal deal;
  final String stageName;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: <Widget>[
          AvatarBadge(initials: deal.company.substring(0, 1), size: 34, seed: deal.id.hashCode),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(deal.title, style: AppText.titleMd.copyWith(fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(deal.company, style: AppText.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: Gap.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(Ar.compactMoney(deal.value), style: AppText.titleMd.copyWith(fontSize: 13)),
              const SizedBox(height: 2),
              Text(tr(stageName), style: AppText.bodySm.copyWith(color: AppColors.cyan, fontSize: 10.5)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activities});

  final List<ActivityItem> activities;

  static (IconData, Color) _iconFor(ActivityKind kind) => switch (kind) {
        ActivityKind.call => (Icons.call_rounded, AppColors.cyan),
        ActivityKind.email => (Icons.alternate_email_rounded, AppColors.violet),
        ActivityKind.meeting => (Icons.groups_rounded, AppColors.mint),
        ActivityKind.note => (Icons.sticky_note_2_rounded, AppColors.amber),
        ActivityKind.deal => (Icons.trending_up_rounded, AppColors.mint),
        ActivityKind.whatsapp => (Icons.chat_bubble_rounded, Color(0xFF4DF0B5)),
      };

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: EdgeInsets.all(Gap.lg - 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: tr('آخر النشاط'),
            subtitle: tr('كل حاجة حصلت على الحساب'),
          ),
          const SizedBox(height: Gap.sm),
          ...activities.take(5).map((ActivityItem activity) {
            final (IconData icon, Color color) = _iconFor(activity.kind);
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  IconBadge(icon: icon, color: color, size: 32),
                  const SizedBox(width: Gap.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(activity.title, style: AppText.titleMd.copyWith(fontSize: 13), maxLines: 2),
                        const SizedBox(height: 2),
                        Text(activity.detail, style: AppText.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(Ar.ago(activity.at), style: AppText.bodySm.copyWith(fontSize: 10.5)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// The daily briefing: written from the CRM's own records by InsightEngine.
/// It says what needs attention and why, and it is labelled as analysis of the
/// user's data rather than anything external.
class _BriefingCard extends StatelessWidget {
  const _BriefingCard({required this.snapshot});

  final CrmSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final Briefing brief = InsightEngine.briefing(snapshot);
    final Color accent = brief.tone == 2
        ? AppColors.rose
        : brief.tone == 1
            ? AppColors.amber
            : AppColors.mint;

    return GlassSurface(
      glow: accent,
      blur: 22,
      padding: EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.14),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Icon(Icons.auto_awesome_rounded, size: 15, color: accent),
              ),
              const SizedBox(width: Gap.sm),
              Expanded(child: Text(brief.headline, style: AppText.titleMd)),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: Radii.pillAll,
                  border: Border.all(color: AppColors.strokeStrong),
                ),
                child: Text(tr('تحليل بياناتك'), style: AppText.label.copyWith(color: AppColors.textMuted, fontSize: 10)),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          for (final String line in brief.lines)
            Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsetsDirectional.only(top: 6, end: 8),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: accent.withValues(alpha: 0.8)),
                    ),
                  ),
                  Expanded(child: MixedText(line, style: AppText.bodySm.copyWith(color: AppColors.textSoft))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Downloads the leads table as CSV. Everything the export needs is already in
/// the store, so this works on the device build and the API build alike.
void _exportLeads(BuildContext context) {
  final CrmStore store = CrmScope.of(context);
  final String date = DateTime.now().toIso8601String().split('T').first;
  downloadCsv('nexus-leads-$date.csv', leadsCsv(store.contacts));
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        isEnglish
            ? 'Exported ${store.contacts.length} ${store.contacts.length == 1 ? 'lead' : 'leads'}'
            : '${tr('تم تصدير')} ${store.contacts.length} عميل',
        style: AppText.bodyMd,
      ),
      backgroundColor: AppColors.glassHigh,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
