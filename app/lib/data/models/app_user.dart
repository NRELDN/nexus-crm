import '../../core/permissions/app_permissions.dart';

/// A CRM user. Stored in the app's own data layer so the demo works with no
/// server; the same shape maps to the PHP users table when the API is switched on.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.pin,
    required this.role,
    this.phone = '',
    this.email = '',
    this.active = true,
    required this.createdAt,
    this.createdBy = '',
    this.lastLoginAt,
    this.permissions = const <String>{},
  });

  final String id;
  final String name;
  final String username;

  /// 4-6 digits. The demo keeps it local; the API stores a hash instead.
  final String pin;

  /// admin | sales
  final String role;
  final String phone;
  final String email;
  final bool active;
  final DateTime createdAt;
  final String createdBy;

  /// Stamped on every successful sign-in, so the admin can see who is active.
  final DateTime? lastLoginAt;

  /// What the admin granted this account. Empty means "whatever the role gets",
  /// so an account created before permissions existed behaves exactly as before.
  final Set<String> permissions;

  /// The set that actually applies: the granted one, or the role's default.
  Set<String> get effectivePermissions =>
      permissions.isEmpty ? AppPermissions.forRole(role) : permissions;

  /// Whether this account may do something. Every screen asks this, never the
  /// role, so a permission the admin takes away disappears from the UI too.
  bool can(String key) => effectivePermissions.contains(key);

  bool get isAdmin => role == 'admin';

  /// A manager sees the whole company on the server, but does not administer
  /// the user list. Kept as its own role so the two never collapse.
  bool get isManager => role == 'manager';

  /// The word the screens show for this role. The caller passes the active
  /// language in so this model stays free of Flutter imports.
  String roleLabel({bool en = false}) {
    if (en) return isAdmin ? 'Admin' : (isManager ? 'Manager' : 'Sales');
    return isAdmin ? 'أدمن' : (isManager ? 'مدير' : 'سيلز');
  }

  AppUser copyWith({
    String? name,
    String? username,
    String? pin,
    String? role,
    String? phone,
    String? email,
    bool? active,
    DateTime? lastLoginAt,
    Set<String>? permissions,
  }) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        username: username ?? this.username,
        pin: pin ?? this.pin,
        role: role ?? this.role,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        active: active ?? this.active,
        createdAt: createdAt,
        createdBy: createdBy,
        lastLoginAt: lastLoginAt ?? this.lastLoginAt,
        permissions: permissions ?? this.permissions,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'username': username,
        'pin': pin,
        'role': role,
        'phone': phone,
        'email': email,
        'active': active,
        'created_at': createdAt.toIso8601String(),
        'created_by': createdBy,
        'last_login_at': lastLoginAt?.toIso8601String(),
        'permissions': permissions.toList(),
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        username: json['username'] as String? ?? '',
        pin: json['pin'] as String? ?? '',
        role: json['role'] as String? ?? 'sales',
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        active: json['active'] as bool? ?? true,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
        createdBy: json['created_by'] as String? ?? '',
        lastLoginAt: DateTime.tryParse(json['last_login_at'] as String? ?? ''),
        permissions: (json['permissions'] as List<dynamic>? ?? <dynamic>[])
            .map((dynamic e) => '$e')
            .toSet(),
      );
}
