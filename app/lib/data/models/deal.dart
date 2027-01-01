/// One deal inside the pipeline.
class Deal {
  const Deal({
    required this.id,
    required this.title,
    required this.company,
    required this.contactName,
    required this.owner,
    required this.stageId,
    required this.value,
    required this.probability,
    required this.daysInStage,
    required this.expectedClose,
    required this.note,
  });

  final String id;
  final String title;
  final String company;
  final String contactName;
  final String owner;
  final String stageId;

  /// Deal value in EGP.
  final double value;

  /// 0-100.
  final int probability;
  final int daysInStage;
  final DateTime expectedClose;
  final String note;

  Deal copyWith({String? stageId, int? daysInStage, int? probability}) => Deal(
        id: id,
        title: title,
        company: company,
        contactName: contactName,
        owner: owner,
        stageId: stageId ?? this.stageId,
        value: value,
        probability: probability ?? this.probability,
        daysInStage: daysInStage ?? this.daysInStage,
        expectedClose: expectedClose,
        note: note,
      );

  factory Deal.fromJson(Map<String, dynamic> json) => Deal(
        id: json['id'] as String,
        title: json['title'] as String,
        company: json['company'] as String? ?? '',
        contactName: json['contact_name'] as String? ?? '',
        owner: json['owner'] as String? ?? '',
        stageId: json['stage_id'] as String,
        value: (json['value'] as num?)?.toDouble() ?? 0,
        probability: (json['probability'] as num?)?.toInt() ?? 0,
        daysInStage: (json['days_in_stage'] as num?)?.toInt() ?? 0,
        expectedClose:
            DateTime.tryParse(json['expected_close'] as String? ?? '') ?? DateTime.now(),
        note: json['note'] as String? ?? '',
      );
}

/// A column in the pipeline board.
class PipelineStage {
  const PipelineStage({required this.id, required this.name, required this.hint});

  final String id;
  final String name;

  /// One-line description of what happens in this stage.
  final String hint;
}
