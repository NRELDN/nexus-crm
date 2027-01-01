import 'dart:math' as math;

import '../../data/models/contact.dart';
import '../../data/models/crm_snapshot.dart';
import '../../data/models/deal.dart';
import '../../data/models/task_item.dart';
import '../formatting/ar.dart';
import '../i18n/lang.dart';

/// Everything here is computed from the CRM's own records: stage age, value,
/// probability, activity recency and task load. No external model, no claims
/// beyond what the data supports. The UI labels it "تحليل بياناتك".
class DealInsight {
  const DealInsight({
    required this.dealId,
    required this.health,
    required this.healthLabel,
    required this.predictedClose,
    required this.nextAction,
    required this.flags,
  });

  final String dealId;

  /// 0-100. Higher is healthier.
  final int health;
  final String healthLabel;
  final DateTime predictedClose;
  final String nextAction;
  final List<String> flags;

  bool get atRisk => health < 45;
}

class ContactInsight {
  const ContactInsight({required this.contactId, required this.warmth, required this.nextAction});

  final String contactId;

  /// 0-100. Drops as the last touch gets older.
  final int warmth;
  final String nextAction;

  bool get cooling => warmth < 40;
}

class Briefing {
  const Briefing({
    required this.headline,
    required this.lines,
    required this.attention,
    required this.tone,
  });

  final String headline;
  final List<String> lines;

  /// How many items need a human today.
  final int attention;

  /// 0 calm, 1 busy, 2 urgent. Drives the card's accent colour.
  final int tone;
}

class InsightEngine {
  const InsightEngine._();

  static String _actionForStage(String stageId) => switch (stageId) {
        'q' => tr('اتصل النهاردة وحدد احتياج الوحدة والميزانية قبل أي عرض'),
        'p' => tr('أكد ميعاد المعاينة وابعت ملف الوحدة والخريطة قبل الزيارة'),
        'n' => tr('ابعت عرض مكتوب بالسعر وخطة السداد وأقفل نقطة الخصم'),
        'c' => tr('تابع توقيع العقد واستلام المقدم قبل نهاية الأسبوع'),
        'w' => tr('اطلب ترشيح من العميل بعد التسليم وسجّل نشاط المتابعة'),
        _ => tr('راجع الوحدة وحدد الخطوة الجاية'),
      };

