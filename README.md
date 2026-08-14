# حساب · Hisaab

**Pakistan's committee, finally on the record.**

> We didn't invent a behaviour. We gave 40 million people's existing habit a ledger.

---

## The problem

Pakistan has **115 million unbanked adults — the third largest unbanked population on earth**, and more than half of them are women. Formal credit is closed to them for one reason: they have no repayment history. No bank account, no salary slip, no credit file.

And yet tens of millions of those same people already run **committees** (ROSCA / BC / بھشی): a group pools a fixed amount every month, and each member takes the whole pot in turn. They pay in reliably, on time, for years.

That entire record is invisible. It lives in a WhatsApp group, a spiral notebook, and one organizer's memory. So:

- **"I already paid this month"** disputes have no evidence, and they end friendships.
- **Organizers vanish with a pot**, and there is no audit trail to point at.
- **Members default after taking their payout** — no consequence, no record, nothing that follows them.
- **Years of perfect repayment build zero credit history.** The bank still says no.

## The idea

Hisaab digitises the committee exactly as Pakistanis already run it — same roles, same monthly rhythm, same Urdu vocabulary, same WhatsApp reminders. Nothing new to learn.

As a by-product, it produces the thing that was always missing: a **portable, verifiable repayment record**. The **Hisaab Score**.

Ending the arguments is the hook that makes people install it.
Building a credit file for the unbanked is why it matters.

---

## What actually works in this build

| | |
|---|---|
| **Auth** | Phone number + password on real Supabase auth (JWT sessions, persisted across restarts) |
| **Backend** | Postgres with row-level security; every write goes through a `security definer` RPC, so a tampered client cannot cheat |
| **Committees** | Create, invite by 6-character code, join, add members who don't have the app yet |
| **Ledger** | Members × months grid — pending / says-paid / confirmed / overdue, with the pot recipient crowned per month |
| **Two-step payment** | Member claims "I have paid" → organizer confirms cash received → the audit trail records both, with who and when |
| **WhatsApp reminders** | One-tap reminder per unpaid member, or one group message listing everyone still owing |
| **Hisaab Score** | 0–100, computed in Postgres from on-time confirmed payments, with an overdue penalty |
| **Audit trail** | Append-only event log rendered as a plain-language history — the dispute-ender |
| **Bilingual** | Full اردو / English with correct RTL layout and Nastaliq type. Urdu is the default |

### The adoption trick

Members **don't need the app to be added.** The organizer enters everyone by name and phone on day one and has a working ledger immediately — that's the person who feels the pain, and they can start alone.

When a member later installs Hisaab and registers with that same number, `register_profile()` **claims their ghost profile**: they inherit every payment already recorded against them, and their Hisaab Score exists from the first login. The committee digitises from one person outward, which is the only way this spreads in Pakistan.

---

## Setup

### 1. Supabase (one time, ~3 minutes)

1. Create a new project at [supabase.com](https://supabase.com).
2. **Authentication → Sign In / Providers → Email → turn OFF "Confirm email".**
   Required: logins use synthetic `<phone>@hisaab.pk` addresses that cannot receive mail.
3. **SQL Editor** → paste all of [`supabase/setup.sql`](supabase/setup.sql) → **Run**.
4. **Project Settings → API** → copy the Project URL and the `anon` public key into `.env`:

```
project_URL=https://xxxxxxxx.supabase.co
anon_public=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

### 2. Run the web app (for testing)

```bash
flutter run -d chrome --dart-define-from-file=.env
```

### 3. Build the APK (to send on WhatsApp)

```bash
flutter build apk --release --dart-define-from-file=.env
```

Output: `build\app\outputs\flutter-apk\app-release.apk` — send that one file to everyone.

> `--dart-define-from-file=.env` is **required**. Without it the app cannot reach the server and shows a setup screen instead.

---

## Architecture

```
lib/
  config/env.dart               Supabase URL + key from --dart-define
  theme/app_theme.dart          Design tokens from the supplied UI kit
  l10n/strings.dart             EN + اردو dictionary, t(), RTL, font per language
  models/models.dart            Profile, Committee, Payment, Score, dashboard/detail views
  data/hisaab_repository.dart   The only file that touches the network
  services/phone.dart           Number normalisation, auth email, wa.me format
  services/whatsapp.dart        Reminder + invite message templates
  services/format.dart          PKR, months, dates, initials
  screens/                      login, home, committees, committee, create, join, score, profile
  widgets/ledger_grid.dart      The members × months grid
supabase/setup.sql              Schema, RLS policies, and all business-rule RPCs
```

**Authorisation lives in Postgres, not in Dart.** `confirm_payment` and `advance_cycle` check `organizer_id = current_profile_id()` inside the database. `claim_payment` can only ever touch the caller's own row. Tables have **read policies only** — there is no direct insert or update path from any client.

---

## Demo script (2 minutes)

1. **Login** — phone number, Urdu interface. Point at the 115M line on the login screen.
2. **Create** "گلبرگ کمیٹی", Rs 10,000 × 6 members. Show the pot maths updating live.
3. **Add 5 members** by name and phone — *"none of them have the app yet, and it still works."*
4. **Ledger tab** — the grid. Crown = whose *baari* (turn) it is this month.
5. **Confirm** a payment; open **History** — the audit trail entry with who and when. *"This is the argument that ends friendships. It's now a database row."*
6. **Members tab → Remind** — WhatsApp opens with the message pre-filled, naming only genuinely unpaid people.
7. **Score tab** — *"Six months of this, and she has a repayment record. That's the credit file the bank never gave her."*

---

## Known limitations — stated, not hidden

- **Phone numbers are unverified.** Supabase phone OTP needs a paid SMS provider, so v1 uses phone-as-identity with a password. Anyone can register any number. Adding OTP is a provider config change, not a rewrite.
- **No money moves through Hisaab.** It records and verifies cash that changes hands offline, exactly as committees work today. Raast / JazzCash integration is a licensing problem, not a coding one.
- **The organizer confirms payments, so collusion is possible.** v2 answer: member-side counter-confirmation, where a payment needs both the payer's claim and the organizer's confirmation to count toward the score — the data model already stores both halves.
- **The APK is debug-signed** unless you add a release keystore (see below). It installs and runs fine; it just can't be updated in place by a differently-signed build later.
- **Supabase's free tier pauses a project after ~7 days of inactivity.**

### Adding a release keystore (recommended before real distribution)

```bash
keytool -genkey -v -keystore android/app/hisaab-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias hisaab
```

Then create `android/key.properties` with `storePassword`, `keyPassword`, `keyAlias=hisaab`, `storeFile=hisaab-keystore.jks`, and wire it into `android/app/build.gradle.kts` — the same setup already used in the voter app. **Back up the `.jks` file**; losing it means you can never update the app in place.

