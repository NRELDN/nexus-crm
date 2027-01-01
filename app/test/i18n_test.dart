import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_crm/core/i18n/strings.dart';
import 'package:nexus_crm/core/permissions/app_permissions.dart';
import 'package:nexus_crm/data/models/app_user.dart';
import 'package:nexus_crm/data/models/contact.dart';

void main() {
  test('Every tr(...) literal across lib/ exists in enStrings', () {
    final Directory libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);
    final RegExp trCall = RegExp(r"tr\(\s*'((?:\\'|[^'])+)'\s*\)");
    final List<String> missing = <String>[];
    for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('strings.dart')) continue;
      final String source = entity.readAsStringSync();
      for (final RegExpMatch match in trCall.allMatches(source)) {
        final String key = match.group(1)!.replaceAll(r"\'", "'");
        if (!enStrings.containsKey(key) || enStrings[key]!.trim().isEmpty) {
          missing.add('${entity.path}: $key');
        }
      }
    }
    expect(missing, isEmpty, reason: 'Missing English translations:\n${missing.join('\n')}');
  });

  test('Contact budgetLabel carries currency in both English and Arabic', () {
    final Contact unset = Contact(
      id: 'c0',
      name: 'أحمد فتحي',
      role: 'مشتري',
      company: 'بالم جاردنز',
      phone: '+20 100 000 0000',
      email: 'a@test.local',
      city: 'القاهرة الجديدة',
      stage: 'استفسار',
      score: 70,
      value: 3000000,
      lastTouch: DateTime(2027, 1, 1),
      tags: const <String>[],
    );
    expect(unset.budgetLabel(en: true), 'not set');
    expect(unset.budgetLabel(en: false), 'مش محدد');

    final Contact minOnly = unset.copyWith(budgetMin: 3500000);
    expect(minOnly.budgetLabel(en: true), 'from EGP 3.50M');
    expect(minOnly.budgetLabel(en: false), 'من 3.50 مليون ج.م');

    final Contact ranged = unset.copyWith(budgetMin: 3500000, budgetMax: 5250000);
    expect(ranged.budgetLabel(en: true), 'EGP 3.50M–5.25M');
    expect(ranged.budgetLabel(en: false), '3.50–5.25 مليون ج.م');
  });

  test('AppUser roleLabel returns bilingual labels', () {
    final DateTime now = DateTime(2027, 1, 1);
    final AppUser admin = AppUser(id: '1', name: 'نور', username: 'nour', pin: '', role: 'admin', createdAt: now);
    final AppUser manager = AppUser(id: '2', name: 'مدير', username: 'mgr', pin: '', role: 'manager', createdAt: now);
    final AppUser sales = AppUser(id: '3', name: 'سلمى', username: 'salma', pin: '', role: 'sales', createdAt: now);

    expect(admin.roleLabel(en: true), 'Admin');
    expect(admin.roleLabel(en: false), 'أدمن');
    expect(manager.roleLabel(en: true), 'Manager');
    expect(manager.roleLabel(en: false), 'مدير');
    expect(sales.roleLabel(en: true), 'Sales');
    expect(sales.roleLabel(en: false), 'سيلز');
  });

  test('All 19 permission keys and groups have English and Arabic labels', () {
    expect(AppPermissions.catalogue.length, 19);
    for (final PermissionDef def in AppPermissions.catalogue) {
      expect(def.ar.trim(), isNotEmpty);
      expect(def.en.trim(), isNotEmpty);
      expect(AppPermissions.label(def.key, en: true), def.en);
      expect(AppPermissions.label(def.key, en: false), def.ar);
    }
    for (final String group in AppPermissions.groupOrder) {
      expect(AppPermissions.groupLabel(group, en: true), isNotEmpty);
      expect(AppPermissions.groupLabel(group, en: false), isNotEmpty);
    }
  });
}
