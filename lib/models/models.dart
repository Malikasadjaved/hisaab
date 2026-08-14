// Plain data holders mapped straight off the Supabase rows.

class Profile {
  final String id;
  final String name;
  final String phone;
  final String? city;
  final bool hasApp; // auth_id is set -> they have installed Hisaab

  const Profile({
    required this.id,
    required this.name,
    required this.phone,
    this.city,
    this.hasApp = false,
  });

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        name: (m['name'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        city: m['city'] as String?,
        hasApp: m['auth_id'] != null,
      );
}

class Committee {
  final String id;
  final String name;
  final int monthlyAmount;
  final int memberLimit;
  final String startMonth; // YYYY-MM
  final String inviteCode;
  final String organizerId;
  final String status; // forming | active | complete
  final int currentCycle;

  const Committee({
    required this.id,
    required this.name,
    required this.monthlyAmount,
    required this.memberLimit,
    required this.startMonth,
    required this.inviteCode,
    required this.organizerId,
    required this.status,
    required this.currentCycle,
  });

  factory Committee.fromMap(Map<String, dynamic> m) => Committee(
        id: m['id'] as String,
        name: (m['name'] ?? '') as String,
        monthlyAmount: (m['monthly_amount'] ?? 0) as int,
        memberLimit: (m['member_limit'] ?? 0) as int,
        startMonth: (m['start_month'] ?? '') as String,
        inviteCode: (m['invite_code'] ?? '') as String,
        organizerId: (m['organizer_id'] ?? '') as String,
        status: (m['status'] ?? 'forming') as String,
        currentCycle: (m['current_cycle'] ?? 0) as int,
      );

  /// The whole pot one member receives on their baari.
  int get potSize => monthlyAmount * memberLimit;
  bool get isComplete => status == 'complete';
}

class Member {
  final Profile profile;
  final int payoutPosition;

  const Member({required this.profile, required this.payoutPosition});
}

class Payment {
  final String id;
  final String committeeId;
  final int cycleIndex;
  final String userId;
  final int amount;
  final DateTime dueDate;
  final String status; // pending | claimed | confirmed
  final DateTime? confirmedAt;

  const Payment({
    required this.id,
    required this.committeeId,
    required this.cycleIndex,
    required this.userId,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.confirmedAt,
  });

  factory Payment.fromMap(Map<String, dynamic> m) => Payment(
        id: m['id'] as String,
        committeeId: m['committee_id'] as String,
        cycleIndex: (m['cycle_index'] ?? 0) as int,
        userId: m['user_id'] as String,
        amount: (m['amount'] ?? 0) as int,
        dueDate: DateTime.parse(m['due_date'] as String),
        status: (m['status'] ?? 'pending') as String,
        confirmedAt: m['confirmed_at'] == null
            ? null
            : DateTime.parse(m['confirmed_at'] as String),
      );

  bool get isConfirmed => status == 'confirmed';
  bool get isClaimed => status == 'claimed';

  /// Unpaid and the due date has *passed* — this is what turns a cell red,
  /// drives the dashboard alerts, and populates the WhatsApp reminder list.
  /// Compared against midnight today, so a payment due today is not yet late.
  bool get isLate {
    if (isConfirmed) return false;
    final now = DateTime.now();
    return dueDate.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// The four-state colour key used by the ledger grid.
  String get state {
    if (isConfirmed) return 'confirmed';
    if (isLate) return 'late';
    if (isClaimed) return 'claimed';
    return 'pending';
  }
}

class AuditEvent {
  final int id;
  final String type;
  final String? detail;
  final String? actorName;
  final DateTime createdAt;

  const AuditEvent({
    required this.id,
    required this.type,
    this.detail,
    this.actorName,
    required this.createdAt,
  });

