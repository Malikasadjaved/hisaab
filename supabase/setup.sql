-- =====================================================================
--  Baari (باری) — committee ledger
--  Run this ONCE in the Supabase SQL editor of a NEW project.
--
--  Before running, in the Supabase dashboard:
--    Authentication -> Sign In / Providers -> Email
--       * "Confirm email"  ->  OFF        (required: we use synthetic
--                                          <phone>@baari.pk emails that
--                                          cannot receive mail)
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- TABLES
-- ---------------------------------------------------------------------

-- A profile may exist WITHOUT an auth user ("ghost" member): the organizer
-- adds their committee members by name + phone on day one, and when that
-- person later installs the app and registers with the same phone number,
-- register_profile() claims the ghost and they inherit their full history.
create table if not exists public.profiles (
  id         uuid primary key default gen_random_uuid(),
  auth_id    uuid unique references auth.users(id) on delete set null,
  name       text not null,
  phone      text not null unique,
  city       text,
  created_at timestamptz not null default now()
);

create table if not exists public.committees (
  id             uuid primary key default gen_random_uuid(),
  name           text not null,
  monthly_amount integer not null check (monthly_amount > 0),
  member_limit   integer not null check (member_limit between 2 and 30),
  start_month    text not null,                       -- 'YYYY-MM'
  invite_code    text not null unique,
  organizer_id   uuid not null references public.profiles(id) on delete cascade,
  status         text not null default 'forming'
                 check (status in ('forming','active','complete')),
  current_cycle  integer not null default 0,
  created_at     timestamptz not null default now()
);

create table if not exists public.memberships (
  id              uuid primary key default gen_random_uuid(),
  committee_id    uuid not null references public.committees(id) on delete cascade,
  user_id         uuid not null references public.profiles(id) on delete cascade,
  payout_position integer not null check (payout_position > 0),
  joined_at       timestamptz not null default now(),
  unique (committee_id, user_id),
  unique (committee_id, payout_position)
);

create table if not exists public.payments (
  id           uuid primary key default gen_random_uuid(),
  committee_id uuid not null references public.committees(id) on delete cascade,
  cycle_index  integer not null,
  user_id      uuid not null references public.profiles(id) on delete cascade,
  amount       integer not null,
  due_date     date not null,
  status       text not null default 'pending'
               check (status in ('pending','claimed','confirmed')),
  claimed_at   timestamptz,
  confirmed_at timestamptz,
  confirmed_by uuid references public.profiles(id),
  unique (committee_id, cycle_index, user_id)
);

-- Append-only. Never updated, never deleted. This is the dispute-ender.
create table if not exists public.audit_events (
  id           bigserial primary key,
  committee_id uuid not null references public.committees(id) on delete cascade,
  actor_id     uuid references public.profiles(id),
  type         text not null,
  detail       text,
  created_at   timestamptz not null default now()
);

create index if not exists idx_memberships_committee on public.memberships(committee_id);
create index if not exists idx_memberships_user      on public.memberships(user_id);
create index if not exists idx_payments_committee    on public.payments(committee_id, cycle_index);
create index if not exists idx_payments_user         on public.payments(user_id);
create index if not exists idx_audit_committee       on public.audit_events(committee_id, created_at desc);

-- ---------------------------------------------------------------------
-- HELPERS  (security definer -> safe to call from RLS without recursion)
-- ---------------------------------------------------------------------

create or replace function public.current_profile_id()
returns uuid language sql security definer stable set search_path = public as $$
  select id from public.profiles where auth_id = auth.uid();
$$;

create or replace function public.is_member(p_committee uuid)
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.memberships m
    where m.committee_id = p_committee
      and m.user_id = public.current_profile_id()
  );
$$;

create or replace function public.is_organizer(p_committee uuid)
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.committees c
    where c.id = p_committee
      and c.organizer_id = public.current_profile_id()
  );
$$;

