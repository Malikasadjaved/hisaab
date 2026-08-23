import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    setState(() => _error = null);
    if (_code.text.trim().length < 4) {
      setState(() => _error = t('invalid_code'));
      return;
    }

    setState(() => _busy = true);
    try {
      await HisaabRepository.instance.joinCommittee(_code.text);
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
        title: Text(t('join_committee')),
        leading: IconButton(
          icon: Icon(Lang.isUrdu.value
              ? Icons.arrow_forward_rounded
              : Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 30, 24, 40),
        children: [
          // 3D Join Code Illustration
          Center(
            child: Container(
              height: 130,
              width: 130,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.divider),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: .06),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/images/join_code.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppColors.primarySoft,
                    child: const Icon(Icons.tag_rounded,
                        size: 40, color: AppColors.primary),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(t('enter_code'),
              textAlign: TextAlign.center, style: AppText.h2()),
          const SizedBox(height: 6),
          Text(
            Lang.isUrdu.value
                ? 'کمیٹی ایڈمن کا دیا ہوا 6 ہندسوں کا کوڈ درج کریں'
                : 'Enter the 6-character code shared by your organizer',
            textAlign: TextAlign.center,
            style: AppText.small(),
          ),
          const SizedBox(height: 22),
          TextField(
            controller: _code,
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
              LengthLimitingTextInputFormatter(6),
              TextInputFormatter.withFunction((oldV, newV) =>
                  newV.copyWith(text: newV.text.toUpperCase())),
            ],
            style: AppText.mulish(24, FontWeight.w700,
                color: AppColors.secondary, letterSpacing: 8),
            decoration: const InputDecoration(hintText: 'A1B2C3'),
            onSubmitted: (_) => _join(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 18),
            ErrorNote(_error!),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _busy ? null : _join,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white),
                  )
                : Text(t('join')),
          ),
        ],
      ),
    );
  }
}
