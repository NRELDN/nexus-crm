import '../models/activity.dart';
import '../models/contact.dart';
import '../models/crm_snapshot.dart';
import '../models/deal.dart';
import '../models/task_item.dart';
import 'crm_repository.dart';
import '../../core/i18n/lang.dart';

/// In-memory demo data. Shaped exactly like the PHP payloads, so the demo and
/// the real build render through the same code path.
class MockCrmRepository implements CrmRepository {
  MockCrmRepository({this.latency = const Duration(milliseconds: 450)});

  final Duration latency;

  final DateTime _now = DateTime.now();

  late final List<PipelineStage> _stages = const <PipelineStage>[
    PipelineStage(id: 'q', name: 'استفسار', hint: 'عميل سأل عن وحدة أو مشروع'),
    PipelineStage(id: 'p', name: 'معاينة', hint: 'اتفقنا على زيارة للوحدة'),
    PipelineStage(id: 'n', name: 'تفاوض', hint: 'السعر وطريقة السداد على الطاولة'),
    PipelineStage(id: 'c', name: 'حجز', hint: 'مقدم الحجز مستلم والعقد بيتجهز'),
    PipelineStage(id: 'w', name: 'تم البيع', hint: 'اتقفل خلال آخر 30 يوم'),
  ];

  late final List<Deal> _deals = <Deal>[
    Deal(
      id: 'd1',
      title: 'شقة 3 غرف — كمبوند جرين هيلز',
      company: 'جرين هيلز',
      contactName: 'عمر خالد',
      owner: 'نور',
      stageId: 'q',
      value: 4200000,
      probability: 30,
      daysInStage: 6,
      expectedClose: _now.add(Duration(days: 34)),
      note: 'بيدور على 3 غرف بفيو جنينة، الدور التالت أو الرابع',
    ),
    Deal(
      id: 'd2',
      title: 'فيلا توين هاوس — كمبوند النخيل',
      company: 'النخيل للتطوير',
      contactName: 'نورهان عادل',
      owner: 'سلمى',
      stageId: 'q',
      value: 11500000,
      probability: 25,
      daysInStage: 3,
      expectedClose: _now.add(Duration(days: 45)),
      note: 'عايزة فيلا استلام فوري',
    ),
    Deal(
      id: 'd3',
      title: 'مكتب إداري 120م — أبراج النيل بلازا',
      company: 'النيل بلازا',
      contactName: 'دينا رمضان',
      owner: 'نور',
      stageId: 'q',
      value: 6800000,
      probability: 20,
      daysInStage: 11,
      expectedClose: _now.add(Duration(days: 60)),
      note: 'شركة عايزة مقر إداري قريب من وسط البلد',
    ),
    Deal(
      id: 'd4',
      title: 'شقة 2 غرف — كمبوند بالم جاردنز',
      company: 'بالم جاردنز',
      contactName: 'أحمد فتحي',
      owner: 'نور',
      stageId: 'p',
      value: 3350000,
      probability: 55,
      daysInStage: 8,
      expectedClose: _now.add(Duration(days: 21)),
      note: 'معاينة يوم السبت الساعة 12',
    ),
    Deal(
      id: 'd5',
      title: 'إيجار شقة 2 غرف — المعادي',
      company: 'المعادي — شارع 9',
      contactName: 'منى عبد الرحمن',
      owner: 'سلمى',
      stageId: 'p',
      value: 18000,
      probability: 50,
      daysInStage: 5,
      expectedClose: _now.add(Duration(days: 28)),
      note: 'إيجار شهري، عايزة مفروش',
    ),
    Deal(
      id: 'd6',
      title: 'شقة بنتهاوس — كمبوند ماونتن فيو',
      company: 'ماونتن جاردنز',
      contactName: 'يوسف مصطفى',
      owner: 'نور',
      stageId: 'n',
      value: 9800000,
      probability: 70,
      daysInStage: 14,
      expectedClose: _now.add(Duration(days: 12)),
      note: 'السعر هو النقطة الأخيرة، عايز خصم 5%',
    ),
    Deal(
      id: 'd7',
      title: 'دوبلكس 4 غرف — كمبوند سكاي',
      company: 'سكاي للتطوير',
      contactName: 'محمود عبد اللطيف',
      owner: 'كريم',
      stageId: 'n',
      value: 7200000,
      probability: 65,
      daysInStage: 4,
      expectedClose: _now.add(Duration(days: 18)),
      note: 'عايز السداد على 8 سنين بدل 6',
    ),
    Deal(
      id: 'd8',
      title: 'شقة 3 غرف — التجمع الخامس',
      company: 'الحي الخامس',
      contactName: 'هالة سمير',
      owner: 'سلمى',
      stageId: 'c',
      value: 5100000,
      probability: 85,
      daysInStage: 2,
      expectedClose: _now.add(Duration(days: 6)),
      note: 'مقدم الحجز اتدفع، العقد عند المحامي',
    ),
    Deal(
      id: 'd9',
      title: 'شقة 4 غرف — الشيخ زايد',
      company: 'زايد هايتس',
      contactName: 'ليلى حسني',
      owner: 'نور',
      stageId: 'c',
      value: 6400000,
      probability: 80,
      daysInStage: 9,
      expectedClose: _now.add(Duration(days: 9)),
      note: 'مستنيين موافقة البنك على التمويل',
    ),
    Deal(
      id: 'd10',
      title: 'فيلا مستقلة — كمبوند النخيل',
      company: 'النخيل للتطوير',
      contactName: 'سارة الجندي',
      owner: 'نور',
      stageId: 'w',
      value: 14200000,
      probability: 100,
      daysInStage: 0,
      expectedClose: _now.subtract(Duration(days: 12)),
      note: 'اتقفل — التسليم يونيو 2027',
    ),
    Deal(
      id: 'd11',
      title: 'إيجار مكتب 80م — مدينة نصر',
      company: 'مدينة نصر — عباس العقاد',
      contactName: 'طارق العشري',
      owner: 'كريم',
      stageId: 'w',
      value: 24000,
      probability: 100,
      daysInStage: 0,
      expectedClose: _now.subtract(Duration(days: 21)),
      note: 'اتقفل — عقد سنتين',
    ),
  ];

