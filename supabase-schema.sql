-- Spendfit Free Cloud Database Schema (Supabase Postgres Free Tier + Clerk Third-Party Auth)
--
-- FREE SETUP (5 minutes, $0/month):
-- 1. Create a free project at https://supabase.com
-- 2. In Supabase Dashboard -> Authentication -> Sign In / Providers -> Third-Party Auth:
--    Add "Clerk" and enter your Clerk Frontend API domain (e.g., your-app.clerk.accounts.dev)
--    from Clerk Dashboard -> API Keys (app_3NqKMEta81aFsEdRP80QzYH2xIz).
-- 3. Open Supabase SQL Editor -> New Query -> paste and run this entire script.
-- 4. Copy your Supabase Project URL and anon (public) key from Settings -> API
--    and paste them inside Spendfit -> Account -> Optional Free Cloud Sync
--    (or bake them into DEFAULT_CLOUD_CONFIG in www/index.html).
--
-- NOTE: Because Clerk user IDs are strings like "user_2abc...", user_id uses TEXT
-- and RLS compares ((select auth.jwt()) ->> 'sub') = user_id (cached per statement
-- for fast queries across 1W / 1M / 1Y / multi-year histories).

-- Helper trigger function to keep updated_at current
create or replace function public.set_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- Expenses table (supports 1W, 1M, 1Y, and multi-year histories per user)
create table if not exists public.expenses (
  id text not null,
  user_id text not null default (auth.jwt() ->> 'sub'),
  amount numeric(14, 2) not null check (amount > 0),
  category text not null default 'other',
  note text not null default '',
  expense_date timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false,
  primary key (user_id, id)
);

-- Indexes for fast 1W / 1M / 1Y / All-Time range queries and RLS filtering
create index if not exists idx_expenses_user_date
  on public.expenses (user_id, expense_date desc);

create index if not exists idx_expenses_active_user_date
  on public.expenses (user_id, expense_date desc)
  where not deleted;

drop trigger if exists trg_expenses_updated_at on public.expenses;
create trigger trg_expenses_updated_at
  before update on public.expenses
  for each row execute function public.set_updated_at();

alter table public.expenses enable row level security;

drop policy if exists "Users read own expenses" on public.expenses;
create policy "Users read own expenses"
  on public.expenses
  for select
  to authenticated
  using (((select auth.jwt()) ->> 'sub') = user_id);

drop policy if exists "Users insert own expenses" on public.expenses;
create policy "Users insert own expenses"
  on public.expenses
  for insert
  to authenticated
  with check (((select auth.jwt()) ->> 'sub') = user_id);

drop policy if exists "Users update own expenses" on public.expenses;
create policy "Users update own expenses"
  on public.expenses
  for update
  to authenticated
  using (((select auth.jwt()) ->> 'sub') = user_id)
  with check (((select auth.jwt()) ->> 'sub') = user_id);

drop policy if exists "Users delete own expenses" on public.expenses;
create policy "Users delete own expenses"
  on public.expenses
  for delete
  to authenticated
  using (((select auth.jwt()) ->> 'sub') = user_id);

-- Per-user settings table (budgets, currency, reminders, theme)
create table if not exists public.user_settings (
  user_id text primary key default (auth.jwt() ->> 'sub'),
  settings jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

drop trigger if exists trg_user_settings_updated_at on public.user_settings;
create trigger trg_user_settings_updated_at
  before update on public.user_settings
  for each row execute function public.set_updated_at();

alter table public.user_settings enable row level security;

drop policy if exists "Users read own settings" on public.user_settings;
create policy "Users read own settings"
  on public.user_settings
  for select
  to authenticated
  using (((select auth.jwt()) ->> 'sub') = user_id);

drop policy if exists "Users insert own settings" on public.user_settings;
create policy "Users insert own settings"
  on public.user_settings
  for insert
  to authenticated
  with check (((select auth.jwt()) ->> 'sub') = user_id);

drop policy if exists "Users update own settings" on public.user_settings;
create policy "Users update own settings"
  on public.user_settings
  for update
  to authenticated
  using (((select auth.jwt()) ->> 'sub') = user_id)
  with check (((select auth.jwt()) ->> 'sub') = user_id);

drop policy if exists "Users delete own settings" on public.user_settings;
create policy "Users delete own settings"
  on public.user_settings
  for delete
  to authenticated
  using (((select auth.jwt()) ->> 'sub') = user_id);
