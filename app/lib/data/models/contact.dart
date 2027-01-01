/// A CRM contact. Pure data: no Flutter imports, so it maps 1:1 to the PHP API
/// payload and stays testable without a widget tree.
class Contact {
  const Contact({
    required this.id,
    required this.name,
    required this.role,
    required this.company,
    required this.phone,
    required this.email,
    required this.city,
    required this.stage,
    required this.score,
    required this.value,
    required this.lastTouch,
    required this.tags,
    this.ownerId = '',
    this.source = '',
    this.budgetMin = 0,
    this.budgetMax = 0,
    this.area = '',
    this.nextFollowUp,
    this.priority = 'متوسط',
    this.createdAt,
    this.createdBy = '',
  });

  final String id;
  final String name;
  final String role;
  final String company;
  final String phone;
  final String email;
  final String city;

  /// Pipeline stage label the contact currently sits in.
  final String stage;

  /// Lead score 0-100, shown as a ring in the UI.
  final int score;

  /// Lifetime value in EGP.
  final double value;

  final DateTime lastTouch;
  final List<String> tags;

  /// Who is following this lead. Empty means unassigned.
  final String ownerId;

  /// Where the lead came from: فيسبوك، واتساب، توصية، موقع، مكالمة.
  final String source;

  /// Budget range in EGP. Zero means not set.
  final double budgetMin;
  final double budgetMax;

  /// Preferred area or compound the lead is shopping in.
  final String area;

  /// When the rep promised to call back.
  final DateTime? nextFollowUp;

  /// عالي | متوسط | منخفض
  final String priority;

  final DateTime? createdAt;
  final String createdBy;

  bool get stale => DateTime.now().difference(lastTouch).inDays >= 7;

  /// Kept language-neutral on purpose: this model has no Flutter imports, so
  /// the caller passes the active language in.
  String budgetLabel({bool en = false}) {
    final String lo = (budgetMin / 1000000).toStringAsFixed(2);
    final String hi = (budgetMax / 1000000).toStringAsFixed(2);
    if (budgetMin <= 0 && budgetMax <= 0) return en ? 'not set' : 'مش محدد';
    if (budgetMax <= 0) {
      return en ? 'from EGP ${lo}M' : 'من $lo مليون جنيه';
    }
    return en ? 'EGP ${lo}M–${hi}M' : '$lo–$hi مليون جنيه';
  }

  String get initials {
    final List<String> parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '؟';
    if (parts.length == 1) return parts.first.substring(0, 1);
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}';
  }

  Contact copyWith({
    String? stage,
    DateTime? lastTouch,
    String? ownerId,
    String? source,
    double? budgetMin,
    double? budgetMax,
    String? area,
    DateTime? nextFollowUp,
    String? priority,
  }) =>
      Contact(
        id: id,
        name: name,
        role: role,
        company: company,
        phone: phone,
        email: email,
        city: city,
        stage: stage ?? this.stage,
        score: score,
        value: value,
        lastTouch: lastTouch ?? this.lastTouch,
        tags: tags,
        ownerId: ownerId ?? this.ownerId,
        source: source ?? this.source,
        budgetMin: budgetMin ?? this.budgetMin,
        budgetMax: budgetMax ?? this.budgetMax,
        area: area ?? this.area,
        nextFollowUp: nextFollowUp ?? this.nextFollowUp,
        priority: priority ?? this.priority,
        createdAt: createdAt,
        createdBy: createdBy,
      );

  factory Contact.fromJson(Map<String, dynamic> json) => Contact(
        id: json['id'] as String,
        name: json['name'] as String,
        role: json['role'] as String? ?? '',
        company: json['company'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        city: json['city'] as String? ?? '',
        stage: json['stage'] as String? ?? 'استفسار',
        score: (json['score'] as num?)?.toInt() ?? 0,
        value: (json['value'] as num?)?.toDouble() ?? 0,
        lastTouch: DateTime.tryParse(json['last_touch'] as String? ?? '') ?? DateTime.now(),
        tags: (json['tags'] as List<dynamic>? ?? <dynamic>[]).cast<String>(),
        ownerId: json['owner_id']?.toString() ?? '',
        source: json['source'] as String? ?? '',
        budgetMin: (json['budget_min'] as num?)?.toDouble() ?? 0,
        budgetMax: (json['budget_max'] as num?)?.toDouble() ?? 0,
        area: json['area'] as String? ?? '',
        nextFollowUp: DateTime.tryParse(json['next_follow_up'] as String? ?? ''),
        priority: json['priority'] as String? ?? 'متوسط',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
        createdBy: json['created_by'] as String? ?? '',
      );
}
