import 'package:flutter/material.dart';

import '../../../core/formatting/ar.dart';
import '../../../core/i18n/lang.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/crm_snapshot.dart';
import '../../../design/widgets/animated_counter.dart';
import '../../../design/widgets/charts.dart';
import '../../../design/widgets/glass_surface.dart';
import '../../../design/widgets/tilt_3d.dart';

class KpiCard extends StatelessWidget {
  const KpiCard({super.key, required this.kpi, required this.index});

  final Kpi kpi;
  final int index;

  /// Read at build time, never cached: the palette swaps under the app.
  Color get _accent => <Color>[
        AppColors.cyan,
        AppColors.violet,
        AppColors.mint,
        AppColors.amber,
      ][index % 4];

  String _caption(String raw) {
    final RegExpMatch? closedMatch = RegExp(r'^اتقفل\s+([\d.,]+)\s+مليون$').firstMatch(raw);
    if (closedMatch != null) {
      final String numStr = closedMatch.group(1)!;
      return isEnglish ? 'Closed EGP ${numStr}M' : 'اتقفل $numStr مليون ج.م';
    }
    return tr(raw);
  }

  @override
  Widget build(BuildContext context) {
    final bool positive = kpi.delta >= 0;
    final Color deltaColor = positive ? AppColors.mint : AppColors.rose;

    return Tilt3D(
      radius: Radii.lg,
      child: GlassSurface(
        glow: _accent,
        padding: EdgeInsets.all(Gap.md + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _accent,
                    shape: BoxShape.circle,
                    boxShadow: <BoxShadow>[
                      BoxShadow(color: _accent.withValues(alpha: 0.8), blurRadius: 10),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(tr(kpi.label), style: AppText.bodySm.copyWith(color: AppColors.textSoft)),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: deltaColor.withValues(alpha: 0.12),
                    borderRadius: Radii.pillAll,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        size: 11,
                        color: deltaColor,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        Ar.signedPercent(kpi.delta),
                        style: AppText.bodySm.copyWith(
                          color: deltaColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.sm + 2),
            AnimatedCounter(
              value: kpi.value,
              format: (double value) => switch (kpi.format) {
                KpiFormat.money => Ar.compactMoney(value),
                KpiFormat.count => Ar.thousands(value),
                KpiFormat.percent => Ar.percent(value),
              },
              style: AppText.metricXl,
              duration: Duration(milliseconds: 1300 + index * 120),
            ),
            const SizedBox(height: 2),
            Text(_caption(kpi.caption), style: AppText.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Gap.sm),
            Sparkline(values: kpi.spark, color: _accent, height: 32),
          ],
        ),
      ),
    );
  }
}