  static Map<String, DealInsight> deals(CrmSnapshot snapshot, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    final Map<String, DealInsight> out = <String, DealInsight>{};
    for (final Deal deal in snapshot.deals) {
      final List<String> flags = <String>[];
      int score = 38 + (deal.probability * 0.34).round();

      // Stage age: every day past two weeks in one column costs health.
      final int stale = deal.daysInStage - 14;
      if (stale > 0) {
        score -= math.min(28, stale * 2);
        final int stageDays = deal.daysInStage;
        flags.add(isEnglish
            ? 'Stalled $stageDays ${stageDays == 1 ? 'day' : 'days'} in the same stage'
            : 'واقفة ${Ar.count(stageDays, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يوم')} في نفس المرحلة');
      } else if (deal.daysInStage <= 3) {
        score += 6;
      }

      // Value weight: a big unit that is stuck matters more, and we say so.
      if (deal.value >= 5000000 && deal.daysInStage > 10) {
        score -= 6;
        flags.add(tr('قيمة عالية ومحتاجة متابعة'));
      }

      // Close date already gone.
      if (deal.expectedClose.isBefore(today) && deal.stageId != 'w') {
        score -= 12;
        flags.add(tr('ميعاد الإغلاق المتوقع عدّى'));
      }

      if (deal.stageId == 'w') {
        score = 100;
        flags.clear();
      }

      final int health = score.clamp(0, 100);
      final String label = health >= 75
          ? tr('قوية')
          : health >= 55
              ? tr('مستقرة')
              : health >= 40
                  ? tr('محتاجة دفعة')
                  : tr('في خطر');

      // Predicted close: the promised date, pushed by how long it has been
      // sitting still. Simple, explainable, and always from the record.
      int slip = 0;
      if (deal.daysInStage > 14) slip = (deal.daysInStage - 14) * 2;
      if (health < 45) slip += 10;
      final DateTime predicted = deal.expectedClose.add(Duration(days: slip));

      out[deal.id] = DealInsight(
        dealId: deal.id,
        health: health,
        healthLabel: label,
        predictedClose: predicted,
        nextAction: _actionForStage(deal.stageId),
        flags: flags,
      );
    }
    return out;
  }

  static Map<String, ContactInsight> contacts(CrmSnapshot snapshot, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    final Map<String, ContactInsight> out = <String, ContactInsight>{};
    for (final Contact c in snapshot.contacts) {
      final int days = today.difference(c.lastTouch).inDays;
      int warmth = 100 - (days * 4) - (c.score < 60 ? 8 : 0);
      if (days <= 1) warmth += 8;
      warmth = warmth.clamp(0, 100);

      final String action = days >= 14
          ? (isEnglish
              ? 'No contact for $days ${days == 1 ? 'day' : 'days'} - start with a short call'
              : 'مفيش تواصل من ${Ar.count(days, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يوم')}، ابدأ بمكالمة قصيرة')
          : c.stage == 'استفسار'
              ? tr('ابعت له ٣ وحدات مناسبة وسعر كل واحدة')
              : c.stage == 'حجز'
                  ? tr('تابع أوراق الحجز والتمويل')
                  : tr('أكد المعاينة وابعت ملخص الوحدة');

      out[c.id] = ContactInsight(contactId: c.id, warmth: warmth, nextAction: action);
    }
    return out;
  }

  static Briefing briefing(CrmSnapshot snapshot, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    final Map<String, DealInsight> dealMap = deals(snapshot, now: today);
    final Map<String, ContactInsight> contactMap = contacts(snapshot, now: today);

    final List<String> lines = <String>[];
    int attention = 0;

    final List<Deal> risky = snapshot.deals
        .where((Deal d) => d.stageId != 'w' && (dealMap[d.id]?.atRisk ?? false))
        .toList()
      ..sort((Deal a, Deal b) => b.value.compareTo(a.value));
    if (risky.isNotEmpty) {
      attention += risky.length;
      lines.add(isEnglish
          ? '${risky.length} ${risky.length == 1 ? 'unit' : 'units'} at risk - top one \u2067${risky.first.title}\u2069 at ${_money(risky.first.value)}'
          : '${Ar.count(risky.length, one: 'وحدة واحدة في خطر', two: 'وحدتين في خطر', few: 'وحدات في خطر', many: 'وحدة في خطر')} — أهمها ${risky.first.title} بـ ${_money(risky.first.value)}');
    }

    final List<Deal> closing = snapshot.deals
        .where((Deal d) => d.stageId == 'c' || d.stageId == 'n')
        .toList()
      ..sort((Deal a, Deal b) => a.expectedClose.compareTo(b.expectedClose));
    if (closing.isNotEmpty) {
      final int days = closing.first.expectedClose.difference(today).inDays;
      lines.add(days <= 0
          ? (isEnglish
              ? '\u2067${closing.first.title}\u2069 was due to close - review it today'
              : '${closing.first.title} كان المفروض تقفل — راجعها النهاردة')
          : (isEnglish
              ? '\u2067${closing.first.title}\u2069 closes in $days ${days == 1 ? 'day' : 'days'} at ${_money(closing.first.value)}'
              : '${closing.first.title} بيفتح خلال ${Ar.count(days, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يوم')} بـ ${_money(closing.first.value)}'));
    }

    final List<TaskItem> overdue = snapshot.tasks.where((TaskItem t) => t.overdue).toList();
    if (overdue.isNotEmpty) {
      attention += overdue.length;
      lines.add(isEnglish
          ? '${overdue.length} overdue ${overdue.length == 1 ? 'task' : 'tasks'} - first is "\u2067${overdue.first.title}\u2069"'
          : '${Ar.count(overdue.length, one: 'مهمة واحدة متأخرة', two: 'مهمتين متأخرتين', few: 'مهام متأخرة', many: 'مهمة متأخرة')} — أولها "${overdue.first.title}"');
    }

    final List<Contact> cold = snapshot.contacts
        .where((Contact c) => contactMap[c.id]?.cooling ?? false)
        .toList();
    if (cold.isNotEmpty) {
      attention += cold.length;
      lines.add(isEnglish
          ? '${cold.length} cold ${cold.length == 1 ? 'lead needs' : 'leads need'} a call, starting with \u2067${cold.first.name}\u2069'
          : '${Ar.count(cold.length, one: 'عميل واحد بارد', two: 'عميلين باردين', few: 'عملاء باردين', many: 'عميل بارد')} محتاج مكالمة، منهم ${cold.first.name}');
    }

    if (lines.isEmpty) {
      lines.add(tr('كل حاجة تحت السيطرة النهاردة — مفيش وحدات واقفة ولا مهام متأخرة'));
    }

    // The count in the headline is the number of lines the card actually
    // shows, so the badge can never disagree with the list under it.
    final List<String> shown = lines.take(3).toList();
    final int tone = attention >= 6 ? 2 : (attention >= 2 ? 1 : 0);
    final String headline = shown.isEmpty
        ? tr('يوم هادي')
        : (isEnglish
            ? '${shown.length} ${shown.length == 1 ? 'thing needs' : 'things need'} you today'
            : Ar.count(shown.length,
                one: 'حاجة واحدة محتاجة منك النهاردة',
                two: 'حاجتين محتاجين منك النهاردة',
                few: 'حاجات محتاجة منك النهاردة',
                many: 'حاجة محتاجة منك النهاردة'));

    return Briefing(headline: headline, lines: shown, attention: shown.length, tone: tone);
  }

  static String _money(double value) {
    if (isEnglish) {
      if (value >= 1000000) return 'EGP ${(value / 1000000).toStringAsFixed(1)}M';
      if (value >= 1000) return 'EGP ${(value / 1000).round()}K';
      return 'EGP ${value.round()}';
    }
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)} مليون ج.م';
    if (value >= 1000) return '${(value / 1000).round()} ألف ج.م';
    return '${value.round()} ج.م';
  }
}

