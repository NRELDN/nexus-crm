// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

/// Remembers the chosen mode in the same localStorage the CRM uses.
///
/// One key per user, so نور and سلمى each get their own, plus a `last` key the
/// login screen reads before anyone is signed in. Nothing is written until the
/// user actually flips the switch, so a first run follows the phone's setting.
class ThemeStore {
  static const String lastKey = 'nexus_crm_theme_v1';

  static String keyFor(String? userId) =>
      userId == null || userId.isEmpty ? lastKey : 'nexus_crm_theme_v1_$userId';

  static String? _read(String key) {
    try {
      final String? value = html.window.localStorage[key];
      return (value == null || value.isEmpty) ? null : value;
    } catch (_) {
      return null;
    }
  }

  /// True when light mode should be on for this user.
  static bool read(String? userId) {
    final String? own = _read(keyFor(userId));
    final String? last = _read(lastKey);
    final String? value = own ?? last;
    if (value == 'light') return true;
    if (value == 'dark') return false;
    return systemIsLight();
  }

  static bool systemIsLight() {
    try {
      return html.window.matchMedia('(prefers-color-scheme: light)').matches;
    } catch (_) {
      return false;
    }
  }

  static void write(String? userId, bool light) {
    final String value = light ? 'light' : 'dark';
    try {
      html.window.localStorage[keyFor(userId)] = value;
      html.window.localStorage[lastKey] = value;
    } catch (_) {}
  }
}
