import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../services/format.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class CreateScreen extends StatefulWidget {
  const CreateScreen({super.key});

  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen> {
  final _name = TextEditingController();
  final _amount = TextEditingController(text: '5000');

  int _members = 6;
  late String _startMonth;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startMonth = Fmt.currentMonth();
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  int get _amountValue => int.tryParse(_amount.text.trim()) ?? 0;

  Future<void> _create() async {
    setState(() => _error = null);

    if (_name.text.trim().isEmpty) {
      setState(() => _error = t('name_required'));
      return;
    }
    if (_amountValue <= 0) {
      setState(() => _error = t('monthly_amount'));
      return;
    }

    setState(() => _busy = true);
    try {
      await HisaabRepository.instance.createCommittee(
        name: _name.text,
        monthlyAmount: _amountValue,
        memberCount: _members,
        startMonth: _startMonth,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on HisaabException catch (e) {
      setState(() => _error = t(e.key));
    } catch (_) {
      setState(() => _error = t('error_generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t('create_committee')),
        leading: IconButton(
          icon: Icon(Lang.isUrdu.value
              ? Icons.arrow_forward_rounded
              : Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            style: AppText.bodyMed(AppColors.secondary),
            decoration: InputDecoration(
              labelText: t('committee_name'),
              hintText: t('committee_name_hint'),
              prefixIcon: const Icon(Icons.groups_rounded,
                  color: AppColors.text, size: 20),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            style: AppText.bodyMed(AppColors.secondary),
            decoration: InputDecoration(
              labelText: t('monthly_amount'),
              prefixIcon: const Icon(Icons.payments_outlined,
                  color: AppColors.text, size: 20),
            ),
          ),
          const SizedBox(height: 20),

          Text(t('member_count'), style: AppText.bodyMed()),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: _members.toDouble(),
                  min: 2,
                  max: 20,
                  divisions: 18,
                  activeColor: AppColors.primary,
                  inactiveColor: AppColors.divider,
                  label: '$_members',
                  onChanged: (v) => setState(() => _members = v.round()),
                ),
              ),
              Container(
                width: 46,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$_members', style: AppText.h3(AppColors.primary)),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Text(t('start_month'), style: AppText.bodyMed()),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final m = Fmt.addMonths(Fmt.currentMonth(), i);
                final active = m == _startMonth;
                return GestureDetector(
                  onTap: () => setState(() => _startMonth = m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: active
                              ? AppColors.primary
                              : AppColors.divider),
                    ),
                    child: Text(
                      Fmt.month(m),
                      style: AppText.mulish(12.5, FontWeight.w600,
                          color: active ? AppColors.white : AppColors.text),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 22),
          _summary(),

          if (_error != null) ...[
            const SizedBox(height: 16),
            ErrorNote(_error!),
          ],

          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: _busy ? null : _create,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white),
                  )
                : Text(t('create')),
          ),
        ],
      ),
    );
  }

  /// Shows the maths a committee organizer does in their head, so the
  /// numbers are agreed before anyone hands over cash.
  Widget _summary() {
    final pot = _amountValue * _members;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          _row(t('pot'), Fmt.pkr(pot)),
          const SizedBox(height: 10),
          _row(
            Lang.isUrdu.value ? 'دورانیہ' : 'Duration',
            Lang.isUrdu.value ? '$_members مہینے' : '$_members months',
          ),
          const SizedBox(height: 10),
          _row(
            Lang.isUrdu.value ? 'آخری مہینہ' : 'Last month',
            Fmt.month(Fmt.addMonths(_startMonth, _members - 1)),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Row(
        children: [
          Expanded(child: Text(label, style: AppText.body())),
          Text(value, style: AppText.bodyMed()),
        ],
      );
}
