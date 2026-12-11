-- Sicnorp v0.1.0 — миграция 3/3
-- Отмазки для сценария 4 «Алиби в один клик», пул рулетки и RPC сценария 5
-- «Социальная рулетка» (ТЗ, разделы 7 и 8).

create table if not exists public.excuses (
  id bigint generated always as identity primary key,
  text text not null unique,
  created_at timestamptz not null default now()
);

alter table public.excuses enable row level security;

drop policy if exists excuses_select_authenticated on public.excuses;
create policy excuses_select_authenticated on public.excuses
  for select to authenticated using (true);

insert into public.excuses (text) values
  ('Не могу говорить: кот сдал меня в такси, и мы едем за новыми смыслами.'),
  ('Извини, я на совещании с холодильником — он требует обновить прошивку, а я его не понимаю.'),
  ('Не отвечаю: переводил будильник на зимнее время, и он обиделся.'),
  ('Я на очень важном деле: смотрю, как сохнет краска на заборе. Финал близко.'),
  ('Телефон в стирке — сообщаю через микроволновку, связь тут плохая.'),
  ('Прости, я в режиме полёта, и вместе со мной — мой разум.'),
  ('Не могу: записался на курс «Как не отвечать на звонки», первое занятие прямо сейчас.'),
  ('Меня пока нет: я вышел за хлебом в 2019-м, скоро буду.'),
  ('Прости, у меня приём у шиномонтажа — обсуждаем судьбу левого переднего колеса.'),
  ('Занят: подбираю носки под настроение понедельника. Это дольше, чем кажется.'),
  ('Не говорю вслух: горло в аренде у соседского попугая до конца недели.'),
  ('Я бы ответил, но аквариумные рыбы выпустили альбом и просят бэк-вокал.')
on conflict (text) do nothing;

create or replace function public.get_random_excuse()
returns text
language sql
stable
as $$
  select text from public.excuses order by random() limit 1;
$$;

grant execute on function public.get_random_excuse() to authenticated;

-- ---------------------------------------------------------------------------
-- Сценарий 5: пул ожидания roulette_pool. В пуле сидят пользователи,
-- включившие ready_for_roulette и находящиеся онлайн; синхронизацию
-- делает триггер на profiles.
create table if not exists public.roulette_pool (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  joined_at timestamptz not null default now()
);

alter table public.roulette_pool enable row level security;

drop policy if exists roulette_pool_select_authenticated on public.roulette_pool;
create policy roulette_pool_select_authenticated on public.roulette_pool
  for select to authenticated using (true);

drop policy if exists roulette_pool_insert_own on public.roulette_pool;
create policy roulette_pool_insert_own on public.roulette_pool
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists roulette_pool_delete_own on public.roulette_pool;
create policy roulette_pool_delete_own on public.roulette_pool
  for delete to authenticated using (user_id = auth.uid());

create or replace function public.sync_roulette_pool()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.ready_for_roulette and new.is_online then
    insert into public.roulette_pool (user_id) values (new.id)
    on conflict (user_id) do nothing;
  else
    delete from public.roulette_pool where user_id = new.id;
  end if;
  return new;
end $$;

drop trigger if exists on_profiles_roulette_sync on public.profiles;
create trigger on_profiles_roulette_sync
  after insert or update of ready_for_roulette, is_online on public.profiles
  for each row execute function public.sync_roulette_pool();

-- Атомарный подбор случайного собеседника из пула без гонки запросов:
-- строка пула блокируется (for update skip locked), поэтому два параллельных
-- перенаправления не выберут одного и того же незнакомца.
create or replace function public.redirect_call_to_random_user(p_call_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_call public.calls;
  v_new_callee uuid;
  v_new_call uuid;
begin
  select * into v_call from public.calls where id = p_call_id;
  if not found then
    raise exception 'Звонок не найден';
  end if;
  if auth.uid() is null or auth.uid() <> v_call.callee_id then
    raise exception 'Перенаправить звонок может только вызываемый';
  end if;

  select p.id into v_new_callee
  from public.roulette_pool rp
  join public.profiles p on p.id = rp.user_id
  where p.is_online
    and p.ready_for_roulette
    and p.id <> v_call.caller_id
    and p.id <> v_call.callee_id
  order by random()
  limit 1
  for update of rp skip locked;

  if v_new_callee is null then
    update public.calls
    set status = 'ended', ended_at = now(), updated_at = now()
    where id = p_call_id;
    return null;
  end if;

  update public.calls
  set status = 'sicnorp_roulette', redirected_to = v_new_callee, updated_at = now()
  where id = p_call_id;

  insert into public.calls (caller_id, callee_id, parent_call_id, status)
  values (v_call.caller_id, v_new_callee, p_call_id, 'ringing')
  returning id into v_new_call;

  return v_new_call;
end $$;

grant execute on function public.redirect_call_to_random_user(uuid) to authenticated;
