import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/i18n/lang.dart';

/// Holds the tokens for one signed-in session. Web keeps the refresh token in
/// an HttpOnly cookie set by the PHP API and the access token here in memory;
/// mobile keeps both in the platform keystore. Both satisfy this.
class Session {
  String? access;
  String? refresh;

  bool get signedIn => access != null;

  void adopt(String accessToken, String? refreshToken) {
    access = accessToken;
    refresh = refreshToken;
  }

  void clear() {
    access = null;
    refresh = null;
  }
}

class ApiException implements Exception {
  ApiException(this.statusCode, this.code, this.message);

  final int statusCode;
  final String code;
  final String message;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Thin, boring HTTP layer: one place for the base URL, auth header, timeouts,
/// error mapping and a single silent refresh on 401. Every repository call goes
/// through it, so retry and security behaviour cannot drift per screen.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.session,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  /// Origin + `/api`, resolved from the page the app is served on.
  final String baseUrl;
  final Session session;
  final Duration timeout;
  final http.Client _client;

  String get _root => baseUrl.replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  /// Signs in and keeps the tokens on [session]. Throws [ApiException] with the
  /// server's Arabic message on failure.
  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final Map<String, dynamic> json =
        await _send('POST', '/v1/auth/login', body: <String, String>{'email': email, 'password': password}, allowRefresh: false);
    session.adopt(json['access_token'] as String, json['refresh_token'] as String?);
    return json;
  }

  Future<void> signOut() async {
    try {
      await _send('POST', '/v1/auth/logout', body: <String, String>{}, allowRefresh: false);
    } catch (_) {
      // Signing out locally matters more than the round trip succeeding.
    }
    session.clear();
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool allowRefresh = true,
  }) async {
    final Uri uri = Uri.parse('$_root$path').replace(queryParameters: query);
    final String? token = session.access;

    final Map<String, String> headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=utf-8',
      if (token != null) 'Authorization': 'Bearer $token',
      // Shared PHP hosts sometimes drop Authorization on the way to PHP; the
      // API accepts this header as the same thing.
      if (token != null) 'X-Auth-Token': token,
    };

    late http.Response response;
    try {
      final http.Request request = http.Request(method, uri)
        ..headers.addAll(headers)
        ..body = body == null ? '' : jsonEncode(body);
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } on TimeoutException {
      throw ApiException(0, 'timeout', tr('انتهت مهلة الاتصال بالسيرفر'));
    } on http.ClientException catch (error) {
      throw ApiException(0, 'network', error.message);
    }

    if (response.statusCode == 401 && allowRefresh && session.refresh != null) {
      if (await _refresh()) {
        return _send(method, path, query: query, body: body, allowRefresh: false);
      }
      session.clear();
    }

    final Map<String, dynamic> decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : (jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);

    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        decoded['code'] as String? ?? 'error',
        decoded['message'] as String? ?? tr('حصل خطأ غير متوقع'),
      );
    }
    return decoded;
  }

  Future<bool> _refresh() async {
    final String? token = session.refresh;
    if (token == null) return false;
    try {
      final http.Response res = await _client
          .post(
            Uri.parse('$_root/v1/auth/refresh'),
            headers: <String, String>{'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode(<String, String>{'refresh_token': token}),
          )
          .timeout(timeout);
      if (res.statusCode != 200) return false;
      final Map<String, dynamic> json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      session.adopt(json['access_token'] as String, json['refresh_token'] as String?);
      return true;
    } catch (_) {
      return false;
    }
  }
}
