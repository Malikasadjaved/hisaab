import '../config/env.dart';

/// Pakistani mobile numbers arrive in every shape a human can type them.
/// Everything is canonicalised to `03XXXXXXXXX` (11 digits) before it is
/// stored, matched against a ghost profile, or turned into an auth email.
class PhoneUtils {
  /// Accepts 0300-1234567, +92 300 1234567, 92 300 1234567, 3001234567.
  /// Returns null when it is not a valid PK mobile number.
  static String? normalise(String raw) {
    var d = raw.replaceAll(RegExp(r'[^0-9]'), '');

    if (d.startsWith('0092')) d = d.substring(4);
    if (d.startsWith('92') && d.length == 12) d = d.substring(2);
    if (d.length == 10 && d.startsWith('3')) d = '0$d';

    // PK mobiles are 11 digits and always begin 03.
    if (d.length != 11) return null;
    if (!d.startsWith('03')) return null;
    return d;
  }

  static bool isValid(String raw) => normalise(raw) != null;

  /// Supabase has no free phone auth (OTP needs a paid SMS provider), so the
  /// number becomes a synthetic email: 03001234567 -> 03001234567@hisaab.pk.
  /// Real Supabase auth, real JWT, real RLS — phone-number UX, Rs 0 of SMS.
  static String toEmail(String normalisedPhone) =>
      '$normalisedPhone@${Env.authEmailDomain}';

  /// wa.me needs the international form without a plus: 923001234567.
  static String toWhatsApp(String normalisedPhone) =>
      '92${normalisedPhone.substring(1)}';

  /// 0300-1234567 — how Pakistanis actually read a number back.
  static String pretty(String normalisedPhone) => normalisedPhone.length == 11
      ? '${normalisedPhone.substring(0, 4)}-${normalisedPhone.substring(4)}'
      : normalisedPhone;
}
