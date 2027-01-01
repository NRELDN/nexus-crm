import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/api/api_client.dart';
import '../../design/widgets/glass_field.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/primitives.dart';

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
      setState(() => _error = 'اكتب الإيميل والباسورد');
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
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'مش قادر أوصل للسيرفر');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Gap.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 400),
          child: GlassSurface(
            glow: AppColors.cyan,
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
                          Text('سجّل الدخول بحساب الفريق', style: AppText.bodySm),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.lg),
                SizedBox(
                  height: 56,
                  child: _Field(
                  controller: _email,
                  hint: 'الإيميل',
                  icon: Icons.alternate_email_rounded,
                  numeric: false,
                )),
                const SizedBox(height: Gap.sm),
                SizedBox(
                  height: 56,
                  child: _Field(
                  controller: _password,
                  hint: 'الباسورد',
                  icon: Icons.lock_outline_rounded,
                  obscure: true,
                  onSubmitted: (_) => _submit(),
                )),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: Gap.sm),
                  Text(
                    _error!,
                    style: AppText.bodySm.copyWith(color: AppColors.rose),
                  ),
                ],
                const SizedBox(height: Gap.lg),
                GradientButton(
                  label: _busy ? 'بيدخل…' : 'دخول',
                  icon: Icons.login_rounded,
                  onTap: _busy ? null : _submit,
                ),
              ],
            ),
          ),
        ),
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
