import 'activity.dart';
import 'activity_record.dart';
import 'contact.dart';
import 'deal.dart';
import 'task_item.dart';

enum KpiFormat { money, count, percent }

class Kpi {
  const Kpi({
    required this.label,
    required this.value,
    required this.format,
    required this.delta,
    required this.caption,
    required this.spark,
  });

  final String label;
  final double value;
  final KpiFormat format;

  /// Percentage change versus the previous period.
  final double delta;
  final String caption;
  final List<double> spark;
}

/// Everything one dashboard render needs, fetched in a single round trip.
class CrmSnapshot {
  const CrmSnapshot({
    required this.kpis,
    required this.revenue,
    required this.stages,
    required this.deals,
    required this.contacts,
    required this.tasks,
    required this.activities,
    required this.targetValue,
    this.timelines = const <String, List<ActivityRecord>>{},
  });

  final List<Kpi> kpis;
  final List<RevenuePoint> revenue;
  final List<PipelineStage> stages;
  final List<Deal> deals;
  final List<Contact> contacts;
  final List<TaskItem> tasks;
  final List<ActivityItem> activities;

  /// Quarterly target in EGP.
  final double targetValue;

  /// Lead id -> its history. The API sends it with the snapshot; the device
  /// build leaves it empty and reads its own activity collection instead.
  final Map<String, List<ActivityRecord>> timelines;

  CrmSnapshot copyWith({
    List<Deal>? deals,
    List<Contact>? contacts,
    List<TaskItem>? tasks,
  }) =>
      CrmSnapshot(
        kpis: kpis,
        revenue: revenue,
        stages: stages,
        deals: deals ?? this.deals,
        contacts: contacts ?? this.contacts,
        tasks: tasks ?? this.tasks,
        activities: activities,
        targetValue: targetValue,
        timelines: timelines,
      );
}
