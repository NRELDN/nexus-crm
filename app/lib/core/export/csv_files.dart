// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

import '../../data/models/contact.dart';
import '../i18n/lang.dart';

/// One CSV cell, quoted the way Excel expects.
String _cell(Object? value) {
  final String text = (value ?? '').toString().replaceAll('"', '""');
  return '"$text"';
}

/// The leads table as CSV. Excel on Windows needs the BOM to read Arabic.
String leadsCsv(List<Contact> contacts) {
  final StringBuffer out = StringBuffer()
    ..writeln(<String>[
      tr('الاسم'),
      tr('الهاتف'),
      tr('المدينة'),
      tr('الدور'),
      tr('المرحلة'),
      tr('القيمة'),
      tr('المسؤول'),
      tr('المصدر'),
      tr('الميزانية من'),
      tr('الميزانية إلى'),
      tr('المنطقة'),
      tr('المتابعة الجاية'),
      tr('الأولوية'),
    ].map(_cell).join(','));
  for (final Contact c in contacts) {
    out.writeln(<Object?>[
      c.name,
      c.phone,
      c.city,
      c.role,
      c.stage,
      c.value.toStringAsFixed(0),
      c.ownerId,
      c.source,
      c.budgetMin.toStringAsFixed(0),
      c.budgetMax.toStringAsFixed(0),
      c.area,
      c.nextFollowUp == null
          ? ''
          : c.nextFollowUp!.toIso8601String().split('T').first,
      c.priority,
    ].map(_cell).join(','));
  }
  return out.toString();
}

/// Hands the browser a file to download. No server round trip.
void downloadCsv(String filename, String csv) {
  // A leading BOM is what makes Excel on Windows read the Arabic correctly.
  final html.Blob blob = html.Blob(<Object>['\uFEFF$csv'], 'text/csv;charset=utf-8');
  final String url = html.Url.createObjectUrlFromBlob(blob);
  final html.AnchorElement link = html.AnchorElement(href: url)
    ..download = filename
    ..style.display = 'none';
  html.document.body?.children.add(link);
  link.click();
  link.remove();
  html.Url.revokeObjectUrl(url);
}

/// Opens the phone's dialer with the lead's number. On a desktop browser the
/// OS decides what a tel: link means; on a phone it dials.
void dialNumber(String phone) {
  final String digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.isEmpty) return;
  html.window.open('tel:$digits', '_self');
}

/// Lets the user pick a CSV file and returns its text, or null if they cancel.
Future<String?> pickCsvText() {
  final html.FileUploadInputElement input = html.FileUploadInputElement()
    ..accept = '.csv,text/csv'
    ..style.display = 'none';
  html.document.body?.children.add(input);
  final Completer<String?> done = Completer<String?>();
  input.onChange.listen((html.Event _) {
    final html.File? file = input.files?.isEmpty == false ? input.files!.first : null;
    if (file == null) {
      input.remove();
      if (!done.isCompleted) done.complete(null);
      return;
    }
    final html.FileReader reader = html.FileReader();
    reader.onLoadEnd.listen((html.Event _) {
      input.remove();
      if (!done.isCompleted) done.complete(reader.result as String?);
    });
    reader.onError.listen((html.Event _) {
      input.remove();
      if (!done.isCompleted) done.complete(null);
    });
    reader.readAsText(file, 'utf-8');
  });
  return done.future;
}

/// Reads the import file: one lead per line, columns in the order the export
/// writes them, and a header row is skipped when it looks like one.
List<Contact> parseLeadsCsv(String text, {String ownerId = ''}) {
  final List<Contact> rows = <Contact>[];
  final List<String> lines = text
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .where((String line) => line.trim().isNotEmpty)
      .toList();
  for (int i = 0; i < lines.length; i++) {
    final List<String> cells = _splitCsvLine(lines[i]);
    if (cells.isEmpty) continue;
    final String first = cells.first.trim();
    if (i == 0 && (first == 'الاسم' || first.toLowerCase() == 'name')) continue;
    final String name = first;
    if (name.isEmpty) continue;
    double money(int index) {
      if (cells.length <= index) return 0;
      return double.tryParse(cells[index].replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    }

    rows.add(Contact(
      id: 'c${DateTime.now().microsecondsSinceEpoch}$i',
      name: name,
      role: cells.length > 3 ? cells[3].trim() : tr('مشتري'),
      company: '',
      email: cells.length > 6 ? cells[6].trim() : '',
      city: cells.length > 2 ? cells[2].trim() : '',
      phone: cells.length > 1 ? cells[1].trim() : '',
      score: 50,
      tags: const <String>[],
      stage: cells.length > 4 && cells[4].trim().isNotEmpty ? cells[4].trim() : 'استفسار',
      value: money(5),
      ownerId: ownerId,
      source: cells.length > 7 ? cells[7].trim() : '',
      budgetMin: money(8),
      budgetMax: money(9),
      area: cells.length > 10 ? cells[10].trim() : '',
      priority: cells.length > 12 && cells[12].trim().isNotEmpty ? cells[12].trim() : 'متوسط',
      lastTouch: DateTime.now(),
    ));
  }
  return rows;
}

List<String> _splitCsvLine(String line) {
  final List<String> out = <String>[];
  final StringBuffer cell = StringBuffer();
  bool quoted = false;
  for (int i = 0; i < line.length; i++) {
    final String ch = line[i];
    if (quoted) {
      if (ch == '"') {
        if (i + 1 < line.length && line[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        cell.write(ch);
      }
    } else if (ch == '"') {
      quoted = true;
    } else if (ch == ',') {
      out.add(cell.toString());
      cell.clear();
    } else {
      cell.write(ch);
    }
  }
  out.add(cell.toString());
  return out;
}
