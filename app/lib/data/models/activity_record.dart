/// One row of a lead's history: who did what, to which record, when.
///
/// Lives in the model layer because both the device repository and the API
/// repository produce it, and the lead sheet reads it from the snapshot.
class ActivityRecord {
  const ActivityRecord({
    required this.id,
    required this.kind,
    required this.entity,
    required this.entityId,
    required this.userId,
    required this.at,
    this.detail = '',
    this.whoName = '',
  });

  final String id;
  final String kind;
  final String entity;
  final String entityId;
  final String userId;
  final DateTime at;
  final String detail;

  /// Name captured with the event. The API build resolves names server-side,
  /// so the local user list does not have to know every id.
  final String whoName;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'kind': kind,
        'entity': entity,
        'entity_id': entityId,
        'user_id': userId,
        'at': at.toIso8601String(),
        'detail': detail,
        'who_name': whoName,
      };

  factory ActivityRecord.fromJson(Map<String, dynamic> json) => ActivityRecord(
        id: json['id'] as String,
        kind: json['kind'] as String? ?? '',
        entity: json['entity'] as String? ?? '',
        entityId: json['entity_id'] as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
        detail: json['detail'] as String? ?? '',
        whoName: json['who_name'] as String? ?? '',
      );
}
