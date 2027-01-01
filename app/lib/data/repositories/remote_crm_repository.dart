import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../models/activity.dart';
import '../models/activity_record.dart';
import '../models/contact.dart';
import '../models/crm_snapshot.dart';
import '../models/deal.dart';
import '../models/task_item.dart';
import 'crm_repository.dart';

/// Talks to the PHP API. `app.dart` wires this in place of [MockCrmRepository]
/// once the backend is deployed; nothing above the data layer changes.
class RemoteCrmRepository implements CrmRepository {
  RemoteCrmRepository(this._api);

  final ApiClient _api;

  @override
  Future<CrmSnapshot> load() async {
    final Map<String, dynamic> json = await _api.get(Endpoints.snapshot);

    final List<dynamic> kpiRows = json['kpis'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> revenueRows = json['revenue'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> stageRows = json['stages'] as List<dynamic>? ?? <dynamic>[];

    return CrmSnapshot(
      kpis: kpiRows.map((dynamic e) {
        final Map<String, dynamic> row = e as Map<String, dynamic>;
        final String format = row['format'] as String? ?? 'count';
        return Kpi(
          label: row['label'] as String? ?? '',
          value: (row['value'] as num?)?.toDouble() ?? 0,
          format: KpiFormat.values.firstWhere(
            (KpiFormat f) => f.name == format,
            orElse: () => KpiFormat.count,
          ),
          delta: (row['delta'] as num?)?.toDouble() ?? 0,
          caption: row['caption'] as String? ?? '',
          spark: (row['spark'] as List<dynamic>? ?? <dynamic>[])
              .map((dynamic v) => (v as num).toDouble())
              .toList(),
        );
      }).toList(),
      revenue: revenueRows.map((dynamic e) {
        final Map<String, dynamic> row = e as Map<String, dynamic>;
        return RevenuePoint(
          label: row['label'] as String? ?? '',
          actual: _toMillions((row['actual'] as num?)?.toDouble() ?? 0),
          target: _toMillions((row['target'] as num?)?.toDouble() ?? 0),
        );
      }).toList(),
      stages: stageRows.map((dynamic e) {
        final Map<String, dynamic> row = e as Map<String, dynamic>;
        return PipelineStage(
          id: row['id'] as String,
          name: row['name'] as String,
          hint: row['hint'] as String? ?? '',
        );
      }).toList(),
      deals: (json['deals'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => Deal.fromJson(e as Map<String, dynamic>))
          .toList(),
      contacts: (json['contacts'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => Contact.fromJson(e as Map<String, dynamic>))
          .toList(),
      tasks: (json['tasks'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic e) => TaskItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      activities: (json['activities'] as List<dynamic>? ?? <dynamic>[]).map((dynamic e) {
        final Map<String, dynamic> row = e as Map<String, dynamic>;
        final String kind = row['kind'] as String? ?? 'note';
        return ActivityItem(
          id: row['id'] as String? ?? '',
          kind: ActivityKind.values.firstWhere(
            (ActivityKind k) => k.name == kind,
            orElse: () => ActivityKind.note,
          ),
          title: row['title'] as String? ?? '',
          detail: row['detail'] as String? ?? '',
          at: DateTime.tryParse(row['at'] as String? ?? '') ?? DateTime.now(),
          who: row['who'] as String? ?? '',
        );
      }).toList(),
      targetValue: (json['target_value'] as num?)?.toDouble() ?? 0,
      timelines: <String, List<ActivityRecord>>{
        for (final MapEntry<String, dynamic> e
            in ((json['timeline'] as Map<String, dynamic>?) ?? <String, dynamic>{}).entries)
          e.key: (e.value as List<dynamic>? ?? <dynamic>[])
              .map((dynamic row) {
                final Map<String, dynamic> r = row as Map<String, dynamic>;
                return ActivityRecord(
                  id: (r['id'] as String?) ?? '',
                  kind: (r['kind'] as String?) ?? '',
                  entity: 'contacts',
                  entityId: (r['contact_id'] as String?) ?? '',
                  userId: '',
                  at: DateTime.tryParse((r['at'] as String?) ?? '') ?? DateTime.now(),
                  detail: (r['detail'] as String?) ?? '',
                  whoName: (r['who'] as String?) ?? '',
                );
              })
              .toList(),
      },
    );
  }

  @override
  Future<void> moveDeal({required String dealId, required String stageId}) async {
    await _api.patch(Endpoints.dealStage(dealId), body: <String, String>{'stage_id': stageId});
  }

  @override
  Future<void> toggleTask({required String taskId, required bool done}) async {
    await _api.patch(Endpoints.taskDone(taskId), body: <String, bool>{'done': done});
  }

  @override
  Future<void> logNote({required String contactId, required String note}) async {
    await _api.post(Endpoints.contactNotes(contactId), body: <String, String>{'note': note});
  }

  /// The server sends revenue in whole EGP; the demo seed and every screen
  /// work in millions. Values that are plainly EGP are scaled down once here so
  /// the chart and its headline never disagree.
  static double _toMillions(double value) =>
      value >= 100000 ? value / 1000000 : value;

  /// The API stores stages by short id; the UI speaks Arabic or English stage names.
  /// The UI speaks Arabic or English priority words; the API stores short keys.
  static const Map<String, String> _priorities = <String, String>{
    'منخفضة': 'low',
    'منخفض': 'low',
    'low': 'low',
    'متوسط': 'normal',
    'medium': 'normal',
    'normal': 'normal',
    'عالية': 'high',
    'عالي': 'high',
    'high': 'high',
    'عاجلة': 'critical',
    'عاجل': 'critical',
    'critical': 'critical',
  };

  static const Map<String, String> _stageIds = <String, String>{
    'استفسار': 'q',
    'enquiry': 'q',
    'inquiry': 'q',
    'معاينة': 'p',
    'viewing': 'p',
    'تفاوض': 'n',
    'negotiation': 'n',
    'حجز': 'c',
    'reservation': 'c',
    'reservations': 'c',
    'عميل': 'w',
    'client': 'w',
    'won': 'w',
    'تم البيع': 'w',
    'sold': 'w',
  };

  @override
  Future<void> updateLead({
    required String contactId,
    String? stageId,
    String? source,
    double? budgetMin,
    double? budgetMax,
    String? area,
    DateTime? nextFollowUp,
    String? priority,
    String? ownerId,
  }) async {
    final Map<String, Object?> body = <String, Object?>{};
    if (stageId != null) {
      final String key = stageId.trim().toLowerCase();
      final String? id = _stageIds[stageId] ?? _stageIds[key] ?? (_stageIds.containsValue(key) ? key : null);
      if (id != null) body['stage_id'] = id;
    }
    if (source != null) body['source'] = source;
    if (budgetMin != null) body['budget_min'] = budgetMin;
    if (budgetMax != null) body['budget_max'] = budgetMax;
    if (area != null) body['area'] = area;
    if (priority != null) {
      final String pKey = priority.trim().toLowerCase();
      body['priority'] = _priorities[priority] ?? _priorities[pKey] ?? priority;
    }
    if (nextFollowUp != null) {
      body['next_follow_up'] = nextFollowUp.toIso8601String().split('T').first;
    }
    if (ownerId != null) body['owner_id'] = int.tryParse(ownerId) ?? 0;
    if (body.isEmpty) return;
    await _api.patch(Endpoints.contact(contactId), body: body);
  }

  @override
  Future<void> assignContact({required String contactId, required String ownerId}) async {
    await _api.patch(Endpoints.contact(contactId), body: <String, Object>{
      'owner_id': int.tryParse(ownerId) ?? 0,
    });
  }

  @override
  Future<void> addTask({
    required String title,
    required DateTime due,
    required TaskPriority priority,
    required String ownerId,
    String? contactId,
  }) async {
    await _api.post(Endpoints.tasksCreate, body: <String, Object>{
      'title': title,
      'due_at': due.toIso8601String(),
      'priority': priority.name,
      'owner_id': int.tryParse(ownerId) ?? 0,
      if (contactId != null && contactId.isNotEmpty) 'contact_id': contactId,
    });
  }

  @override
  Future<void> addUnit({
    required String title,
    required String compound,
    required double value,
    String stageId = 'q',
    String contactName = '',
  }) async {
    await _api.post(Endpoints.deals, body: <String, Object>{
      'title': title,
      'compound': compound,
      'value': value,
      'stage_id': stageId,
      'contact_name': contactName,
    });
  }

  @override
  Future<void> updateUnit({required String dealId, String? title, double? value}) async {
    await _api.patch(Endpoints.deal(dealId), body: <String, Object?>{
      if (title != null) 'title': title,
      if (value != null) 'value': value,
    });
  }

  @override
  Future<void> addContact({
    required String name,
    required String city,
    required String phone,
    String role = 'مشتري',
    double value = 0,
  }) async {
    await _api.post(Endpoints.contacts, body: <String, Object>{
      'name': name,
      'city': city,
      'phone': phone,
      'role': role,
      'value': value,
    });
  }

  @override
  Future<void> deleteUnit(String dealId) async {
    await _api.patch(Endpoints.deal(dealId), body: <String, Object>{'deleted': true});
  }

  @override
  Future<void> deleteContact(String contactId) async {
    await _api.patch(Endpoints.contact(contactId), body: <String, Object>{'deleted': true});
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await _api.patch(Endpoints.taskDone(taskId), body: <String, Object>{'deleted': true});
  }

  @override
  Future<void> undoLastDelete() async {}
}
