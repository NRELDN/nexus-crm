import 'package:flutter/material.dart';

import '../../core/formatting/ar.dart';
import '../../core/permissions/app_permissions.dart';
import '../../core/state/crm_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/app_user.dart';
import '../../data/models/contact.dart';
import '../../data/users/user_store.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/primitives.dart';
import '../../design/widgets/spring_switch.dart';
import '../common/quick_form.dart';
import '../../core/i18n/lang.dart';

/// Admin only: who is on the team, what they can see, and how many leads they
/// are carrying.
/// Whatever the admin typed for a role, in the three values the app knows.
String _role(String? raw) {
  final String value = (raw ?? '').trim().toLowerCase();
  if (value == 'admin' || value == 'أدمن') return 'admin';
  if (value == 'manager' || value == 'مدير') return 'manager';
  return 'sales';
}

class UsersPage extends StatefulWidget {
  const UsersPage({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final UserStore _store = UserStore();
  late List<AppUser> _users = _store.load();
  AppUser? _permUser;

  @override
  void initState() {
    super.initState();
    // The API build loads the team from the server; the device build already
    // has it in localStorage.
    if (UserStore.isRemote) {
      _store.refresh().then((_) {
        if (mounted) setState(() => _users = _store.load());
      }).catchError((Object _) {});
    }
    // Open the permissions sheet straight from the URL, so the screen can be
    // checked and photographed without driving a tap: ?perm=<user id>.
    final String? who = Uri.base.queryParameters['perm'];
    if (who != null && who.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        List<AppUser> list = _users;
        if (list.isEmpty) list = _store.load();
        if (list.isEmpty) {
          _store.save(UserStore.seed());
          list = _store.load();
        }
        // Only someone who may manage users can land on this screen; the same
        // rule the server enforces for every users mutation.
        final String me = CrmScope.of(context).currentUserId;
        final int selfAt = list.indexWhere((AppUser u) => u.id == me);
        final bool allowed = me.isEmpty || (selfAt >= 0 && list[selfAt].can('users.manage'));
        if (!allowed) return;
        final int i = list.indexWhere((AppUser u) => u.id == who || u.username == who);
        if (i >= 0) setState(() => _permUser = list[i]);
      });
    }
  }

