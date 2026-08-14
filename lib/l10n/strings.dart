import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Language state. Urdu is the default — this app is for people who are
/// more comfortable in Urdu than English.
class Lang {
  static final ValueNotifier<bool> isUrdu = ValueNotifier<bool>(true);

  static const _key = 'baari_lang_urdu';

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    isUrdu.value = p.getBool(_key) ?? true;
  }

  static Future<void> set(bool urdu) async {
    isUrdu.value = urdu;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_key, urdu);
  }

  static TextDirection get direction =>
      isUrdu.value ? TextDirection.rtl : TextDirection.ltr;

  static String get fontFamily => isUrdu.value ? 'NotoNastaliqUrdu' : 'Mulish';
}

/// `t('key')` — the only way strings reach the UI.
String t(String key) {
  final map = Lang.isUrdu.value ? _ur : _en;
  return map[key] ?? _en[key] ?? key;
}

/// Interpolating variant: t2('due_msg', {'name': 'Ayesha'})
String t2(String key, Map<String, String> vars) {
  var s = t(key);
  vars.forEach((k, v) => s = s.replaceAll('{$k}', v));
  return s;
}

const Map<String, String> _en = {
  'app_name': 'Hisaab',
  'tagline': 'Clear accounts, clear friendships',

  // auth
  'login': 'Login',
  'signup': 'Create Account',
  'login_welcome': 'Welcome back',
  'signup_welcome': 'Enter your details and start your committee',
  'phone': 'Phone number',
  'phone_hint': '0300-1234567',
  'password': 'Password',
  'full_name': 'Full name',
  'city': 'City (optional)',
  'no_account': "Don't have an account?",
  'have_account': 'Already have an account?',
  'logout': 'Log out',
  'invalid_phone': 'Enter a valid Pakistani mobile number (03XXXXXXXXX)',
  'short_password': 'Password must be at least 6 characters',
  'name_required': 'Please enter your name',
  'wrong_login': 'Wrong phone number or password',
  'phone_taken': 'This number is already registered — log in instead',

  // nav
  'nav_home': 'Home',
  'nav_committees': 'Committees',
  'nav_score': 'Score',
  'nav_profile': 'Profile',

  // home
  'greeting': 'Assalam-o-Alaikum',
  'due_now': 'Due now',
  'nothing_due': 'Nothing due right now',
  'all_settled': 'You are all settled. Shabash!',
  'your_turn_month': 'Your baari',
  'total_saved': 'Total contributed',
  'my_committees': 'My committees',
  'no_committees': 'No committees yet',
  'no_committees_body':
      'Start one for your family or friends, or join with an invite code.',
  'create_committee': 'Create committee',
  'join_committee': 'Join with code',
  'alerts': 'Needs attention',

  // committee
  'committee': 'Committee',
  'members': 'Members',
  'ledger': 'Ledger',
  'timeline': 'History',
  'monthly': 'Monthly',
  'per_month': '/month',
  'pot': 'Pot',
  'cycle_of': 'Month {a} of {b}',
  'invite_code': 'Invite code',
  'share_invite': 'Share invite',
  'add_member': 'Add member',
  'add_member_body':
      'They do not need the app yet. Add them now — when they install Hisaab and register with this number, all their history is waiting.',
  'mark_paid': 'I have paid',
  'confirm': 'Confirm',
  'confirmed': 'Confirmed',
  'claimed': 'Says paid',
  'pending': 'Pending',
  'overdue': 'Overdue',
  'advance_cycle': 'Close month & start next',
  'advance_confirm':
      'This closes the current month and opens the next one for everyone. Continue?',
  'receives_this_month': 'gets the pot this month',
  'you_receive_this_month': 'You get the pot this month',
  'organizer': 'Organizer',
  'position': 'Turn',
  'no_members_yet': 'No members added yet',

  // reminders
  'remind': 'Remind',
  'remind_all': 'Remind all unpaid on WhatsApp',
  'remind_one': 'Remind on WhatsApp',
  'nobody_to_remind': 'Everyone has paid — nobody to remind',
  'whatsapp_failed': 'Could not open WhatsApp',

  // create
  'committee_name': 'Committee name',
  'committee_name_hint': 'e.g. Gulberg Committee',
  'monthly_amount': 'Monthly amount (PKR)',
  'member_count': 'Number of members',
  'start_month': 'Starting month',
  'create': 'Create',
  'enter_code': 'Enter the 6-character code',
  'join': 'Join',
  'invalid_code': 'No committee found with that code',
  'committee_full': 'This committee is already full',

  // score
  'baari_score': 'Hisaab Score',
  'score_new': 'Building history',
  'score_new_body':
      'Pay your first few instalments on time and your score appears here.',
  'band_excellent': 'Excellent',
  'band_good': 'Good',
  'band_building': 'Building',
  'band_at_risk': 'At risk',
  'score_explainer':
      'Every instalment you pay on time builds a record a lender can actually check — the credit history the bank never gave you.',
  'paid_on_time': 'Paid on time',
  'total_due': 'Total instalments',
  'currently_late': 'Currently late',

  // profile
  'language': 'Language',
  'english': 'English',
  'urdu': 'اردو',
  'profile': 'Profile',

  // general
  'cancel': 'Cancel',
  'save': 'Save',
  'retry': 'Retry',
  'loading': 'Loading…',
  'error_generic': 'Something went wrong',
  'offline_note': 'Showing your last saved copy — you appear to be offline',
  'copied': 'Copied',
  'rs': 'Rs',
};

