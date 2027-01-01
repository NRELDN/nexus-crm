/// The permissions the admin can grant, one list shared by the app and the API.
///
/// Keys are the same strings the server stores in `crm_users.permissions`, so a
/// set saved on the server means exactly the same thing here. An empty set on a
/// user means "whatever the role gets", which is what keeps every account that
/// existed before permissions working untouched.
abstract final class AppPermissions {
  /// key -> (group, Arabic label, English label)
  static const List<PermissionDef> catalogue = <PermissionDef>[
    PermissionDef('leads.view_all', 'leads', 'يشوف ليدز الفريق كلها', 'See every lead'),
    PermissionDef('leads.create', 'leads', 'يضيف ليد جديد', 'Add a lead'),
    PermissionDef('leads.edit', 'leads', 'يعدّل بيانات الليد', 'Edit a lead'),
    PermissionDef('leads.delete', 'leads', 'يحذف ليد', 'Delete a lead'),
    PermissionDef('leads.assign', 'leads', 'يسند ليد لموظف تاني', 'Assign a lead to someone else'),
    PermissionDef('leads.export', 'leads', 'يصدّر الليدز CSV', 'Export leads as CSV'),
    PermissionDef('leads.import', 'leads', 'يستورد ليدز من ملف', 'Import leads from a file'),
    PermissionDef('tasks.view_all', 'tasks', 'يشوف مهام الفريق كلها', 'See every task'),
    PermissionDef('tasks.create', 'tasks', 'يضيف مهمة', 'Add a task'),
    PermissionDef('tasks.edit', 'tasks', 'يعدّل أو يقفل مهمة', 'Edit or close a task'),
    PermissionDef('tasks.delete', 'tasks', 'يحذف مهمة', 'Delete a task'),
    PermissionDef('pipeline.view', 'pipeline', 'يشوف مسار البيع', 'See the pipeline'),
    PermissionDef('pipeline.move', 'pipeline', 'ينقل وحدة بين المراحل', 'Move a unit between stages'),
    PermissionDef('units.manage', 'units', 'يضيف ويعدّل الوحدات', 'Add and edit units'),
    PermissionDef('users.view', 'users', 'يشوف فريق العمل', 'See the team'),
    PermissionDef('users.manage', 'users', 'يدير المستخدمين والصلاحيات', 'Manage users and permissions'),
    PermissionDef('dashboard.view', 'dashboard', 'يشوف لوحة التحكم', 'See the dashboard'),
    PermissionDef('notifications.view', 'dashboard', 'يشوف إشعاراته', 'See their notifications'),
    PermissionDef('insights.view', 'dashboard', 'يشوف التحليل والأفكار', 'See insights'),
  ];

  static const List<String> groupOrder = <String>['leads', 'tasks', 'pipeline', 'units', 'users', 'dashboard'];

  static String groupLabel(String group, {bool en = false}) => switch (group) {
        'leads' => en ? 'Leads' : 'الليدز',
        'tasks' => en ? 'Tasks' : 'المهام',
        'pipeline' => en ? 'Pipeline' : 'مسار البيع',
        'units' => en ? 'Units' : 'الوحدات',
        'users' => en ? 'Team' : 'الفريق',
        'dashboard' => en ? 'Dashboard' : 'لوحة التحكم',
        _ => group,
      };

  static List<PermissionDef> inGroup(String group) =>
      catalogue.where((PermissionDef p) => p.group == group).toList();

  /// Mirrors role_permissions() on the server exactly.
  static Set<String> forRole(String role) {
    final Set<String> all = catalogue.map((PermissionDef p) => p.key).toSet();
    if (role == 'admin') return all;
    if (role == 'manager') return all.difference(<String>{'users.manage'});
    return <String>{
      'leads.create', 'leads.edit', 'leads.export', 'leads.import', 'units.manage',
      'tasks.create', 'tasks.edit',
      'pipeline.view', 'pipeline.move', 'dashboard.view', 'notifications.view', 'insights.view',
    };
  }

  static String label(String key, {bool en = false}) {
    final PermissionDef p = catalogue.firstWhere(
      (PermissionDef p) => p.key == key,
      orElse: () => PermissionDef(key, '', key, key),
    );
    return en ? p.en : p.ar;
  }
}

class PermissionDef {
  const PermissionDef(this.key, this.group, this.ar, this.en);

  final String key;
  final String group;
  final String ar;
  final String en;
}
