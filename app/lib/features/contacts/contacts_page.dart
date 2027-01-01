import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatting/ar.dart';
import '../../core/insight/insight_engine.dart';
import '../../data/users/user_store.dart';
import '../../core/export/csv_files.dart';
import '../../core/state/crm_store.dart';
import '../common/add_actions.dart';
import '../common/quick_form.dart';
import '../common/undo.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/app_user.dart';
import '../../data/models/contact.dart';
import '../../data/repositories/local_crm_repository.dart';
import '../../data/models/crm_snapshot.dart';
import '../../design/widgets/animated_counter.dart';
import '../../design/widgets/charts.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/page_transitions.dart';
import '../../design/widgets/primitives.dart';
import '../../design/widgets/tilt_3d.dart';
import '../../core/i18n/lang.dart';

/// Contacts with a master/detail split on wide screens and a sheet on phones.
class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key, this.query = ''});

  final String query;

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  late final TextEditingController _search = TextEditingController(text: widget.query);
  String _stage = 'الكل';
  String? _selectedId;

  static const List<String> _filters = <String>['الكل', 'استفسار', 'معاينة', 'تفاوض', 'حجز', 'عميل'];

  @override
  void didUpdateWidget(covariant ContactsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != oldWidget.query && widget.query != _search.text) {
      _search.text = widget.query;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Contact> _visible(List<Contact> contacts) {
    final String query = _search.text.trim().toLowerCase();
    return contacts.where((Contact c) {
      final bool matchesStage = _stage == 'الكل' || c.stage == _stage;
      final bool matchesQuery = query.isEmpty ||
          c.name.toLowerCase().contains(query) ||
          c.company.toLowerCase().contains(query) ||
          c.city.toLowerCase().contains(query) ||
          c.role.toLowerCase().contains(query);
      return matchesStage && matchesQuery;
    }).toList()
      ..sort((Contact a, Contact b) => b.lastTouch.compareTo(a.lastTouch));
  }

  void _select(Contact contact, bool wide) {
    if (wide) {
      setState(() => _selectedId = contact.id);
    } else {
      // Phone: a modal that can always be dismissed - tap outside, Escape, or
      // the X in its header. Deleting closes it first, so the undo toast lands
      // on the list screen above everything and stays tappable.
      final BuildContext pageContext = context;
      final CrmStore store = CrmScope.of(context);
      showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: tr('إغلاق'),
        barrierColor: AppColors.bgDeep.withValues(alpha: 0.74),
        transitionDuration: Duration(milliseconds: 240),
        pageBuilder: (BuildContext ctx, Animation<double> a, Animation<double> b) {
          return CallbackShortcuts(
            bindings: <ShortcutActivator, VoidCallback>{
              const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(ctx).maybePop(),
            },
            child: Focus(
              autofocus: true,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(Gap.md),
                  child: SingleChildScrollView(
                    child: ContactDetailCard(
                      contact: contact,
                      compact: true,
                      onClose: () => Navigator.of(ctx).maybePop(),
                      onDelete: () async {
                        await store.deleteContact(contact.id);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (!pageContext.mounted) return;
                        showUndoToast(
                          pageContext,
                          message: isEnglish ? 'Deleted "\u2067${contact.name}\u2069"' : 'اتحذف "${contact.name}"',
                          onUndo: () => store.undoDelete(),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        transitionBuilder: (BuildContext ctx, Animation<double> a, Animation<double> b, Widget child) {
          final CurvedAnimation curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(begin: Offset(0, 0.05), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final CrmStore store = CrmScope.of(context);
    final List<Contact> contacts = _visible(store.contacts);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 1120;
        final bool compact = constraints.maxWidth < Breaks.phone;
        final Contact selected = store.contacts.firstWhere(
          (Contact c) => c.id == _selectedId,
          orElse: () => contacts.isEmpty ? store.contacts.first : contacts.first,
        );

        final Widget list = _ContactList(
          contacts: contacts,
          total: store.contacts.length,
          query: _search,
          filters: _filters,
          stage: _stage,
          onStage: (String value) => setState(() => _stage = value),
          onQuery: (_) => setState(() {}),
          selectedId: wide ? selected.id : null,
          onSelect: (Contact contact) => _select(contact, wide),
          compact: compact,
        );

        return Padding(
          padding: EdgeInsets.fromLTRB(compact ? Gap.md : Gap.lg, Gap.xs, compact ? Gap.md : Gap.lg, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              StaggeredEntrance(index: 0, child: _ContactsHeader(total: store.contacts.length, compact: compact)),
              const SizedBox(height: Gap.md),
              Expanded(
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 6, child: list),
                          const SizedBox(width: Gap.md),
                          Expanded(
                            flex: 4,
                            child: SingleChildScrollView(
                              padding: EdgeInsets.only(bottom: 176),
                              child: ContactDetailCard(contact: selected),
                            ),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.only(bottom: 176),
                        child: list,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ContactsHeader extends StatelessWidget {
  const _ContactsHeader({required this.total, required this.compact});

  final int total;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(tr('العملاء'), style: AppText.displayLg),
              const SizedBox(height: 3),
              Text(
                isEnglish
                    ? '$total ${total == 1 ? 'lead' : 'leads'} · buyers, sellers and renters'
                    : '$total ${tr('عميل · مشترين وبائعين ومستأجرين')}',
                style: AppText.bodyMd,
              ),
            ],
          ),
        ),
        if (!compact) ...<Widget>[
          GhostButton(
            label: tr('استيراد'),
            icon: Icons.upload_file_rounded,
            onTap: () => _importLeads(context),
          ),
          const SizedBox(width: Gap.sm),
          GradientButton(label: tr('عميل جديد'), icon: Icons.person_add_alt_1_rounded, onTap: () => addContactFlow(context)),
        ],
      ],
    );
  }
}

class _ContactList extends StatelessWidget {
  const _ContactList({
    required this.contacts,
    required this.total,
    required this.query,
    required this.filters,
    required this.stage,
    required this.onStage,
    required this.onQuery,
    required this.selectedId,
    required this.onSelect,
    required this.compact,
  });

  final List<Contact> contacts;
  final int total;
  final TextEditingController query;
  final List<String> filters;
  final String stage;
  final ValueChanged<String> onStage;
  final ValueChanged<String> onQuery;
  final String? selectedId;
  final ValueChanged<Contact> onSelect;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: GlassTextField(
                hint: tr('ابحث بالاسم أو الشركة أو المدينة'),
                controller: query,
                onChanged: onQuery,
              ),
            ),
            const SizedBox(width: Gap.sm),
            GlassSurface(
              radius: Radii.pill,
              blur: 12,
              padding: EdgeInsets.all(11),
              child: Icon(Icons.tune_rounded, size: 17, color: AppColors.textSoft),
            ),
          ],
        ),
        const SizedBox(height: Gap.sm + 2),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              const SizedBox(width: Gap.xs),
              ...filters.map((String filter) {
              final bool active = filter == stage;
              return Padding(
                padding: EdgeInsetsDirectional.only(end: 6),
                child: Pressable(
                  onTap: () => onStage(filter),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: Radii.pillAll,
                      gradient: active
                          ? LinearGradient(
                              colors: <Color>[AppColors.cyan, AppColors.violet],
                            )
                          : null,
                      color: active ? null : AppColors.glass.withValues(alpha: 0.5),
                      border: Border.all(
                        color: active ? Colors.transparent : AppColors.stroke,
                      ),
                    ),
                    child: Text(
                      tr(filter),
                      style: AppText.label.copyWith(
                        fontSize: 12,
                        color: active ? AppColors.onAccent : AppColors.textSoft,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
              }),
              const SizedBox(width: Gap.md),
            ],
          ),
        ),
        const SizedBox(height: Gap.sm + 2),
        GlassSurface(
          padding: EdgeInsets.symmetric(horizontal: Gap.sm, vertical: Gap.xs),
          fillOpacity: 0.45,
          child: Column(
            children: <Widget>[
              if (contacts.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Text(tr('مفيش نتايج مطابقة'), style: AppText.bodyMd),
                ),
              ...contacts.map(
                (Contact contact) => _ContactRow(
                  contact: contact,
                  selected: contact.id == selectedId,
                  onTap: () => onSelect(contact),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactRow extends StatefulWidget {
  const _ContactRow({required this.contact, required this.selected, required this.onTap});

  final Contact contact;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ContactRow> createState() => _ContactRowState();
}

class _ContactRowState extends State<_ContactRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final Contact contact = widget.contact;
    final Color stageColor = _stageColor(contact.stage);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          margin: EdgeInsets.symmetric(vertical: 2),
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: Radii.mdAll,
            color: widget.selected
                ? AppColors.cyan.withValues(alpha: 0.10)
                : _hover
                    ? AppColors.fill
                    : Colors.transparent,
            border: Border.all(
              color: widget.selected ? AppColors.cyan.withValues(alpha: 0.35) : Colors.transparent,
            ),
          ),
          child: Row(
            children: <Widget>[
              AvatarBadge(initials: contact.initials, size: 40, seed: contact.name.hashCode),
              const SizedBox(width: Gap.sm + 2),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(contact.name, style: AppText.titleMd.copyWith(fontSize: 14), maxLines: 1),
                    const SizedBox(height: 2),
                    Text(
                      '${contact.role} · ${contact.company}',
                      style: AppText.bodySm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (MediaQuery.sizeOf(context).width >= 900) ...<Widget>[
                Expanded(
                  flex: 3,
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.place_outlined, size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 3),
                      Text(tr(contact.city), style: AppText.bodySm),
                    ],
                  ),
                ),
              ],
              StatusPill(label: tr(contact.stage), color: stageColor, dense: true),
              const SizedBox(width: Gap.sm),
              if (MediaQuery.sizeOf(context).width >= 1000) ...<Widget>[
                SizedBox(
                  width: 92,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        Ar.compactMoney(contact.value),
                        style: AppText.titleMd.copyWith(fontSize: 12.5),
                        maxLines: 1,
                      ),
                      Text(Ar.ago(contact.lastTouch), style: AppText.bodySm.copyWith(fontSize: 10)),
                    ],
                  ),
                ),
              ],
              if (contact.ownerId.isEmpty)
                Container(
                  margin: EdgeInsetsDirectional.only(end: 6),
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: Radii.pillAll,
                    color: AppColors.rose.withValues(alpha: 0.16),
                  ),
                  child: Text(tr('غير مسند'), style: AppText.label.copyWith(fontSize: 9, color: AppColors.rose)),
                ),
              const SizedBox(width: 4),
              Icon(
                isEnglish ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _stageColor(String stage) => switch (stage) {
        'استفسار' => AppColors.cyan,
        'معاينة' => AppColors.violet,
        'تفاوض' => AppColors.amber,
        'حجز' => AppColors.mint,
        'عميل' => AppColors.mint,
        _ => AppColors.textMuted,
      };
}

class ContactDetailCard extends StatelessWidget {
  const ContactDetailCard({
    super.key,
    required this.contact,
    this.compact = false,
    this.onDelete,
    this.onClose,
  });

  final Contact contact;
  final bool compact;
  final VoidCallback? onDelete;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final CrmStore store = CrmScope.of(context);
    final CrmSnapshot? snap = store.snapshot;
    // Follow the store, not the snapshot captured when the sheet opened: a
    // stage move or a reassignment must show here at once.
    Contact contact = this.contact;
    for (final Contact c in store.contacts) {
      if (c.id == this.contact.id) contact = c;
    }
    final ContactInsight? insight = snap == null ? null : InsightEngine.contacts(snap)[contact.id];

    return Tilt3D(
      maxTilt: 0.03,
      child: GlassSurface(
        padding: EdgeInsets.all(Gap.lg - 4),
        glow: AppColors.violet,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (onClose != null)
              Align(
                alignment: AlignmentDirectional.topStart,
                child: Pressable(
                  onTap: onClose,
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.fill,
                      border: Border.all(color: AppColors.strokeStrong),
                    ),
                    child: Icon(Icons.close_rounded, size: 17, color: AppColors.textSoft),
                  ),
                ),
              ),
            Row(
              children: <Widget>[
                AvatarBadge(initials: contact.initials, size: 54, seed: contact.name.hashCode),
                const SizedBox(width: Gap.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(contact.name, style: AppText.titleLg.copyWith(fontSize: 17)),
                      const SizedBox(height: 2),
                      Text(contact.role, style: AppText.bodySm),
                      Text(contact.company, style: AppText.bodySm.copyWith(color: AppColors.cyan)),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ProgressRing(
                      value: contact.score / 100,
                      size: 52,
                      thickness: 5,
                      child: AnimatedCounter(
                        value: contact.score.toDouble(),
                        style: AppText.monoSm.copyWith(color: AppColors.text, fontSize: 11),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr('جاهزية الليد'),
                      style: AppText.label.copyWith(color: AppColors.textMuted, fontSize: 8.5),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: Gap.md),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: contact.tags
                  .map((String tag) => StatusPill(label: tag, color: AppColors.textSoft, dense: true))
                  .toList(),
            ),
            const SizedBox(height: Gap.md),
            _InfoRow(icon: Icons.call_outlined, label: Ar.ltr(contact.phone)),
            _InfoRow(icon: Icons.alternate_email_rounded, label: contact.email),
            _InfoRow(icon: Icons.place_outlined, label: tr(contact.city)),
            _InfoRow(
              icon: Icons.schedule_rounded,
              label: isEnglish
                  ? '${tr('آخر تواصل')}: ${Ar.ago(contact.lastTouch)}'
                  : '${tr('آخر تواصل')} ${Ar.ago(contact.lastTouch)}',
            ),
            _InfoRow(
              icon: Icons.campaign_outlined,
              label: isEnglish
                  ? '${tr('المصدر')}: ${contact.source.isEmpty ? tr('مش محدد') : tr(contact.source)}'
                  : 'المصدر: ${contact.source.isEmpty ? 'مش محدد' : contact.source}',
            ),
            _InfoRow(
              icon: Icons.payments_outlined,
              label: '${tr('الميزانية')}: ${contact.budgetLabel(en: isEnglish)}',
            ),
            _InfoRow(
              icon: Icons.map_outlined,
              label: isEnglish
                  ? '${tr('المنطقة')}: ${contact.area.isEmpty ? tr('مش محددة') : tr(contact.area)}'
                  : 'المنطقة: ${contact.area.isEmpty ? tr('مش محددة') : contact.area}',
            ),
            _InfoRow(
              icon: Icons.flag_outlined,
              label: '${tr('الأولوية')}: ${_priorityLabel(contact.priority)}',
            ),
            _InfoRow(
              icon: Icons.event_available_outlined,
              label: contact.nextFollowUp == null
                  ? '${tr('المتابعة الجاية')}: ${tr('مش محددة')}'
                  : isEnglish
                      ? '${tr('المتابعة الجاية')}: ${Ar.shortDate(contact.nextFollowUp!)}'
                      : 'المتابعة الجاية: ${Ar.shortDate(contact.nextFollowUp!)}',
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                spacing: Gap.md,
                runSpacing: Gap.xs,
                children: <Widget>[
                  Pressable(
                    onTap: () => _editLead(context, contact),
                    child: Text(
                      tr('تعديل بيانات الليد'),
                      style: AppText.label.copyWith(color: AppColors.cyan, fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Pressable(
                    onTap: () => addTaskFlow(context, leadName: contact.name),
                    child: Text(
                      tr('تذكير متابعة'),
                      style: AppText.label.copyWith(color: AppColors.mint, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.md),
            Container(
              padding: EdgeInsets.all(Gap.sm + 2),
              decoration: BoxDecoration(
                color: AppColors.fill,
                borderRadius: Radii.mdAll,
                border: Border.all(color: AppColors.stroke),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(tr('قيمة الوحدة'), style: AppText.bodySm),
                  const SizedBox(height: 3),
                  AnimatedCounter(
                    value: contact.value,
                    format: (double v) => Ar.money(v),
                    style: AppText.metricLg.copyWith(fontSize: 19),
                  ),
                  const SizedBox(height: 6),
                  Text('${tr('المرحلة الحالية')}: ${tr(contact.stage)}', style: AppText.bodySm),
                  const SizedBox(height: 8),
                  _StageRow(contact: contact),
                  const SizedBox(height: 8),
                  _OwnerRow(contact: contact),
                  if (insight != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        borderRadius: Radii.pillAll,
                        color: (insight.warmth >= 60
                                ? AppColors.mint
                                : insight.warmth >= 40
                                    ? AppColors.amber
                                    : AppColors.rose)
                            .withValues(alpha: 0.16),
                      ),
                      child: Text(
                        '${tr('تفاعل')} ${insight.warmth}%',
                        style: AppText.label.copyWith(fontSize: 10, color: AppColors.textSoft),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      insight.nextAction,
                      style: AppText.bodySm.copyWith(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Gap.md),
            _LeadTimeline(contactId: contact.id),
            const SizedBox(height: Gap.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: GradientButton(
                    label: tr('اتصال'),
                    icon: Icons.call_rounded,
                    onTap: () => dialNumber(contact.phone),
                  ),
                ),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: GhostButton(
                    label: tr('حذف'),
                    icon: Icons.delete_outline_rounded,
                    onTap: onDelete ?? () => _deleteContact(context, contact),
                  ),
                ),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: GhostButton(
                    label: tr('ملاحظة'),
                    icon: Icons.edit_note_rounded,
                    onTap: () => _addNote(context, contact),
                  ),
                ),
              ],
            ),
            if (!compact) ...<Widget>[
              const SizedBox(height: Gap.md),
              Text(tr('ملاحظات'), style: AppText.label),
              const SizedBox(height: 6),
              Text(
                tr('مهتم بشقة 2 غرف في بالم جاردنز. طلب معاينة يوم السبت الساعة 12، ومحتاج تفاصيل التمويل العقاري والقسط الشهري قبل ما يحجز.'),
                style: AppText.bodyMd,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 15, color: AppColors.textMuted),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Text(label, style: AppText.bodyMd, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}


Future<void> _addNote(BuildContext context, Contact contact) async {
  final CrmStore store = CrmScope.of(context);
  final Map<String, String>? values = await showQuickForm(
    context,
    title: isEnglish ? 'Note on \u2067${contact.name}\u2069' : 'ملاحظة على ${contact.name}',
    fields: <QuickField>[QuickField(key: 'note', label: tr('الملاحظة'))],
    submitLabel: tr('احفظ الملاحظة'),
  );
  final String note = values?['note'] ?? '';
  if (note.isEmpty) return;
  await store.logNote(contact.id, note);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        isEnglish ? 'Note saved on \u2067${contact.name}\u2069' : 'اتحفظت ملاحظة على ${contact.name}',
        style: AppText.bodyMd,
      ),
      backgroundColor: AppColors.glassHigh,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Reads a CSV the export wrote (name, phone, city, role, ...) and adds each
/// row as a lead. Columns beyond the first three are kept when the repository
/// takes them; the door here is the same addContact the form uses.
Future<void> _importLeads(BuildContext context) async {
  final CrmStore store = CrmScope.of(context);
  final String? text = await pickCsvText();
  if (text == null) return;
  final List<Contact> rows = parseLeadsCsv(text);
  int added = 0;
  for (final Contact row in rows) {
    await store.addContact(name: row.name, city: row.city, phone: row.phone);
    added++;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        added == 0
            ? tr('الملف مفيهوش صفوف')
            : (isEnglish
                ? 'Imported $added ${added == 1 ? 'lead' : 'leads'}'
                : 'تم استيراد $added عميل'),
        style: AppText.bodyMd,
      ),
      backgroundColor: AppColors.glassHigh,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Future<void> _deleteContact(BuildContext context, Contact contact) async {
  final CrmStore store = CrmScope.of(context);
  await store.deleteContact(contact.id);
  if (!context.mounted) return;
  showUndoToast(
    context,
    message: isEnglish ? 'Deleted "\u2067${contact.name}\u2069"' : 'اتحذف "${contact.name}"',
    onUndo: () => store.undoDelete(),
  );
}

/// Who owns this lead. Admins can hand it to anyone on the team; everyone else
/// just sees the name.
class _OwnerRow extends StatelessWidget {
  const _OwnerRow({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final UserStore store = UserStore();
    final List<AppUser> users = store.load();
    final AppUser? me = store.byId(store.sessionUserId());
    final bool admin = me?.isAdmin ?? true;
    final AppUser? owner = store.byId(contact.ownerId);
    final CrmStore crm = CrmScope.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.badge_outlined, size: 13, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Expanded(
              child: MixedText(
                owner == null
                    ? (isEnglish ? 'Owner: unassigned' : 'مسؤول المتابعة: غير مسند')
                    : (isEnglish ? 'Owner: \u2067${owner.name}\u2069' : 'مسؤول المتابعة: ${owner.name}'),
                style: AppText.bodySm.copyWith(
                  fontSize: 11,
                  color: owner == null ? AppColors.rose : AppColors.textSoft,
                ),
              ),
            ),
          ],
        ),
        if (admin) ...<Widget>[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final AppUser u in users.where((AppUser u) => u.active))
                Pressable(
                  onTap: () => crm.assignContact(contact.id, u.id),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: Radii.pillAll,
                      color: contact.ownerId == u.id
                          ? AppColors.cyan.withValues(alpha: 0.18)
                          : AppColors.fill,
                      border: Border.all(
                        color: contact.ownerId == u.id ? AppColors.cyan.withValues(alpha: 0.6) : AppColors.stroke,
                      ),
                    ),
                    child: Text(
                      u.name.split(' ').first,
                      style: AppText.label.copyWith(fontSize: 10, color: AppColors.textSoft),
                    ),
                  ),
                ),
              Pressable(
                onTap: () => crm.assignContact(contact.id, ''),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: Radii.pillAll,
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: Text(tr('بدون'), style: AppText.label.copyWith(fontSize: 10, color: AppColors.textMuted)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}


/// Who did what to this lead, newest first, read from the activities collection.
class _LeadTimeline extends StatelessWidget {
  const _LeadTimeline({required this.contactId});

  final String contactId;

  static const Map<String, IconData> _kindIcons = <String, IconData>{
    'contact.create': Icons.person_add_alt_1_rounded,
    'contact.note': Icons.sticky_note_2_outlined,
    'contact.assign': Icons.swap_horiz_rounded,
    'contact.stage': Icons.trending_up_rounded,
    'contact.update': Icons.edit_rounded,
    'contact.delete': Icons.delete_outline_rounded,
  };

  static String _stageName(String raw) {
    final String key = switch (raw.trim().toLowerCase()) {
      'q' => 'استفسار',
      'p' => 'معاينة',
      'n' => 'تفاوض',
      'c' => 'حجز',
      'w' => 'تم البيع',
      _ => raw.trim(),
    };
    return tr(key);
  }

  String _label(ActivityRecord a) {
    final UserStore users = UserStore();
    // The API build sends the actor's name with the event; the device build
    // resolves it from the local user list.
    final String rawWho = a.whoName.isNotEmpty ? a.whoName : (users.byId(a.userId)?.name ?? tr('مستخدم'));
    final String who = isEnglish ? '\u2067$rawWho\u2069' : rawWho;
    switch (a.kind) {
      case 'contact.note':
        return isEnglish
            ? '$who added a note: \u2067${a.detail}\u2069'
            : 'أضاف $who ملاحظة: ${a.detail}';
      case 'contact.assign':
        final String rawTo = (a.detail.isEmpty || a.detail == '0')
            ? tr('بدون مسؤول')
            : (users.byId(a.detail)?.name ?? tr('مستخدم'));
        final String to = isEnglish ? '\u2067$rawTo\u2069' : rawTo;
        return isEnglish ? '$who assigned the lead to $to' : '$who أسند الليد إلى $to';
      case 'contact.stage':
        final List<String> parts = a.detail.split('|');
        final String to = _stageName(parts.isEmpty ? '' : parts.first);
        final String from = _stageName(parts.length > 1 ? parts[1] : '');
        return isEnglish
            ? '$who moved the stage from $from to $to'
            : '$who نقل المرحلة من $from إلى $to';
      case 'contact.create':
        return isEnglish ? '$who created the lead' : '$who أنشأ الليد';
      default:
        return isEnglish ? '$who updated the lead' : '$who حدّث بيانات الليد';
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<ActivityRecord> rows = CrmScope.of(context).timelineFor(contactId);
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.all(Gap.sm + 2),
      decoration: BoxDecoration(
        borderRadius: Radii.mdAll,
        color: AppColors.fill,
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.history_rounded, size: 15, color: AppColors.textSoft),
              const SizedBox(width: 6),
              Text(tr('سجل الليد'), style: AppText.titleMd.copyWith(fontSize: 12.5)),
              const Spacer(),
              Text(
                isEnglish
                    ? '${rows.length} ${rows.length == 1 ? 'event' : 'events'}'
                    : '${rows.length} حدث',
                style: AppText.label.copyWith(color: AppColors.textMuted, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final ActivityRecord a in rows.take(8))
            Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    _kindIcons[a.kind] ?? Icons.circle_outlined,
                    size: 14,
                    color: AppColors.cyan.withValues(alpha: 0.9),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: MixedText(
                      _label(a),
                      style: AppText.bodySm.copyWith(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(Ar.ago(a.at),
                      style: AppText.label.copyWith(color: AppColors.textMuted, fontSize: 9.5)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _priorityLabel(String raw) => switch (raw.trim().toLowerCase()) {
      'low' || 'منخفض' || 'منخفضة' => tr('منخفض'),
      'normal' || 'medium' || 'متوسط' => tr('متوسط'),
      'high' || 'عالي' || 'عالية' => tr('عالي'),
      'critical' || 'عاجل' || 'عاجلة' => tr('عاجلة'),
      _ => tr(raw),
    };

/// Edit the sales fields the lead card now carries.
Future<void> _editLead(BuildContext context, Contact contact) async {
  final Map<String, String>? values = await showQuickForm(
    context,
    title: isEnglish ? 'Details for \u2067${contact.name}\u2069' : 'بيانات ${contact.name}',
    fields: <QuickField>[
      QuickField(key: 'source', label: tr('المصدر (فيسبوك/واتساب/توصية/موقع/مكالمة)')),
      QuickField(key: 'budget_min', label: tr('أقل ميزانية بالجنيه'), numeric: true),
      QuickField(key: 'budget_max', label: tr('أعلى ميزانية بالجنيه'), numeric: true),
      QuickField(key: 'area', label: tr('المنطقة المفضلة')),
      QuickField(key: 'priority', label: tr('الأولوية (عالي/متوسط/منخفض)')),
      QuickField(key: 'follow_up', label: tr('متابعة في (سنة-شهر-يوم)')),
    ],
    initial: <String, String>{
      'source': contact.source,
      'budget_min': contact.budgetMin > 0 ? contact.budgetMin.toStringAsFixed(0) : '',
      'budget_max': contact.budgetMax > 0 ? contact.budgetMax.toStringAsFixed(0) : '',
      'area': contact.area,
      'priority': _priorityLabel(contact.priority),
      'follow_up': contact.nextFollowUp == null
          ? ''
          : '${contact.nextFollowUp!.year}-${contact.nextFollowUp!.month}-${contact.nextFollowUp!.day}',
    },
    submitLabel: tr('احفظ'),
  );
  if (values == null || !context.mounted) return;
  await CrmScope.of(context).updateContact(
    contactId: contact.id,
    source: (values['source'] ?? '').trim(),
    budgetMin: double.tryParse(values['budget_min'] ?? '') ?? 0,
    budgetMax: double.tryParse(values['budget_max'] ?? '') ?? 0,
    area: (values['area'] ?? '').trim(),
    priority: (values['priority'] ?? '').trim().isEmpty ? tr('متوسط') : values['priority']!.trim(),
    nextFollowUp: DateTime.tryParse(values['follow_up'] ?? ''),
  );
}


/// Move a lead between stages. Every tap is written to the activity log with
/// who did it and when, which is what the timeline reads.
class _StageRow extends StatelessWidget {
  const _StageRow({required this.contact});

  final Contact contact;

  static const List<String> stages = <String>['استفسار', 'معاينة', 'تفاوض', 'حجز', 'عميل'];

  @override
  Widget build(BuildContext context) {
    final CrmStore store = CrmScope.of(context);
    return SizedBox(
      height: 30,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: stages.length,
        separatorBuilder: (BuildContext c, int i) => const SizedBox(width: 6),
        itemBuilder: (BuildContext context, int i) {
          final String stage = stages[i];
          final bool active = contact.stage == stage;
          return Pressable(
            onTap: active ? null : () => store.updateContact(contactId: contact.id, stage: stage),
            child: Container(
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                borderRadius: Radii.pillAll,
                color: active ? AppColors.cyan.withValues(alpha: 0.18) : AppColors.fill,
                border: Border.all(
                  color: active ? AppColors.cyan.withValues(alpha: 0.6) : AppColors.stroke,
                ),
              ),
              child: Text(
                tr(stage),
                style: AppText.label.copyWith(
                  fontSize: 10.5,
                  color: active ? AppColors.cyan : AppColors.textSoft,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
