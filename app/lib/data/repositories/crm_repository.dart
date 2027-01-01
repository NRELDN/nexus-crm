import '../models/crm_snapshot.dart';
import '../models/task_item.dart';

/// The only door between the UI and the outside world.
///
/// Two implementations exist: [MockCrmRepository] for the demo build and
/// [RemoteCrmRepository] which talks to the PHP API. Widgets never know which
/// one is wired up, so swapping them is a one-line change in `main.dart`.
abstract class CrmRepository {
  /// One round trip that fills the whole first screen.
  Future<CrmSnapshot> load();

  Future<void> moveDeal({required String dealId, required String stageId});

  Future<void> toggleTask({required String taskId, required bool done});

  Future<void> logNote({required String contactId, required String note});

  /// Adds a unit to the board. Every implementation persists it its own way.
  Future<void> addUnit({
    required String title,
    required String compound,
    required double value,
    String stageId,
    String contactName,
  });

  /// Renames or reprices an existing unit.
  Future<void> updateUnit({required String dealId, String? title, double? value});

  /// Adds a buyer/seller/tenant to the contacts list.
  Future<void> addContact({
    required String name,
    required String city,
    required String phone,
    String role,
    double value,
  });

  /// Moves a lead's stage and/or edits its sales fields and owner. The demo
  /// repository takes the Arabic stage name; the API maps it to its stage id.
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

  /// A task with an assignee. Both repositories write it; the API also drops a
  /// bell row for whoever it landed on.
  Future<void> addTask({
    required String title,
    required DateTime due,
    required TaskPriority priority,
    required String ownerId,
    String? contactId,
  }) async {}

  /// Hands a lead to another user.
  Future<void> assignContact({required String contactId, required String ownerId}) async {}

  Future<void> deleteUnit(String dealId);
  Future<void> deleteContact(String contactId);
  Future<void> deleteTask(String taskId);

  /// Puts back whatever the last delete removed.
  Future<void> undoLastDelete();
}
