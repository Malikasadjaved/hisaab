import 'package:flutter/material.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/format.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'committee_screen.dart';
import 'join_screen.dart';

class CommitteesScreen extends StatefulWidget {
  const CommitteesScreen({
    super.key,
    required this.profile,
    required this.revision,
    required this.onChanged,
  });

  final Profile profile;
  final int revision;
  final VoidCallback onChanged;

  @override
  State<CommitteesScreen> createState() => _CommitteesScreenState();
}

class _CommitteesScreenState extends State<CommitteesScreen> {
  late Future<DashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = HisaabRepository.instance.dashboard(widget.profile.id);
  }

  @override
  void didUpdateWidget(covariant CommitteesScreen old) {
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
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Row(
              children: [
                Expanded(child: Text(t('my_committees'), style: AppText.h2())),
                TextButton.icon(
                  onPressed: _openJoin,
                  icon: const Icon(Icons.tag, size: 16),
                  label: Text(t('join_committee')),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => _reload(),
              child: FutureBuilder<DashboardData>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.primary));
                  }
                  if (snap.hasError) {
                    return ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        ErrorNote(t('error_generic')),
                        const SizedBox(height: 14),
                        OutlinedButton(
                            onPressed: _reload, child: Text(t('retry'))),
                      ],
                    );
                  }

                  final d = snap.data!;
                  if (d.committees.isEmpty) {
                    return ListView(
                      children: [
                        const SizedBox(height: 40),
                        EmptyState(
                          icon: Icons.groups_2_outlined,
                          title: t('no_committees'),
                          body: t('no_committees_body'),
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 100),
                    itemCount: d.committees.length,
                    itemBuilder: (context, i) => _tile(d, d.committees[i]),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(DashboardData d, Committee c) {
    final progress = c.memberLimit == 0
        ? 0.0
        : (c.currentCycle / c.memberLimit).clamp(0.0, 1.0);
    final pct = (progress * 100).round();
    final myMonth = d.myBaariMonth(c);
    final isOrganizer = c.organizerId == widget.profile.id;

    return GestureDetector(
      onTap: () => _open(c.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(c.name,
                      style: AppText.h3(), overflow: TextOverflow.ellipsis),
                ),
                if (isOrganizer)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(t('organizer'),
                        style: AppText.tiny(AppColors.primary)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${Fmt.pkr(c.monthlyAmount)}${t('per_month')} · '
              '${t('pot')} ${Fmt.pkr(c.monthlyAmount * c.memberLimit)}',
              style: AppText.small(),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AppColors.light,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        c.isComplete ? AppColors.paid : AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text('$pct%', style: AppText.smallMed(AppColors.primary)),
              ],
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
                  Text('${t('your_turn_month')}: ${Fmt.month(myMonth)}',
                      style: AppText.tiny(AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(String id) async {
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
}