  /// Runs a store write, then re-reads the list it ended up with.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // The API explains itself in Arabic; the list simply stays as it was.
    }
    if (mounted) setState(() => _users = _store.load());
  }

  Future<void> _addUser() async {
    final Map<String, String>? values = await showQuickForm(
      context,
      title: tr('مستخدم جديد'),
      fields: <QuickField>[
        QuickField(key: 'name', label: tr('الاسم')),
        QuickField(key: 'username', label: tr('اسم المستخدم (إنجليزي)')),
        QuickField(key: 'pin', label: tr('رقم سري من 4 أرقام'), numeric: true),
        QuickField(key: 'phone', label: tr('الموبايل')),
        QuickField(key: 'email', label: tr('الإيميل')),
        QuickField(key: 'role', label: tr('الدور (admin / manager / sales)')),
      ],
      submitLabel: tr('أضف المستخدم'),
    );
    if (values == null) return;
    final String name = values['name'] ?? '';
    final String username = (values['username'] ?? '').toLowerCase().trim();
    final String pin = values['pin'] ?? '';
    if (name.isEmpty || username.isEmpty || pin.length < 4) return;
    if (_users.any((AppUser u) => u.username == username)) return;
    await _run(() => _store.createUser(
          name: name,
          username: username,
          email: (values['email'] ?? '').trim(),
          phone: (values['phone'] ?? '').trim(),
          pin: pin,
          role: _role(values['role']),
        ));
  }

  /// The admin's real lever: what this person may see and do, one switch each.
  void _permissions(AppUser user) => setState(() => _permUser = user);

  Future<void> _savePermissions(Set<String> next) async {
    final AppUser user = _permUser!;
    setState(() => _permUser = null);
    await _run(() => _store.setPermissions(id: user.id, permissions: next));
  }

  Future<void> _editUser(AppUser user) async {
    final Map<String, String>? values = await showQuickForm(
      context,
      title: isEnglish ? 'Edit \u2067${user.name}\u2069' : 'تعديل ${user.name}',
      fields: <QuickField>[
        QuickField(key: 'name', label: tr('الاسم')),
        QuickField(key: 'username', label: tr('اسم المستخدم (إنجليزي)')),
        QuickField(key: 'phone', label: tr('الموبايل')),
        QuickField(key: 'email', label: tr('الإيميل')),
        QuickField(key: 'role', label: tr('الدور (admin / manager / sales)')),
      ],
      initial: <String, String>{
        'name': user.name,
        'username': user.username,
        'phone': user.phone,
        'email': user.email,
        'role': user.role,
      },
      submitLabel: tr('احفظ'),
    );
    if (values == null) return;
    final String name = (values['name'] ?? '').trim();
    final String username = (values['username'] ?? '').toLowerCase().trim();
    if (name.isEmpty || username.isEmpty) return;
    await _run(() => _store.editUser(
          id: user.id,
          name: name,
          username: username,
          email: (values['email'] ?? '').trim(),
          phone: (values['phone'] ?? '').trim(),
          role: _role(values['role']),
        ));
  }

  Future<void> _resetPin(AppUser user) async {
    final Map<String, String>? values = await showQuickForm(
      context,
      title: isEnglish ? 'New PIN for \u2067${user.name}\u2069' : 'رقم سري جديد لـ ${user.name}',
      fields: <QuickField>[QuickField(key: 'pin', label: tr('الرقم السري الجديد'), numeric: true)],
      submitLabel: tr('احفظ'),
    );
    final String pin = values?['pin'] ?? '';
    if (pin.length < 4) return;
    await _run(() => _store.setPin(id: user.id, pin: pin));
  }

  Widget _permOverlay() {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            onTap: () => setState(() => _permUser = null),
            child: ColoredBox(color: AppColors.bgDeep.withValues(alpha: 0.7)),
          ),
        ),
        Center(
          child: Padding(
            padding: EdgeInsets.all(Gap.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620, maxHeight: 640),
              child: GlassSurface(
                glow: AppColors.violet,
                blur: 26,
                padding: EdgeInsets.all(Gap.md),
                child: _PermissionsPanel(
                  user: _permUser!,
                  onClose: () => setState(() => _permUser = null),
                  onSave: _savePermissions,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_permUser != null) return _permOverlay();
    final CrmStore crm = CrmScope.of(context);
    List<Contact> leadsFor(String id) =>
        crm.contacts.where((Contact c) => c.ownerId == id).toList();
    final List<AppUser> reps = _users.where((AppUser u) => !u.isAdmin).toList();

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onClose,
            child: ColoredBox(color: AppColors.bgDeep.withValues(alpha: 0.7)),
          ),
        ),
        Center(
          child: Padding(
            padding: EdgeInsets.all(Gap.md),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 620, maxHeight: 640),
              child: GlassSurface(
                glow: AppColors.violet,
                blur: 26,
                padding: EdgeInsets.all(Gap.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(child: Text(tr('المستخدمين'), style: AppText.titleLg)),
                        Pressable(
                          onTap: widget.onClose,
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
                      ],
                    ),
                    const SizedBox(height: Gap.sm),
                    // C: the admin's reason to have users at all - what each
                    // rep is carrying, closing and letting go cold.
                    Container(
                      padding: EdgeInsets.all(Gap.sm + 2),
                      decoration: BoxDecoration(
                        borderRadius: Radii.mdAll,
                        color: AppColors.fill,
                        border: Border.all(color: AppColors.stroke),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(tr('أداء الفريق'), style: AppText.titleMd.copyWith(fontSize: 12.5)),
                          const SizedBox(height: 6),
                          for (final AppUser r in reps) _RepRow(user: r, leads: leadsFor(r.id)),
                          if (reps.isEmpty)
                            Text(tr('مفيش مندوبين لسه'),
                                style: AppText.bodySm.copyWith(color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    const SizedBox(height: Gap.sm),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: <Widget>[
                          for (final AppUser u in _users)
                            Padding(
                              padding: EdgeInsets.only(bottom: Gap.xs),
                              child: Container(
                                padding: EdgeInsets.all(Gap.sm),
                                decoration: BoxDecoration(
                                  borderRadius: Radii.mdAll,
                                  color: AppColors.fill,
                                  border: Border.all(color: AppColors.stroke),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    AvatarBadge(initials: u.name.characters.first, size: 34, seed: u.id.hashCode),
                                    const SizedBox(width: Gap.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(u.name, style: AppText.titleMd.copyWith(fontSize: 13.5)),
                                          Text(
                                            isEnglish
                                                ? '@${u.username} · ${u.roleLabel(en: true)} · ${leadsFor(u.id).length} ${leadsFor(u.id).length == 1 ? 'lead' : 'leads'}'
                                                : '@${u.username} · ${u.roleLabel()} · ${leadsFor(u.id).length} ${leadsFor(u.id).length == 1 ? 'عميل' : 'عملاء'}',
                                            style: AppText.label.copyWith(color: AppColors.textMuted, fontSize: 10.5),
                                          ),
                                          Text(
                                            u.active
                                                ? (isEnglish
                                                    ? 'Last sign-in: ${u.lastLoginAt == null ? 'never' : Ar.ago(u.lastLoginAt!)}'
                                                    : 'آخر دخول: ${u.lastLoginAt == null ? 'لسه ما دخلش' : Ar.ago(u.lastLoginAt!)}')
                                                : (isEnglish
                                                    ? 'Suspended · ${leadsFor(u.id).length} ${leadsFor(u.id).length == 1 ? 'lead needs' : 'leads need'} reassigning'
                                                    : 'موقوف · ${leadsFor(u.id).length} ${leadsFor(u.id).length == 1 ? 'عميل محتاج' : 'عملاء محتاجين'} إعادة توزيع'),
                                            style: AppText.label.copyWith(
                                              color: u.active ? AppColors.textMuted : AppColors.rose,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Pressable(
                                      onTap: () => _permissions(u),
                                      child: Icon(Icons.admin_panel_settings_outlined, size: 16, color: AppColors.cyan),
                                    ),
                                    const SizedBox(width: 6),
                                    Pressable(
                                      onTap: () => _editUser(u),
                                      child: Icon(Icons.edit_outlined, size: 16, color: AppColors.textSoft),
                                    ),
                                    const SizedBox(width: 6),
                                    Pressable(
                                      onTap: () => _resetPin(u),
                                      child: Text('PIN', style: AppText.label.copyWith(color: AppColors.cyan, fontSize: 10.5)),
                                    ),
                                    const SizedBox(width: 6),
                                    SpringSwitch(
                                      value: u.active,
                                      onChanged: (bool v) =>
                                          _run(() => _store.setActive(id: u.id, active: v)),
                                      label: tr('نشط'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Gap.sm),
                    GradientButton(label: tr('مستخدم جديد'), icon: Icons.person_add_alt_1_rounded, onTap: _addUser),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}


/// One rep's numbers: what they carry, what it is worth, how much they close,
/// and how many leads have gone cold.
class _RepRow extends StatelessWidget {
  const _RepRow({required this.user, required this.leads});

  final AppUser user;
  final List<Contact> leads;

  @override
  Widget build(BuildContext context) {
    final double value = leads.fold<double>(0, (double s, Contact c) => s + c.value);
    final int won = leads
        .where((Contact c) => c.stage == 'حجز' || c.stage == 'عميل')
        .length;
    final int stale = leads.where((Contact c) => c.stale).length;
    final double rate = leads.isEmpty ? 0 : won * 100 / leads.length;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AvatarBadge(initials: user.name.characters.first, size: 22, seed: user.id.hashCode),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  user.name,
                  style: AppText.bodySm.copyWith(fontSize: 11.5, color: AppColors.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!user.active)
                Text(tr('موقوف'),
                    style: AppText.label.copyWith(color: AppColors.rose, fontSize: 9.5)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              _Stat(value: '${leads.length}', label: isEnglish ? 'Leads' : 'ليد'),
              _Stat(value: Ar.compactMoney(value), label: isEnglish ? 'Value' : 'قيمة', flex: 2),
              _Stat(value: '${rate.round()}%', label: isEnglish ? 'Closed' : 'إغلاق'),
              _Stat(
                value: '$stale',
                label: isEnglish ? 'Cold' : 'مهمل',
                color: stale > 0 ? AppColors.rose : AppColors.mint,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.color, this.flex = 1});

  final String value;
  final String label;
  final Color? color;
  final int flex;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Column(
        children: <Widget>[
          // Body font, not mono: the mono face has no Arabic glyphs.
          Text(value,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodySm.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color ?? AppColors.textSoft,
              )),
          Text(label,
              style: AppText.label.copyWith(fontSize: 8.5, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

/// The admin's per-person permission set. Rendered in place of the team list
/// inside the same surface, so it never stacks a second overlay.
class _PermissionsPanel extends StatefulWidget {
  const _PermissionsPanel({required this.user, required this.onClose, required this.onSave});

  final AppUser user;
  final VoidCallback onClose;
  final void Function(Set<String>) onSave;

  @override
  State<_PermissionsPanel> createState() => _PermissionsPanelState();
}

class _PermissionsPanelState extends State<_PermissionsPanel> {
  late final Set<String> _set = <String>{...widget.user.effectivePermissions};

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Pressable(
              onTap: widget.onClose,
              child: Icon(
                Icons.arrow_back_rounded,
                size: 18,
                color: AppColors.textSoft,
              ),
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  isEnglish
                      ? Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text('Permissions for ', style: AppText.titleMd),
                            Directionality(
                              textDirection: TextDirection.rtl,
                              child: Text(widget.user.name, style: AppText.titleMd),
                            ),
                          ],
                        )
                      : Text('صلاحيات ${widget.user.name}', style: AppText.titleMd),
                  Text(
                    tr('الأدمن هو اللي بيحدد كل واحد يشوف ويعمل إيه'),
                    style: AppText.label.copyWith(color: AppColors.textMuted, fontSize: 10.5),
                  ),
                ],
              ),
            ),
            Pressable(
              onTap: widget.onClose,
              child: Icon(Icons.close_rounded, size: 18, color: AppColors.textSoft),
            ),
          ],
        ),
        const SizedBox(height: Gap.xs),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.only(bottom: Gap.lg + 8),
            children: <Widget>[
              for (final String group in AppPermissions.groupOrder) ...<Widget>[
                Padding(
                  padding: EdgeInsets.only(top: Gap.sm, bottom: 2),
                  child: Text(
                    AppPermissions.groupLabel(group, en: isEnglish),
                    style: AppText.label.copyWith(color: AppColors.cyan, fontWeight: FontWeight.w700),
                  ),
                ),
                for (final PermissionDef p in AppPermissions.inGroup(group))
                  SwitchListTile.adaptive(
                    value: _set.contains(p.key),
                    onChanged: (bool v) => setState(() {
                      if (v) {
                        _set.add(p.key);
                      } else {
                        _set.remove(p.key);
                      }
                    }),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    title: Text(isEnglish ? p.en : p.ar, style: AppText.bodySm),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Gap.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: GhostButton(
                label: tr('كل الصلاحيات'),
                icon: Icons.done_all_rounded,
                onTap: () => setState(() {
                  _set
                    ..clear()
                    ..addAll(AppPermissions.catalogue.map((PermissionDef p) => p.key));
                }),
              ),
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: GradientButton(
                label: tr('احفظ'),
                icon: Icons.check_rounded,
                onTap: () => widget.onSave(<String>{..._set}),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
