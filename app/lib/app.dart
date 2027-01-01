import 'dart:async';

// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/state/crm_store.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_store.dart';
import 'core/i18n/lang.dart';
import 'core/theme/app_typography.dart';
import 'data/api/api_client.dart';
import 'data/api/endpoints.dart';
import 'data/models/app_user.dart';
import 'data/repositories/crm_repository.dart';
import 'data/repositories/local_crm_repository.dart';
import 'data/repositories/remote_crm_repository.dart';
import 'data/notifications/notification_store.dart';
import 'data/users/user_store.dart';
import 'design/widgets/aurora_background.dart';
import 'design/widgets/charts.dart';
import 'design/widgets/glass_surface.dart';
import 'design/widgets/primitives.dart';
import 'features/auth/login_page.dart';
import 'features/auth/pin_login.dart';
import 'features/users/users_page.dart';
import 'features/shell/app_shell.dart';

/// The build that talks to the PHP API on its own origin. Compile with
/// `--dart-define=CRM_REMOTE=true --dart-define=CRM_API_BASE=https://host/crm/api/`.
const bool _remoteOnly = bool.fromEnvironment('CRM_REMOTE');

/// Absolute API base for that build; empty means "same origin, /api".
const String _apiBase = String.fromEnvironment('CRM_API_BASE');

/// Default: the browser-persisted store, so the app opens straight into the CRM
/// with no login wall and every action survives a refresh. The PHP API is one
/// switch away (open the app with `?login=1` and sign in) and the code path is
/// kept intact.
CrmRepository buildLocalRepository({AppUser? user}) => LocalCrmRepository(currentUser: user);

CrmRepository buildRemoteRepository(ApiClient api) => RemoteCrmRepository(api);

