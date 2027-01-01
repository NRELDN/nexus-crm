import 'dart:html' as html;

import 'package:flutter/widgets.dart';

import 'strings.dart';

/// The two languages the app ships in. Arabic is the default and the language
/// the app is written in; English is a translation of the same screens.
enum AppLang { ar, en }

/// Remembers the chosen language per user, the same way the theme is kept.
class LangStore {
  static const String lastKey = 'nexus_crm_lang_v1';

  static String keyFor(String? userId) =>
      userId == null || userId.isEmpty ? lastKey : 'nexus_crm_lang_v1_$userId';

  static AppLang read(String? userId) {
    final String? param = Uri.base.queryParameters['lang'];
    if (param == 'en') return AppLang.en;
    if (param == 'ar') return AppLang.ar;
    try {
      final String? own = html.window.localStorage[keyFor(userId)];
      final String? last = html.window.localStorage[lastKey];
      final String? value = (own == null || own.isEmpty) ? last : own;
      return value == 'en' ? AppLang.en : AppLang.ar;
    } catch (_) {
      return AppLang.ar;
    }
  }

  static void write(String? userId, AppLang lang) {
    final String value = lang == AppLang.en ? 'en' : 'ar';
    try {
      html.window.localStorage[keyFor(userId)] = value;
      html.window.localStorage[lastKey] = value;
    } catch (_) {}
  }
}

/// The language the whole tree is drawing in. The app rebuilds when it changes,
/// so a switch in the top bar flips every screen at once.
final ValueNotifier<AppLang> appLang = ValueNotifier<AppLang>(AppLang.ar);

bool get isEnglish => appLang.value == AppLang.en;

TextDirection get appDirection =>
    isEnglish ? TextDirection.ltr : TextDirection.rtl;

/// Translate one of the app's Arabic strings. Anything not in the table stays
/// as it is, so a missing line shows Arabic rather than an empty box.
String tr(String ar) => isEnglish ? (enStrings[ar] ?? ar) : ar;
