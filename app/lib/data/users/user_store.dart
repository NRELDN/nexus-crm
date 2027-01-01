// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;

import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../models/app_user.dart';

/// Users and the signed-in session, kept beside the CRM data in localStorage.
class UserStore {
  UserStore({this.usersKey = 'nexus_crm_users_v1', this.sessionKey = 'nexus_crm_session_v1'});

  final String usersKey;
  final String sessionKey;

  static String adminId = 'u-admin';

  /// Set by the API build at sign-in; null in the demo build, where users live
  /// in localStorage. When set, every read and write goes to the server and the
  /// local list is only a cache the widgets read synchronously.
  static ApiClient? api;
  static List<AppUser> _remote = <AppUser>[];

  static bool get isRemote => api != null;

  static void clearRemote() {
    api = null;
    _remote = <AppUser>[];
  }

  /// admin / manager / agent on the wire, admin / manager / sales in the app.
  static String _roleFromApi(String? role) =>
      role == 'admin' ? 'admin' : (role == 'manager' ? 'manager' : 'sales');

  static String _roleToApi(String role) =>
      role == 'admin' ? 'admin' : (role == 'manager' ? 'manager' : 'agent');

  /// The API row, in the shape the screens already understand.
  static AppUser fromApi(Map<String, dynamic> row) => AppUser(
        id: '${row['id']}',
        name: (row['name'] as String?) ?? '',
        username: (row['username'] as String?) ?? '',
        pin: '',
        role: _roleFromApi(row['role'] as String?),
        phone: (row['phone'] as String?) ?? '',
        email: (row['email'] as String?) ?? '',
        active: row['active'] as bool? ?? true,
        createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.now(),
        lastLoginAt: DateTime.tryParse(row['last_login_at'] as String? ?? ''),
        permissions: (row['permissions'] as List<dynamic>? ?? <dynamic>[])
            .map((dynamic e) => '$e')
            .toSet(),
      );

  /// Pulls the team from the server into the cache. No-op on the device build.
  Future<void> refresh() async {
    final ApiClient? client = api;
    if (client == null) return;
    final Map<String, dynamic> json = await client.get(Endpoints.users);
    _remote = (json['users'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => fromApi(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> createUser({
    required String name,
    required String username,
    required String email,
    required String phone,
    required String pin,
    required String role,
  }) async {
    final ApiClient? client = api;
    if (client != null) {
      await client.post(Endpoints.users, body: <String, Object>{
        'name': name,
        'username': username,
        'email': email,
        'phone': phone,
        'pin': pin,
        'role': _roleToApi(role),
      });
      await refresh();
      return;
    }
    save(<AppUser>[
      ...load(),
      AppUser(
        id: 'u${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        username: username,
        pin: pin,
        role: role,
        phone: phone,
        email: email,
        createdAt: DateTime.now(),
        createdBy: adminId,
      ),
    ]);
  }

  Future<void> editUser({
    required String id,
    required String name,
    required String username,
    required String email,
    required String phone,
    required String role,
  }) async {
    final ApiClient? client = api;
    if (client != null) {
      await client.patch(Endpoints.user(id), body: <String, Object>{
        'name': name,
        'username': username,
        'email': email,
        'phone': phone,
        'role': _roleToApi(role),
      });
      await refresh();
      return;
    }
    save(load()
        .map((AppUser u) => u.id == id
            ? u.copyWith(
                name: name,
                username: username,
                email: email,
                phone: phone,
                role: role,
              )
            : u)
        .toList());
  }

  Future<void> setPin({required String id, required String pin}) async {
    final ApiClient? client = api;
    if (client != null) {
      await client.patch(Endpoints.user(id), body: <String, Object>{'pin': pin});
      await refresh();
      return;
    }
    save(load().map((AppUser u) => u.id == id ? u.copyWith(pin: pin) : u).toList());
  }

  /// Replaces this user's permission set. The server validates every key and
  /// answers 422 for one it does not know, so a typo cannot widen a set.
  Future<void> setPermissions({required String id, required Set<String> permissions}) async {
    final ApiClient? client = api;
    if (client != null) {
      await client.patch(Endpoints.user(id), body: <String, Object>{
        'permissions': permissions.toList()..sort(),
      });
      await refresh();
      return;
    }
    save(load().map((AppUser u) => u.id == id ? u.copyWith(permissions: permissions) : u).toList());
  }

  Future<void> setActive({required String id, required bool active}) async {
    final ApiClient? client = api;
    if (client != null) {
      await client.patch(Endpoints.user(id), body: <String, Object>{'active': active});
      await refresh();
      return;
    }
    save(load().map((AppUser u) => u.id == id ? u.copyWith(active: active) : u).toList());
  }

  static List<AppUser> seed() {
    final DateTime now = DateTime.now();
    return <AppUser>[
      AppUser(
        id: adminId,
        name: 'نور الدين',
        username: 'nour',
        pin: '1234',
        role: 'admin',
        phone: '+20 115 187 3029',
        email: 'nour@nexus.eg',
        createdAt: now,
      ),
      AppUser(
        id: 'u-salma',
        name: 'سلمى منصور',
        username: 'salma',
        pin: '2222',
        role: 'sales',
        phone: '+20 100 771 4420',
        email: 'salma@nexus.eg',
        createdAt: now,
        createdBy: adminId,
      ),
      AppUser(
        id: 'u-karim',
        name: 'كريم عبد العال',
        username: 'karim',
        pin: '3333',
        role: 'sales',
        phone: '+20 122 908 1166',
        email: 'karim@nexus.eg',
        createdAt: now,
        createdBy: adminId,
      ),
    ];
  }

  List<AppUser> load() {
    if (isRemote) return _remote;
    try {
      final String? raw = html.window.localStorage[usersKey];
      if (raw == null || raw.isEmpty) {
        final List<AppUser> seeded = seed();
        save(seeded);
        return seeded;
      }
      final List<dynamic> rows = jsonDecode(raw) as List<dynamic>;
      final List<AppUser> users = rows
          .map((dynamic e) => AppUser.fromJson(e as Map<String, dynamic>))
          .toList();
      return users.isEmpty ? seed() : users;
    } catch (_) {
      return seed();
    }
  }

  void save(List<AppUser> users) {
    try {
      html.window.localStorage[usersKey] =
          jsonEncode(users.map((AppUser u) => u.toJson()).toList());
    } catch (_) {}
  }

  String? sessionUserId() {
    try {
      final String? id = html.window.localStorage[sessionKey];
      return (id == null || id.isEmpty) ? null : id;
    } catch (_) {
      return null;
    }
  }

  /// Record the sign-in on the user row, then remember the session.
  void touchLogin(String userId) {
    final List<AppUser> users = load();
    save(users
        .map((AppUser u) => u.id == userId ? u.copyWith(lastLoginAt: DateTime.now()) : u)
        .toList());
  }

  void setSession(String userId) {
    try {
      html.window.localStorage[sessionKey] = userId;
    } catch (_) {}
  }

  void clearSession() {
    try {
      html.window.localStorage.remove(sessionKey);
    } catch (_) {}
  }

  AppUser? byUsername(String username) {
    final String needle = username.trim().toLowerCase();
    for (final AppUser u in load()) {
      if (u.username.toLowerCase() == needle) return u;
    }
    return null;
  }

  AppUser? byId(String? id) {
    if (id == null) return null;
    for (final AppUser u in load()) {
      if (u.id == id) return u;
    }
    return null;
  }
}
