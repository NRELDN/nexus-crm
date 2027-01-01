// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;

import '../models/app_user.dart';
import '../notifications/notification_store.dart';
import '../models/contact.dart';
import '../models/activity_record.dart';
import '../models/crm_snapshot.dart';
import '../models/deal.dart';
import '../models/task_item.dart';
import '../users/user_store.dart';
import 'crm_repository.dart';

export '../models/activity_record.dart';
import 'mock_crm_repository.dart';

/// One activity row. Named to match the `activities` table in the PHP schema:
/// who did what, to which record, and when.

/// The whole CRM in the browser, scoped to whoever is signed in.
///
/// Storage mirrors the PHP schema: the payload holds `contacts`, `deals`,
/// `tasks` and `activities`, every row carries `owner_id` / `user_id` and
/// snake_case fields, so moving to the MySQL backend later is a change in this
/// one class. Scoping is enforced here, not in the widgets: a sales user's
/// snapshot is filtered before any screen can see it.
class LocalCrmRepository implements CrmRepository {
  LocalCrmRepository({
    this.currentUser,
    MockCrmRepository? seed,
    this.storageKey = 'nexus_crm_v1',
  }) : _seed = seed ?? MockCrmRepository(latency: Duration(milliseconds: 120));

  final AppUser? currentUser;
  final MockCrmRepository _seed;
  final String storageKey;

  /// Everything, unscoped. This is what gets written back.
  CrmSnapshot? _full;
  List<ActivityRecord> _activities = <ActivityRecord>[];
  Map<String, dynamic>? _undo;

  /// What the current user is allowed to see.
  CrmSnapshot? _snapshot;

  bool get isAdmin => currentUser == null || currentUser!.isAdmin;

  String get _uid => currentUser?.id ?? 'u-admin';

  @override
  Future<CrmSnapshot> load() async {
    final CrmSnapshot base = await _seed.load();
    final Map<String, dynamic>? saved = _read();
    CrmSnapshot working = saved == null ? base : _apply(base, saved);
    // Activities first, so the owner migration below can record what it did.
    _activities = _readActivities(saved);
    working = _migrateOwners(working);
    _full = working;
    _snapshot = _scope(working);
    _write();
    return _snapshot!;
  }

  List<ActivityRecord> get activities => List<ActivityRecord>.unmodifiable(_activities);

  List<ActivityRecord> activitiesFor(String entity, String entityId) => _activities
      .where((ActivityRecord a) => a.entity == entity && a.entityId == entityId)
      .toList()
    ..sort((ActivityRecord a, ActivityRecord b) => b.at.compareTo(a.at));

