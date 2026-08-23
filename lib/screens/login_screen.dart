import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _city = TextEditingController();

  bool _isSignup = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _name.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);

    if (_isSignup && _name.text.trim().isEmpty) {
      setState(() => _error = t('name_required'));
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = t('short_password'));
      return;
    }

    setState(() => _busy = true);
    try {
      final repo = HisaabRepository.instance;
      if (_isSignup) {
        await repo.signUp(
          name: _name.text,
          phone: _phone.text,
          password: _password.text,
          city: _city.text,
        );
      } else {
        await repo.signIn(phone: _phone.text, password: _password.text);
      }
      // AuthGate swaps the screen once the session lands.
    } on HisaabException catch (e) {
      setState(() => _error = t(e.key));
    } catch (e) {
      setState(() => _error = t('error_generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: LanguageToggle(onChanged: () => setState(() {})),
                  ),
                  const SizedBox(height: 12),
                  // 3D Welcome Hero Mascot Banner
                  Container(
                    height: 160,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEDE4FB), Color(0xFFF9F6FE)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: -20,
                            right: -20,
                            child: Container(
                              height: 100,
                              width: 100,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary.withValues(alpha: .06),
                              ),
                            ),
                          ),
                          Image.asset(
                            'assets/images/welcome_hero.jpg',
                            height: 150,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const HisaabWordmark(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Segmented Switcher
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _isSignup = false;
                              _error = null;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !_isSignup
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                t('login'),
                                style: AppText.mulish(
                                  14,
                                  FontWeight.w700,
                                  color: !_isSignup
                                      ? AppColors.white
                                      : AppColors.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _isSignup = true;
                              _error = null;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _isSignup
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                t('signup'),
                                style: AppText.mulish(
                                  14,
                                  FontWeight.w700,
                                  color: _isSignup
                                      ? AppColors.white
                                      : AppColors.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _isSignup ? t('signup_welcome') : t('login_welcome'),
                    style: AppText.body(),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),

                  if (_isSignup) ...[
                    _field(
                      controller: _name,
                      label: t('full_name'),
                      icon: Icons.person_outline,
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 14),
                  ],

                  _field(
                    controller: _phone,
                    label: t('phone'),
                    hint: '0300-1234567',
                    icon: Icons.phone_iphone,
                    keyboardType: TextInputType.phone,
                    // The number is an identity here, so keep it plain digits.
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]')),
                      LengthLimitingTextInputFormatter(16),
                    ],
                  ),
                  const SizedBox(height: 14),

                  _field(
                    controller: _password,
                    label: t('password'),
                    icon: Icons.lock_outline,
                    obscure: _obscure,
                    suffix: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility_off : Icons.visibility,
                        color: AppColors.text,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),

                  if (_isSignup) ...[
                    const SizedBox(height: 14),
                    _field(
                      controller: _city,
                      label: t('city'),
                      icon: Icons.location_city_outlined,
                      textCapitalization: TextCapitalization.words,
                    ),
                  ],

                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    ErrorNote(_error!),
                  ],

                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isSignup ? t('signup') : t('login')),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          _isSignup ? t('have_account') : t('no_account'),
                          style: AppText.small(),
                        ),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _isSignup = !_isSignup;
                                  _error = null;
                                }),
                        child: Text(_isSignup ? t('login') : t('signup')),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  const _ImpactFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
    void Function(String)? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textCapitalization: textCapitalization,
      onSubmitted: onSubmitted,
      style: AppText.bodyMed(AppColors.secondary),
      // Phone numbers are always read left-to-right, even in an RTL layout.
      textDirection: keyboardType == TextInputType.phone
          ? TextDirection.ltr
          : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.text, size: 20),
        suffixIcon: suffix,
      ),
    );
  }
}

/// The reason this app exists, on the first screen a judge sees.
class _ImpactFooter extends StatelessWidget {
  const _ImpactFooter();

  @override
  Widget build(BuildContext context) {
    final urdu = Lang.isUrdu.value;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            urdu ? '11.5 کروڑ' : '115 million',
            style: AppText.h2(AppColors.primary),
          ),
          const SizedBox(height: 4),
          Text(
            urdu
                ? 'پاکستانی بالغ افراد کا کوئی بینک اکاؤنٹ نہیں۔ کمیٹی وہ نظام ہے '
                    'جس پر وہ پہلے ہی بھروسہ کرتے ہیں — حساب اسے ریکارڈ دیتا ہے۔'
                : 'Pakistani adults have no bank account. The committee is the '
                    'system they already trust — Hisaab gives it a record.',
            textAlign: TextAlign.center,
            style: AppText.small(),
          ),
        ],
      ),
    );
  }
}
