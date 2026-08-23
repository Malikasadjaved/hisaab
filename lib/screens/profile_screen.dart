import 'package:flutter/material.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/phone.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  final Profile profile;
  final VoidCallback onChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final p = widget.profile;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Text(t('profile'), style: AppText.h2()),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEDE4FB), Color(0xFFFAF8FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.divider),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: .04),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Avatar(p.name, size: 64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              p.name,
                              style: AppText.h3(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        PhoneUtils.pretty(p.phone),
                        textDirection: TextDirection.ltr,
                        style: AppText.small(),
                      ),
                      if (p.city != null && p.city!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(p.city!, style: AppText.tiny()),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: AppTheme.card(),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.translate_rounded,
                          size: 20, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(t('language'), style: AppText.bodyMed())),
                      LanguageToggle(onChanged: () {
                        setState(() {});
                        widget.onChanged();
                      }),
                    ],
                  ),
                ),
                const Divider(),
                InkWell(
                  onTap: _logout,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      children: [
                        const Icon(Icons.logout_rounded,
                            size: 20, color: AppColors.late),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(t('logout'),
                              style: AppText.bodyMed(AppColors.late)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 26),
          const HisaabWordmark(),
          const SizedBox(height: 10),
          Text(
            Lang.isUrdu.value
                ? 'ہم نے کوئی نئی عادت ایجاد نہیں کی — ہم نے 4 کروڑ لوگوں کی '
                    'موجودہ عادت کو ایک رجسٹر دیا ہے۔'
                : "We didn't invent a behaviour. We gave 40 million people's "
                    'existing habit a ledger.',
            textAlign: TextAlign.center,
            style: AppText.small(),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await HisaabRepository.instance.signOut();
    // AuthGate swaps back to the login screen on the auth stream event.
  }
}
