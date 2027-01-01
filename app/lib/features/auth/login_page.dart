import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/api/api_client.dart';
import '../../design/widgets/glass_field.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/primitives.dart';
import '../../core/i18n/lang.dart';

/// The door into the CRM. Same glass language as the rest of the app: one card,
/// two fields, one button, and the server's own Arabic error text when it says no.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api, required this.onSignedIn});

  final ApiClient api;
  final VoidCallback onSignedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final String email = _email.text.trim();
    final String password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = tr('اكتب الإيميل والباسورد'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.signIn(email, password);
      if (mounted) widget.onSignedIn();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = tr(error.message));
    } catch (_) {
      if (mounted) setState(() => _error = tr('مش قادر أوصل للسيرفر'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - Gap.lg * 2),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // The lockup is the first thing a client sees, so it is
                      // given the width of the screen instead of a corner of
                      // a small card.
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: <Color>[AppColors.cyan, AppColors.violet],
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: AppColors.cyan.withValues(alpha: 0.35),
                                blurRadius: 30,
                                spreadRadius: -6,
                                offset: const Offset(0, 10),
                              ),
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
                      ),
                      const SizedBox(height: Gap.md),
                      Text(
                        tr('نيكسوس CRM'),
                        textAlign: TextAlign.center,
                        style: AppText.displayLg,
                      ),
                      const SizedBox(height: Gap.xs),
                      Text(
                        tr('عملاء ومبيعات فريق نيكسوس في مكان واحد'),
                        textAlign: TextAlign.center,
                        style: AppText.bodySm.copyWith(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: Gap.xl),
                      GlassSurface(
                        glow: AppColors.cyan,
                        padding: EdgeInsets.all(Gap.md + 2),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: Radii.smAll,
                                    color: AppColors.cyan.withValues(alpha: 0.14),
                                    border: Border.all(
                                      color: AppColors.cyan.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.lock_person_rounded,
                                    size: 17,
                                    color: AppColors.cyan,
                                  ),
                                ),
                                const SizedBox(width: Gap.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(tr('تسجيل الدخول'), style: AppText.titleMd),
                                      Text(
                                        tr('بالإيميل والباسورد اللي الأدمن عملهولك'),
                                        style: AppText.label.copyWith(
                                          color: AppColors.textMuted,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: Gap.md),
                            SizedBox(
                              height: 56,
                              child: _Field(
                                controller: _email,
                                hint: tr('الإيميل'),
                                icon: Icons.alternate_email_rounded,
                                numeric: false,
                              ),
                            ),
                            const SizedBox(height: Gap.sm),
                            SizedBox(
                              height: 56,
                              child: _Field(
                                controller: _password,
                                hint: tr('الباسورد'),
                                icon: Icons.lock_outline_rounded,
                                obscure: true,
                                onSubmitted: (_) => _submit(),
                              ),
                            ),
                            if (_error != null) ...<Widget>[
                              const SizedBox(height: Gap.sm),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: Gap.sm + 2,
                                  vertical: Gap.xs + 2,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: Radii.smAll,
                                  color: AppColors.rose.withValues(alpha: 0.12),
                                  border: Border.all(
                                    color: AppColors.rose.withValues(alpha: 0.40),
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      Icons.error_outline_rounded,
                                      size: 15,
                                      color: AppColors.rose,
                                    ),
                                    const SizedBox(width: Gap.xs),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: AppText.bodySm.copyWith(
                                          color: AppColors.rose,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: Gap.md),
                            SizedBox(
                              height: 52,
                              child: GradientButton(
                                label: _busy ? tr('بيدخل…') : tr('دخول'),
                                icon: Icons.login_rounded,
                                onTap: _busy ? null : _submit,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Gap.md),
                      Text(
                        tr('محتاج حساب؟ كلّم أدمن الفريق.'),
                        textAlign: TextAlign.center,
                        style: AppText.label.copyWith(color: AppColors.textSoft, fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.numeric = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final bool numeric;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return GlassField(
      controller: controller,
      hint: hint,
      icon: icon,
      obscure: obscure,
      numeric: numeric,
      onSubmitted: onSubmitted,
    );
  }
}
