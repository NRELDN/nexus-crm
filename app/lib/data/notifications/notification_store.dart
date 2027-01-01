// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;

import '../api/api_client.dart';
import '../api/endpoints.dart';

/// One in-app notification row. Mirrors a `notifications` table: who it is for,
/// what happened, which record it points at, when, and whether it was read.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.entity = '',
    this.entityId = '',
    this.read = false,
  });

  final String id;
  final String userId;
  final String kind;
  final String title;
  final String body;
  final DateTime at;
  final String entity;
  final String entityId;
  final bool read;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        userId: userId,
        kind: kind,
        title: title,
        body: body,
        at: at,
        entity: entity,
        entityId: entityId,
        read: read ?? this.read,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'user_id': userId,
        'kind': kind,
        'title': title,
        'body': body,
        'at': at.toIso8601String(),
        'entity': entity,
        'entity_id': entityId,
        'read': read,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'] as String,
        userId: json['user_id'] as String? ?? '',
        kind: json['kind'] as String? ?? '',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
        entity: json['entity'] as String? ?? '',
        entityId: json['entity_id'] as String? ?? '',
        read: json['read'] as bool? ?? false,
      );
}

/// The bell. Written to by the repository (so it fires wherever the action
/// happens), read by the header badge and the notifications sheet.
class NotificationStore {
  /// Set by the API build at sign-in; null in the demo build.
  static ApiClient? api;
  static List<AppNotification> _remote = <AppNotification>[];

  static bool get isRemote => api != null;

  static void clearRemote() {
    api = null;
    _remote = <AppNotification>[];
  }

  /// Pulls this user's bell rows from the server. No-op on the device build.
  Future<void> refresh() async {
    final ApiClient? client = api;
    if (client == null) return;
    final Map<String, dynamic> json = await client.get(Endpoints.notifications);
    _remote = (json['notifications'] as List<dynamic>? ?? <dynamic>[]).map((dynamic e) {
      final Map<String, dynamic> row = e as Map<String, dynamic>;
      return AppNotification(
        id: '${row['id']}',
        userId: '',
        kind: (row['kind'] as String?) ?? '',
        title: (row['title'] as String?) ?? '',
        body: (row['detail'] as String?) ?? '',
        at: DateTime.tryParse(row['at'] as String? ?? '') ?? DateTime.now(),
        entity: (row['entity'] as String?) ?? '',
        entityId: (row['entity_id'] as String?) ?? '',
        read: row['read'] as bool? ?? false,
      );
    }).toList();
  }

  /// Marks one row read on the server, then refreshes the cache.
  Future<void> markReadRemote(String id) async {
    final ApiClient? client = api;
    if (client == null) return;
    await client.patch(Endpoints.notification(id), body: <String, Object>{'read': true});
    await refresh();
  }

  NotificationStore({this.storageKey = 'nexus_crm_notifications_v1'});

  final String storageKey;

  List<AppNotification> load() {
    if (isRemote) return _remote;
    try {
      final String? raw = html.window.localStorage[storageKey];
      if (raw == null || raw.isEmpty) return <AppNotification>[];
      final List<dynamic> rows = jsonDecode(raw) as List<dynamic>;
      return rows
          .map((dynamic e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((AppNotification a, AppNotification b) => b.at.compareTo(a.at));
    } catch (_) {
      return <AppNotification>[];
    }
  }

  void save(List<AppNotification> rows) {
    try {
      final List<AppNotification> capped = rows.length > 120 ? rows.sublist(0, 120) : rows;
      html.window.localStorage[storageKey] =
          jsonEncode(capped.map((AppNotification n) => n.toJson()).toList());
    } catch (_) {}
  }

  List<AppNotification> forUser(String userId) => isRemote
      ? _remote
      : load().where((AppNotification n) => n.userId == userId).toList();

  int unreadFor(String userId) =>
      forUser(userId).where((AppNotification n) => !n.read).length;

  void add({
    required String userId,
    required String kind,
    required String title,
    required String body,
    String entity = '',
    String entityId = '',
  }) {
    if (userId.isEmpty) return;
    final List<AppNotification> rows = load();
    rows.insert(
      0,
      AppNotification(
        id: 'n${DateTime.now().microsecondsSinceEpoch}',
        userId: userId,
        kind: kind,
        title: title,
        body: body,
        at: DateTime.now(),
        entity: entity,
        entityId: entityId,
      ),
    );
    save(rows);
  }

  void markRead(String id) {
    save(load().map((AppNotification n) => n.id == id ? n.copyWith(read: true) : n).toList());
  }

  void markAllRead(String userId) {
    save(load().map((AppNotification n) => n.userId == userId ? n.copyWith(read: true) : n).toList());
  }
}