  late final List<Contact> _contacts = <Contact>[
    Contact(
      id: 'c1',
      name: 'أحمد فتحي',
      role: 'مشتري — سكن أول',
      company: 'كمبوند بالم جاردنز',
      phone: '+20 100 234 7781',
      email: 'a.fathy@gmail.com',
      city: 'القاهرة الجديدة',
      stage: 'معاينة',
      score: 82,
      value: 3350000,
      lastTouch: _now.subtract(Duration(hours: 3)),
      tags: <String>['شقة 2 غرف', 'تمويل عقاري'],
    ),
    Contact(
      id: 'c2',
      name: 'منى عبد الرحمن',
      role: 'مستأجرة',
      company: 'المعادي — شارع 9',
      phone: '+20 122 887 1140',
      email: 'mona.abdelrahman@gmail.com',
      city: 'المعادي',
      stage: 'معاينة',
      score: 74,
      value: 18000,
      lastTouch: _now.subtract(Duration(hours: 9)),
      tags: <String>['إيجار مفروش'],
    ),
    Contact(
      id: 'c3',
      name: 'كريم الشاذلي',
      role: 'مستثمر',
      company: 'أبراج النيل بلازا',
      phone: '+20 111 552 9034',
      email: 'karim.shazly@gmail.com',
      city: 'وسط البلد',
      stage: 'استفسار',
      score: 61,
      value: 6800000,
      lastTouch: _now.subtract(Duration(days: 1, hours: 4)),
      tags: <String>['مكاتب إدارية', 'عائد إيجاري'],
    ),
    Contact(
      id: 'c4',
      name: 'هالة سمير',
      role: 'مشترية — استلام فوري',
      company: 'التجمع الخامس',
      phone: '+20 106 330 4498',
      email: 'hala.samir@gmail.com',
      city: 'التجمع الخامس',
      stage: 'حجز',
      score: 91,
      value: 5100000,
      lastTouch: _now.subtract(Duration(days: 1, hours: 7)),
      tags: <String>['مقدم حجز', 'استلام فوري'],
    ),
    Contact(
      id: 'c5',
      name: 'يوسف مصطفى',
      role: 'مشتري — ترقية سكن',
      company: 'ماونتن جاردنز',
      phone: '+20 128 774 6612',
      email: 'y.mostafa@gmail.com',
      city: 'الشيخ زايد',
      stage: 'تفاوض',
      score: 88,
      value: 9800000,
      lastTouch: _now.subtract(Duration(days: 2)),
      tags: <String>['بنتهاوس', 'خصم'],
    ),
    Contact(
      id: 'c6',
      name: 'سارة الجندي',
      role: 'مشترية — فيلا',
      company: 'كمبوند النخيل',
      phone: '+20 100 991 2245',
      email: 's.gendy@gmail.com',
      city: 'السادس من أكتوبر',
      stage: 'عميل',
      score: 96,
      value: 14200000,
      lastTouch: _now.subtract(Duration(days: 3)),
      tags: <String>['فيلا مستقلة', 'سداد نقدي'],
    ),
    Contact(
      id: 'c7',
      name: 'عمر خالد',
      role: 'مشتري — سكن أول',
      company: 'جرين هيلز',
      phone: '+20 109 447 3380',
      email: 'omar.khaled@gmail.com',
      city: 'مدينة نصر',
      stage: 'استفسار',
      score: 68,
      value: 4200000,
      lastTouch: _now.subtract(Duration(days: 4)),
      tags: <String>['3 غرف', 'فيو جنينة'],
    ),
    Contact(
      id: 'c8',
      name: 'دينا رمضان',
      role: 'بائعة',
      company: 'شقة — مدينة نصر',
      phone: '+20 122 118 7756',
      email: 'dina.ramadan@gmail.com',
      city: 'مدينة نصر',
      stage: 'استفسار',
      score: 57,
      value: 3900000,
      lastTouch: _now.subtract(Duration(days: 5)),
      tags: <String>['عرض وحدة', 'عمولة 2%'],
    ),
    Contact(
      id: 'c9',
      name: 'طارق العشري',
      role: 'مستأجر — مكتب',
      company: 'مدينة نصر — عباس العقاد',
      phone: '+20 100 673 5521',
      email: 'tarek.elashry@gmail.com',
      city: 'مدينة نصر',
      stage: 'عميل',
      score: 79,
      value: 24000,
      lastTouch: _now.subtract(Duration(days: 6)),
      tags: <String>['عقد سنتين'],
    ),
    Contact(
      id: 'c10',
      name: 'نورهان عادل',
      role: 'مشترية — فيلا',
      company: 'كمبوند النخيل',
      phone: '+20 106 220 8890',
      email: 'nourhan.adel@gmail.com',
      city: 'الشيخ زايد',
      stage: 'استفسار',
      score: 52,
      value: 11500000,
      lastTouch: _now.subtract(Duration(days: 8)),
      tags: <String>['توين هاوس', 'استلام فوري'],
    ),
    Contact(
      id: 'c11',
      name: 'محمود عبد اللطيف',
      role: 'مشتري — دوبلكس',
      company: 'سكاي للتطوير',
      phone: '+20 111 908 4467',
      email: 'mahmoud.abdelatif@gmail.com',
      city: 'القاهرة الجديدة',
      stage: 'تفاوض',
      score: 71,
      value: 7200000,
      lastTouch: _now.subtract(Duration(days: 9)),
      tags: <String>['سداد 8 سنين'],
    ),
    Contact(
      id: 'c12',
      name: 'ليلى حسني',
      role: 'مشترية — سكن عائلي',
      company: 'زايد هايتس',
      phone: '+20 128 335 9012',
      email: 'laila.hosny@gmail.com',
      city: 'الشيخ زايد',
      stage: 'حجز',
      score: 84,
      value: 6400000,
      lastTouch: _now.subtract(Duration(days: 10)),
      tags: <String>['4 غرف', 'تمويل بنكي'],
    ),
  ];