/// Turns an Arabic or English query into real filters.
/// "وحدات فوق 5 مليون في الشيخ زايد" or "units above 5M in Sheikh Zayed"
/// becomes minValue 5000000 + city الشيخ زايد. Unknown words fall back to text.
class QueryFilter {
  const QueryFilter({this.text = '', this.minValue, this.maxValue, this.city, this.stage});

  final String text;
  final double? minValue;
  final double? maxValue;
  final String? city;
  final String? stage;

  bool get isEmpty => text.isEmpty && minValue == null && maxValue == null && city == null && stage == null;

  bool matchesDeal(Deal deal, PipelineStage? stage) {
    if (minValue != null && deal.value < minValue!) return false;
    if (maxValue != null && deal.value > maxValue!) return false;
    if (city != null && !deal.company.contains(city!) && !deal.title.contains(city!)) return false;
    if (this.stage != null && stage != null && !stage.name.contains(this.stage!)) return false;
    if (text.isEmpty) return true;
    final String haystack = '${deal.title} ${deal.company} ${deal.contactName} ${deal.owner} ${deal.note}'.toLowerCase();
    return haystack.contains(text.toLowerCase());
  }

  bool matchesContact(Contact contact) {
    if (minValue != null && contact.value < minValue!) return false;
    if (maxValue != null && contact.value > maxValue!) return false;
    if (city != null && !contact.city.contains(city!)) return false;
    if (stage != null && !contact.stage.contains(stage!)) return false;
    if (text.isEmpty) return true;
    final String haystack =
        '${contact.name} ${contact.company} ${contact.city} ${contact.role} ${contact.tags.join(' ')}'.toLowerCase();
    return haystack.contains(text.toLowerCase());
  }
}

