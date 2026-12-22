-- Spendfit Free Cloud Database Schema (Supabase Postgres Free Tier)
-- 1. Create a free project at https://supabase.com
-- 2. Open SQL Editor -> New Query -> paste and run this entire script.
-- 3. Copy your Project URL and anon (public) key from Settings -> API
--    and paste them inside Spendfit -> Alerts/Account -> Cloud Sync (optional),
--    OR set DEFAULT_CLOUD_CONFIG in www/index.html before building the APK.

create table if not exists public.expenses (
  id text not null,
  user_id uuid not null references auth.users (id) on delete cascade,
  amount numeric(14, 2) not null check (amount > 0),
  category text not null default 'other',
  note text not null default '',
  expense_date timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted boolean not null default false,
  primary key (user_id, id)
);

create index if not exists idx_expenses_user_date
  on public.expenses (user_id, expense_date desc);

alter table public.expenses enable row level security;

drop policy if exists "Users read own expenses" on public.expenses;
create policy "Users read own expenses"
  on public.expenses for select
  using (auth.uid() = user_id);

drop policy if exists "Users insert own expenses" on public.expenses;
create policy "Users insert own expenses"
  on public.expenses for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users update own expenses" on public.expenses;
create policy "Users update own expenses"
  on public.expenses for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users delete own expenses" on public.expenses;
create policy "Users delete own expenses"
  on public.expenses for delete
  using (auth.uid() = user_id);

create table if not exists public.user_settings (
  user_id uuid primary key references auth.users (id) on delete cascade,
  settings jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.user_settings enable row level security;

drop policy if exists "Users manage own settings" on public.user_settings;
create policy "Users manage own settings"
  on public.user_settings for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
