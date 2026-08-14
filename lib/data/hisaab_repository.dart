import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import '../services/phone.dart';

/// Thrown with a key the UI can translate, never a raw Postgres string.
class HisaabException implements Exception {
  final String key;
  final String? raw;
  HisaabException(this.key, [this.raw]);
  @override
  String toString() => key;
}

/// The only file that talks to the network.
///
/// Every write goes through a `security definer` RPC, so authorisation is
/// enforced by Postgres rather than by this client — a tampered APK cannot
/// confirm someone else's payment.
class HisaabRepository {
  HisaabRepository._();
  static final instance = HisaabRepository._();

  SupabaseClient get _db => Supabase.instance.client;

  Session? get session => _db.auth.currentSession;
  bool get isLoggedIn => session != null;

  Profile? _cachedProfile;
  Profile? get cachedProfile => _cachedProfile;

  // ------------------------------------------------------------------ auth

  Future<Profile> signUp({
    required String name,
    required String phone,
    required String password,
    String? city,
  }) async {
    final normalised = PhoneUtils.normalise(phone);
    if (normalised == null) throw HisaabException('invalid_phone');

    final cleanCity =
        (city == null || city.trim().isEmpty) ? null : city.trim();

    try {
      // The name/city ride along as metadata so the on_auth_user_created
      // trigger can build the profile in the same transaction as the auth
      // user — the app never has to win a race against its own navigation.
      final res = await _db.auth.signUp(
        email: PhoneUtils.toEmail(normalised),
        password: password,
        data: {
          'name': name.trim(),
          'city': ?cleanCity,
        },
      );
      if (res.session == null) {
        // Happens when "Confirm email" is still ON in the Supabase dashboard.
        throw HisaabException('error_generic',
            'No session after signUp — turn OFF Confirm email in Supabase.');
      }
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('already registered') || m.contains('already exists')) {
        throw HisaabException('phone_taken', e.message);
      }
      throw HisaabException('error_generic', e.message);
    }

    // Repair path only: if the trigger is missing or bailed out, this creates
    // or claims the profile. It is idempotent and must never fail the signup,
    // because myProfile() below is what actually decides success.
    try {
      await _db.rpc('register_profile_logged', params: {
        'p_name': name.trim(),
        'p_phone': normalised,
        'p_city': cleanCity,
      });
    } catch (_) {
      // ignored on purpose — see above
    }