abstract final class ArabicQuery {
  static const Map<String, String> _cityAliases = <String, String>{
    'القاهرة الجديدة': 'القاهرة الجديدة',
    'new cairo': 'القاهرة الجديدة',
    'التجمع الخامس': 'التجمع الخامس',
    'fifth settlement': 'التجمع الخامس',
    '5th settlement': 'التجمع الخامس',
    'الشيخ زايد': 'الشيخ زايد',
    'sheikh zayed': 'الشيخ زايد',
    'zayed': 'الشيخ زايد',
    'المعادي': 'المعادي',
    'maadi': 'المعادي',
    'مدينة نصر': 'مدينة نصر',
    'nasr city': 'مدينة نصر',
    'السادس من أكتوبر': 'السادس من أكتوبر',
    '6th of october': 'السادس من أكتوبر',
    '6 october': 'السادس من أكتوبر',
    'وسط البلد': 'وسط البلد',
    'downtown': 'وسط البلد',
    'الجيزة': 'الجيزة',
    'giza': 'الجيزة',
    'العاصمة الإدارية': 'العاصمة الإدارية',
    'new administrative capital': 'العاصمة الإدارية',
    'administrative capital': 'العاصمة الإدارية',
    'new capital': 'العاصمة الإدارية',
  };

  static const Map<String, String> _stageAliases = <String, String>{
    'استفسار': 'استفسار',
    'enquiry': 'استفسار',
    'inquiry': 'استفسار',
    'معاينة': 'معاينة',
    'viewing': 'معاينة',
    'تفاوض': 'تفاوض',
    'negotiation': 'تفاوض',
    'حجوزات': 'حجز',
    'حجز': 'حجز',
    'reservations': 'حجز',
    'reservation': 'حجز',
    'تم البيع': 'تم البيع',
    'sold': 'تم البيع',
  };

  static QueryFilter parse(String raw) {
    String text = raw.trim();
    if (text.isEmpty) return const QueryFilter();

    double? minValue;
    double? maxValue;
    String? city;
    String? stage;

    final String lower = text.toLowerCase();
    for (final MapEntry<String, String> entry in _cityAliases.entries) {
      final int idx = lower.indexOf(entry.key);
      if (idx != -1) {
        city = entry.value;
        text = text.replaceRange(idx, idx + entry.key.length, ' ');
        break;
      }
    }

    final String lowerAfterCity = text.toLowerCase();
    for (final MapEntry<String, String> entry in _stageAliases.entries) {
      final int idx = lowerAfterCity.indexOf(entry.key);
      if (idx != -1) {
        stage = entry.value;
        text = text.replaceRange(idx, idx + entry.key.length, ' ');
        break;
      }
    }

    final RegExp above = RegExp(
      r'(?:فوق|أكتر من|اكتر من|أكبر من|اكبر من|above|over|more than|greater than|>)\s*([\d.,]+)\s*(مليون|ألف|الف|millions?|thousands?|k|m)?',
      caseSensitive: false,
    );
    final RegExp below = RegExp(
      r'(?:تحت|أقل من|اقل من|أرخص من|ارخص من|under|below|less than|<)\s*([\d.,]+)\s*(مليون|ألف|الف|millions?|thousands?|k|m)?',
      caseSensitive: false,
    );

    double? amount(RegExpMatch? m) {
      if (m == null) return null;
      final double? base = double.tryParse(m.group(1)!.replaceAll(',', ''));
      if (base == null) return null;
      final String unit = (m.group(2) ?? '').toLowerCase();
      if (unit == 'مليون' || unit.startsWith('m')) return base * 1000000;
      if (unit == 'ألف' || unit == 'الف' || unit.startsWith('thousand') || unit == 'k') return base * 1000;
      return base;
    }

    final RegExpMatch? aboveMatch = above.firstMatch(text);
    final RegExpMatch? belowMatch = below.firstMatch(text);
    minValue = amount(aboveMatch);
    maxValue = amount(belowMatch);
    if (aboveMatch != null) text = text.replaceFirst(aboveMatch.group(0)!, ' ');
    if (belowMatch != null) text = text.replaceFirst(belowMatch.group(0)!, ' ');

    text = text
        .replaceAll(RegExp(r'(?:وحدات|شقق|عقارات|صفقات|عملاء|مشترين|في|عن|اللي|التي)\s*'), ' ')
        .replaceAll(
          RegExp(
            r'\b(?:units?|flats?|apartments?|properties|property|deals?|leads?|clients?|buyers?|in|at|for|with|the)\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return QueryFilter(
      text: text.length <= 1 ? '' : text,
      minValue: minValue,
      maxValue: maxValue,
      city: city,
      stage: stage,
    );
  }
}
