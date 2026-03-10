create table if not exists public.activities (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  title text not null,
  category text not null,
  start_time timestamptz not null,
  duration double precision not null,
  is_completed boolean default false,
  updated_at timestamptz default now()
);

create index if not exists activities_user_id_idx
  on public.activities (user_id);

create index if not exists activities_start_time_idx
  on public.activities (start_time);

alter table public.activities enable row level security;

create policy "Users manage their own activities"
on public.activities
for all
using (auth.uid() = user_id)
with check (auth.uid() = user_id);
