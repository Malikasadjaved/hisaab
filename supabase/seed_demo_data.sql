-- =====================================================================
-- Demo Data Seed Script for Hisaab (حساب)
-- =====================================================================
-- Run this in your Supabase SQL Editor to populate sample committees,
-- members, payments, and audit history for the demo user:
--
-- Demo User Phone: 03001234567
-- Demo User Password: password123 (or whatever password you use when signing up)
-- =====================================================================

do $$
declare
  v_user_id uuid;
  v_comm_id uuid;
  v_m2_id uuid;
  v_m3_id uuid;
  v_m4_id uuid;
  v_m5_id uuid;
begin
  -- 1. Create or get Demo User Profile
  select id into v_user_id from public.profiles where phone = '03001234567';
  if v_user_id is null then
    insert into public.profiles (name, phone, city)
    values ('Ali Ahmed (Demo)', '03001234567', 'Lahore')
    returning id into v_user_id;
  end if;

  -- 2. Create sample peer/ghost members
  insert into public.profiles (name, phone, city)
  values ('Bilal Khan', '03009876541', 'Karachi')
  on conflict (phone) do update set name = excluded.name
  returning id into v_m2_id;

  insert into public.profiles (name, phone, city)
  values ('Usman Tariq', '03009876542', 'Islamabad')
  on conflict (phone) do update set name = excluded.name
  returning id into v_m3_id;

  insert into public.profiles (name, phone, city)
  values ('Hamza Malik', '03009876543', 'Rawalpindi')
  on conflict (phone) do update set name = excluded.name
  returning id into v_m4_id;

  insert into public.profiles (name, phone, city)
  values ('Zainab Bibi', '03009876544', 'Lahore')
  on conflict (phone) do update set name = excluded.name
  returning id into v_m5_id;

  -- 3. Create Sample Active Committee: 'Gulberg Savings Committee'
  insert into public.committees (
    name, monthly_amount, member_limit, start_month, invite_code, organizer_id, status, current_cycle
  ) values (
    'Gulberg Savings Committee', 10000, 5, to_char(now() - interval '2 months', 'YYYY-MM'), 'GLB786', v_user_id, 'active', 1
  )
  on conflict (invite_code) do update set name = excluded.name
  returning id into v_comm_id;

  -- 4. Add Memberships
  insert into public.memberships (committee_id, user_id, payout_position) values
    (v_comm_id, v_user_id, 1),
    (v_comm_id, v_m2_id, 2),
    (v_comm_id, v_m3_id, 3),
    (v_comm_id, v_m4_id, 4),
    (v_comm_id, v_m5_id, 5)
  on conflict (committee_id, user_id) do nothing;

  -- 5. Seed Payments for Cycle 0 (Previous Month - Settled)
  insert into public.payments (committee_id, cycle_index, user_id, amount, due_date, status, confirmed_at, confirmed_by)
  values
    (v_comm_id, 0, v_user_id, 10000, (now() - interval '2 months')::date, 'confirmed', now() - interval '2 months', v_user_id),
    (v_comm_id, 0, v_m2_id, 10000, (now() - interval '2 months')::date, 'confirmed', now() - interval '2 months', v_user_id),
    (v_comm_id, 0, v_m3_id, 10000, (now() - interval '2 months')::date, 'confirmed', now() - interval '2 months', v_user_id),
    (v_comm_id, 0, v_m4_id, 10000, (now() - interval '2 months')::date, 'confirmed', now() - interval '2 months', v_user_id),
    (v_comm_id, 0, v_m5_id, 10000, (now() - interval '2 months')::date, 'confirmed', now() - interval '2 months', v_user_id)
  on conflict (committee_id, cycle_index, user_id) do nothing;

  -- 6. Seed Payments for Cycle 1 (Current Active Month)
  insert into public.payments (committee_id, cycle_index, user_id, amount, due_date, status, confirmed_at, confirmed_by)
  values
    (v_comm_id, 1, v_user_id, 10000, (now() + interval '5 days')::date, 'confirmed', now(), v_user_id),
    (v_comm_id, 1, v_m2_id, 10000, (now() + interval '5 days')::date, 'claimed', null, null),
    (v_comm_id, 1, v_m3_id, 10000, (now() + interval '5 days')::date, 'pending', null, null),
    (v_comm_id, 1, v_m4_id, 10000, (now() + interval '5 days')::date, 'pending', null, null),
    (v_comm_id, 1, v_m5_id, 10000, (now() + interval '5 days')::date, 'pending', null, null)
  on conflict (committee_id, cycle_index, user_id) do nothing;

  -- 7. Seed Audit Events
  insert into public.audit_events (committee_id, actor_id, type, detail)
  values
    (v_comm_id, v_user_id, 'committee_created', 'Gulberg Savings Committee created with 5 members'),
    (v_comm_id, v_user_id, 'payment_confirmed', 'Ali Ahmed confirmed payment of Rs 10,000 for Month 1'),
    (v_comm_id, v_m2_id, 'payment_claimed', 'Bilal Khan claimed payment for Month 2');

end $$;