    return await myProfile(retries: 4);
  }

  Future<Profile> signIn({
    required String phone,
    required String password,
  }) async {
    final normalised = PhoneUtils.normalise(phone);
    if (normalised == null) throw HisaabException('invalid_phone');

    try {
      await _db.auth.signInWithPassword(
        email: PhoneUtils.toEmail(normalised),
        password: password,
      );
    } on AuthException catch (e) {
      throw HisaabException('wrong_login', e.message);
    }
    return await myProfile();
  }

  Future<void> signOut() async {
    _cachedProfile = null;
    await _db.auth.signOut();
  }

  /// [retries] covers the brief window just after signUp where the auth user
  /// exists but its profile row has not landed yet. Zero for plain logins,
  /// where a missing row is a genuine error rather than a timing artefact.
  Future<Profile> myProfile({int retries = 0}) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw HisaabException('wrong_login');

    Map<String, dynamic>? row;
    for (var attempt = 0; attempt <= retries; attempt++) {
      row = await _db.from('profiles').select().eq('auth_id', uid).maybeSingle();
      if (row != null) break;
      if (attempt < retries) {
        await Future<void>.delayed(Duration(milliseconds: 250 * (attempt + 1)));
      }
    }

    if (row == null) throw HisaabException('error_generic', 'no profile row');
    _cachedProfile = Profile.fromMap(row);
    return _cachedProfile!;
  }

  // ------------------------------------------------------------ committees

  Future<List<Committee>> myCommittees() async {
    // RLS already restricts this to committees the caller belongs to.
    final rows = await _db
        .from('committees')
        .select()
        .order('created_at', ascending: false);
    return (rows as List)
        .map((r) => Committee.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  /// One round trip for the whole dashboard.
  Future<DashboardData> dashboard(String profileId) async {
    // Explicit <dynamic>: the rpc builder and the select builders are
    // different generic types, so inference cannot pick one.
    final results = await Future.wait<dynamic>([
      _db.from('committees').select().order('created_at', ascending: false),
      _db.from('payments').select().eq('user_id', profileId),
      _db
          .from('memberships')
          .select('committee_id, payout_position')
          .eq('user_id', profileId),
      _db.rpc('baari_score', params: {'p_user': profileId}),
    ]);

    final committees = (results[0] as List)
        .map((r) => Committee.fromMap(r as Map<String, dynamic>))
        .toList();
    final payments = (results[1] as List)
        .map((r) => Payment.fromMap(r as Map<String, dynamic>))
        .toList();
    final positions = <String, int>{
      for (final r in (results[2] as List))
        (r as Map<String, dynamic>)['committee_id'] as String:
            (r['payout_position'] ?? 0) as int
    };
    final scoreRaw = results[3];
    final score = scoreRaw is Map
        ? HisaabScore.fromMap(Map<String, dynamic>.from(scoreRaw))
        : HisaabScore.empty;

    return DashboardData(
      committees: committees,
      myPayments: payments,
      myPosition: positions,
      score: score,
    );
  }

  Future<CommitteeDetail> committeeDetail(String committeeId) async {
    final results = await Future.wait<dynamic>([
      _db.from('committees').select().eq('id', committeeId).single(),
      _db
          .from('memberships')
          .select('payout_position, profiles(*)')
          .eq('committee_id', committeeId)
          .order('payout_position'),
      _db.from('payments').select().eq('committee_id', committeeId),
      _db
          .from('audit_events')
          .select('*, profiles(name)')
          .eq('committee_id', committeeId)
          .order('created_at', ascending: false)
          .limit(60),
    ]);

    final committee = Committee.fromMap(results[0] as Map<String, dynamic>);

    final members = (results[1] as List).map((r) {
      final m = r as Map<String, dynamic>;
      return Member(
        profile: Profile.fromMap(m['profiles'] as Map<String, dynamic>),
        payoutPosition: (m['payout_position'] ?? 0) as int,
      );
    }).toList();

    final payments = (results[2] as List)
        .map((r) => Payment.fromMap(r as Map<String, dynamic>))
        .toList();

    final events = (results[3] as List)
        .map((r) => AuditEvent.fromMap(r as Map<String, dynamic>))
        .toList();

    return CommitteeDetail(
      committee: committee,
      members: members,
      payments: payments,
      events: events,
    );
  }

  Future<String> createCommittee({
    required String name,
    required int monthlyAmount,
    required int memberCount,
    required String startMonth,
  }) async {
    return await _rpc<String>('create_committee', {
      'p_name': name.trim(),
      'p_amount': monthlyAmount,
      'p_members': memberCount,
      'p_start_month': startMonth,
    });
  }

  /// Adds someone who does not have the app yet. When they later register
  /// with this number, register_profile() claims the ghost and they inherit
  /// every payment already recorded against them.
  Future<void> addMember({
    required String committeeId,
    required String name,
    required String phone,
  }) async {
    final normalised = PhoneUtils.normalise(phone);
    if (normalised == null) throw HisaabException('invalid_phone');
    await _rpc('add_member', {
      'p_committee': committeeId,
      'p_name': name.trim(),
      'p_phone': normalised,
    });
  }

  Future<String> joinCommittee(String code) async {
    return await _rpc<String>('join_committee', {'p_code': code.trim()});
  }

  Future<void> claimPayment(String committeeId, int cycle) =>
      _rpc('claim_payment', {'p_committee': committeeId, 'p_cycle': cycle});

  Future<void> confirmPayment(String committeeId, int cycle, String userId) =>
      _rpc('confirm_payment', {
        'p_committee': committeeId,
        'p_cycle': cycle,
        'p_user': userId,
      });

  Future<void> unconfirmPayment(String committeeId, int cycle, String userId) =>
      _rpc('unconfirm_payment', {
        'p_committee': committeeId,
        'p_cycle': cycle,
        'p_user': userId,
      });

  Future<void> advanceCycle(String committeeId) =>
      _rpc('advance_cycle', {'p_committee': committeeId});

  Future<HisaabScore> score(String profileId) async {
    final res = await _db.rpc('baari_score', params: {'p_user': profileId});
    if (res is Map) return HisaabScore.fromMap(Map<String, dynamic>.from(res));
    return HisaabScore.empty;
  }

  // --------------------------------------------------------------- helpers

  Future<T> _rpc<T>(String fn, Map<String, dynamic> params) async {
    try {
      final res = await _db.rpc(fn, params: params);
      return res as T;
    } on PostgrestException catch (e) {
      throw HisaabException(_mapError(e.message), e.message);
    }
  }

  /// Postgres raises bare codes; turn them into translation keys.
  static String _mapError(String raw) {
    final m = raw.toUpperCase();
    if (m.contains('INVALID_CODE')) return 'invalid_code';
    if (m.contains('COMMITTEE_FULL')) return 'committee_full';
    if (m.contains('ONLY_ORGANIZER')) return 'error_generic';
    if (m.contains('ALREADY_MEMBER')) return 'error_generic';
    if (m.contains('PHONE_ALREADY_REGISTERED')) return 'phone_taken';
    if (m.contains('NOTHING_TO_CLAIM')) return 'error_generic';
    return 'error_generic';
  }
}
