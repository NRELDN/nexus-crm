import 'package:flutter/widgets.dart';

import '../../data/models/contact.dart';
import '../../data/models/crm_snapshot.dart';
import '../../data/models/deal.dart';
import '../../data/models/task_item.dart';
import '../../data/repositories/crm_repository.dart';
import '../../data/repositories/local_crm_repository.dart';

/// Screen state for the CRM. Deliberately small: one snapshot, one set of
/// mutations, optimistic updates with a rollback path. When the PHP API lands,
/// only [CrmRepository] changes.
class CrmStore extends ChangeNotifier {
  CrmStore(this._repository);

  final CrmRepository _repository;

  CrmSnapshot? _snapshot;
  bool _loading = true;
  String? _error;

  CrmSnapshot? get snapshot => _snapshot;
  bool get loading => _loading;
  String? get error => _error;

  List<PipelineStage> get stages => _snapshot?.stages ?? <PipelineStage>[];
  List<Deal> get deals => _snapshot?.deals ?? <Deal>[];
  List<Contact> get contacts => _snapshot?.contacts ?? <Contact>[];
  List<TaskItem> get tasks => _snapshot?.tasks ?? <TaskItem>[];
  List<Kpi> get kpis => _snapshot?.kpis ?? <Kpi>[];

  List<Deal> dealsInStage(String stageId) =>
      deals.where((Deal d) => d.stageId == stageId).toList()
        ..sort((Deal a, Deal b) => b.value.compareTo(a.value));

  double get openPipelineValue => deals
      .where((Deal d) => d.stageId != 'w')
      .fold<double>(0, (double sum, Deal d) => sum + d.value);

  double get wonValue => deals
      .where((Deal d) => d.stageId == 'w')
      .fold<double>(0, (double sum, Deal d) => sum + d.value);

  int get openTaskCount => tasks.where((TaskItem t) => !t.done).length;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _snapshot = await _repository.load();
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Moves a deal optimistically so the board answers the drop immediately.
  Future<void> moveDeal(String dealId, String stageId) async {
    final CrmSnapshot? current = _snapshot;
    if (current == null) return;
    final int index = current.deals.indexWhere((Deal d) => d.id == dealId);
    if (index == -1) return;
    final Deal previous = current.deals[index];
    if (previous.stageId == stageId) return;

    final List<Deal> optimistic = List<Deal>.of(current.deals);
    optimistic[index] = previous.copyWith(stageId: stageId, daysInStage: 0);
    _snapshot = current.copyWith(deals: optimistic);
    notifyListeners();

    try {
      await _repository.moveDeal(dealId: dealId, stageId: stageId);
    } catch (_) {
      final List<Deal> rolledBack = List<Deal>.of(optimistic);
      rolledBack[index] = previous;
      _snapshot = current.copyWith(deals: rolledBack);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> toggleTask(String taskId) async {
    final CrmSnapshot? current = _snapshot;
    if (current == null) return;
    final int index = current.tasks.indexWhere((TaskItem t) => t.id == taskId);
    if (index == -1) return;
    final TaskItem previous = current.tasks[index];
    final List<TaskItem> next = List<TaskItem>.of(current.tasks);
    next[index] = previous.copyWith(done: !previous.done);
    _snapshot = current.copyWith(tasks: next);
    notifyListeners();
    try {
      await _repository.toggleTask(taskId: taskId, done: !previous.done);
    } catch (_) {
      final List<TaskItem> rolledBack = List<TaskItem>.of(next);
      rolledBack[index] = previous;
      _snapshot = current.copyWith(tasks: rolledBack);
      notifyListeners();
    }
  }

  Future<void> logNote(String contactId, String note) =>
      _repository.logNote(contactId: contactId, note: note);

  /// Reloads without flashing the splash screen.
  Future<void> _refresh() async {
    try {
      _snapshot = await _repository.load();
      notifyListeners();
    } catch (_) {
      // Keep whatever is on screen; local data never throws in practice.
    }
  }

  Future<void> addUnit({required String title, required String compound, required double value}) async {
    await _repository.addUnit(title: title, compound: compound, value: value);
    await _refresh();
  }

  Future<void> updateUnit({required String dealId, String? title, double? value}) async {
    await _repository.updateUnit(dealId: dealId, title: title, value: value);
    await _refresh();
  }

  Future<void> addContact({required String name, required String city, required String phone}) async {
    await _repository.addContact(name: name, city: city, phone: phone);
    await _refresh();
  }

  Future<void> deleteUnit(String dealId) async {
    await _repository.deleteUnit(dealId);
    await _refresh();
  }

  Future<void> deleteContact(String contactId) async {
    await _repository.deleteContact(contactId);
    await _refresh();
  }

  Future<void> deleteTask(String taskId) async {
    await _repository.deleteTask(taskId);
    await _refresh();
  }

  /// Admin only: hand a lead to a rep. The repository enforces the role.
  Future<void> assignContact(String contactId, String ownerId) async {
    await _repository.assignContact(contactId: contactId, ownerId: ownerId);
    await _refresh();
  }

  /// Who is signed in, as the repository sees it.
  String get currentUserId {
    final CrmRepository repo = _repository;
    return repo is LocalCrmRepository ? (repo.currentUser?.id ?? 'u-admin') : '';
  }

  /// A new task, on someone's list.
  Future<void> addTask({
    required String title,
    required DateTime due,
    required TaskPriority priority,
    required String ownerId,
    String? contactId,
  }) async {
    await _repository.addTask(
      title: title,
      due: due,
      priority: priority,
      ownerId: ownerId,
      contactId: contactId,
    );
    await _refresh();
  }

  /// Everything that happened to one lead, newest first. The device build reads
  /// its own activity collection; the API build gets it with the snapshot.
  List<ActivityRecord> timelineFor(String contactId) {
    final CrmRepository repo = _repository;
    if (repo is LocalCrmRepository) {
      return repo.activitiesFor('contacts', contactId);
    }
    return _snapshot?.timelines[contactId] ?? const <ActivityRecord>[];
  }

  /// Sales fields on a lead. Goes through the repository so it is scoped and logged.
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
    // Everything about a lead goes through the interface, so the API build
    // writes the same fields the device build does.
    await _repository.updateLead(
      contactId: contactId,
      stageId: stage,
      source: source,
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      area: area,
      nextFollowUp: nextFollowUp,
      priority: priority,
    );
    await _refresh();
  }

  Future<void> undoDelete() async {
    await _repository.undoLastDelete();
    await _refresh();
  }
}

/// Makes the store reachable from any widget without threading constructors.
class CrmScope extends InheritedNotifier<CrmStore> {
  const CrmScope({super.key, required CrmStore store, required super.child})
      : super(notifier: store);

  static CrmStore of(BuildContext context) {
    final CrmScope? scope = context.dependOnInheritedWidgetOfExactType<CrmScope>();
    assert(scope != null, 'CrmScope.of() called outside the app shell');
    return scope!.notifier!;
  }
}
