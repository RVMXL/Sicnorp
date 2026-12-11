-- Sicnorp v0.1.0 — миграция 2/3
-- Звонки, статусы «Сыклонить» и ICE-кандидаты (ТЗ, разделы 6 и 8).
-- Realtime включён для таблиц calls и ice_candidates.

create table if not exists public.calls (
  id uuid primary key default gen_random_uuid(),
  caller_id uuid not null references public.profiles (id) on delete cascade,
  callee_id uuid not null references public.profiles (id) on delete cascade,
  parent_call_id uuid references public.calls (id) on delete set null,
  status text not null default 'ringing' check (status in (
    'ringing', 'active', 'declined', 'ended',
    'sicnorp_ghost', 'sicnorp_schrodinger', 'sicnorp_voicemail',
    'sicnorp_excuse', 'sicnorp_roulette', 'redirected'
  )),
  offer_sdp text,
  answer_sdp text,
  excuse_text text,
  redirected_to uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  ended_at timestamptz
);

create index if not exists calls_callee_idx on public.calls (callee_id, created_at);
create index if not exists calls_caller_idx on public.calls (caller_id, created_at);

alter table public.calls enable row level security;

drop policy if exists calls_select_participants on public.calls;
create policy calls_select_participants on public.calls
  for select to authenticated
  using (caller_id = auth.uid() or callee_id = auth.uid());

drop policy if exists calls_insert_caller on public.calls;
create policy calls_insert_caller on public.calls
  for insert to authenticated
  with check (caller_id = auth.uid());

drop policy if exists calls_update_participants on public.calls;
create policy calls_update_participants on public.calls
  for update to authenticated
  using (caller_id = auth.uid() or callee_id = auth.uid())
  with check (caller_id = auth.uid() or callee_id = auth.uid());

do $$
begin
  alter publication supabase_realtime add table public.calls;
exception
  when duplicate_object then null;
end $$;

-- ---------------------------------------------------------------------------
create table if not exists public.ice_candidates (
  id bigint generated always as identity primary key,
  call_id uuid not null references public.calls (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  candidate jsonb not null,
  created_at timestamptz not null default now()
);

create index if not exists ice_candidates_call_idx on public.ice_candidates (call_id);

alter table public.ice_candidates enable row level security;

drop policy if exists ice_candidates_select_participants on public.ice_candidates;
create policy ice_candidates_select_participants on public.ice_candidates
  for select to authenticated
  using (
    exists (
      select 1 from public.calls c
      where c.id = call_id
        and (c.caller_id = auth.uid() or c.callee_id = auth.uid())
    )
  );

drop policy if exists ice_candidates_insert_participant on public.ice_candidates;
create policy ice_candidates_insert_participant on public.ice_candidates
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and exists (
      select 1 from public.calls c
      where c.id = call_id
        and (c.caller_id = auth.uid() or c.callee_id = auth.uid())
    )
  );

do $$
begin
  alter publication supabase_realtime add table public.ice_candidates;
exception
  when duplicate_object then null;
end $$;
