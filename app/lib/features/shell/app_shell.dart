import 'package:flutter/material.dart';

import '../../core/formatting/ar.dart';
import '../../core/state/crm_store.dart';
import '../../core/i18n/lang.dart';
import '../../data/models/app_user.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../design/widgets/animated_counter.dart';
import '../../design/widgets/glass_surface.dart';
import '../command/command_palette.dart';
import '../notifications/notifications_sheet.dart';
import '../../data/notifications/notification_store.dart';
import '../common/add_actions.dart';
import '../../design/widgets/page_transitions.dart';
import '../../design/widgets/primitives.dart';
import '../../design/widgets/spring_switch.dart';
import '../../design/widgets/stable_nav_bar.dart';
import '../contacts/contacts_page.dart';
import '../dashboard/dashboard_page.dart';
import '../pipeline/pipeline_page.dart';
import '../tasks/tasks_page.dart';

/// The frame every screen lives in: brand bar on top, navigation that never
/// moves, and one place that owns which tab is showing.
/// Lets any page ask the shell to switch tabs, so no control is decorative.
class ShellNav extends InheritedWidget {
  const ShellNav({super.key, required this.goTo, required super.child});

  final void Function(int index) goTo;

  static ShellNav? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellNav>();

  @override
  bool updateShouldNotify(ShellNav oldWidget) => false;
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.initialIndex = 0,
    this.user,
    this.onSignOut,
    this.onOpenUsers,
    this.light = false,
    this.onToggleTheme,
    this.lang = AppLang.ar,
    this.onToggleLang,
    this.onOpenNotifications,
  });

  final int initialIndex;
  final AppUser? user;
  final VoidCallback? onSignOut;
  final VoidCallback? onOpenUsers;
  final bool light;
  final VoidCallback? onToggleTheme;
  final AppLang lang;
  final VoidCallback? onToggleLang;
  final VoidCallback? onOpenNotifications;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index = widget.initialIndex;
  String _query = '';
  bool _live = true;

  Future<void> _openNotifications() async {
    await showNotificationsSheet(context, widget.user);
    if (mounted) setState(() {});
  }

  /// The tabs this account is allowed to see. The admin's permission set is the
  /// only thing that decides it, so taking a permission away removes the tab
  /// instead of showing a screen that answers 403.
  // Rebuilt on every frame: the labels follow the language switch.
  List<_TabDef> get _tabs => _tabsFor(widget.user);

  List<_TabDef> _tabsFor(AppUser? user) {
    final List<_TabDef> tabs = <_TabDef>[];
    if (user?.can('dashboard.view') ?? true) {
      tabs.add(_TabDef(
        key: 'dashboard',
        icon: Icons.space_dashboard_outlined,
        activeIcon: Icons.space_dashboard_rounded,
        label: tr('الرئيسية'),
        build: () => DashboardPage(userName: (user?.name ?? '').split(' ').first),
      ));
    }
    if (user?.can('pipeline.view') ?? true) {
      tabs.add(_TabDef(
        key: 'pipeline',
        icon: Icons.view_kanban_outlined,
        activeIcon: Icons.view_kanban_rounded,
        label: tr('المسار'),
        build: () => PipelinePage(),
      ));
    }
    tabs.add(_TabDef(
      key: 'contacts',
      icon: Icons.people_alt_outlined,
      activeIcon: Icons.people_alt_rounded,
      label: tr('العملاء'),
      build: () => ContactsPage(query: _query),
    ));
    tabs.add(_TabDef(
      key: 'tasks',
      icon: Icons.checklist_outlined,
      activeIcon: Icons.checklist_rounded,
      label: tr('المهام'),
      build: () => TasksPage(),
    ));
    return tabs;
  }

  List<NavDestination> get _destinations => _tabs
      .map((_TabDef t) => NavDestination(icon: t.icon, activeIcon: t.activeIcon, label: t.label))
      .toList();

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  void _search(String value) {
    setState(() {
      _query = value;
      if (value.isNotEmpty) {
        final int i = _tabs.indexWhere((_TabDef t) => t.key == 'contacts');
        if (i >= 0) _index = i;
      }
    });
  }

  Widget _page() {
    if (_tabs.isEmpty) return const SizedBox.shrink();
    final int i = _index.clamp(0, _tabs.length - 1);
    return _tabs[i].build();
  }

  /// The action button only exists when this account may actually create the
  /// thing it creates.
  String? get _fabPermission {
    if (_tabs.isEmpty) return null;
    final int i = _index.clamp(0, _tabs.length - 1);
    return switch (_tabs[i].key) {
      'contacts' => 'leads.create',
      'tasks' => 'tasks.create',
      _ => 'units.manage',
    };
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool wide = width >= Breaks.rail;
    final bool tablet = width >= Breaks.phone;

    final Widget body = ShellNav(
      goTo: _select,
      child: SafeArea(
      child: Row(
        children: <Widget>[
          if (wide) ...<Widget>[
            _Rail(store: CrmScope.of(context), destinations: _destinations, index: _index, onSelected: _select),
            VerticalDivider(width: 1, color: AppColors.stroke),
          ],
          Expanded(
            child: Column(
              children: <Widget>[
                _TopBar(
                  user: widget.user,
                  onSignOut: widget.onSignOut,
                  onOpenUsers: widget.onOpenUsers,
                  query: _query,
                  onSearch: _search,
                  live: _live,
                  onLiveChanged: (bool value) => setState(() => _live = value),
                  compact: !tablet,
                  light: widget.light,
                  onToggleTheme: widget.onToggleTheme,
                  lang: widget.lang,
                  onToggleLang: widget.onToggleLang,
                  onOpenNotifications: _openNotifications,
                ),
                Expanded(
                  child: TabSwitcher(index: _index, child: _page()),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );

    if (wide) return body;

    return Stack(
      children: <Widget>[
        body,
        // Primary action, thumb height, above the floating nav. The header
        // button is hidden on phones, so this is the only way in at 390px.
        if (widget.user?.can(_fabPermission ?? '') ?? true)
          Positioned.directional(
            textDirection: appDirection,
            end: 16,
            bottom: 92,
            child: SafeArea(
              top: false,
              child: Pressable(
                onTap: () => switch (_fabPermission) {
                  'leads.create' => addContactFlow(context),
                  'tasks.create' => addTaskFlow(context),
                  _ => addUnitFlow(context),
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                  decoration: BoxDecoration(
                    borderRadius: Radii.pillAll,
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: <Color>[AppColors.cyan, AppColors.violet],
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(color: AppColors.cyan.withValues(alpha: 0.38), blurRadius: 26, spreadRadius: -4, offset: Offset(0, 10)),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.add_rounded, size: 19, color: AppColors.onAccent),
                      const SizedBox(width: 7),
                      Text(
                        switch (_fabPermission) {
                          'leads.create' => tr('عميل جديد'),
                          'tasks.create' => tr('تذكير جديد'),
                          _ => tr('وحدة جديدة'),
                        },
                        style: AppText.label.copyWith(
                          color: AppColors.onAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          child: SafeArea(
            top: false,
            child: GlassSurface(
              radius: 26,
              blur: 26,
              fillOpacity: 0.72,
              padding: EdgeInsets.zero,
              glow: AppColors.cyan,
              child: SizedBox(
                height: 68,
                child: StableNavBar(
                  destinations: _destinations,
                  index: _index,
                  onSelected: _select,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.store,
    required this.destinations,
    required this.index,
    required this.onSelected,
  });

  final CrmStore store;
  final List<NavDestination> destinations;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 236,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _BrandBlock(),
            const SizedBox(height: Gap.xl),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StableNavRail(destinations: destinations, index: index, onSelected: onSelected),
            ),
            const Spacer(),
            GlassSurface(
              radius: Radii.md,
              padding: EdgeInsets.all(14),
              fillOpacity: 0.45,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(tr('هدف مبيعات الربع'), style: AppText.bodySm),
                  const SizedBox(height: 6),
                  AnimatedCounter(
                    value: store.wonValue,
                    format: (double v) => Ar.compactMoney(v),
                    style: AppText.metricLg,
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: (store.wonValue / 7200000).clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: AppColors.stroke,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.mint),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandBlock extends StatelessWidget {
  const _BrandBlock();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: <Color>[AppColors.cyan, AppColors.violet],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(color: AppColors.cyan.withValues(alpha: 0.35), blurRadius: 22, spreadRadius: -6),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            tr('ن'),
            style: TextStyle(
              fontFamily: AppText.display,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.onAccent,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(tr('نيكسوس'), style: AppText.titleMd.copyWith(fontSize: 16, color: AppColors.text)),
            Text('CRM', style: AppText.monoSm.copyWith(color: AppColors.textSoft, letterSpacing: 2)),
          ],
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.user,
    required this.onSignOut,
    required this.onOpenUsers,
    required this.query,
    required this.onSearch,
    required this.live,
    required this.onLiveChanged,
    required this.compact,
    required this.light,
    required this.onToggleTheme,
    required this.lang,
    required this.onToggleLang,
    this.onOpenNotifications,
  });

  final AppUser? user;
  final VoidCallback? onSignOut;
  final VoidCallback? onOpenUsers;
  final String query;
  final ValueChanged<String> onSearch;
  final bool live;
  final ValueChanged<bool> onLiveChanged;
  final bool compact;
  final bool light;
  final VoidCallback? onToggleTheme;
  final AppLang lang;
  final VoidCallback? onToggleLang;
  final VoidCallback? onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final double gap = compact ? 6 : 8;
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 12 : 24, compact ? 12 : 18, compact ? 12 : 24, 8),
      child: Row(
        children: <Widget>[
          if (compact) ...<Widget>[
            const _BrandBlock(),
            const SizedBox(width: 6),
          ],
          if (!compact)
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 460),
                  child: Pressable(
                    onTap: () => CommandPalette.open(context),
                    child: GlassSurface(
                      radius: Radii.pill,
                      blur: 14,
                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.bolt_rounded, size: 16, color: AppColors.cyan),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr('دوّر أو نفّذ… وحدات فوق 5 مليون في الشيخ زايد'),
                              style: AppText.bodySm.copyWith(color: AppColors.textMuted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              borderRadius: Radii.smAll,
                              border: Border.all(color: AppColors.strokeStrong),
                            ),
                            child: Text('⌘K', style: AppText.label.copyWith(color: AppColors.textMuted, fontSize: 10)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            const Spacer(),
          if (!compact) ...<Widget>[
            const SizedBox(width: Gap.md),
            Row(
              children: <Widget>[
                SpringSwitch(value: live, onChanged: onLiveChanged, label: tr('تحديث مباشر')),
                const SizedBox(width: 8),
                Text(
                  live ? tr('مباشر') : tr('متوقف'),
                  style: AppText.bodySm.copyWith(
                    color: live ? AppColors.mint : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(width: Gap.md),
          ],
          if (compact) ...<Widget>[
            _IconAction(icon: Icons.bolt_rounded, onTap: () => CommandPalette.open(context)),
            SizedBox(width: gap),
          ],
          _IconAction(
            icon: Icons.notifications_none_rounded,
            count: user == null ? 0 : NotificationStore().unreadFor(user!.id),
            onTap: onOpenNotifications ?? () {},
          ),
          SizedBox(width: gap),
          _IconAction(
            icon: light ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            onTap: onToggleTheme ?? () {},
          ),
          SizedBox(width: gap),
          // Arabic and English, one tap apart. The pill shows the language you
          // would switch to, which is how every bilingual app labels it.
          Pressable(
            onTap: onToggleLang ?? () {},
            child: Container(
              height: 34,
              padding: EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: Radii.pillAll,
                color: AppColors.fill,
                border: Border.all(color: AppColors.strokeStrong),
              ),
              child: Text(
                lang == AppLang.en ? 'ع' : 'EN',
                style: AppText.label.copyWith(
                  color: AppColors.textSoft,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          SizedBox(width: compact ? 8 : 12),
          _UserMenu(user: user, onSignOut: onSignOut, onOpenUsers: onOpenUsers),
        ],
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({required this.icon, required this.onTap, this.count = 0});

  final IconData icon;
  final VoidCallback onTap;

  /// Unread notifications. Shown as a number so the bell says how many, not
  /// just that something is there.
  final int count;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Stack(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.glass.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.strokeStrong),
            ),
            child: Icon(icon, size: 18, color: AppColors.text),
          ),
          if (count > 0)
            Positioned.directional(
              textDirection: appDirection,
              top: 3,
              end: 3,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                constraints: BoxConstraints(minWidth: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.rose,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$count',
                  style: AppText.label.copyWith(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Who is signed in, and the two things they can do about it: manage the team
/// (admin only) or sign out.
class _UserMenu extends StatelessWidget {
  const _UserMenu({required this.user, required this.onSignOut, required this.onOpenUsers});

  final AppUser? user;
  final VoidCallback? onSignOut;
  final VoidCallback? onOpenUsers;

  @override
  Widget build(BuildContext context) {
    final bool admin = user?.can('users.manage') ?? true;
    return Pressable(
      onTap: () => _openAccountSheet(context, admin: admin),
      child: AvatarBadge(
        initials: (user?.name ?? tr('نور')).characters.first,
        size: 38,
        seed: (user?.id ?? 'nour').hashCode,
      ),
    );
  }

  /// Own sheet instead of showMenu: it needs no MaterialLocalizations, it sits
  /// where a thumb reaches on a phone, and it cannot be positioned off-screen.
  Future<void> _openAccountSheet(BuildContext context, {required bool admin}) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: tr('إغلاق'),
      barrierColor: AppColors.bgDeep.withValues(alpha: 0.7),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) {
        return Center(
          child: Padding(
            padding: EdgeInsets.all(Gap.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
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
                        AvatarBadge(
                          initials: (user?.name ?? tr('نور')).characters.first,
                          size: 40,
                          seed: (user?.id ?? 'nour').hashCode,
                        ),
                        const SizedBox(width: Gap.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(user?.name ?? tr('نور الدين'),
                                  style: AppText.titleMd.copyWith(fontSize: 14)),
                              Text(
                                '${user?.roleLabel(en: isEnglish) ?? tr('أدمن')} · @${user?.username ?? 'nour'}',
                                style: AppText.label
                                    .copyWith(color: AppColors.textMuted, fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                        Pressable(
                          onTap: () => Navigator.of(context).maybePop(),
                          child: Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.fill,
                              border: Border.all(color: AppColors.strokeStrong),
                            ),
                            child: Icon(Icons.close_rounded, size: 16, color: AppColors.textSoft),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.md),
                    if (admin)
                      _SheetAction(
                        icon: Icons.groups_rounded,
                        label: tr('المستخدمين'),
                        onTap: () {
                          Navigator.of(context).maybePop();
                          onOpenUsers?.call();
                        },
                      ),
                    _SheetAction(
                      icon: Icons.logout_rounded,
                      label: tr('تسجيل الخروج'),
                      danger: true,
                      onTap: () {
                        Navigator.of(context).maybePop();
                        onSignOut?.call();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color tint = danger ? AppColors.rose : AppColors.text;
    return Padding(
      padding: EdgeInsets.only(bottom: Gap.xs),
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: Gap.sm + 2, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: Radii.mdAll,
            color: AppColors.fill,
            border: Border.all(color: AppColors.stroke),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 17, color: tint),
              const SizedBox(width: Gap.sm),
              Text(label, style: AppText.titleMd.copyWith(fontSize: 13, color: tint)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tab in the shell: what it is called, and the screen it builds.
class _TabDef {
  const _TabDef({
    required this.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.build,
  });

  final String key;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Widget Function() build;
}