  late final List<TaskItem> _tasks = <TaskItem>[
    TaskItem(
      id: 't1',
      title: 'متابعة أحمد فتحي قبل معاينة السبت',
      project: 'كمبوند بالم جاردنز',
      due: DateTime(_now.year, _now.month, _now.day, 11, 30),
      done: false,
      priority: TaskPriority.high,
      owner: 'نور',
    ),
    TaskItem(
      id: 't2',
      title: 'إرسال عقد الحجز لهالة سمير',
      project: 'التجمع الخامس',
      due: DateTime(_now.year, _now.month, _now.day, 14, 0),
      done: false,
      priority: TaskPriority.critical,
      owner: 'نور',
    ),
    TaskItem(
      id: 't3',
      title: 'اجتماع مراجعة الوحدات الأسبوعي',
      project: 'داخلي',
      due: DateTime(_now.year, _now.month, _now.day, 17, 0),
      done: false,
      priority: TaskPriority.normal,
      owner: 'الفريق',
    ),
    TaskItem(
      id: 't4',
      title: 'تجهيز ملف وحدة لنورهان عادل',
      project: 'كمبوند النخيل',
      due: _now.add(Duration(days: 1, hours: 3)),
      done: false,
      priority: TaskPriority.high,
      owner: 'سلمى',
    ),
    TaskItem(
      id: 't5',
      title: 'مراجعة أوراق التمويل العقاري لليلى حسني',
      project: 'زايد هايتس',
      due: _now.add(Duration(days: 2)),
      done: false,
      priority: TaskPriority.normal,
      owner: 'نور',
    ),
    TaskItem(
      id: 't6',
      title: 'الاتصال بمنى عبد الرحمن بخصوص الإيجار المفروش',
      project: 'المعادي — شارع 9',
      due: _now.add(Duration(days: 3)),
      done: false,
      priority: TaskPriority.low,
      owner: 'سلمى',
    ),
    TaskItem(
      id: 't7',
      title: 'إرسال ملخص المعاينة للعميل',
      project: 'ماونتن جاردنز',
      due: _now.subtract(Duration(hours: 5)),
      done: false,
      priority: TaskPriority.high,
      owner: 'نور',
    ),
    TaskItem(
      id: 't8',
      title: 'تحديث صور الوحدات على الموقع',
      project: 'داخلي',
      due: _now.subtract(Duration(days: 1)),
      done: true,
      priority: TaskPriority.low,
      owner: 'كريم',
    ),
    TaskItem(
      id: 't9',
      title: 'تجديد إعلان الوحدات على البوابات',
      project: 'داخلي',
      due: _now.subtract(Duration(days: 2)),
      done: true,
      priority: TaskPriority.normal,
      owner: 'سلمى',
    ),
  ];

