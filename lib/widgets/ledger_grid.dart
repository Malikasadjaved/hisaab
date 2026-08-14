import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/format.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Members down the side, months across the top — the notebook page every
/// committee organizer already keeps, except this one cannot be argued with.
class LedgerGrid extends StatelessWidget {
  const LedgerGrid({
    super.key,
    required this.detail,
    required this.meId,
    required this.isOrganizer,
    required this.onCellTap,
  });

  final CommitteeDetail detail;
  final String meId;
  final bool isOrganizer;
  final void Function(Member member, int cycle, Payment? payment) onCellTap;

  static const _nameWidth = 116.0;
  static const _cell = 44.0;
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = detail.committee;
    final cycles = detail.cyclesCount();

    if (detail.members.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(t('no_members_yet'),
            textAlign: TextAlign.center, style: AppText.body()),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(width: _nameWidth),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: Lang.isUrdu.value,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Row(
                    children: List.generate(
                        cycles, (i) => _monthHeader(i, c, i == c.currentCycle)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // One scroll view for header + body would be ideal; with a handful
          // of months the grid fits, so both share the same fixed layout.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: Lang.isUrdu.value,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final m in detail.members) _memberRow(m, cycles),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          _legend(),
        ],
      ),
    );
  }

  Widget _monthHeader(int cycle, Committee c, bool isCurrent) {
    final month = Fmt.addMonths(c.startMonth, cycle);
    final recipient = detail.recipientOf(cycle);
    return SizedBox(
      width: _cell + _gap,
      child: Column(
        children: [
          if (recipient != null)
            Tooltip(
              message:
                  '${recipient.profile.name} ${t('receives_this_month')}',
              child: Icon(Icons.workspace_premium_rounded,
                  size: 13,
                  color: isCurrent ? AppColors.support : AppColors.divider),
            )
          else
            const SizedBox(height: 13),
          const SizedBox(height: 3),
          Text(
            Fmt.monthShort(month),
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: AppText.mulish(9.5,
                isCurrent ? FontWeight.w700 : FontWeight.w500,
                color: isCurrent ? AppColors.primary : AppColors.text),
          ),
        ],
      ),
    );
  }

  Widget _memberRow(Member m, int cycles) {
    final isMe = m.profile.id == meId;
    final isOrg = m.profile.id == detail.committee.organizerId;

    return Padding(
      padding: const EdgeInsets.only(bottom: _gap),
      child: Row(
        children: [
          SizedBox(
            width: _nameWidth,
            child: Row(
              children: [
                Avatar(m.profile.name, size: 28, dimmed: !m.profile.hasApp),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? '${m.profile.name} •' : m.profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.mulish(
                          11.5,
                          isMe ? FontWeight.w700 : FontWeight.w500,
                          color: isMe ? AppColors.primary : AppColors.secondary,
                        ),
                      ),
                      Text(
                        isOrg
                            ? t('organizer')
                            : '${t('position')} ${m.payoutPosition}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.tiny(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (var cycle = 0; cycle < cycles; cycle++)
            _cellFor(m, cycle),
        ],
      ),
    );
  }

  Widget _cellFor(Member m, int cycle) {
    final p = detail.paymentFor(m.profile.id, cycle);
    final generated = p != null;
    final state = p?.state ?? 'pending';
    final colour = generated ? StatusStyle.colour(state) : AppColors.divider;
    final isRecipient = detail.recipientOf(cycle)?.profile.id == m.profile.id;

    final canTap = generated &&
        (isOrganizer || (m.profile.id == meId && state == 'pending'));

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: _gap),
      child: GestureDetector(
        onTap: canTap ? () => onCellTap(m, cycle, p) : null,
        child: Container(
          height: _cell,
          width: _cell,
          decoration: BoxDecoration(
            color: generated
                ? colour.withValues(alpha: state == 'confirmed' ? .16 : .12)
                : AppColors.light.withValues(alpha: .5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isRecipient
                  ? AppColors.support
                  : colour.withValues(alpha: generated ? .45 : .5),
              width: isRecipient ? 1.8 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: generated
              ? Icon(StatusStyle.icon(state), size: 18, color: colour)
              : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _legend() {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      children: [
        for (final s in ['confirmed', 'claimed', 'pending', 'late'])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 10,
                width: 10,
                decoration: BoxDecoration(
                  color: StatusStyle.colour(s),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 5),
              Text(StatusStyle.label(s), style: AppText.tiny()),
            ],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.workspace_premium_rounded,
                size: 12, color: AppColors.support),
            const SizedBox(width: 4),
            Text(t('pot'), style: AppText.tiny()),
          ],
        ),
      ],
    );
  }
}
