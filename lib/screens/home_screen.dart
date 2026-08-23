import 'package:flutter/material.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/format.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'committee_screen.dart';
import 'create_screen.dart';
import 'join_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.profile,
    required this.revision,
    required this.onChanged,
  });

  final Profile profile;
  final int revision;
  final VoidCallback onChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<DashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = HisaabRepository.instance.dashboard(widget.profile.id);
  }

  @override
  void didUpdateWidget(covariant HomeScreen old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision) _reload();
  }

  void _reload() {
    setState(() {
      _future = HisaabRepository.instance.dashboard(widget.profile.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => _reload(),
        child: FutureBuilder<DashboardData>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary));
            }
            if (snap.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 60),
                  ErrorNote(t('error_generic')),
                  const SizedBox(height: 14),
                  OutlinedButton(
                      onPressed: _reload, child: Text(t('retry'))),
                ],
              );
            }

            final d = snap.data!;
            final due = d.dueNow();
            final dueTotal = due.fold<int>(0, (s, p) => s + p.amount);
            final overdue = d.overdue();

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              children: [
                _header(),
                const SizedBox(height: 16),
                _heroBanner(),
                const SizedBox(height: 16),
                _dueCard(d, due, dueTotal),
                const SizedBox(height: 14),
                _quickActions(),
                const SizedBox(height: 16),
                _statsRow(d),
                if (overdue.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  SectionTitle(t('alerts')),
                  ...overdue.map((p) => _alertRow(d, p)),
                ],
                const SizedBox(height: 22),
                SectionTitle(
                  t('my_committees'),
                  trailing: TextButton.icon(
                    onPressed: _openJoin,
                    icon: const Icon(Icons.tag, size: 16),
                    label: Text(t('join_committee')),
                  ),
                ),
                if (d.committees.isEmpty)
                  EmptyState(
                    icon: Icons.groups_2_outlined,
                    title: t('no_committees'),
                    body: t('no_committees_body'),
                  )
                else
                  ...d.committees.map((c) => _committeeCard(d, c)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('greeting'), style: AppText.small()),
              const SizedBox(height: 2),
              Text(widget.profile.name,
                  style: AppText.h2(), overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        Avatar(widget.profile.name, size: 46),
      ],
    );
  }

  Widget _heroBanner() {
    final urdu = Lang.isUrdu.value;
    return Container(
      height: 135,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .15),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/committee_banner.jpg',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                decoration: AppTheme.gradientCard(),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: .85),
                    AppColors.primary.withValues(alpha: .35),
                  ],
                  begin: urdu ? Alignment.centerRight : Alignment.centerLeft,
                  end: urdu ? Alignment.centerLeft : Alignment.centerRight,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.support,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      urdu ? 'محفوظ ڈیجیٹل کمیٹی' : 'Safe Digital ROSCA',
                      style: AppText.tiny(AppColors.secondary),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    urdu ? 'اپنی کمیٹی کا مکمل حساب' : 'Transparent & On-Record',
                    style: AppText.mulish(16, FontWeight.w700,
                        color: AppColors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    urdu
                        ? 'ہر مہینے کی قسط اور باری کا پکا ثبوت'
                        : 'Track payouts, dues & build your score',
                    style: AppText.mulish(11, FontWeight.w500,
                        color: AppColors.white.withValues(alpha: .9)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickActions() {
    return Row(
      children: [
        Expanded(
          child: _actionTile(
            icon: Icons.add_circle_outline_rounded,
            label: t('create_committee'),
            color: const Color(0xFF7C3AED),
            onTap: _openCreate,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _actionTile(
            icon: Icons.tag_rounded,
            label: t('join_committee'),
            color: const Color(0xFF2563EB),
            onTap: _openJoin,
          ),
        ),
      ],
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: AppText.mulish(12, FontWeight.w700,
                    color: AppColors.secondary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The kit's featured gradient tile, carrying the one number that matters.
  Widget _dueCard(DashboardData d, List<Payment> due, int total) {
    final nothing = due.isEmpty;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.gradientCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(nothing ? Icons.verified_rounded : Icons.event_available,
                  color: AppColors.support, size: 18),
              const SizedBox(width: 8),
              Text(nothing ? t('nothing_due') : t('due_now'),
                  style: AppText.smallMed(AppColors.white)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            nothing ? t('all_settled') : Fmt.pkr(total),
            style: AppText.mulish(nothing ? 17 : 32, FontWeight.w700,
                color: AppColors.white),
          ),
          if (!nothing) ...[
            const SizedBox(height: 6),
            Text(
              due.length == 1
                  ? _committeeName(d, due.first.committeeId)
                  : '${due.length} × ${t('committee')}',
              style: AppText.small(AppColors.white.withValues(alpha: .85)),
            ),
          ],
        ],
      ),
    );
  }

  String _committeeName(DashboardData d, String id) =>
      d.committees.firstWhere((c) => c.id == id,
          orElse: () => const Committee(
              id: '',
              name: '',
              monthlyAmount: 0,
              memberLimit: 0,
              startMonth: '',
              inviteCode: '',
              organizerId: '',
              status: 'forming',
              currentCycle: 0)).name;

  Widget _statsRow(DashboardData d) {
    return Row(
      children: [
        Expanded(
          child: _statTile(
            icon: Icons.savings_outlined,
            label: t('total_saved'),
            value: Fmt.pkr(d.totalContributed()),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statTile(
            icon: Icons.verified_rounded,
            label: t('baari_score'),
            value: d.score.score?.toString() ?? '—',
          ),
        ),
      ],
    );
  }

  Widget _statTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(value, style: AppText.h3(), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label,
              style: AppText.tiny(), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _alertRow(DashboardData d, Payment p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.late.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.late.withValues(alpha: .25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.priority_high_rounded,
              color: AppColors.late, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_committeeName(d, p.committeeId),
                    style: AppText.bodyMed(), overflow: TextOverflow.ellipsis),
                Text(
                  '${Fmt.pkr(p.amount)} · ${t('overdue')} · ${Fmt.date(p.dueDate)}',
                  style: AppText.small(AppColors.late),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _committeeCard(DashboardData d, Committee c) {
    final myMonth = d.myBaariMonth(c);
    final totalCycles = c.memberLimit;
    final progress =
        totalCycles == 0 ? 0.0 : (c.currentCycle / totalCycles).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: () => _openCommittee(c.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.card(),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.groups_rounded,
                      color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name,
                          style: AppText.h3(), overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(
                        '${Fmt.pkr(c.monthlyAmount)}${t('per_month')} · ${c.memberLimit} ${t('members')}',
                        style: AppText.small(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Lang.isUrdu.value
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: AppColors.text,
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: AppColors.light,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  t2('cycle_of', {
                    'a': '${c.currentCycle + 1}',
                    'b': '${c.memberLimit}',
                  }),
                  style: AppText.tiny(),
                ),
                const Spacer(),
                if (myMonth != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.support.withValues(alpha: .25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${t('your_turn_month')}: ${Fmt.monthShort(myMonth)}',
                      style: AppText.tiny(AppColors.secondary),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCommittee(String id) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CommitteeScreen(committeeId: id, me: widget.profile),
      ),
    );
    if (changed == true) {
      _reload();
      widget.onChanged();
    }
  }

  Future<void> _openJoin() async {
    final joined = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const JoinScreen()));
    if (joined == true) {
      _reload();
      widget.onChanged();
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const CreateScreen()));
    if (created == true) {
      _reload();
      widget.onChanged();
    }
  }
}