  late final List<ActivityItem> _activities = <ActivityItem>[
    ActivityItem(
      id: 'a1',
      kind: ActivityKind.deal,
      title: 'تم نقل «شقة بنتهاوس — ماونتن جاردنز» إلى تفاوض',
      detail: 'يوسف مصطفى · 9.80 مليون ج.م',
      at: _now.subtract(Duration(minutes: 42)),
      who: 'نور',
    ),
    ActivityItem(
      id: 'a2',
      kind: ActivityKind.email,
      title: 'ملف الوحدة اتبعت لأحمد فتحي',
      detail: 'بالم جاردنز · شقة 2 غرف · PDF',
      at: _now.subtract(Duration(hours: 3)),
      who: 'نور',
    ),
    ActivityItem(
      id: 'a3',
      kind: ActivityKind.call,
      title: 'مكالمة 12 دقيقة مع منى عبد الرحمن',
      detail: 'عايزة شقة مفروشة في المعادي من أول الشهر',
      at: _now.subtract(Duration(hours: 6)),
      who: 'سلمى',
    ),
    ActivityItem(
      id: 'a4',
      kind: ActivityKind.whatsapp,
      title: 'رسالة من هالة سمير',
      detail: 'مقدم الحجز اتحول، ومستنية العقد',
      at: _now.subtract(Duration(hours: 9)),
      who: 'هالة',
    ),
    ActivityItem(
      id: 'a5',
      kind: ActivityKind.meeting,
      title: 'معاينة وحدة في كمبوند جرين هيلز',
      detail: 'عمر خالد · الدور التالت · فيو جنينة',
      at: _now.subtract(Duration(days: 1, hours: 2)),
      who: 'نور',
    ),
    ActivityItem(
      id: 'a6',
      kind: ActivityKind.note,
      title: 'ملاحظة على «دوبلكس سكاي»',
      detail: 'العميل عايز السداد على 8 سنين',
      at: _now.subtract(Duration(days: 1, hours: 6)),
      who: 'كريم',
    ),
  ];