create or replace function public.shares_committee(p_profile uuid)
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1
    from public.memberships a
    join public.memberships b on a.committee_id = b.committee_id
    where a.user_id = public.current_profile_id()
      and b.user_id = p_profile
  );
$$;

-- Cycle 0 = start_month. Dues fall on the 10th of that month.
create or replace function public.cycle_month(p_start text, p_index int)
returns text language sql immutable as $$
  select to_char(to_date(p_start || '-01','YYYY-MM-DD')
                 + (p_index || ' months')::interval, 'YYYY-MM');
$$;

create or replace function public.cycle_due_date(p_start text, p_index int)
returns date language sql immutable as $$
  select (to_date(p_start || '-01','YYYY-MM-DD')
          + (p_index || ' months')::interval + interval '9 days')::date;
$$;

-- ---------------------------------------------------------------------
-- RPCs — every write goes through here, so a tampered client cannot cheat
-- ---------------------------------------------------------------------

-- Called right after Supabase signUp. Claims a ghost profile if the
-- organizer already added this phone number to a committee.
create or replace function public.register_profile(
  p_name text, p_phone text, p_city text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_auth uuid := auth.uid();
  v_id   uuid;
begin
  if v_auth is null then raise exception 'NOT_AUTHENTICATED'; end if;

  select id into v_id from profiles where auth_id = v_auth;
  if v_id is not null then return v_id; end if;

  select id into v_id from profiles where phone = p_phone;

  if v_id is not null then
    if (select auth_id from profiles where id = v_id) is not null then
      raise exception 'PHONE_ALREADY_REGISTERED';
    end if;
    -- claim the ghost: keep their id, so all history follows them
    update profiles
       set auth_id = v_auth,
           name    = coalesce(nullif(p_name,''), name),
           city    = coalesce(p_city, city)
     where id = v_id;
    return v_id;
  end if;

  insert into profiles(auth_id, name, phone, city)
  values (v_auth, p_name, p_phone, p_city)
  returning id into v_id;
  return v_id;
end; $$;

-- Split out so the ghost-claim path can log "X is now on the app" into every
-- committee they already belong to.
create or replace function public.register_profile_logged(
  p_name text, p_phone text, p_city text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_was_ghost boolean;
begin
  select (auth_id is null) into v_was_ghost from profiles where phone = p_phone;
  v_id := register_profile(p_name, p_phone, p_city);

  if coalesce(v_was_ghost, false) then
    insert into audit_events(committee_id, actor_id, type, detail)
    select m.committee_id, v_id, 'member_activated', p_name
    from memberships m where m.user_id = v_id;
  end if;

  return v_id;
end; $$;

-- Creating the profile from the CLIENT is a race: auth.signUp() returns a
-- session immediately, the app navigates to the dashboard, and the dashboard
-- queries for a profile row that the follow-up RPC has not written yet.
-- This trigger makes the profile exist the instant the auth user does, so no
-- client-side ordering can break it. The phone is recovered from the synthetic
-- email (03001234567@hisaab.pk), the name/city from signUp metadata.
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql security definer set search_path = public as $$
declare v_phone text; v_name text; v_city text; v_existing uuid;
begin
  v_phone := split_part(new.email, '@', 1);
  if v_phone !~ '^03[0-9]{9}$' then
    return new;                       -- not one of our phone identities
  end if;

  v_name := nullif(trim(coalesce(new.raw_user_meta_data ->> 'name', '')), '');
  v_city := nullif(trim(coalesce(new.raw_user_meta_data ->> 'city', '')), '');

  select id into v_existing from profiles where phone = v_phone;

  if v_existing is not null then
    -- ghost profile the organizer created earlier: claim it, keep the history
    update profiles
       set auth_id = new.id,
           name    = coalesce(v_name, name),
           city    = coalesce(v_city, city)
     where id = v_existing and auth_id is null;

    insert into audit_events(committee_id, actor_id, type, detail)
    select m.committee_id, v_existing, 'member_activated',
           coalesce(v_name, (select name from profiles where id = v_existing))
    from memberships m where m.user_id = v_existing;
  else
    insert into profiles(auth_id, name, phone, city)
    values (new.id, coalesce(v_name, v_phone), v_phone, v_city);
  end if;

  return new;
exception when others then
  -- never block account creation because of profile bookkeeping;
  -- register_profile_logged() still repairs it on the next call
  return new;
end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

create or replace function public.create_committee(
  p_name text, p_amount int, p_members int, p_start_month text
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_me   uuid := current_profile_id();
  v_code text;
  v_id   uuid;
begin
  if v_me is null then raise exception 'NOT_AUTHENTICATED'; end if;

  loop
    v_code := upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));
    exit when not exists (select 1 from committees where invite_code = v_code);
  end loop;

  insert into committees(name, monthly_amount, member_limit, start_month,
                         invite_code, organizer_id, status)
  values (p_name, p_amount, p_members, p_start_month, v_code, v_me, 'forming')
  returning id into v_id;

  insert into memberships(committee_id, user_id, payout_position)
  values (v_id, v_me, 1);

  insert into payments(committee_id, cycle_index, user_id, amount, due_date)
  values (v_id, 0, v_me, p_amount, cycle_due_date(p_start_month, 0));

  insert into audit_events(committee_id, actor_id, type, detail)
  values (v_id, v_me, 'committee_created', p_name);

  return v_id;
end; $$;

-- Organizer adds a member who may not have the app yet (ghost profile).
create or replace function public.add_member(
  p_committee uuid, p_name text, p_phone text
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  c      committees%rowtype;
  v_prof uuid;
  v_pos  int;
begin
  if not is_organizer(p_committee) then raise exception 'ONLY_ORGANIZER'; end if;
  select * into c from committees where id = p_committee;

  select count(*) into v_pos from memberships where committee_id = p_committee;
  if v_pos >= c.member_limit then raise exception 'COMMITTEE_FULL'; end if;

  select id into v_prof from profiles where phone = p_phone;
  if v_prof is null then
    insert into profiles(name, phone) values (p_name, p_phone) returning id into v_prof;
  end if;

  if exists (select 1 from memberships where committee_id = p_committee and user_id = v_prof) then
    raise exception 'ALREADY_MEMBER';
  end if;

  v_pos := v_pos + 1;
  insert into memberships(committee_id, user_id, payout_position)
  values (p_committee, v_prof, v_pos);

  -- dues for every cycle generated so far
  insert into payments(committee_id, cycle_index, user_id, amount, due_date)
  select p_committee, g, v_prof, c.monthly_amount, cycle_due_date(c.start_month, g)
  from generate_series(0, c.current_cycle) g
  on conflict do nothing;

  insert into audit_events(committee_id, actor_id, type, detail)
  values (p_committee, current_profile_id(), 'member_added',
          p_name || ' (position ' || v_pos || ')');

  if v_pos = c.member_limit then
    update committees set status = 'active' where id = p_committee;
  end if;

  return v_prof;
end; $$;

create or replace function public.join_committee(p_code text)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_me  uuid := current_profile_id();
  c     committees%rowtype;
  v_pos int;
begin
  if v_me is null then raise exception 'NOT_AUTHENTICATED'; end if;

  select * into c from committees where invite_code = upper(trim(p_code));
  if not found then raise exception 'INVALID_CODE'; end if;

  if exists (select 1 from memberships where committee_id = c.id and user_id = v_me) then
    return c.id;                          -- already in (e.g. claimed ghost)
  end if;

  select count(*) into v_pos from memberships where committee_id = c.id;
  if v_pos >= c.member_limit then raise exception 'COMMITTEE_FULL'; end if;

  v_pos := v_pos + 1;
  insert into memberships(committee_id, user_id, payout_position)
  values (c.id, v_me, v_pos);

  insert into payments(committee_id, cycle_index, user_id, amount, due_date)
  select c.id, g, v_me, c.monthly_amount, cycle_due_date(c.start_month, g)
  from generate_series(0, c.current_cycle) g
  on conflict do nothing;

  insert into audit_events(committee_id, actor_id, type, detail)
  values (c.id, v_me, 'member_joined', 'position ' || v_pos);

  if v_pos = c.member_limit then
    update committees set status = 'active' where id = c.id;
  end if;

  return c.id;
end; $$;

-- A member says "I have paid". Only ever their own row.
create or replace function public.claim_payment(p_committee uuid, p_cycle int)
returns void
language plpgsql security definer set search_path = public as $$
declare v_me uuid := current_profile_id();
begin
  if v_me is null then raise exception 'NOT_AUTHENTICATED'; end if;

  update payments
     set status = 'claimed', claimed_at = now()
   where committee_id = p_committee and cycle_index = p_cycle
     and user_id = v_me and status = 'pending';

  if not found then raise exception 'NOTHING_TO_CLAIM'; end if;

  insert into audit_events(committee_id, actor_id, type, detail)
  values (p_committee, v_me, 'payment_claimed', 'cycle ' || p_cycle);
end; $$;

-- The organizer confirms cash actually received. ORGANIZER ONLY.
create or replace function public.confirm_payment(
  p_committee uuid, p_cycle int, p_user uuid
) returns void
language plpgsql security definer set search_path = public as $$
declare v_me uuid := current_profile_id();
begin
  if not is_organizer(p_committee) then raise exception 'ONLY_ORGANIZER'; end if;

  update payments
     set status = 'confirmed', confirmed_at = now(), confirmed_by = v_me
   where committee_id = p_committee and cycle_index = p_cycle and user_id = p_user;

  if not found then raise exception 'PAYMENT_NOT_FOUND'; end if;

  insert into audit_events(committee_id, actor_id, type, detail)
  values (p_committee, v_me, 'payment_confirmed',
          coalesce((select name from profiles where id = p_user), '?')
          || ' — cycle ' || p_cycle);
end; $$;

-- Undo a wrong confirmation (organizer only) — still leaves an audit trail.
create or replace function public.unconfirm_payment(
  p_committee uuid, p_cycle int, p_user uuid
) returns void
language plpgsql security definer set search_path = public as $$
declare v_me uuid := current_profile_id();
begin
  if not is_organizer(p_committee) then raise exception 'ONLY_ORGANIZER'; end if;

  update payments
     set status = 'pending', claimed_at = null,
         confirmed_at = null, confirmed_by = null
   where committee_id = p_committee and cycle_index = p_cycle and user_id = p_user;

  insert into audit_events(committee_id, actor_id, type, detail)
  values (p_committee, v_me, 'payment_reverted',
          coalesce((select name from profiles where id = p_user), '?')
          || ' — cycle ' || p_cycle);
end; $$;

-- Close this month, open the next. ORGANIZER ONLY.
create or replace function public.advance_cycle(p_committee uuid)
returns int
language plpgsql security definer set search_path = public as $$
declare c committees%rowtype; v_next int; v_members int;
begin
  if not is_organizer(p_committee) then raise exception 'ONLY_ORGANIZER'; end if;

  select * into c from committees where id = p_committee;
  select count(*) into v_members from memberships where committee_id = p_committee;

  v_next := c.current_cycle + 1;

  -- one cycle per member: after the last member's baari, the committee is done
  if v_next >= v_members then
    update committees set status = 'complete' where id = p_committee;
    insert into audit_events(committee_id, actor_id, type, detail)
    values (p_committee, current_profile_id(), 'committee_completed', null);
    return c.current_cycle;
  end if;

  update committees set current_cycle = v_next, status = 'active' where id = p_committee;

  insert into payments(committee_id, cycle_index, user_id, amount, due_date)
  select p_committee, v_next, m.user_id, c.monthly_amount,
         cycle_due_date(c.start_month, v_next)
  from memberships m where m.committee_id = p_committee
  on conflict do nothing;

  insert into audit_events(committee_id, actor_id, type, detail)
  values (p_committee, current_profile_id(), 'cycle_advanced', 'cycle ' || v_next);

  return v_next;
end; $$;

-- ---------------------------------------------------------------------
-- BAARI SCORE — computed in the database so it cannot be faked client-side
--   on-time  = the member PAID on or before the due date, and it was later
--              confirmed. Measured from claimed_at (when the member said they
--              paid), NOT confirmed_at — otherwise a slow organizer would
--              destroy an honest member's credit record. Falls back to
--              confirmed_at for members with no app, whom the organizer
--              records directly.
--   score    = 100 * on_time / total_due,  minus 15 per currently overdue due
--
--   Only instalments that are actually DUE (or already confirmed) count in
--   the denominator. A future instalment is not a debt you have failed to
--   pay — without this, a brand-new member with one not-yet-due instalment
--   would read 0 / "at risk" instead of "building history".
-- ---------------------------------------------------------------------
create or replace function public.baari_score(p_user uuid)
returns json
language plpgsql security definer stable set search_path = public as $$
declare v_total int; v_conf int; v_ontime int; v_late int; v_score int;
begin
  select count(*) into v_total  from payments
    where user_id = p_user
      and (status = 'confirmed' or due_date < current_date);
  select count(*) into v_conf   from payments where user_id = p_user and status = 'confirmed';
  select count(*) into v_ontime from payments
    where user_id = p_user and status = 'confirmed'
      and coalesce(claimed_at, confirmed_at)::date <= due_date;
  select count(*) into v_late   from payments
    where user_id = p_user and status <> 'confirmed' and due_date < current_date;

  if v_total = 0 then
    return json_build_object('score', null, 'total', 0, 'confirmed', 0,
                             'ontime', 0, 'late', 0, 'band', 'new');
  end if;

  v_score := greatest(0, round(100.0 * v_ontime / v_total)::int - (v_late * 15));

  return json_build_object(
    'score', v_score, 'total', v_total, 'confirmed', v_conf,
    'ontime', v_ontime, 'late', v_late,
    'band', case when v_score >= 80 then 'excellent'
                 when v_score >= 60 then 'good'
                 when v_score >= 40 then 'building'
                 else 'at_risk' end
  );
end; $$;

-- ---------------------------------------------------------------------
-- ROW LEVEL SECURITY — reads only. Every write path is an RPC above.
-- ---------------------------------------------------------------------

alter table public.profiles     enable row level security;
alter table public.committees   enable row level security;
alter table public.memberships  enable row level security;
alter table public.payments     enable row level security;
alter table public.audit_events enable row level security;

drop policy if exists profiles_read      on public.profiles;
drop policy if exists committees_read    on public.committees;
drop policy if exists memberships_read   on public.memberships;
drop policy if exists payments_read      on public.payments;
drop policy if exists audit_read         on public.audit_events;

create policy profiles_read on public.profiles
  for select to authenticated
  using (auth_id = auth.uid() or shares_committee(id));

create policy committees_read on public.committees
  for select to authenticated
  using (is_member(id) or organizer_id = current_profile_id());

create policy memberships_read on public.memberships
  for select to authenticated
  using (is_member(committee_id));

create policy payments_read on public.payments
  for select to authenticated
  using (is_member(committee_id));

create policy audit_read on public.audit_events
  for select to authenticated
  using (is_member(committee_id));

-- No insert/update/delete policies anywhere: direct writes are impossible.

grant execute on function
  public.register_profile(text,text,text),
  public.register_profile_logged(text,text,text),
  public.create_committee(text,int,int,text),
  public.add_member(uuid,text,text),
  public.join_committee(text),
  public.claim_payment(uuid,int),
  public.confirm_payment(uuid,int,uuid),
  public.unconfirm_payment(uuid,int,uuid),
  public.advance_cycle(uuid),
  public.baari_score(uuid)
to authenticated;

-- =====================================================================
--  Done. Copy Project URL + anon key into .env and run the app.
-- =====================================================================
