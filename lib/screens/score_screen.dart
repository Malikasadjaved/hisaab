import 'package:flutter/material.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// The point of the whole app: turning an informal habit into a record a
/// lender could actually check.
class ScoreScreen extends StatefulWidget {
  const ScoreScreen({
    super.key,
    required this.profile,
    required this.revision,
  });

  final Profile profile;
  final int revision;

  @override
  State<ScoreScreen> createState() => _ScoreScreenState();
}

class _ScoreScreenState extends State<ScoreScreen> {
  late Future<HisaabScore> _future;

  @override
  void initState() {
    super.initState();
    _future = HisaabRepository.instance.score(widget.profile.id);
  }

  @override
  void didUpdateWidget(covariant ScoreScreen old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision) {
      setState(() {
        _future = HisaabRepository.instance.score(widget.profile.id);
      });
    }
  }

  Color _bandColour(String band) {
    switch (band) {
      case 'excellent':
        return AppColors.paid;
      case 'good':
        return AppColors.primary;
      case 'building':
        return AppColors.claimed;
      case 'at_risk':
        return AppColors.late;
      default:
        return AppColors.text;
    }
  }

  String _bandLabel(String band) {
    switch (band) {
      case 'excellent':
        return t('band_excellent');
      case 'good':
        return t('band_good');
      case 'building':
        return t('band_building');
      case 'at_risk':
        return t('band_at_risk');
      default:
        return t('score_new');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<HisaabScore>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.primary));
          }
          final s = snap.data ?? HisaabScore.empty;
          final colour = _bandColour(s.band);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              Text(t('baari_score'), style: AppText.h2()),
              const SizedBox(height: 16),
              // 3D Trust Score Shield Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEDE4FB), Color(0xFFFAF8FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/images/score_shield.jpg',
                        height: 70,
                        width: 70,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                          Icons.verified_rounded,
                          size: 40,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: colour.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _bandLabel(s.band),
                                  style: AppText.tiny(colour),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Lang.isUrdu.value
                                ? 'آپ کا مصدقہ کریڈٹ ریکارڈ'
                                : 'Verified Credit Trust Score',
                            style: AppText.bodyMed(AppColors.secondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Center(child: _dial(s, colour)),
              const SizedBox(height: 24),
              if (s.score == null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.card(),
                  child: Column(
                    children: [
                      Text(t('score_new'), style: AppText.h3()),
                      const SizedBox(height: 6),
                      Text(t('score_new_body'),
                          textAlign: TextAlign.center, style: AppText.body()),
                    ],
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _stat(t('paid_on_time'), '${s.onTime}',
                          AppColors.paid),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _stat(t('total_due'), '${s.total}',
                          AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _stat(t('currently_late'), '${s.late}',
                          s.late > 0 ? AppColors.late : AppColors.pending),
                    ),
                  ],
                ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.account_balance_rounded,
                        color: AppColors.primary, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(t('score_explainer'), style: AppText.body()),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _dial(HisaabScore s, Color colour) {
    final value = (s.score ?? 0) / 100;
    return SizedBox(
      height: 190,
      width: 190,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            height: 190,
            width: 190,
            child: CircularProgressIndicator(
              value: s.score == null ? 0 : value,
              strokeWidth: 14,
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(colour),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.score?.toString() ?? '—',
                style: AppText.mulish(48, FontWeight.w700, color: colour),
              ),
              const SizedBox(height: 2),
              Text(_bandLabel(s.band), style: AppText.smallMed(colour)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color colour) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          Text(value, style: AppText.h2(colour)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.tiny()),
        ],
      ),
    );
  }
}
