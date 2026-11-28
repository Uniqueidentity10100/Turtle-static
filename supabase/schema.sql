-- Guardian Line: founding-list signups.
-- Run once in the Supabase dashboard (SQL Editor > New query > paste > Run).
-- Safe to re-run.
--
-- Privacy model:
--   * Signups are personal data. The public page uses the anon key, which can
--     ONLY insert. Anon cannot read, update or delete any row (not even its own).
--   * No IP address is stored. Read signups in the dashboard or with the
--     service_role key from a trusted server, never from the browser.

create extension if not exists pgcrypto;

create table if not exists public.founding_signups (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  price       text not null,
  email       text not null,
  first_name  text,
  who         text,
  worry       text,
  user_agent  text,

  constraint founding_signups_price_check
    check (price in ('8', '12', '20', 'not_sure')),
  constraint founding_signups_who_check
    check (who is null or who in ('parent', 'relative', 'caregiver')),
  constraint founding_signups_email_check
    check (char_length(email) between 3 and 254 and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]{2,}$'),
  constraint founding_signups_first_name_len
    check (first_name is null or char_length(first_name) <= 80),
  constraint founding_signups_worry_len
    check (worry is null or char_length(worry) <= 2000),
  constraint founding_signups_user_agent_len
    check (user_agent is null or char_length(user_agent) <= 512)
);

create index if not exists founding_signups_created_at_idx on public.founding_signups (created_at desc);
create index if not exists founding_signups_email_idx on public.founding_signups (lower(email));

-- Row Level Security: on. The browser talks to the API as the anon role, which
-- is bound by the policies below. (The dashboard and service_role bypass RLS,
-- which is how you read the list.)
alter table public.founding_signups enable row level security;

-- Table privileges: strip everything from the public roles, then allow anon to
-- INSERT only the columns the form sends. id and created_at stay server-set.
revoke all on table public.founding_signups from anon, authenticated;
grant insert (price, email, first_name, who, worry, user_agent)
  on table public.founding_signups to anon;

-- The single policy: anon may insert. There are deliberately NO select,
-- update or delete policies, so those are denied for anon and authenticated.
drop policy if exists "anon can insert founding signups" on public.founding_signups;
create policy "anon can insert founding signups"
  on public.founding_signups
  for insert
  to anon
  with check (true);