class NexusCrmApp extends StatefulWidget {
  const NexusCrmApp({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<NexusCrmApp> createState() => _NexusCrmAppState();
}

class _NexusCrmAppState extends State<NexusCrmApp> {
  /// Base URL is the page's own origin plus `/api`, so the build works under
  /// /crm/ on the host and under any other folder locally.
  late final ApiClient _api = ApiClient(
    baseUrl: _apiBase.isNotEmpty ? _apiBase : Uri.base.resolve('api/').toString(),
    session: Session(),
  );

  final UserStore _userStore = UserStore();
  AppUser? _user;
  late CrmStore _store = CrmStore(buildLocalRepository(user: _user))..load();
  bool _showUsers = Uri.base.queryParameters['users'] == '1' ||
      Uri.base.fragment == '/users' ||
      Uri.base.path.endsWith('/users');
  bool _light = false;
  AppLang _lang = AppLang.ar;
  // The remote build never uses the local PIN login: the server's email and
  // password screen is the only way in.
  bool _apiMode = _remoteOnly || Uri.base.queryParameters['login'] == '1';
  bool _booting = true;

  @override
  void initState() {
    super.initState();
    // The remote build ignores any local session left behind by the demo
    // build on this origin, so it always starts at the server login.
    _user = _remoteOnly ? null : _userStore.byId(_userStore.sessionUserId());
    // A session that belongs to a deactivated account is not restored.
    if (_user != null && !_user!.active) {
      _userStore.clearSession();
      _user = null;
    }
    _light = ThemeStore.read(_user?.id);
    AppColors.apply(_light);
    _lang = LangStore.read(_user?.id);
    appLang.value = _lang;
    _store = CrmStore(buildLocalRepository(user: _user))..load();
    // Under a second, then it gets out of the way. Tapping anywhere skips it.
    Timer(Duration(milliseconds: 720), () {
      if (mounted) setState(() => _booting = false);
    });
  }

  void _signedIn(AppUser user) {
    _userStore.touchLogin(user.id);
    final CrmStore previous = _store;
    setState(() {
      _user = user;
      _light = ThemeStore.read(user.id);
      AppColors.apply(_light);
      _lang = LangStore.read(user.id);
      appLang.value = _lang;
      _store = CrmStore(buildLocalRepository(user: user))..load();
    });
    previous.dispose();
  }

  void _signOut() {
    _userStore.clearSession();
    _api.session.clear();
    UserStore.clearRemote();
    NotificationStore.clearRemote();
    final CrmStore previous = _store;
    setState(() {
      _user = null;
      _light = ThemeStore.read(null);
      AppColors.apply(_light);
      _lang = LangStore.read(null);
      appLang.value = _lang;
      _store = CrmStore(buildLocalRepository())..load();
      // In the API build, signing out lands back on the server's own login.
      _apiMode = _remoteOnly;
    });
    previous.dispose();
  }

  /// One switch, both palettes, remembered per user.
  void _toggleTheme() {
    setState(() {
      _light = !_light;
      AppColors.apply(_light);
    });
    ThemeStore.write(_user?.id, _light);
  }

  /// Arabic and English, remembered per user like the theme.
  void _toggleLang() {
    setState(() {
      _lang = _lang == AppLang.en ? AppLang.ar : AppLang.en;
      appLang.value = _lang;
    });
    LangStore.write(_user?.id, _lang);
  }

  /// After the API accepts the email and password: identify the user from
  /// /me, then swap the whole store over to the server repository.
  Future<void> _onSignedIn() async {
    AppUser user = AppUser(
      id: 'api',
      name: tr('مستخدم النظام'),
      username: '',
      pin: '',
      role: 'admin',
      createdAt: DateTime.now(),
    );
    try {
      final Map<String, dynamic> me = await _api.get(Endpoints.me);
      final Map<String, dynamic> row = (me['user'] as Map<String, dynamic>?) ?? me;
      final String name = (row['name'] as String?)?.trim() ?? '';
      final String email = (row['email'] as String?) ?? '';
      user = AppUser(
        id: '${row['id']}',
        name: name.isEmpty ? tr('مستخدم النظام') : name,
        username: email,
        pin: '',
        role: (row['role'] as String?) == 'admin' ? 'admin' : 'sales',
        email: email,
        createdAt: DateTime.now(),
      );
    } catch (_) {
      // A slow /me must not block the session that already works.
    }
    if (!mounted) return;
    // Users and the bell read from the server from here on.
    UserStore.api = _api;
    NotificationStore.api = _api;
    try {
      await UserStore().refresh();
      await NotificationStore().refresh();
    } catch (_) {
      // A slow list must not block the session that already works.
    }
    if (!mounted) return;
    final CrmStore previous = _store;
    setState(() {
      _user = user;
      _apiMode = false;
      _light = ThemeStore.read(user.id);
      AppColors.apply(_light);
      _lang = LangStore.read(user.id);
      appLang.value = _lang;
      _store = CrmStore(buildRemoteRepository(_api))..load();
    });
    previous.dispose();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CrmScope(
      store: _store,
      child: MaterialApp(
        title: _lang == AppLang.en ? 'Nexus CRM' : 'نيكسوس CRM',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: _lang == AppLang.en ? const Locale('en') : const Locale('ar', 'EG'),
        supportedLocales: const <Locale>[Locale('ar', 'EG'), Locale('en')],
        // Without these the app has no MaterialLocalizations for 'ar', and a
        // real text field fails on its first tap.
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (BuildContext context, Widget? child) {
          return Directionality(
            textDirection: appDirection,
            // Belt and braces: no text in this app is ever underlined.
            child: DefaultTextStyle(
              style: TextStyle(decoration: TextDecoration.none),
              child: child ?? SizedBox.shrink(),
            ),
          );
        },
        // Keyed on the language: flipping it rebuilds the routed tree from the
        // top, so the direction and every layout that depends on it are new
        // rather than patched in place.
        // Keyed on the language: flipping it rebuilds the screen tree from the
        // top, so the direction and every layout that depends on it are new
        // rather than patched in place.
        home: AuroraBackground(
          key: ValueKey<AppLang>(_lang),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            resizeToAvoidBottomInset: true,
            body: Stack(
            children: <Widget>[
              // In the remote build the server login is the only way in until a
              // user is signed in; after that the app itself is shown. The PIN
              // page below is never reachable there.
              if (_apiMode || (_remoteOnly && _user == null))
                LoginPage(api: _api, onSignedIn: _onSignedIn)
              else if (_user == null)
                PinLoginPage(onSignedIn: _signedIn)
              else
                _Root(
                  initialIndex: widget.initialIndex,
                  user: _user,
                  onSignOut: _signOut,
                  onOpenUsers: () => setState(() => _showUsers = true),
                  light: _light,
                  onToggleTheme: _toggleTheme,
                  lang: _lang,
                  onToggleLang: _toggleLang,
                ),
              // The team screen is for whoever may manage users; the QA URL
              // (?users=1) obeys the same rule as the menu entry.
              if (_showUsers && (_user?.can('users.manage') ?? false))
                Positioned.fill(child: UsersPage(onClose: () => setState(() => _showUsers = false))),
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !_booting,
                  child: AnimatedOpacity(
                    opacity: _booting ? 1 : 0,
                    duration: Duration(milliseconds: 320),
                    curve: Curves.easeOut,
                    child: GestureDetector(
                      onTap: () => setState(() => _booting = false),
                      child: _BootOverlay(),
                    ),
                  ),
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root({
    required this.initialIndex,
    required this.user,
    required this.onSignOut,
    required this.onOpenUsers,
    required this.light,
    required this.onToggleTheme,
    required this.lang,
    required this.onToggleLang,
  });

  final int initialIndex;
  final AppUser? user;
  final VoidCallback onSignOut;
  final VoidCallback onOpenUsers;
  final bool light;
  final VoidCallback onToggleTheme;
  final AppLang lang;
  final VoidCallback onToggleLang;

  @override
  Widget build(BuildContext context) {
    final CrmStore store = CrmScope.of(context);
    if (store.loading) return _Splash();
    if (store.error != null) return _ErrorState(message: store.error!, onRetry: store.load);
    return Directionality(
      textDirection: appDirection,
      child: AppShell(
      initialIndex: initialIndex,
      user: user,
      onSignOut: onSignOut,
      onOpenUsers: onOpenUsers,
      light: light,
      onToggleTheme: onToggleTheme,
      lang: lang,
      onToggleLang: onToggleLang,
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: <Color>[AppColors.cyan, AppColors.violet],
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(color: AppColors.cyan.withValues(alpha: 0.4), blurRadius: 40, spreadRadius: -8),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              tr('ن'),
              style: TextStyle(
                fontFamily: AppText.display,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: AppColors.onAccent,
              ),
            ),
          ),
          const SizedBox(height: Gap.lg),
          const ProgressRing(value: 0.75, size: 34, thickness: 3),
          const SizedBox(height: Gap.md),
          Text(tr('بنجهّز بيانات الحساب'), style: AppText.bodyMd),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 420),
        child: GlassSurface(
          glow: AppColors.rose,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(tr('مش قادر أجيب البيانات'), style: AppText.titleLg),
              const SizedBox(height: 6),
              Text(message, style: AppText.bodySm),
              const SizedBox(height: Gap.md),
              GradientButton(label: tr('حاول تاني'), icon: Icons.refresh_rounded, onTap: () => onRetry()),
            ],
          ),
        ),
      ),
    );
  }
}

/// The first 700ms: the mark, one line, and a progress ring. Short on purpose -
/// it exists to make the first paint feel deliberate, not to be watched.
class _BootOverlay extends StatelessWidget {
  const _BootOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bgDeep,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 66,
              height: 66,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: <Color>[AppColors.cyan, AppColors.violet],
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: AppColors.cyan.withValues(alpha: 0.35), blurRadius: 36, spreadRadius: -6),
                ],
              ),
              child: Text(
                tr('ن'),
                style: TextStyle(
                  fontFamily: AppText.display,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onAccent,
                ),
              ),
            ),
            const SizedBox(height: Gap.md),
            Text(isEnglish ? 'Nexus CRM' : 'نيكسوس CRM', style: AppText.titleMd),
            const SizedBox(height: 4),
            Text(tr('بنجهّز مساحة العمل'), style: AppText.bodySm),
          ],
        ),
      ),
    );
  }
}
