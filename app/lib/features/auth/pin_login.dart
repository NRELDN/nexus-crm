import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/app_user.dart';
import '../../data/users/user_store.dart';
import '../../design/widgets/glass_field.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/primitives.dart';

/// Boot screen: username plus a numeric PIN. The seeded users are offered as
/// quick-pick chips so the demo never depends on typing.
class PinLoginPage extends StatefulWidget {
  const PinLoginPage({super.key, required this.onSignedIn});

  final ValueChanged<AppUser> onSignedIn;

  @override
  State<PinLoginPage> createState() => _PinLoginPageState();
}

class _PinLoginPageState extends State<PinLoginPage> {
  final UserStore _users = UserStore();
  final TextEditingController _username = TextEditingController();
  final TextEditingController _pin = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _pin.dispose();
    super.dispose();
  }

  void _signIn(AppUser user) {
    // A deactivated account is refused here too, not only in the typed path.
    if (!user.active) {
      setState(() => _error = 'الحساب موقوف، كلّم الأدمن');
      return;
    }
    _users.setSession(user.id);
    _users.touchLogin(user.id);
    widget.onSignedIn(user);
  }

  void _submit() {
    if (_busy) return;
    setState(() => _busy = true);
    final AppUser? user = _users.byUsername(_username.text);
    if (user == null) {
      setState(() {
        _busy = false;
        _error = 'مفيش مستخدم بالاسم ده';
      });
      return;
    }
    if (!user.active) {
      setState(() {
        _busy = false;
        _error = 'الحساب موقوف، كلّم الأدمن';
      });
      return;
    }
    if (user.pin != _pin.text.trim()) {
      setState(() {
        _busy = false;
        _error = 'الرقم السري غلط';
      });
      return;
    }
    _signIn(user);
  }

  @override
  Widget build(BuildContext context) {
    final List<AppUser> users = _users.load();
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Gap.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 420),
          child: GlassSurface(
            glow: AppColors.cyan,
            blur: 26,
            padding: EdgeInsets.all(Gap.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: <Color>[AppColors.cyan, AppColors.violet],
                        ),
                      ),
                      child: Text(
                        'ن',
                        style: TextStyle(
                          fontFamily: AppText.display,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: Gap.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('نيكسوس CRM', style: AppText.titleLg),
                          Text('دخول الفريق', style: AppText.bodySm),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.lg),
                GlassField(controller: _username, hint: 'اسم المستخدم', icon: Icons.person_outline_rounded),
                const SizedBox(height: Gap.sm),
                GlassField(
                  controller: _pin,
                  hint: 'الرقم السري (4-6 أرقام)',
                  icon: Icons.lock_outline_rounded,
                  numeric: true,
                  obscure: true,
                  onSubmitted: (_) => _submit(),
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: Gap.sm),
                  Text(_error!, style: AppText.bodySm.copyWith(color: AppColors.rose)),
                ],
                const SizedBox(height: Gap.md),
                GradientButton(label: _busy ? 'بيدخل…' : 'دخول', icon: Icons.login_rounded, onTap: _submit),
                const SizedBox(height: Gap.lg),
                Text('دخول سريع للتجربة', style: AppText.label.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: Gap.xs),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final AppUser u in users)
                      Pressable(
                        onTap: () => _signIn(u),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            borderRadius: Radii.pillAll,
                            border: Border.all(color: AppColors.strokeStrong),
                            color: AppColors.fill,
                          ),
                          child: Text(
                            '${u.name} · ${u.isAdmin ? 'أدمن' : 'سيلز'}',
                            style: AppText.label.copyWith(color: AppColors.textSoft, fontSize: 10.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
