enum ActivityKind { call, email, meeting, note, deal, whatsapp }

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    required this.at,
    required this.who,
  });

  final String id;
  final ActivityKind kind;
  final String title;
  final String detail;
  final DateTime at;
  final String who;
}

/// A single point on the revenue chart.
class RevenuePoint {
  const RevenuePoint({required this.label, required this.actual, required this.target});

  final String label;
  final double actual;
  final double target;
}
