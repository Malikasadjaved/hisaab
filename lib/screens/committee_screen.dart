import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/format.dart';
import '../services/phone.dart';
import '../services/whatsapp.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ledger_grid.dart';

class CommitteeScreen extends StatefulWidget {
  const CommitteeScreen({
    super.key,
    required this.committeeId,
    required this.me,
  });

  final String committeeId;
  final Profile me;

  @override
  State<CommitteeScreen> createState() => _CommitteeScreenState();
}

class _CommitteeScreenState extends State<CommitteeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  late Future<CommitteeDetail> _future;
  bool _changed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _load() {
    _future = HisaabRepository.instance.committeeDetail(widget.committeeId);
  }

  Future<void> _reload() async {
    setState(_load);
    await _future;
  }

  /// Wraps a write so every action reloads and surfaces its own error.
  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      _changed = true;
      await _reload();
    } on HisaabException catch (e) {
      if (mounted) await showSnack(context, t(e.key));
    } catch (_) {
      if (mounted) await showSnack(context, t('error_generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(t('committee')),
          leading: IconButton(
            icon: Icon(Lang.isUrdu.value
                ? Icons.arrow_forward_rounded
                : Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(_changed),
          ),
        ),
        body: FutureBuilder<CommitteeDetail>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary));
            }
            if (snap.hasError || !snap.hasData) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ErrorNote(t('error_generic')),
                    const SizedBox(height: 14),
                    OutlinedButton(
                        onPressed: _reload, child: Text(t('retry'))),
                  ],
                ),
              );
            }

            final d = snap.data!;
            final isOrganizer = d.committee.organizerId == widget.me.id;

            return Column(
              children: [
                _headerCard(d, isOrganizer),
                Container(
                  color: AppColors.light,
                  child: TabBar(
                    controller: _tabs,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.text,
                    indicatorColor: AppColors.primary,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelStyle: AppText.mulish(13, FontWeight.w700),
                    unselectedLabelStyle: AppText.mulish(13, FontWeight.w500),
                    tabs: [
                      Tab(text: t('ledger')),
                      Tab(text: t('members')),
                      Tab(text: t('timeline')),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _ledgerTab(d, isOrganizer),
                      _membersTab(d, isOrganizer),
                      _historyTab(d),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ header

  Widget _headerCard(CommitteeDetail d, bool isOrganizer) {
    final c = d.committee;
    final month = Fmt.addMonths(c.startMonth, c.currentCycle);
    final recipient = d.recipientOf(c.currentCycle);
    final iAmRecipient = recipient?.profile.id == widget.me.id;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.gradientCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(c.name,
                    style: AppText.h2(AppColors.white),
                    overflow: TextOverflow.ellipsis),
              ),
              GestureDetector(
                onTap: () => _shareInvite(c),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.ios_share_rounded,
                          size: 13, color: AppColors.white),
                      const SizedBox(width: 6),
                      Text(c.inviteCode,
                          style: AppText.mulish(12, FontWeight.w700,
                              color: AppColors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _headStat(t('monthly'), Fmt.pkr(c.monthlyAmount)),
              const SizedBox(width: 20),
              _headStat(t('pot'), Fmt.pkr(c.monthlyAmount * d.members.length)),
              const SizedBox(width: 20),
              _headStat(
                t('members'),
                '${d.members.length}/${c.memberLimit}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.workspace_premium_rounded,
                    size: 16, color: AppColors.support),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    recipient == null
                        ? Fmt.month(month)
                        : iAmRecipient
                            ? '${Fmt.month(month)} — ${t('you_receive_this_month')}'
                            : '${Fmt.month(month)} — ${recipient.profile.name} ${t('receives_this_month')}',
                    style: AppText.smallMed(AppColors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (isOrganizer) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _headerAction(
                    icon: Icons.person_add_alt_1_rounded,
                    label: t('add_member'),
                    onTap: d.members.length >= c.memberLimit
                        ? null
                        : () => _addMemberSheet(d),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _headerAction(
                    icon: Icons.skip_next_rounded,
                    label: t('advance_cycle'),
                    onTap: c.isComplete ? null : () => _advance(d),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _headStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppText.tiny(AppColors.white.withValues(alpha: .8))),
        const SizedBox(height: 2),
        Text(value, style: AppText.mulish(14, FontWeight.w700,
            color: AppColors.white)),
      ],
    );
  }

  Widget _headerAction({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    final enabled = onTap != null && !_busy;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: enabled ? .18 : .07),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 15,
                color: AppColors.white.withValues(alpha: enabled ? 1 : .5)),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.mulish(11.5, FontWeight.w700,
                    color:
                        AppColors.white.withValues(alpha: enabled ? 1 : .5)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------- tabs

  Widget _ledgerTab(CommitteeDetail d, bool isOrganizer) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
      children: [
        LedgerGrid(
          detail: d,
          meId: widget.me.id,
          isOrganizer: isOrganizer,
          onCellTap: (m, cycle, p) => _cellSheet(d, m, cycle, p, isOrganizer),
        ),
      ],
    );
  }

  Widget _membersTab(CommitteeDetail d, bool isOrganizer) {
    final cycle = d.committee.currentCycle;
    final unpaid = d.unpaidThisCycle();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
      children: [
        if (unpaid.isNotEmpty)
          ElevatedButton.icon(
            onPressed: () => _remindAll(d),
            icon: const Icon(Icons.chat_rounded, size: 18),
            label: Text(t('remind_all')),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.paid.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.paid, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(t('nobody_to_remind'),
                      style: AppText.smallMed(AppColors.paid)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        for (final m in d.members) _memberTile(d, m, cycle, isOrganizer),
      ],
    );
  }

  Widget _memberTile(
      CommitteeDetail d, Member m, int cycle, bool isOrganizer) {
    final p = d.paymentFor(m.profile.id, cycle);
    final state = p?.state ?? 'pending';
    final owes = p != null && !p.isConfirmed;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          Avatar(m.profile.name, dimmed: !m.profile.hasApp),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(m.profile.name,
                          style: AppText.bodyMed(),
                          overflow: TextOverflow.ellipsis),
                    ),
                    if (m.profile.id == d.committee.organizerId) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(t('organizer'),
                            style: AppText.tiny(AppColors.primary)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${PhoneUtils.pretty(m.profile.phone)} · ${t('position')} ${m.payoutPosition}',
                  style: AppText.tiny(),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                StatusChip(state),
              ],
            ),
          ),
          if (owes)
            IconButton(
              tooltip: t('remind_one'),
              onPressed: () => _remindOne(d, m, p),
              icon: const Icon(Icons.chat_rounded,
                  color: AppColors.paid, size: 22),
            ),
        ],
      ),
    );
  }

  Widget _historyTab(CommitteeDetail d) {
    if (d.events.isEmpty) {
      return Center(child: Text(t('loading'), style: AppText.body()));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
      itemCount: d.events.length,
      itemBuilder: (context, i) {
        final e = d.events[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(13),
          decoration: AppTheme.card(radius: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(_eventIcon(e.type),
                    size: 15, color: AppColors.primary),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_eventLabel(e), style: AppText.smallMed()),
                    const SizedBox(height: 2),
                    Text(
                      '${e.actorName ?? ''} · ${Fmt.date(e.createdAt)}',
                      style: AppText.tiny(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _eventIcon(String type) {
    switch (type) {
      case 'payment_confirmed':
        return Icons.check_circle_rounded;
      case 'payment_claimed':
        return Icons.schedule_rounded;
      case 'payment_reverted':
        return Icons.undo_rounded;
      case 'member_added':
      case 'member_joined':
        return Icons.person_add_alt_1_rounded;
      case 'member_activated':
        return Icons.phone_iphone_rounded;
      case 'cycle_advanced':
        return Icons.skip_next_rounded;
      case 'committee_completed':
        return Icons.emoji_events_rounded;
      default:
        return Icons.flag_rounded;
    }
  }

  String _eventLabel(AuditEvent e) {
    final urdu = Lang.isUrdu.value;
    final detail = e.detail == null ? '' : ' — ${e.detail}';
    switch (e.type) {
      case 'committee_created':
        return (urdu ? 'کمیٹی بنائی گئی' : 'Committee created') + detail;
      case 'member_added':
        return (urdu ? 'ممبر شامل کیا گیا' : 'Member added') + detail;
      case 'member_joined':
        return (urdu ? 'ممبر شامل ہوا' : 'Member joined') + detail;
      case 'member_activated':
        return (urdu ? 'ممبر نے ایپ انسٹال کر لی' : 'Member is now on the app') +
            detail;
      case 'payment_claimed':
        return (urdu ? 'ادائیگی کا دعویٰ' : 'Payment claimed') + detail;
      case 'payment_confirmed':
        return (urdu ? 'ادائیگی کی تصدیق' : 'Payment confirmed') + detail;
      case 'payment_reverted':
        return (urdu ? 'تصدیق واپس لی گئی' : 'Confirmation reverted') + detail;
      case 'cycle_advanced':
        return (urdu ? 'اگلا مہینہ شروع' : 'Next month opened') + detail;
      case 'committee_completed':
        return urdu ? 'کمیٹی مکمل ہو گئی' : 'Committee completed';
      default:
        return e.type + detail;
    }
  }

  // ---------------------------------------------------------------- actions

  Future<void> _cellSheet(CommitteeDetail d, Member m, int cycle,
      Payment? p, bool isOrganizer) async {
    if (p == null) return;
    final month = Fmt.addMonths(d.committee.startMonth, cycle);
    final isMe = m.profile.id == widget.me.id;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 18,
          bottom: 20 + MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Avatar(m.profile.name, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.profile.name, style: AppText.h3()),
                      Text(Fmt.month(month), style: AppText.small()),
                    ],
                  ),
                ),
                StatusChip(p.state),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(Fmt.pkr(p.amount), style: AppText.h2()),
                const Spacer(),
                Text('${t('due_now')}: ${Fmt.date(p.dueDate)}',
                    style: AppText.small()),
              ],
            ),
            const SizedBox(height: 18),
            if (isMe && p.state == 'pending')
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _act(() => HisaabRepository.instance
                      .claimPayment(d.committee.id, cycle));
                },
                icon: const Icon(Icons.pan_tool_alt_rounded, size: 18),
                label: Text(t('mark_paid')),
              ),
            if (isOrganizer && !p.isConfirmed) ...[
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.paid),
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _act(() => HisaabRepository.instance
                      .confirmPayment(d.committee.id, cycle, m.profile.id));
                },
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(t('confirm')),
              ),
            ],
            if (isOrganizer && p.isConfirmed) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _act(() => HisaabRepository.instance
                      .unconfirmPayment(d.committee.id, cycle, m.profile.id));
                },
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: Text(Lang.isUrdu.value
                    ? 'تصدیق واپس لیں'
                    : 'Undo confirmation'),
              ),
            ],
            if (isOrganizer && !p.isConfirmed) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _remindOne(d, m, p);
                },
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: Text(t('remind_one')),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _remindOne(CommitteeDetail d, Member m, Payment? p) async {
    final cycle = d.committee.currentCycle;
    final payment = p ?? d.paymentFor(m.profile.id, cycle);
    final month = Fmt.addMonths(d.committee.startMonth, cycle);

    final text = WhatsAppService.reminderText(
      memberName: m.profile.name,
      committeeName: d.committee.name,
      month: month,
      amount: payment?.amount ?? d.committee.monthlyAmount,
      dueDate: payment?.dueDate ?? DateTime.now(),
    );

    final ok = await WhatsAppService.openChat(
        phone: m.profile.phone, message: text);
    if (!ok && mounted) await showSnack(context, t('whatsapp_failed'));
  }

  Future<void> _remindAll(CommitteeDetail d) async {
    await WhatsAppService.shareText(
      WhatsAppService.groupReminderText(d),
      subject: d.committee.name,
    );
  }

  Future<void> _shareInvite(Committee c) async {
    await WhatsAppService.shareText(WhatsAppService.inviteText(c));
  }

  Future<void> _advance(CommitteeDetail d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(t('advance_cycle'), style: AppText.h3()),
        content: Text(t('advance_confirm'), style: AppText.body()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('confirm')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _act(
          () => HisaabRepository.instance.advanceCycle(d.committee.id));
    }
  }

  Future<void> _addMemberSheet(CommitteeDetail d) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 18,
            bottom: 20 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t('add_member'), style: AppText.h3()),
              const SizedBox(height: 6),
              Text(t('add_member_body'), style: AppText.small()),
              const SizedBox(height: 16),
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                style: AppText.bodyMed(AppColors.secondary),
                decoration: InputDecoration(labelText: t('full_name')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                style: AppText.bodyMed(AppColors.secondary),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]')),
                  LengthLimitingTextInputFormatter(16),
                ],
                decoration: InputDecoration(
                  labelText: t('phone'),
                  hintText: t('phone_hint'),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 14),
                ErrorNote(error!),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () async {
                  if (name.text.trim().isEmpty) {
                    setSheet(() => error = t('name_required'));
                    return;
                  }
                  if (!PhoneUtils.isValid(phone.text)) {
                    setSheet(() => error = t('invalid_phone'));
                    return;
                  }
                  Navigator.pop(sheetContext);
                  await _act(() => HisaabRepository.instance.addMember(
                        committeeId: d.committee.id,
                        name: name.text,
                        phone: phone.text,
                      ));
                },
                child: Text(t('add_member')),
              ),
            ],
          ),
        ),
      ),
    );

    name.dispose();
    phone.dispose();
  }
}