  late final List<RevenuePoint> _revenue = <RevenuePoint>[
    const RevenuePoint(label: 'يناير', actual: 1.20, target: 1.40),
    const RevenuePoint(label: 'فبراير', actual: 1.55, target: 1.50),
    const RevenuePoint(label: 'مارس', actual: 1.38, target: 1.60),
    const RevenuePoint(label: 'أبريل', actual: 1.82, target: 1.70),
    const RevenuePoint(label: 'مايو', actual: 2.10, target: 1.85),
    const RevenuePoint(label: 'يونيو', actual: 1.96, target: 2.00),
    const RevenuePoint(label: 'يوليو', actual: 2.44, target: 2.10),
    const RevenuePoint(label: 'أغسطس', actual: 2.28, target: 2.25),
    const RevenuePoint(label: 'سبتمبر', actual: 2.86, target: 2.40),
    const RevenuePoint(label: 'أكتوبر', actual: 3.12, target: 2.60),
    const RevenuePoint(label: 'نوفمبر', actual: 2.94, target: 2.75),
    const RevenuePoint(label: 'ديسمبر', actual: 3.46, target: 2.90),
  ];

  @override
  Future<CrmSnapshot> load() async {
    await Future<void>.delayed(latency);
    return _buildSnapshot();
  }

  @override
  Future<void> moveDeal({required String dealId, required String stageId}) async {
    await Future<void>.delayed(Duration(milliseconds: 220));
    final int index = _deals.indexWhere((Deal d) => d.id == dealId);
    if (index == -1) return;
    _deals[index] = _deals[index].copyWith(stageId: stageId, daysInStage: 0);
  }

  @override
  Future<void> toggleTask({required String taskId, required bool done}) async {
    await Future<void>.delayed(Duration(milliseconds: 120));
    final int index = _tasks.indexWhere((TaskItem t) => t.id == taskId);
    if (index == -1) return;
    _tasks[index] = _tasks[index].copyWith(done: done);
  }