const Map<String, String> _ur = {
  'app_name': 'حساب',
  'tagline': 'حساب صاف، رشتے صاف',

  'login': 'لاگ اِن',
  'signup': 'نیا اکاؤنٹ',
  'login_welcome': 'خوش آمدید',
  'signup_welcome': 'اپنی تفصیل درج کریں اور کمیٹی شروع کریں',
  'phone': 'موبائل نمبر',
  'phone_hint': '0300-1234567',
  'password': 'پاس ورڈ',
  'full_name': 'پورا نام',
  'city': 'شہر (اختیاری)',
  'no_account': 'اکاؤنٹ نہیں ہے؟',
  'have_account': 'پہلے سے اکاؤنٹ ہے؟',
  'logout': 'لاگ آؤٹ',
  'invalid_phone': 'درست موبائل نمبر درج کریں (03XXXXXXXXX)',
  'short_password': 'پاس ورڈ کم از کم 6 حروف کا ہو',
  'name_required': 'اپنا نام درج کریں',
  'wrong_login': 'نمبر یا پاس ورڈ غلط ہے',
  'phone_taken': 'یہ نمبر پہلے سے رجسٹرڈ ہے — لاگ اِن کریں',

  'nav_home': 'ہوم',
  'nav_committees': 'کمیٹیاں',
  'nav_score': 'اسکور',
  'nav_profile': 'پروفائل',

  'greeting': 'السلام علیکم',
  'due_now': 'ابھی واجب الادا',
  'nothing_due': 'ابھی کچھ واجب الادا نہیں',
  'all_settled': 'آپ کا حساب صاف ہے۔ شاباش!',
  'your_turn_month': 'آپ کی باری',
  'total_saved': 'کل جمع شدہ',
  'my_committees': 'میری کمیٹیاں',
  'no_committees': 'ابھی کوئی کمیٹی نہیں',
  'no_committees_body':
      'اپنے گھر والوں یا دوستوں کے لیے کمیٹی شروع کریں، یا کوڈ سے شامل ہوں۔',
  'create_committee': 'نئی کمیٹی بنائیں',
  'join_committee': 'کوڈ سے شامل ہوں',
  'alerts': 'توجہ درکار',

  'committee': 'کمیٹی',
  'members': 'ممبران',
  'ledger': 'حساب',
  'timeline': 'تاریخ',
  'monthly': 'ماہانہ',
  'per_month': '/ماہ',
  'pot': 'کل رقم',
  'cycle_of': 'مہینہ {a} از {b}',
  'invite_code': 'دعوتی کوڈ',
  'share_invite': 'کوڈ بھیجیں',
  'add_member': 'ممبر شامل کریں',
  'add_member_body':
      'ان کے پاس ابھی ایپ ہونا ضروری نہیں۔ ابھی شامل کریں — جب وہ اسی نمبر سے حساب انسٹال کریں گے، ان کا سارا ریکارڈ موجود ہوگا۔',
  'mark_paid': 'میں نے جمع کروا دی',
  'confirm': 'تصدیق کریں',
  'confirmed': 'تصدیق شدہ',
  'claimed': 'ادائیگی کا دعویٰ',
  'pending': 'باقی',
  'overdue': 'تاخیر',
  'advance_cycle': 'مہینہ بند کر کے اگلا شروع کریں',
  'advance_confirm':
      'اس سے موجودہ مہینہ بند ہو جائے گا اور سب کے لیے اگلا مہینہ کھل جائے گا۔ جاری رکھیں؟',
  'receives_this_month': 'کو اس مہینے رقم ملے گی',
  'you_receive_this_month': 'اس مہینے رقم آپ کو ملے گی',
  'organizer': 'منتظم',
  'position': 'باری',
  'no_members_yet': 'ابھی کوئی ممبر شامل نہیں',

  'remind': 'یاد دہانی',
  'remind_all': 'تمام باقی ممبران کو واٹس ایپ کریں',
  'remind_one': 'واٹس ایپ پر یاد دہانی',
  'nobody_to_remind': 'سب نے جمع کروا دی — کوئی باقی نہیں',
  'whatsapp_failed': 'واٹس ایپ نہیں کھل سکا',

  'committee_name': 'کمیٹی کا نام',
  'committee_name_hint': 'مثلاً گلبرگ کمیٹی',
  'monthly_amount': 'ماہانہ رقم (روپے)',
  'member_count': 'ممبران کی تعداد',
  'start_month': 'شروع کا مہینہ',
  'create': 'بنائیں',
  'enter_code': '6 حروف کا کوڈ درج کریں',
  'join': 'شامل ہوں',
  'invalid_code': 'اس کوڈ سے کوئی کمیٹی نہیں ملی',
  'committee_full': 'یہ کمیٹی مکمل ہو چکی ہے',

  'baari_score': 'حساب اسکور',
  'score_new': 'ریکارڈ بن رہا ہے',
  'score_new_body':
      'پہلی چند قسطیں وقت پر جمع کروائیں، آپ کا اسکور یہاں ظاہر ہوگا۔',
  'band_excellent': 'بہترین',
  'band_good': 'اچھا',
  'band_building': 'بن رہا ہے',
  'band_at_risk': 'خطرے میں',
  'score_explainer':
      'ہر وقت پر دی گئی قسط ایک ایسا ریکارڈ بناتی ہے جو بینک بھی دیکھ سکے — وہ کریڈٹ ہسٹری جو آپ کو کبھی نہیں ملی۔',
  'paid_on_time': 'وقت پر ادا',
  'total_due': 'کل قسطیں',
  'currently_late': 'اس وقت تاخیر',

  'language': 'زبان',
  'english': 'English',
  'urdu': 'اردو',
  'profile': 'پروفائل',

  'cancel': 'منسوخ',
  'save': 'محفوظ کریں',
  'retry': 'دوبارہ کوشش',
  'loading': 'انتظار کریں…',
  'error_generic': 'کچھ غلط ہو گیا',
  'offline_note': 'آخری محفوظ شدہ معلومات — انٹرنیٹ دستیاب نہیں',
  'copied': 'کاپی ہو گیا',
  'rs': 'روپے',
};