  factory AuditEvent.fromMap(Map<String, dynamic> m) => AuditEvent(
        id: (m['id'] as num).toInt(),
        type: (m['type'] ?? '') as String,
        detail: m['detail'] as String?,
        actorName: m['profiles'] is Map ? m['profiles']['name'] as String? : null,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}

class HisaabScore {
  final int? score; // null -> no history yet
  final int total;
  final int confirmed;
  final int onTime;
  final int late;
  final String band; // new | at_risk | building | good | excellent

  const HisaabScore({
    this.score,
    required this.total,
    required this.confirmed,
    required this.onTime,
    required this.late,
    required this.band,
  });

  factory HisaabScore.fromMap(Map<String, dynamic> m) => HisaabScore(
        score: m['score'] == null ? null : (m['score'] as num).toInt(),
        total: (m['total'] as num?)?.toInt() ?? 0,
        confirmed: (m['confirmed'] as num?)?.toInt() ?? 0,
        onTime: (m['ontime'] as num?)?.toInt() ?? 0,
        late: (m['late'] as num?)?.toInt() ?? 0,
        band: (m['band'] ?? 'new') as String,
      );

  static const empty = HisaabScore(
      score: null, total: 0, confirmed: 0, onTime: 0, late: 0, band: 'new');
}

/// Everything the dashboard needs, fetched in one round trip.
class DashboardData {
  final List<Committee> committees;
  final List<Payment> myPayments;
  final Map<String, int> myPosition; // committeeId -> payout position
  final HisaabScore score;

  const DashboardData({
    required this.committees,
    required this.myPayments,
    required this.myPosition,
    required this.score,
  });

  /// Unpaid instalments for whichever month each committee is currently on.
  List<Payment> dueNow() {
    final byId = {for (final c in committees) c.id: c};
    return myPayments.where((p) {
      final c = byId[p.committeeId];
      return c != null && !c.isComplete && p.cycleIndex == c.currentCycle && !p.isConfirmed;
    }).toList();
  }

  List<Payment> overdue() =>
      myPayments.where((p) => p.isLate).toList();

  int totalContributed() => myPayments
      .where((p) => p.isConfirmed)
      .fold<int>(0, (sum, p) => sum + p.amount);

  /// The month this member's own baari falls in, per committee.
  String? myBaariMonth(Committee c) {
    final pos = myPosition[c.id];
    if (pos == null) return null;
    return _addMonths(c.startMonth, pos - 1);
  }

  static String _addMonths(String yyyyMm, int months) {
    final parts = yyyyMm.split('-');
    if (parts.length != 2) return yyyyMm;
    var y = int.parse(parts[0]);
    var m = int.parse(parts[1]) + months;
    y += (m - 1) ~/ 12;
    m = ((m - 1) % 12) + 1;
    return '$y-${m.toString().padLeft(2, '0')}';
  }
}

/// Everything one committee screen needs, fetched in one round trip.
class CommitteeDetail {
  final Committee committee;
  final List<Member> members;
  final List<Payment> payments;
  final List<AuditEvent> events;

  const CommitteeDetail({
    required this.committee,
    required this.members,
    required this.payments,
    required this.events,
  });

  Payment? paymentFor(String userId, int cycle) {
    for (final p in payments) {
      if (p.userId == userId && p.cycleIndex == cycle) return p;
    }
    return null;
  }

  /// Whose baari it is in a given cycle — position 1 takes month 0, and so on.
  Member? recipientOf(int cycle) {
    for (final m in members) {
      if (m.payoutPosition == cycle + 1) return m;
    }
    return null;
  }

  /// Members who still owe for the current cycle. Drives the reminder list,
  /// so a WhatsApp message can never name somebody who has already paid.
  List<Member> unpaidThisCycle() {
    final c = committee.currentCycle;
    return members.where((m) {
      final p = paymentFor(m.profile.id, c);
      return p != null && !p.isConfirmed;
    }).toList();
  }

  int cyclesCount() => members.isEmpty ? 1 : members.length;

  double progress() {
    final total = cyclesCount();
    if (total == 0) return 0;
    return ((committee.currentCycle + (committee.isComplete ? 1 : 0)) / total)
        .clamp(0.0, 1.0);
  }
}
