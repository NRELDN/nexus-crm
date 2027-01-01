import 'package:flutter/material.dart';

import '../../core/formatting/ar.dart';
import '../../core/insight/insight_engine.dart';
import '../../core/state/crm_store.dart';
import '../common/add_actions.dart';
import '../common/quick_form.dart';
import '../common/undo.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/crm_snapshot.dart';
import '../../data/models/deal.dart';
import '../../design/widgets/animated_counter.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/page_transitions.dart';
import '../../design/widgets/primitives.dart';
import '../../design/widgets/tilt_3d.dart';
import '../../core/i18n/lang.dart';

/// Kanban board. Cards are dragged between columns and the store updates
/// optimistically, so the drop lands instantly and rolls back on failure.
class PipelinePage extends StatefulWidget {
  const PipelinePage({super.key});

  @override
  State<PipelinePage> createState() => _PipelinePageState();
}

class _PipelinePageState extends State<PipelinePage> {
  String? _hoveredStage;

  /// The board always opens on the first stage. Without this the RTL board
  /// could start part-scrolled, which cut the first column in half.
  final ScrollController _board = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_board.hasClients && _board.offset != 0) _board.jumpTo(0);
    });
  }

  @override
  void dispose() {
    _board.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CrmStore store = CrmScope.of(context);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth < Breaks.phone;
        final double columnWidth = compact ? 248 : 286;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(compact ? Gap.md : Gap.lg, Gap.xs, compact ? Gap.md : Gap.lg, 0),
              child: StaggeredEntrance(
                index: 0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(tr('مسار البيع'), style: AppText.displayLg),
                          const SizedBox(height: 3),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            children: <Widget>[
                              Text(tr('قيمة الوحدات المفتوحة '), style: AppText.bodyMd),
                              AnimatedCounter(
                                value: store.openPipelineValue,
                                format: (double v) => Ar.compactMoney(v),
                                style: AppText.titleMd.copyWith(color: AppColors.cyan),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!compact) ...<Widget>[
                      GradientButton(label: tr('وحدة جديدة'), icon: Icons.add_rounded, onTap: () => addUnitFlow(context)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: Gap.md),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 150),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  controller: _board,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SizedBox(width: compact ? Gap.md : Gap.lg, height: Gap.sm),
                      ...List<Widget>.generate(store.stages.length, (int i) {
                      final PipelineStage stage = store.stages[i];
                      return Padding(
                        padding: EdgeInsetsDirectional.only(end: i == store.stages.length - 1 ? 0 : Gap.sm + 2),
                        child: _StageColumn(
                          stage: stage,
                          index: i,
                          width: columnWidth,
                          deals: store.dealsInStage(stage.id),
                          highlighted: _hoveredStage == stage.id,
                          onHover: (bool inside) {
                            setState(() => _hoveredStage = inside ? stage.id : null);
                          },
                          onDrop: (String dealId) {
                            setState(() => _hoveredStage = null);
                            store.moveDeal(dealId, stage.id);
                          },
                        ),
                      );
                      }),
                      SizedBox(width: compact ? Gap.md : Gap.lg),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StageColumn extends StatelessWidget {
  const _StageColumn({
    required this.stage,
    required this.index,
    required this.width,
    required this.deals,
    required this.highlighted,
    required this.onHover,
    required this.onDrop,
  });

  final PipelineStage stage;
  final int index;
  final double width;
  final List<Deal> deals;
  final bool highlighted;
  final ValueChanged<bool> onHover;
  final ValueChanged<String> onDrop;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.stageColor(index);
    final double total = deals.fold<double>(0, (double sum, Deal d) => sum + d.value);

    return DragTarget<String>(
      onWillAcceptWithDetails: (DragTargetDetails<String> details) {
        onHover(true);
        return true;
      },
      onLeave: (_) => onHover(false),
      onAcceptWithDetails: (DragTargetDetails<String> details) => onDrop(details.data),
      builder: (BuildContext context, List<String?> candidate, List<dynamic> rejected) {
        return AnimatedContainer(
          duration: Duration(milliseconds: 220),
          width: width,
          decoration: BoxDecoration(
            borderRadius: Radii.lgAll,
            border: Border.all(
              color: highlighted ? accent.withValues(alpha: 0.55) : Colors.transparent,
            ),
            color: highlighted ? accent.withValues(alpha: 0.06) : Colors.transparent,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(6, 0, 6, Gap.sm),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 6,
                      height: 22,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: <BoxShadow>[
                          BoxShadow(color: accent.withValues(alpha: 0.5), blurRadius: 12),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(tr(stage.name), style: AppText.titleMd),
                          Text(
                            isEnglish
                                ? '${deals.length} ${deals.length == 1 ? 'unit' : 'units'} · ${Ar.compactMoney(total)}'
                                : '${deals.length} وحدات · ${Ar.compactMoney(total)}',
                            style: AppText.bodySm.copyWith(fontSize: 10.5),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.more_horiz_rounded, size: 16, color: AppColors.textMuted),
                  ],
                ),
              ),
              ...deals.map(
                (Deal deal) => Padding(
                  padding: EdgeInsets.only(bottom: Gap.sm),
                  child: _DraggableDealCard(deal: deal, accent: accent, stageIndex: index),
                ),
              ),
              if (deals.isEmpty)
                GlassSurface(
                  radius: Radii.md,
                  fillOpacity: 0.28,
                  padding: EdgeInsets.symmetric(vertical: 26),
                  child: Center(
                    child: Text(tr('اسحب وحدة هنا'), style: AppText.bodySm),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DraggableDealCard extends StatelessWidget {
  const _DraggableDealCard({required this.deal, required this.accent, required this.stageIndex});

  final Deal deal;
  final Color accent;
  final int stageIndex;

  @override
  Widget build(BuildContext context) {
    final Widget card = _DealCard(deal: deal, accent: accent, stageIndex: stageIndex);
    final Widget feedback = Material(
      color: Colors.transparent,
      child: SizedBox(width: 270, child: Opacity(opacity: 0.96, child: card)),
    );
    // On a phone a press-drag steals the horizontal gesture from the board, so
    // a card only lifts after a long press and a swipe scrolls the board.
    final bool compact = MediaQuery.sizeOf(context).width < Breaks.phone;
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: compact
          ? LongPressDraggable<String>(
              data: deal.id,
              feedback: feedback,
              childWhenDragging: Opacity(opacity: 0.32, child: card),
              child: card,
            )
          : Draggable<String>(
              data: deal.id,
              feedback: feedback,
              childWhenDragging: Opacity(opacity: 0.32, child: card),
              child: card,
            ),
    );
  }
}

class _DealCard extends StatelessWidget {
  const _DealCard({required this.deal, required this.accent, required this.stageIndex});

  final Deal deal;
  final Color accent;
  final int stageIndex;

  @override
  Widget build(BuildContext context) {
    final CrmSnapshot? snap = CrmScope.of(context).snapshot;
    final DealInsight? insight = snap == null ? null : InsightEngine.deals(snap)[deal.id];
    final int health = insight?.health ?? 50;
    final Color insightColor = health >= 75
        ? AppColors.mint
        : health >= 55
            ? AppColors.cyan
            : health >= 40
                ? AppColors.amber
                : AppColors.rose;
    final Widget surface = GlassSurface(
      radius: Radii.md,
      padding: EdgeInsets.all(Gap.md - 2),
      fillOpacity: 0.5,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    deal.title,
                    style: AppText.titleMd.copyWith(fontSize: 13.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.drag_indicator_rounded, size: 15, color: accent),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(deal.company, style: AppText.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Gap.sm),
            Text(
              Ar.compactMoney(deal.value),
              style: AppText.metricLg.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: deal.probability / 100),
                duration: Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (BuildContext context, double value, Widget? _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 4,
                    backgroundColor: AppColors.stroke,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                AvatarBadge(
                  initials: deal.owner == 'نور' ? 'نو' : deal.owner.substring(0, 1),
                  size: 22,
                  seed: deal.owner.hashCode,
                  ring: false,
                ),
                const SizedBox(width: 6),
                Text('${deal.probability}%', style: AppText.bodySm.copyWith(color: accent, fontWeight: FontWeight.w600)),
                const Spacer(),
                Icon(Icons.schedule_rounded, size: 11, color: AppColors.textMuted),
                const SizedBox(width: 3),
                Text(
                  stageIndex == 4
                      ? tr('مقفولة')
                      : (isEnglish ? '${deal.daysInStage}d' : '${deal.daysInStage} يوم'),
                  style: AppText.bodySm.copyWith(fontSize: 10.5),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    borderRadius: Radii.pillAll,
                    color: insightColor.withValues(alpha: 0.16),
                  ),
                  child: Text(
                    '$health',
                    style: AppText.label.copyWith(fontSize: 9.5, color: insightColor, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
          ),
          if (insight != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              insight.nextAction,
              style: AppText.bodySm.copyWith(fontSize: 10.5, color: AppColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    // Long-press edits the unit: name and price, written straight through.
    final Widget tappable = GestureDetector(
      onLongPress: () => _editUnit(context, deal),
      child: surface,
    );

    // Pointer tilt is a desktop affordance; on a phone it only adds height.
    if (MediaQuery.sizeOf(context).width < Breaks.phone) return tappable;
    return Tilt3D(maxTilt: 0.05, radius: Radii.md, child: tappable);
  }
}


Future<void> _editUnit(BuildContext context, Deal deal) async {
  final CrmStore store = CrmScope.of(context);
  final Map<String, String>? values = await showQuickForm(
    context,
    title: tr('تعديل الوحدة'),
    fields: <QuickField>[
      QuickField(key: 'title', label: tr('اسم الوحدة')),
      QuickField(key: 'value', label: tr('السعر بالجنيه')),
    ],
    submitLabel: tr('احفظ'),
    initial: <String, String>{'title': deal.title, 'value': deal.value.round().toString()},
    deleteLabel: tr('احذف الوحدة'),
  );
  if (values == null) return;
  if (values['__delete'] == '1') {
    await store.deleteUnit(deal.id);
    if (!context.mounted) return;
    showUndoToast(
      context,
      message: isEnglish ? 'Deleted "\u2067${deal.title}\u2069"' : 'اتحذفت "${deal.title}"',
      onUndo: () => store.undoDelete(),
    );
    return;
  }
  final double? value = double.tryParse((values['value'] ?? '').replaceAll(',', ''));
  await store.updateUnit(
    dealId: deal.id,
    title: (values['title'] ?? '').isEmpty ? null : values['title'],
    value: value,
  );
}
