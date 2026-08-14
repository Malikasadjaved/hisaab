import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import 'format.dart';
import 'phone.dart';

/// WhatsApp reminders over `wa.me` deep links.
///
/// Deliberately NOT the Meta Business API: that needs a registered business,
/// template approval and per-message fees. A deep link costs nothing, needs
/// no approval, and works on every Pakistani phone tonight. The organizer
/// taps send — so nothing is ever sent without a human seeing it first.
class WhatsAppService {
  /// Message for one member who still owes this month.
  static String reminderText({
    required String memberName,
    required String committeeName,
    required String month,
    required int amount,
    required DateTime dueDate,
  }) {
    if (Lang.isUrdu.value) {
      return 'السلام علیکم $memberName،\n\n'
          '*$committeeName* — ${Fmt.month(month)} کی قسط '
          '*${Fmt.pkr(amount)}* ابھی باقی ہے۔\n'
          'آخری تاریخ: ${Fmt.date(dueDate)}۔\n\n'
          'مہربانی کر کے جمع کروا دیں۔ شکریہ۔\n— حساب';
    }
    return 'Assalam-o-Alaikum $memberName,\n\n'
        'Your *$committeeName* instalment for ${Fmt.month(month)} of '
        '*${Fmt.pkr(amount)}* is still pending.\n'
        'Due date: ${Fmt.date(dueDate)}.\n\n'
        'Please deposit it when you can. Thank you.\n— Hisaab';
  }

  /// One message naming everyone still unpaid, for the committee's group.
  static String groupReminderText(CommitteeDetail d) {
    final c = d.committee;
    final unpaid = d.unpaidThisCycle();
    final month = Fmt.addMonths(c.startMonth, c.currentCycle);
    final recipient = d.recipientOf(c.currentCycle);
    final names = unpaid.map((m) => '• ${m.profile.name}').join('\n');

    if (Lang.isUrdu.value) {
      final b = StringBuffer()
        ..writeln('*${c.name}* — ${Fmt.month(month)}')
        ..writeln('ماہانہ قسط: *${Fmt.pkr(c.monthlyAmount)}*');
      if (recipient != null) {
        b.writeln('اس مہینے رقم: *${recipient.profile.name}* کو');
      }
      b
        ..writeln()
        ..writeln('یہ ساتھی ابھی باقی ہیں:')
        ..writeln(names)
        ..writeln()
        ..writeln('مہربانی کر کے جمع کروا دیں۔ شکریہ۔')
        ..write('— حساب');
      return b.toString();
    }

    final b = StringBuffer()
      ..writeln('*${c.name}* — ${Fmt.month(month)}')
      ..writeln('Monthly instalment: *${Fmt.pkr(c.monthlyAmount)}*');
    if (recipient != null) {
      b.writeln('This month the pot goes to: *${recipient.profile.name}*');
    }
    b
      ..writeln()
      ..writeln('Still pending from:')
      ..writeln(names)
      ..writeln()
      ..writeln('Please deposit when you can. Thank you.')
      ..write('— Hisaab');
    return b.toString();
  }

  static String inviteText(Committee c) {
    if (Lang.isUrdu.value) {
      return 'آپ کو *${c.name}* میں شامل ہونے کی دعوت ہے۔\n\n'
          'ماہانہ: *${Fmt.pkr(c.monthlyAmount)}*\n'
          'دعوتی کوڈ: *${c.inviteCode}*\n\n'
          'حساب ایپ کھولیں اور یہ کوڈ درج کریں۔';
    }
    return 'You are invited to join *${c.name}* on Hisaab.\n\n'
        'Monthly: *${Fmt.pkr(c.monthlyAmount)}*\n'
        'Invite code: *${c.inviteCode}*\n\n'
        'Open Hisaab and enter this code to join.';
  }

  /// Opens a WhatsApp chat with that member, message pre-filled.
  /// Returns false if WhatsApp could not be opened.
  static Future<bool> openChat({
    required String phone,
    required String message,
  }) async {
    final normalised = PhoneUtils.normalise(phone);
    if (normalised == null) return false;
    final uri = Uri.parse(
      'https://wa.me/${PhoneUtils.toWhatsApp(normalised)}'
      '?text=${Uri.encodeComponent(message)}',
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Share sheet — lets the organizer drop the message straight into the
  /// committee's existing WhatsApp group.
  static Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}