  // ------------------------------------------------------------- mutations
  @override
  Future<void> moveDeal({required String dealId, required String stageId}) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    final List<Deal> deals = current.deals
        .map((Deal d) => d.id == dealId ? d.copyWith(stageId: stageId, daysInStage: 0) : d)
        .toList();
    _log('deal.stage', 'deals', dealId, detail: stageId);
    _commit(current.copyWith(deals: deals));
  }

  /// Create a task and put it on someone's list. Assignment notifies the same
  /// way a lead assignment does.
  @override
  Future<void> addTask({
    required String title,
    required DateTime due,
    required TaskPriority priority,
    required String ownerId,
    String? contactId,
  }) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    final String owner = ownerId.isEmpty ? _uid : ownerId;
    final TaskItem task = TaskItem(
      id: 't${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      project: '',
      due: due,
      done: false,
      priority: priority,
      owner: (UserStore().byId(owner)?.name ?? currentUser?.name ?? '').split(' ').first,
      ownerId: owner,
    );
    _log('task.create', 'tasks', task.id, detail: title);
    _commit(current.copyWith(tasks: <TaskItem>[...current.tasks, task]));
    if (owner != _uid) {
      NotificationStore().add(
        userId: owner,
        kind: 'task.assigned',
        title: 'مهمة جديدة عليك',
        body: '${currentUser?.name ?? 'الأدمن'} أسندلك: $title',
        entity: 'tasks',
        entityId: task.id,
      );
    }
  }

  @override
  Future<void> toggleTask({required String taskId, required bool done}) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    final List<TaskItem> tasks = current.tasks
        .map((TaskItem t) => t.id == taskId ? t.copyWith(done: done) : t)
        .toList();
    _log(done ? 'task.done' : 'task.reopen', 'tasks', taskId);
    _commit(current.copyWith(tasks: tasks));
  }

  @override
  Future<void> logNote({required String contactId, required String note}) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    if (!_mayTouchContact(current, contactId)) return;
    final List<Contact> contacts = current.contacts
        .map((Contact c) => c.id == contactId ? c.copyWith(lastTouch: DateTime.now()) : c)
        .toList();
    final Map<String, dynamic> raw = _read() ?? <String, dynamic>{};
    final Map<String, dynamic> notes = (raw['notes'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final List<dynamic> forContact = (notes[contactId] as List<dynamic>?) ?? <dynamic>[];
    forContact.insert(0, <String, String>{
      'body': note,
      'at': DateTime.now().toIso8601String(),
      'user_id': _uid,
    });
    notes[contactId] = forContact;
    raw['notes'] = notes;
    _writeRaw(raw);
    _log('contact.note', 'contacts', contactId, detail: note);
    _commit(current.copyWith(contacts: contacts));
  }

  @override
  Future<void> addUnit({
    required String title,
    required String compound,
    required double value,
    String stageId = 'q',
    String contactName = '',
  }) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    final Deal deal = Deal(
      id: 'u${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      company: compound,
      contactName: contactName,
      owner: currentUser?.name ?? 'نور',
      stageId: stageId,
      value: value,
      probability: 20,
      daysInStage: 0,
      expectedClose: DateTime.now().add(Duration(days: 45)),
      note: 'وحدة مضافة من التطبيق',
    );
    _log('unit.create', 'deals', deal.id, detail: title);
    _commit(current.copyWith(deals: <Deal>[...current.deals, deal]));
  }

  @override
  Future<void> updateUnit({required String dealId, String? title, double? value}) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    final List<Deal> deals = current.deals.map((Deal d) {
      if (d.id != dealId) return d;
      return Deal(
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
    }).toList();
    _log('unit.update', 'deals', dealId, detail: title ?? '');
    _commit(current.copyWith(deals: deals));
  }

  @override
  Future<void> addContact({
    required String name,
    required String city,
    required String phone,
    String role = 'مشتري',
    double value = 0,
  }) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    final Contact contact = Contact(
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
      ownerId: _uid,
      source: 'مكالمة',
      priority: 'متوسط',
      createdAt: DateTime.now(),
      createdBy: _uid,
    );
    _log('contact.create', 'contacts', contact.id, detail: name);
    _commit(current.copyWith(contacts: <Contact>[...current.contacts, contact]));
  }

  /// Admin only: hand a lead to a rep, or take it back with an empty owner.
  @override
  Future<void> assignContact({required String contactId, required String ownerId}) async {
    final CrmSnapshot? current = _full;
    if (current == null || !isAdmin) return;
    final List<Contact> contacts = current.contacts
        .map((Contact c) => c.id == contactId ? c.copyWith(ownerId: ownerId) : c)
        .toList();
    _log('contact.assign', 'contacts', contactId, detail: ownerId);
    _commit(current.copyWith(contacts: contacts));
    if (ownerId.isNotEmpty && ownerId != _uid) {
      String leadName = 'ليد';
      for (final Contact c in contacts) {
        if (c.id == contactId) leadName = c.name;
      }
      NotificationStore().add(
        userId: ownerId,
        kind: 'lead.assigned',
        title: 'ليد جديد عليك',
        body: '${currentUser?.name ?? 'الأدمن'} أسندلك $leadName للمتابعة',
        entity: 'contacts',
        entityId: contactId,
      );
    }
  }

  /// Update the sales fields on a lead: source, budget, area, next follow-up,
  /// priority and the stage. Logged with who did it and when.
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
    final bool hasFields = stageId != null ||
        source != null ||
        budgetMin != null ||
        budgetMax != null ||
        area != null ||
        nextFollowUp != null ||
        priority != null;
    if (hasFields) {
      await updateContact(
        contactId: contactId,
        source: source,
        budgetMin: budgetMin,
        budgetMax: budgetMax,
        area: area,
        nextFollowUp: nextFollowUp,
        priority: priority,
        stage: stageId,
      );
    }
    if (ownerId != null) {
      await assignContact(contactId: contactId, ownerId: ownerId);
    }
  }

  Future<void> updateContact({
    required String contactId,
    String? source,
    double? budgetMin,
    double? budgetMax,
    String? area,
    DateTime? nextFollowUp,
    String? priority,
    String? stage,
  }) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    if (!_mayTouchContact(current, contactId)) return;
    Contact? before;
    final List<Contact> contacts = current.contacts.map((Contact c) {
      if (c.id != contactId) return c;
      before = c;
      return c.copyWith(
        source: source,
        budgetMin: budgetMin,
        budgetMax: budgetMax,
        area: area,
        nextFollowUp: nextFollowUp,
        priority: priority,
        stage: stage,
        lastTouch: DateTime.now(),
      );
    }).toList();
    if (stage != null && before != null && before!.stage != stage) {
      _log('contact.stage', 'contacts', contactId, detail: '$stage|${before!.stage}');
    } else {
      _log('contact.update', 'contacts', contactId, detail: area ?? priority ?? source ?? '');
    }
    _commit(current.copyWith(contacts: contacts));
  }

  // ---------------------------------------------------------------- delete
  void _remember() {
    final Map<String, dynamic>? raw = _read();
    _undo = raw == null ? null : Map<String, dynamic>.from(raw);
  }

  @override
  Future<void> deleteUnit(String dealId) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    _remember();
    _log('unit.delete', 'deals', dealId);
    _commit(current.copyWith(deals: current.deals.where((Deal d) => d.id != dealId).toList()));
  }

  @override
  Future<void> deleteContact(String contactId) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    if (!_mayTouchContact(current, contactId)) return;
    _remember();
    _log('contact.delete', 'contacts', contactId);
    _commit(current.copyWith(contacts: current.contacts.where((Contact c) => c.id != contactId).toList()));
  }

  @override
  Future<void> deleteTask(String taskId) async {
    final CrmSnapshot? current = _full;
    if (current == null) return;
    if (!isAdmin) {
      final TaskItem? task = current.tasks.cast<TaskItem?>().firstWhere(
            (TaskItem? t) => t?.id == taskId,
            orElse: () => null,
          );
      if (task != null && task.ownerId.isNotEmpty && task.ownerId != _uid) return;
    }
    _remember();
    _log('task.delete', 'tasks', taskId);
    _commit(current.copyWith(tasks: current.tasks.where((TaskItem t) => t.id != taskId).toList()));
  }

  @override
  Future<void> undoLastDelete() async {
    final Map<String, dynamic>? raw = _undo;
    if (raw == null) return;
    _undo = null;
    _writeRaw(raw);
    final CrmSnapshot? current = _full;
    if (current == null) return;
    _full = _apply(current, raw);
    _activities = _readActivities(raw);
    _snapshot = _scope(_full!);
  }

  // ------------------------------------------------------------- internals
  bool _mayTouchContact(CrmSnapshot snapshot, String contactId) {
    if (isAdmin) return true;
    for (final Contact c in snapshot.contacts) {
      if (c.id == contactId) return c.ownerId == _uid;
    }
    return false;
  }

  void _log(String kind, String entity, String entityId, {String detail = ''}) {
    _activities.insert(
      0,
      ActivityRecord(
        id: 'a${DateTime.now().microsecondsSinceEpoch}${_activities.length}',
        kind: kind,
        entity: entity,
        entityId: entityId,
        userId: _uid,
        at: DateTime.now(),
        detail: detail,
      ),
    );
    if (_activities.length > 400) {
      _activities = _activities.sublist(0, 400);
    }
  }

  void _commit(CrmSnapshot snapshot) {
    _full = snapshot;
    _snapshot = _scope(snapshot);
    _write();
  }

  /// A sales user only ever sees their own leads and tasks.
  CrmSnapshot _scope(CrmSnapshot snapshot) {
    if (isAdmin) return snapshot;
    final String uid = _uid;
    return snapshot.copyWith(
      contacts: snapshot.contacts.where((Contact c) => c.ownerId == uid).toList(),
      tasks: snapshot.tasks.where((TaskItem t) => t.ownerId.isEmpty || t.ownerId == uid).toList(),
    );
  }

  /// Existing local data has no owner: give it to the admin so nothing is lost,
  /// and map the seeded task owners onto the seeded users by name.
  CrmSnapshot _migrateOwners(CrmSnapshot snapshot) {
    bool changed = false;
    // Split a few existing leads onto the two reps so the difference between
    // an admin view and a rep view is obvious from the first login.
    Map<String, String> seedOwners = <String, String>{
      'c1': 'u-salma',
      'c2': 'u-salma',
      'c4': 'u-salma',
      'c5': 'u-karim',
      'c11': 'u-karim',
      'c12': 'u-karim',
    };
    final List<Contact> contacts = snapshot.contacts.map((Contact c) {
      if (c.ownerId.isNotEmpty) return c;
      changed = true;
      final String owner = seedOwners[c.id] ?? 'u-admin';
      // The migration really did assign these, so it says so in the history.
      _log('contact.assign', 'contacts', c.id, detail: owner);
      return c.copyWith(ownerId: owner);
    }).toList();
    final List<TaskItem> tasks = snapshot.tasks.map((TaskItem t) {
      if (t.ownerId.isNotEmpty) return t;
      changed = true;
      final String owner = switch (t.owner) {
        'سلمى' => 'u-salma',
        'كريم' => 'u-karim',
        _ => 'u-admin',
      };
      return t.copyWith(ownerId: owner);
    }).toList();
    if (!changed) return snapshot;
    return snapshot.copyWith(contacts: contacts, tasks: tasks);
  }

  void _write() {
    final CrmSnapshot? snapshot = _full;
    if (snapshot == null) return;
    final Map<String, dynamic> raw = _read() ?? <String, dynamic>{};
    raw['contacts'] = snapshot.contacts.map(_contactJson).toList();
    raw['deals'] = snapshot.deals.map(_dealJson).toList();
    raw['tasks'] = snapshot.tasks.map(_taskJson).toList();
    raw['activities'] = _activities.map((ActivityRecord a) => a.toJson()).toList();
    _writeRaw(raw);
  }

  void _writeRaw(Map<String, dynamic> raw) {
    try {
      html.window.localStorage[storageKey] = jsonEncode(raw);
    } catch (_) {
      // Private mode or a full quota: the app keeps working in memory.
    }
  }

  Map<String, dynamic>? _read() {
    try {
      final String? raw = html.window.localStorage[storageKey];
      if (raw == null || raw.isEmpty) return null;
      final dynamic decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  List<ActivityRecord> _readActivities(Map<String, dynamic>? raw) {
    final List<dynamic>? rows = raw?['activities'] as List<dynamic>?;
    if (rows == null) return <ActivityRecord>[];
    try {
      return rows.map((dynamic e) => ActivityRecord.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return <ActivityRecord>[];
    }
  }

  CrmSnapshot _apply(CrmSnapshot base, Map<String, dynamic> saved) {
    List<T> parse<T>(String key, T Function(Map<String, dynamic>) build, List<T> fallback) {
      final List<dynamic>? rows = saved[key] as List<dynamic>?;
      if (rows == null || rows.isEmpty) return fallback;
      try {
        return rows.map((dynamic e) => build(e as Map<String, dynamic>)).toList();
      } catch (_) {
        return fallback;
      }
    }

    return base.copyWith(
      deals: parse<Deal>('deals', Deal.fromJson, base.deals),
      tasks: parse<TaskItem>('tasks', TaskItem.fromJson, base.tasks),
      contacts: parse<Contact>('contacts', Contact.fromJson, base.contacts),
    );
  }

  Map<String, dynamic> _dealJson(Deal d) => <String, dynamic>{
        'id': d.id,
        'title': d.title,
        'company': d.company,
        'contact_name': d.contactName,
        'owner': d.owner,
        'stage_id': d.stageId,
        'value': d.value,
        'probability': d.probability,
        'days_in_stage': d.daysInStage,
        'expected_close': d.expectedClose.toIso8601String(),
        'note': d.note,
      };

  Map<String, dynamic> _taskJson(TaskItem t) => <String, dynamic>{
        'id': t.id,
        'title': t.title,
        'project': t.project,
        'due': t.due.toIso8601String(),
        'done': t.done,
        'priority': t.priority.name,
        'owner': t.owner,
        'owner_id': t.ownerId,
      };

  Map<String, dynamic> _contactJson(Contact c) => <String, dynamic>{
        'id': c.id,
        'name': c.name,
        'role': c.role,
        'company': c.company,
        'phone': c.phone,
        'email': c.email,
        'city': c.city,
        'stage': c.stage,
        'score': c.score,
        'value': c.value,
        'last_touch': c.lastTouch.toIso8601String(),
        'tags': c.tags,
        'owner_id': c.ownerId,
        'source': c.source,
        'budget_min': c.budgetMin,
        'budget_max': c.budgetMax,
        'area': c.area,
        'next_follow_up': c.nextFollowUp?.toIso8601String(),
        'priority': c.priority,
        'created_at': c.createdAt?.toIso8601String(),
        'created_by': c.createdBy,
      };
}

/// Notes written from the app, newest first, with their author.
class StoredNote {
  const StoredNote({required this.body, required this.at, required this.userId});

  final String body;
  final DateTime at;
  final String userId;
}

List<StoredNote> readNotes(String contactId, {String storageKey = 'nexus_crm_v1'}) {
  try {
    final String? raw = html.window.localStorage[storageKey];
    if (raw == null) return <StoredNote>[];
    final Map<String, dynamic> decoded = jsonDecode(raw) as Map<String, dynamic>;
    final Map<String, dynamic>? notes = decoded['notes'] as Map<String, dynamic>?;
    final List<dynamic>? rows = notes?[contactId] as List<dynamic>?;
    if (rows == null) return <StoredNote>[];
    return rows.map((dynamic e) {
      final Map<String, dynamic> row = e as Map<String, dynamic>;
      return StoredNote(
        body: row['body'] as String? ?? '',
        at: DateTime.tryParse(row['at'] as String? ?? '') ?? DateTime.now(),
        userId: row['user_id'] as String? ?? '',
      );
    }).toList();
  } catch (_) {
    return <StoredNote>[];
  }
}
