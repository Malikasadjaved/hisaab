import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/format.dart';
import '../theme/app_theme.dart';

/// Wordmark — a crescent tucked into the "B", the one Independence-Day note
/// in an otherwise purple kit.
class HisaabWordmark extends StatelessWidget {
  const HisaabWordmark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment:
          compact ? MainAxisAlignment.start : MainAxisAlignment.center,
      children: [
        Container(
          height: compact ? 34 : 44,
          width: compact ? 34 : 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7A44C7), AppColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(compact ? 10 : 14),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.nightlight_round,
              color: AppColors.support, size: compact ? 18 : 24),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t('app_name'),
                style: compact ? AppText.h3() : AppText.h1()),
            if (!compact)
              Text(t('tagline'), style: AppText.small()),
          ],
        ),
      ],
    );
  }
}

class LanguageToggle extends StatefulWidget {
  const LanguageToggle({super.key, this.onChanged});

  final VoidCallback? onChanged;

  @override
  State<LanguageToggle> createState() => _LanguageToggleState();
}

class _LanguageToggleState extends State<LanguageToggle> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _chip('اردو', Lang.isUrdu.value, () => _set(true)),
          _chip('EN', !Lang.isUrdu.value, () => _set(false)),
        ],
      ),
    );
  }

  Future<void> _set(bool urdu) async {
    if (Lang.isUrdu.value == urdu) return;
    await Lang.set(urdu);
    widget.onChanged?.call();
  }

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: AppText.mulish(12, FontWeight.w700,
              color: active ? AppColors.white : AppColors.text),
        ),
      ),
    );
  }
}

class ErrorNote extends StatelessWidget {
  const ErrorNote(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.late.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.late.withValues(alpha: .3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.late, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: AppText.small(AppColors.late)),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.h3())),
          ?trailing,
        ],
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 42, this.dimmed = false});

  final String name;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: dimmed ? AppColors.light : AppColors.primarySoft,
        shape: BoxShape.circle,
        border: dimmed ? Border.all(color: AppColors.divider) : null,
      ),
      alignment: Alignment.center,
      child: Text(
        Fmt.initials(name),
        style: AppText.mulish(size * 0.34, FontWeight.w700,
            color: dimmed ? AppColors.text : AppColors.primary),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon = Icons.groups_2_outlined,
    required this.title,
    required this.body,
    this.action,
    this.imagePath = 'assets/images/empty_state.jpg',
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final String? imagePath;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (imagePath != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    imagePath!,
                    height: 120,
                    width: 120,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 78,
                      width: 78,
                      decoration: const BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 34, color: AppColors.primary),
                    ),
                  ),
                )
              else
                Container(
                  height: 78,
                  width: 78,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 34, color: AppColors.primary),
                ),
              const SizedBox(height: 16),
              Text(title, style: AppText.h3(), textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(body, style: AppText.body(), textAlign: TextAlign.center),
              if (action != null) ...[
                const SizedBox(height: 20),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Colour key shared by the ledger grid, the member list and the alerts.
class StatusStyle {
  static Color colour(String state) {
    switch (state) {
      case 'confirmed':
        return AppColors.paid;
      case 'claimed':
        return AppColors.claimed;
      case 'late':
        return AppColors.late;
      default:
        return AppColors.pending;
    }
  }

  static String label(String state) {
    switch (state) {
      case 'confirmed':
        return t('confirmed');
      case 'claimed':
        return t('claimed');
      case 'late':
        return t('overdue');
      default:
        return t('pending');
    }
  }

  static IconData icon(String state) {
    switch (state) {
      case 'confirmed':
        return Icons.check_rounded;
      case 'claimed':
        return Icons.schedule_rounded;
      case 'late':
        return Icons.priority_high_rounded;
      default:
        return Icons.remove_rounded;
    }
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.state, {super.key});

  final String state;

  @override
  Widget build(BuildContext context) {
    final c = StatusStyle.colour(state);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(StatusStyle.icon(state), size: 13, color: c),
          const SizedBox(width: 5),
          Text(StatusStyle.label(state),
              style: AppText.mulish(11, FontWeight.w700, color: c)),
        ],
      ),
    );
  }
}

Future<void> showSnack(BuildContext context, String message) async {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
