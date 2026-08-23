import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/l10n/strings.dart';
import 'package:hisaab/models/models.dart';
import 'package:hisaab/services/format.dart';
import 'package:hisaab/services/phone.dart';
import 'package:hisaab/services/whatsapp.dart';

void main() {
  setUp(() {
    // Default to English for deterministic string comparisons in tests
    Lang.isUrdu.value = false;
  });

  group('Scenario 1: User Onboarding & Phone Normalization', () {
    test('Scenario: Pakistani users entering phone numbers in varied local formats', () {
      final validInputs = [
        '03001234567',
        '0300-1234567',
        '0300 123 4567',
        '+923001234567',
        '92 300 1234567',
        '00923001234567',
        '3001234567',
      ];

      for (final phone in validInputs) {
        final normalised = PhoneUtils.normalise(phone);
        expect(normalised, '03001234567', reason: 'Failed for input: $phone');
        expect(PhoneUtils.toEmail(normalised!), '03001234567@hisaab.pk');
        expect(PhoneUtils.toWhatsApp(normalised), '923001234567');
        expect(PhoneUtils.pretty(normalised), '0300-1234567');
      }
    });

    test('Scenario: Rejecting invalid phone numbers (landlines, short codes, alpha characters)', () {
      final invalidInputs = [
        '',
        '12345',
        '04235889900', // Lahore PTCL landline
        '02134567890', // Karachi landline
        '030012345',   // Too short
        '0300123456789', // Too long
        'not-a-number',
        '+14155552671', // US number
      ];

      for (final phone in invalidInputs) {
        expect(PhoneUtils.normalise(phone), isNull, reason: 'Should reject: $phone');
      }
    });

    test('Scenario: Ghost profile creation vs registered user profile', () {
      final ghostMap = {
        'id': 'ghost-1',
        'name': 'Babar Azam',
        'phone': '03001112233',
        'city': 'Lahore',
        'auth_id': null,
      };
      final ghostProfile = Profile.fromMap(ghostMap);
      expect(ghostProfile.id, 'ghost-1');
      expect(ghostProfile.name, 'Babar Azam');
      expect(ghostProfile.hasApp, isFalse);

      final registeredMap = {
        'id': 'user-1',
        'name': 'Shaheen Afridi',
        'phone': '03009998877',
        'city': 'Peshawar',
        'auth_id': 'auth-uuid-123',
      };
      final registeredProfile = Profile.fromMap(registeredMap);
      expect(registeredProfile.hasApp, isTrue);
    });
  });

  group('Scenario 2: Financial & Localization Formatting (PKR, Months, Dates, Names)', () {
    test('Scenario: Currency formatting in Pakistani Rupees', () {
      expect(Fmt.pkr(0), contains('0'));
      expect(Fmt.pkr(5000), contains('5,000'));
      expect(Fmt.pkr(25000), contains('25,000'));
      expect(Fmt.pkr(1000000), contains('1,000,000'));
    });

    test('Scenario: Month arithmetic and year boundary transitions', () {
      expect(Fmt.addMonths('2026-01', 0), '2026-01');
      expect(Fmt.addMonths('2026-01', 5), '2026-06');
      expect(Fmt.addMonths('2026-10', 3), '2027-01');
      expect(Fmt.addMonths('2026-11', 14), '2028-01');
    });

    test('Scenario: Name initials extraction for avatar bubbles', () {
      expect(Fmt.initials('Kamran'), 'K');
      expect(Fmt.initials('Kamran Akmal'), 'KA');
      expect(Fmt.initials('Kamran Ghulam Akmal'), 'KA'); // First + Last word initials
      expect(Fmt.initials(''), '?');
      expect(Fmt.initials('   '), '?');
    });

    test('Scenario: Bilingual localization strings and fallback', () {
      Lang.isUrdu.value = false;
      expect(t('app_name'), 'Hisaab');
      expect(t('login'), 'Login');
      expect(t('signup'), 'Create Account');

      Lang.isUrdu.value = true;
      expect(t('app_name'), 'حساب');
      expect(t('login'), 'لاگ اِن');
      expect(t('signup'), 'نیا اکاؤنٹ');

      // Interpolation test
      expect(t2('cycle_of', {'a': '1', 'b': '12'}), 'مہینہ 1 از 12');

      // Fallback for missing keys
      expect(t('non_existent_key_xyz'), 'non_existent_key_xyz');
    });
  });

  group('Scenario 3: Committee Creation, Calculations & Pot Allocation', () {
    test('Scenario: Pot size calculation based on members and monthly contribution', () {
      final committee = Committee(
        id: 'comm-1',
        name: 'Family Savings',
        monthlyAmount: 10000,
        memberLimit: 12,
        startMonth: '2026-01',
        inviteCode: 'SAV123',
        organizerId: 'org-1',
        status: 'active',
        currentCycle: 2,
      );

      // 10,000 PKR * 12 members = 120,000 PKR total pot
      expect(committee.potSize, 120000);
      expect(committee.isComplete, isFalse);
    });

    test('Scenario: Identifying recipient of monthly pot by payout position', () {
      final members = [
        const Member(
          profile: Profile(id: 'u1', name: 'Member One', phone: '03001000001'),
          payoutPosition: 1,
        ),
        const Member(
          profile: Profile(id: 'u2', name: 'Member Two', phone: '03001000002'),
          payoutPosition: 2,
        ),
        const Member(
          profile: Profile(id: 'u3', name: 'Member Three', phone: '03001000003'),
          payoutPosition: 3,
        ),
      ];

      final detail = CommitteeDetail(
        committee: const Committee(
          id: 'c1',
          name: 'Colleagues Committee',
          monthlyAmount: 5000,
          memberLimit: 3,
          startMonth: '2026-03',
          inviteCode: 'COL123',
          organizerId: 'u1',
          status: 'active',
          currentCycle: 1, // Month 2 (0-indexed cycle 1)
        ),
        members: members,
        payments: [],
        events: [],
      );

      // Cycle 0 -> Position 1 (Member One)
      expect(detail.recipientOf(0)?.profile.name, 'Member One');
      // Cycle 1 -> Position 2 (Member Two)
      expect(detail.recipientOf(1)?.profile.name, 'Member Two');
      // Cycle 2 -> Position 3 (Member Three)
      expect(detail.recipientOf(2)?.profile.name, 'Member Three');
      // Non-existent cycle
      expect(detail.recipientOf(99), isNull);
    });
  });

  group('Scenario 4: Payment Lifecycles, Deadlines & Overdue Detection', () {
    test('Scenario: Payment state transitions (pending -> claimed -> confirmed)', () {
      final futureDate = DateTime.now().add(const Duration(days: 10));

      final pendingPayment = Payment(
        id: 'p1',
        committeeId: 'c1',
        cycleIndex: 0,
        userId: 'u1',
        amount: 5000,
        dueDate: futureDate,
        status: 'pending',
      );
      expect(pendingPayment.state, 'pending');
      expect(pendingPayment.isConfirmed, isFalse);
      expect(pendingPayment.isClaimed, isFalse);
      expect(pendingPayment.isLate, isFalse);

      final claimedPayment = Payment(
        id: 'p1',
        committeeId: 'c1',
        cycleIndex: 0,
        userId: 'u1',
        amount: 5000,
        dueDate: futureDate,
        status: 'claimed',
      );
      expect(claimedPayment.state, 'claimed');
      expect(claimedPayment.isClaimed, isTrue);

      final confirmedPayment = Payment(
        id: 'p1',
        committeeId: 'c1',
        cycleIndex: 0,
        userId: 'u1',
        amount: 5000,
        dueDate: futureDate,
        status: 'confirmed',
        confirmedAt: DateTime.now(),
      );
      expect(confirmedPayment.state, 'confirmed');
      expect(confirmedPayment.isConfirmed, isTrue);
    });

    test('Scenario: Overdue detection when due date is past and payment is unconfirmed', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 5));

      final overduePayment = Payment(
        id: 'p2',
        committeeId: 'c1',
        cycleIndex: 0,
        userId: 'u2',
        amount: 5000,
        dueDate: pastDate,
        status: 'pending',
      );
      expect(overduePayment.isLate, isTrue);
      expect(overduePayment.state, 'late');

      // Even if past due date, once confirmed it is NOT considered currently late/overdue
      final lateConfirmed = Payment(
        id: 'p2',
        committeeId: 'c1',
        cycleIndex: 0,
        userId: 'u2',
        amount: 5000,
        dueDate: pastDate,
        status: 'confirmed',
        confirmedAt: DateTime.now(),
      );
      expect(lateConfirmed.isLate, isFalse);
      expect(lateConfirmed.state, 'confirmed');
    });
  });

  group('Scenario 5: CommitteeDetail & Unpaid Member Reminders', () {
    test('Scenario: Filtering only unpaid members for current cycle', () {
      final m1 = const Member(
        profile: Profile(id: 'u1', name: 'Ali', phone: '03001111111'),
        payoutPosition: 1,
      );
      final m2 = const Member(
        profile: Profile(id: 'u2', name: 'Bilal', phone: '03002222222'),
        payoutPosition: 2,
      );

      final p1 = Payment(
        id: 'pay-1',
        committeeId: 'c1',
        cycleIndex: 0,
        userId: 'u1',
        amount: 10000,
        dueDate: DateTime.now().add(const Duration(days: 5)),
        status: 'confirmed',
      );

      final p2 = Payment(
        id: 'pay-2',
        committeeId: 'c1',
        cycleIndex: 0,
        userId: 'u2',
        amount: 10000,
        dueDate: DateTime.now().add(const Duration(days: 5)),
        status: 'pending',
      );

      final detail = CommitteeDetail(
        committee: const Committee(
          id: 'c1',
          name: 'Office Committee',
          monthlyAmount: 10000,
          memberLimit: 2,
          startMonth: '2026-08',
          inviteCode: 'OFF001',
          organizerId: 'u1',
          status: 'active',
          currentCycle: 0,
        ),
        members: [m1, m2],
        payments: [p1, p2],
        events: [],
      );

      final unpaid = detail.unpaidThisCycle();
      expect(unpaid.length, 1);
      expect(unpaid.first.profile.name, 'Bilal');
    });
  });

  group('Scenario 6: Dashboard Metrics & Member Payout Schedule', () {
    test('Scenario: Total contributed, due now and member baari month calculation', () {
      final c1 = const Committee(
        id: 'c1',
        name: 'Friends Pool',
        monthlyAmount: 5000,
        memberLimit: 5,
        startMonth: '2026-03',
        inviteCode: 'FP001',
        organizerId: 'org1',
        status: 'active',
        currentCycle: 1,
      );

      final p1 = Payment(
        id: 'p1',
        committeeId: 'c1',
        cycleIndex: 0,
        userId: 'me',
        amount: 5000,
        dueDate: DateTime(2026, 3, 10),
        status: 'confirmed',
      );

      final p2 = Payment(
        id: 'p2',
        committeeId: 'c1',
        cycleIndex: 1,
        userId: 'me',
        amount: 5000,
        dueDate: DateTime(2026, 4, 10),
        status: 'pending',
      );

      final dashboard = DashboardData(
        committees: [c1],
        myPayments: [p1, p2],
        myPosition: {'c1': 3}, // Payout position is 3
        score: const HisaabScore(
          score: 88,
          total: 10,
          confirmed: 10,
          onTime: 9,
          late: 1,
          band: 'good',
        ),
      );

      // Total contributed from confirmed payments only: 5,000
      expect(dashboard.totalContributed(), 5000);

      // Due now in active cycle (cycle 1): p2
      final due = dashboard.dueNow();
      expect(due.length, 1);
      expect(due.first.id, 'p2');

      // Member baari month (Position 3 -> month index 2 after startMonth 2026-03 -> 2026-05)
      expect(dashboard.myBaariMonth(c1), '2026-05');
    });
  });

  group('Scenario 7: WhatsApp Automated Templates (English & Urdu)', () {
    test('Scenario: Individual payment reminder template generation', () {
      Lang.isUrdu.value = false;
      final textEn = WhatsAppService.reminderText(
        memberName: 'Tariq',
        committeeName: 'Gulberg Committee',
        month: '2026-08',
        amount: 15000,
        dueDate: DateTime(2026, 8, 15),
      );
      expect(textEn, contains('Assalam-o-Alaikum Tariq'));
      expect(textEn, contains('Gulberg Committee'));
      expect(textEn, contains('15,000'));

      Lang.isUrdu.value = true;
      final textUr = WhatsAppService.reminderText(
        memberName: 'طارق',
        committeeName: 'گلبرگ کمیٹی',
        month: '2026-08',
        amount: 15000,
        dueDate: DateTime(2026, 8, 15),
      );
      expect(textUr, contains('السلام علیکم طارق'));
      expect(textUr, contains('گلبرگ کمیٹی'));
      expect(textUr, contains('15,000'));
    });

    test('Scenario: Committee invite template generation', () {
      const comm = Committee(
        id: 'c1',
        name: 'Model Town Savings',
        monthlyAmount: 20000,
        memberLimit: 10,
        startMonth: '2026-09',
        inviteCode: 'MTS999',
        organizerId: 'u1',
        status: 'forming',
        currentCycle: 0,
      );

      Lang.isUrdu.value = false;
      final inviteEn = WhatsAppService.inviteText(comm);
      expect(inviteEn, contains('Model Town Savings'));
      expect(inviteEn, contains('MTS999'));
      expect(inviteEn, contains('20,000'));

      Lang.isUrdu.value = true;
      final inviteUr = WhatsAppService.inviteText(comm);
      expect(inviteUr, contains('Model Town Savings'));
      expect(inviteUr, contains('MTS999'));
      expect(inviteUr, contains('20,000'));
    });
  });

  group('Scenario 8: Hisaab Score Engine Data Mapping', () {
    test('Scenario: Parsing Hisaab Score bands and empty states', () {
      final scoreMap = {
        'score': 94,
        'total': 24,
        'confirmed': 24,
        'ontime': 23,
        'late': 1,
        'band': 'excellent',
      };
      final score = HisaabScore.fromMap(scoreMap);
      expect(score.score, 94);
      expect(score.total, 24);
      expect(score.onTime, 23);
      expect(score.late, 1);
      expect(score.band, 'excellent');

      // Empty / new profile state
      expect(HisaabScore.empty.score, isNull);
      expect(HisaabScore.empty.band, 'new');
      expect(HisaabScore.empty.total, 0);
    });
  });
}