  List<Deal>? _dealsUndo;
  List<Contact>? _contactsUndo;
  List<TaskItem>? _tasksUndo;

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
  }) async {}

  @override
  Future<void> addTask({
    required String title,
    required DateTime due,
    required TaskPriority priority,
    required String ownerId,
    String? contactId,
  }) async {}

  @override
  Future<void> assignContact({required String contactId, required String ownerId}) async {}

  @override
  Future<void> deleteUnit(String dealId) async {
    _dealsUndo = List<Deal>.of(_deals);
    _deals.removeWhere((Deal d) => d.id == dealId);
  }

  @override
  Future<void> deleteContact(String contactId) async {
    _contactsUndo = List<Contact>.of(_contacts);
    _contacts.removeWhere((Contact c) => c.id == contactId);
  }

  @override
  Future<void> deleteTask(String taskId) async {
    _tasksUndo = List<TaskItem>.of(_tasks);
    _tasks.removeWhere((TaskItem t) => t.id == taskId);
  }

  @override
  Future<void> undoLastDelete() async {
    if (_dealsUndo != null) _deals..clear()..addAll(_dealsUndo!);
    if (_contactsUndo != null) _contacts..clear()..addAll(_contactsUndo!);
    if (_tasksUndo != null) _tasks..clear()..addAll(_tasksUndo!);
    _dealsUndo = null;
    _contactsUndo = null;
    _tasksUndo = null;
  }

  @override
  Future<void> addUnit({
    required String title,
    required String compound,
    required double value,
    String stageId = 'q',
    String contactName = '',
  }) async {
    _deals.add(Deal(
      id: 'u${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      company: compound,
      contactName: contactName,
      owner: 'نور',
      stageId: stageId,
      value: value,
      probability: 20,
      daysInStage: 0,
      expectedClose: DateTime.now().add(Duration(days: 45)),
      note: 'وحدة مضافة',
    ));
  }

  @override
  Future<void> updateUnit({required String dealId, String? title, double? value}) async {
    final int i = _deals.indexWhere((Deal d) => d.id == dealId);
    if (i == -1) return;
    final Deal d = _deals[i];
    _deals[i] = Deal(
      id: d.id,
      title: title ?? d.title,
      company: d.company,
      contactName: d.contactName,
      owner: d.owner,
      stageId: d.stageId,
      value: value ?? d.value,
      probability: d.probability,
      daysInStage: d.daysInStage,
      expectedClose: d.expectedClose,
      note: d.note,
    );
  }

  @override
  Future<void> addContact({
    required String name,
    required String city,
    required String phone,
    String role = 'مشتري',
    double value = 0,
  }) async {
    _contacts.add(Contact(
      id: 'c${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      role: role,
      company: '',
      phone: phone,
      email: '',
      city: city,
      stage: 'استفسار',
      score: 50,
      value: value,
      lastTouch: DateTime.now(),
      tags: <String>[],
    ));
  }

  @override
  Future<void> logNote({required String contactId, required String note}) async {
    await Future<void>.delayed(Duration(milliseconds: 200));
    final int index = _contacts.indexWhere((Contact c) => c.id == contactId);
    if (index == -1) return;
    _contacts[index] = _contacts[index].copyWith(lastTouch: DateTime.now());
  }

  CrmSnapshot _buildSnapshot() {
    final List<Deal> open = _deals.where((Deal d) => d.stageId != 'w').toList();
    final double pipelineValue = open.fold<double>(0, (double sum, Deal d) => sum + d.value);
    final int dueTasks = _tasks.where((TaskItem t) => !t.done).length;

    return CrmSnapshot(
      kpis: <Kpi>[
        Kpi(
          label: tr('قيمة الوحدات'),
          value: pipelineValue,
          format: KpiFormat.money,
          delta: 12.4,
          caption: tr('مقارنة بالشهر الماضي'),
          spark: <double>[3.1, 3.6, 3.4, 4.2, 4.0, 4.9, 5.2, 5.6, 5.4, 6.1, 6.4, 6.5],
        ),
        Kpi(
          label: tr('وحدات مفتوحة'),
          value: open.length.toDouble(),
          format: KpiFormat.count,
          delta: 8.1,
          caption: tr('3 منها في التفاوض'),
          spark: <double>[4, 5, 5, 6, 7, 6, 7, 8, 7, 8, 9, 9],
        ),
        Kpi(
          label: tr('نسبة الإغلاق'),
          value: 34.5,
          format: KpiFormat.percent,
          delta: 2.6,
          caption: tr('آخر 90 يوم'),
          spark: <double>[26, 28, 27, 30, 29, 31, 33, 32, 34, 33, 34, 34.5],
        ),
        Kpi(
          label: tr('معاينات ومهام'),
          value: dueTasks.toDouble(),
          format: KpiFormat.count,
          delta: -3.2,
          caption: tr('واحدة متأخرة'),
          spark: <double>[6, 7, 5, 8, 7, 6, 5, 7, 8, 7, 6, 7],
        ),
      ],
      revenue: _revenue,
      stages: _stages,
      deals: List<Deal>.unmodifiable(_deals),
      contacts: List<Contact>.unmodifiable(_contacts),
      tasks: List<TaskItem>.unmodifiable(_tasks),
      activities: List<ActivityItem>.unmodifiable(_activities),
      targetValue: 7200000,
    ).copyWith(deals: _deals, contacts: _contacts, tasks: _tasks);
  }

  /// Exposed for the pipeline totals and the "won this quarter" figure.
  double get wonValue => _deals
      .where((Deal d) => d.stageId == 'w')
      .fold<double>(0, (double sum, Deal d) => sum + d.value);
}
