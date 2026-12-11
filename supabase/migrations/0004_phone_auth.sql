-- Sicnorp v0.3.0 — миграция 4: авторизация по номеру телефона + @никнейм.
--
-- Модель (как в Telegram):
--  * аккаунт создаётся автоматически по номеру телефона; номер живёт в
--    auth.users.phone и НИКОГДА не показывается другим пользователям;
--  * публичный идентификатор — уникальный @никнейм (по нему ищут друзей);
--  * сессия на устройстве с симкой живёт вечно (сессия Supabase
--    сохраняется локально и продлевается сама);
--  * вход по @нику с нового устройства: код показывается В ПРИЛОЖЕНИИ
--    на устройстве, где аккаунт уже залогинен (Supabase Realtime
--    postgres_changes), без SMS — на бесплатном тарифе SMS-провайдера нет;
--  * почта привязывается опционально, только для восстановления
--    (вход по одноразовому коду на почту).
--
-- Заодно чинит замечания Security Advisor:
--  * удаляет мусорные таблицы _migration_0001..0003 (RLS disabled, полный
--    доступ anon) — трекер миграций переехал в приватную схему;
--  * все policies переписаны с (select auth.uid()) — Auth RLS
--    Initialization Plan warning.

begin;

-- 1. Мусорные таблицы трекера миграций (CRITICAL: RLS disabled in public).
drop table if exists public._migration_0001 cascade;
drop table if exists public._migration_0002 cascade;
drop table if exists public._migration_0003 cascade;

-- Приватная схема: недоступна PostgREST (API отдаёт только public).
create schema if not exists app_private;
revoke all on schema app_private from anon, authenticated, public;

-- 2. profiles: username -> nickname (публичный идентификатор), телефон больше
--    не хранится в профиле (номер теперь в auth.users.phone).
do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'profiles'
      and column_name = 'username'
  ) then
    alter table public.profiles rename column username to nickname;
  end if;
end $$;
alter table public.profiles drop column if exists phone_hash;

drop index if exists public.profiles_username_lower_uidx;
create unique index if not exists profiles_nickname_lower_uidx
  on public.profiles (lower(nickname));

-- 3. Devices: список устройств аккаунта (для истории входов).
create table if not exists public.sicnorp_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  device_name text not null default 'Телефон',
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);
alter table public.sicnorp_devices enable row level security;

drop policy if exists sicnorp_devices_select_own on public.sicnorp_devices;
create policy sicnorp_devices_select_own on public.sicnorp_devices
  for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists sicnorp_devices_delete_own on public.sicnorp_devices;
create policy sicnorp_devices_delete_own on public.sicnorp_devices
  for delete to authenticated
  using (user_id = (select auth.uid()));

-- 4. Коды входа по @нику: строка создаётся RPC, а устройство аккаунта
--    получает её через Realtime (postgres_changes) и показывает код.
create table if not exists public.sicnorp_login_codes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  code text not null,
  device_name text not null default 'Новое устройство',
  attempts int not null default 0,
  expires_at timestamptz not null default (now() + interval '5 minutes'),
  consumed_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists sicnorp_login_codes_user_idx
  on public.sicnorp_login_codes (user_id, created_at desc);
alter table public.sicnorp_login_codes enable row level security;

drop policy if exists sicnorp_login_codes_select_own on public.sicnorp_login_codes;
create policy sicnorp_login_codes_select_own on public.sicnorp_login_codes
  for select to authenticated
  using (user_id = (select auth.uid()));

grant select on public.sicnorp_login_codes to authenticated;

do $$
begin
  alter publication supabase_realtime add table public.sicnorp_login_codes;
exception
  when duplicate_object then null;
end $$;

-- 5. Мастер-секрет аккаунта: выдаётся верифицированным устройствам
--    (регистрация / подтверждение кода / восстановление по почте).
create table if not exists app_private.account_secrets (
  user_id uuid primary key references auth.users (id) on delete cascade,
  login_email text not null unique,
  secret text not null,
  updated_at timestamptz not null default now()
);

-- 6. Функции авторизации.
-- 6.1 Регистрация: аккаунт создаётся по номеру телефона автоматически.
create or replace function public.sicnorp_register_with_phone(
  p_phone text,
  p_nickname text,
  p_display_name text default null,
  p_device_name text default 'Телефон'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_phone   text;
  v_digits  text;
  v_nick    text;
  v_uid     uuid;
  v_secret  text;
  v_login   text;
begin
  -- Номер: только цифры, приводим к E.164 (+7XXXXXXXXXX для РФ).
  v_digits := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
  if v_digits = '' then
    raise exception 'sicnorp:bad_phone';
  end if;
  if length(v_digits) = 10 then
    v_digits := '7' || v_digits;                      -- 9261234567 -> 7926...
  elsif length(v_digits) = 11 and left(v_digits, 1) = '8' then
    v_digits := '7' || right(v_digits, 10);           -- 8926... -> 7926...
  end if;
  if length(v_digits) < 11 or length(v_digits) > 15 then
    raise exception 'sicnorp:bad_phone';
  end if;
  v_phone := '+' || v_digits;

  -- Никнейм: 3..20, латиница/цифры/подчёркивание, хранится в нижнем регистре.
  v_nick := lower(regexp_replace(coalesce(p_nickname, ''), '[^a-zA-Z0-9_]', '', 'g'));
  if length(v_nick) < 3 or length(v_nick) > 20 then
    raise exception 'sicnorp:bad_nickname';
  end if;

  if exists (select 1 from public.profiles where lower(nickname) = v_nick) then
    raise exception 'sicnorp:nickname_taken';
  end if;
  if exists (select 1 from auth.users where phone = v_phone) then
    raise exception 'sicnorp:phone_taken';
  end if;

  v_uid    := gen_random_uuid();
  v_secret := encode(extensions.gen_random_bytes(32), 'hex');
  v_login  := 'u' || replace(v_uid::text, '-', '') || '@sicnorp.device';

  -- Пользователь GoTrue: номер подтверждён, вход по логину+секрету.
  -- ВАЖНО: строковые колонки без DEFAULT (confirmation_token, recovery_token,
  -- email_change_token_new, email_change) обязаны получать '' явно: NULL в
  -- них ломает декодирование строки в GoTrue (все запросы этого пользователя
  -- возвращают 500 «Database error querying schema»).
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, phone, phone_confirmed_at,
    confirmation_token, recovery_token, email_change_token_new, email_change,
    email_change_token_current, phone_change, phone_change_token,
    reauthentication_token, invited_at, last_sign_in_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at
  ) values (
    '00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated',
    v_login, extensions.crypt(v_secret, extensions.gen_salt('bf', 10)),
    now(), v_phone, now(),
    '', '', '', '',
    '', '', '',
    '', null, null,
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object('nickname', v_nick, 'display_name', p_display_name),
    now(), now()
  );

  -- email в auth.identities — generated column, вычисляется из identity_data.
  insert into auth.identities (
    id, user_id, provider_id, provider, identity_data,
    last_sign_in_at, created_at, updated_at
  ) values (
    v_uid, v_uid, 'email', 'email',
    jsonb_build_object('sub', v_uid::text, 'email', v_login, 'email_verified', true),
    now(), now(), now()
  );

  insert into app_private.account_secrets (user_id, login_email, secret)
    values (v_uid, v_login, v_secret);

  -- Профиль создаёт триггер handle_new_user (из raw_user_meta_data).
  insert into public.sicnorp_devices (user_id, device_name)
    values (v_uid, coalesce(nullif(trim(p_device_name), ''), 'Телефон'));

  return jsonb_build_object(
    'user_id', v_uid, 'login_email', v_login,
    'secret', v_secret, 'nickname', v_nick
  );
end $$;

-- 6.2 Запрос входа по @нику: код доставляется на устройство аккаунта.
create or replace function public.sicnorp_request_login_by_nickname(
  p_nickname text,
  p_device_name text default 'Новое устройство'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid;
  v_recent int;
begin
  select id into v_uid
    from public.profiles
    where lower(nickname) = lower(btrim(coalesce(p_nickname, ''), ' @'))
    limit 1;
  if v_uid is null then
    raise exception 'sicnorp:nickname_not_found';
  end if;

  select count(*) into v_recent
    from public.sicnorp_login_codes
    where user_id = v_uid
      and consumed_at is null
      and created_at > now() - interval '1 minute';
  if v_recent >= 3 then
    raise exception 'sicnorp:too_many_requests';
  end if;

  insert into public.sicnorp_login_codes (user_id, code, device_name)
    values (
      v_uid,
      lpad((floor(random() * 1000000))::int::text, 6, '0'),
      coalesce(nullif(trim(p_device_name), ''), 'Новое устройство')
    );

  return jsonb_build_object('expires_in', 300);
end $$;

-- 6.3 Подтверждение входа по коду: новому устройству выдаётся секрет.
create or replace function public.sicnorp_confirm_login_by_nickname(
  p_nickname text,
  p_code text,
  p_device_name text default 'Новое устройство'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid;
  v_row    public.sicnorp_login_codes%rowtype;
  v_login  text;
  v_secret text;
begin
  select id into v_uid
    from public.profiles
    where lower(nickname) = lower(btrim(coalesce(p_nickname, ''), ' @'))
    limit 1;
  if v_uid is null then
    raise exception 'sicnorp:nickname_not_found';
  end if;

  select * into v_row
    from public.sicnorp_login_codes
    where user_id = v_uid
      and consumed_at is null
      and expires_at > now()
    order by created_at desc
    limit 1;

  if v_row.id is null or v_row.code <> btrim(coalesce(p_code, '')) then
    if v_row.id is not null then
      update public.sicnorp_login_codes
        set attempts = attempts + 1
        where id = v_row.id;
      if v_row.attempts + 1 >= 5 then
        update public.sicnorp_login_codes
          set consumed_at = now()
          where id = v_row.id;
      end if;
    end if;
    raise exception 'sicnorp:bad_code';
  end if;

  update public.sicnorp_login_codes
    set consumed_at = now()
    where id = v_row.id;

  insert into public.sicnorp_devices (user_id, device_name)
    values (v_uid, coalesce(nullif(trim(p_device_name), ''), 'Новое устройство'));

  select login_email, secret into v_login, v_secret
    from app_private.account_secrets
    where user_id = v_uid;

  -- Аккаунт старой схемы (без секрета): генерируем и выдаём.
  if v_secret is null then
    v_secret := encode(extensions.gen_random_bytes(32), 'hex');
    v_login  := 'u' || replace(v_uid::text, '-', '') || '@sicnorp.device';
    update auth.users
      set encrypted_password = extensions.crypt(v_secret, extensions.gen_salt('bf', 10)),
          confirmation_token = coalesce(confirmation_token, ''),
          recovery_token = coalesce(recovery_token, ''),
          email_change_token_new = coalesce(email_change_token_new, ''),
          email_change = coalesce(email_change, '')
      where id = v_uid;
    insert into app_private.account_secrets (user_id, login_email, secret)
      values (v_uid, v_login, v_secret)
      on conflict (user_id) do update
        set login_email = excluded.login_email,
            secret = excluded.secret,
            updated_at = now();
  end if;

  return jsonb_build_object('user_id', v_uid, 'login_email', v_login, 'secret', v_secret);
end $$;

-- 6.4 Привязка почты для восстановления (опционально, по желанию).
create or replace function public.sicnorp_attach_email(p_email text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid   uuid := (select auth.uid());
  v_email text := lower(btrim(coalesce(p_email, '')));
begin
  if v_uid is null then
    raise exception 'sicnorp:not_authenticated';
  end if;
  if v_email !~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$' then
    raise exception 'sicnorp:bad_email';
  end if;
  if exists (select 1 from auth.users where lower(email) = v_email and id <> v_uid) then
    raise exception 'sicnorp:email_taken';
  end if;

  update auth.users
    set email = v_email,
        email_confirmed_at = coalesce(email_confirmed_at, now()),
        updated_at = now()
    where id = v_uid;

  update auth.identities
    set identity_data = jsonb_set(identity_data, '{email}', to_jsonb(v_email)),
        updated_at = now()
    where user_id = v_uid and provider_id = 'email';

  update app_private.account_secrets
    set login_email = v_email, updated_at = now()
    where user_id = v_uid;

  return jsonb_build_object('email', v_email);
end $$;

-- 6.5 Выдача секрета залогиненному устройству (после восстановления
--     по почте или для аккаунтов старой схемы).
create or replace function public.sicnorp_claim_secret()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid := (select auth.uid());
  v_login  text;
  v_secret text;
begin
  if v_uid is null then
    raise exception 'sicnorp:not_authenticated';
  end if;

  select login_email, secret into v_login, v_secret
    from app_private.account_secrets
    where user_id = v_uid;

  if v_secret is null then
    v_secret := encode(extensions.gen_random_bytes(32), 'hex');
    v_login  := coalesce(
      (select email from auth.users where id = v_uid),
      'u' || replace(v_uid::text, '-', '') || '@sicnorp.device'
    );
    update auth.users
      set encrypted_password = extensions.crypt(v_secret, extensions.gen_salt('bf', 10)),
          confirmation_token = coalesce(confirmation_token, ''),
          recovery_token = coalesce(recovery_token, ''),
          email_change_token_new = coalesce(email_change_token_new, ''),
          email_change = coalesce(email_change, '')
      where id = v_uid;
    insert into app_private.account_secrets (user_id, login_email, secret)
      values (v_uid, v_login, v_secret)
      on conflict (user_id) do update
        set login_email = excluded.login_email,
            secret = excluded.secret,
            updated_at = now();
  end if;

  return jsonb_build_object('login_email', v_login, 'secret', v_secret);
end $$;

-- 6.6 Смена никнейма в настройках.
create or replace function public.sicnorp_update_nickname(p_nickname text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid  uuid := (select auth.uid());
  v_nick text := lower(regexp_replace(coalesce(p_nickname, ''), '[^a-zA-Z0-9_]', '', 'g'));
begin
  if v_uid is null then
    raise exception 'sicnorp:not_authenticated';
  end if;
  if length(v_nick) < 3 or length(v_nick) > 20 then
    raise exception 'sicnorp:bad_nickname';
  end if;
  if exists (
    select 1 from public.profiles
    where lower(nickname) = v_nick and id <> v_uid
  ) then
    raise exception 'sicnorp:nickname_taken';
  end if;

  update public.profiles
    set nickname = v_nick, updated_at = now()
    where id = v_uid;

  return jsonb_build_object('nickname', v_nick);
end $$;

grant execute on function public.sicnorp_register_with_phone(text, text, text, text) to anon, authenticated;
grant execute on function public.sicnorp_request_login_by_nickname(text, text) to anon, authenticated;
grant execute on function public.sicnorp_confirm_login_by_nickname(text, text, text) to anon, authenticated;
grant execute on function public.sicnorp_attach_email(text) to authenticated;
grant execute on function public.sicnorp_claim_secret() to authenticated;
grant execute on function public.sicnorp_update_nickname(text) to authenticated;

-- 7. Триггер нового пользователя: никнейм из метаданных (новая схема).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_nick text;
begin
  v_nick := coalesce(
    new.raw_user_meta_data ->> 'nickname',
    'user_' || substr(replace(new.id::text, '-', ''), 1, 8)
  );
  if exists (select 1 from public.profiles where lower(nickname) = lower(v_nick)) then
    v_nick := v_nick || '_' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 4);
  end if;

  insert into public.profiles (id, nickname, display_name, invite_token)
  values (
    new.id,
    v_nick,
    new.raw_user_meta_data ->> 'display_name',
    upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8))
  );
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 8. Перфоманс-полировки policies: auth.uid() через (select ...).
drop policy if exists profiles_select_authenticated on public.profiles;
create policy profiles_select_authenticated on public.profiles
  for select to authenticated using (true);

drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert to authenticated with check (id = (select auth.uid()));

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

drop policy if exists friendships_select_participants on public.friendships;
create policy friendships_select_participants on public.friendships
  for select to authenticated
  using (requester_id = (select auth.uid()) or addressee_id = (select auth.uid()));

drop policy if exists friendships_insert_requester on public.friendships;
create policy friendships_insert_requester on public.friendships
  for insert to authenticated
  with check (requester_id = (select auth.uid()));

drop policy if exists friendships_update_participants on public.friendships;
create policy friendships_update_participants on public.friendships
  for update to authenticated
  using (requester_id = (select auth.uid()) or addressee_id = (select auth.uid()))
  with check (requester_id = (select auth.uid()) or addressee_id = (select auth.uid()));

drop policy if exists calls_insert_caller on public.calls;
create policy calls_insert_caller on public.calls
  for insert to authenticated
  with check (caller_id = (select auth.uid()));

drop policy if exists calls_select_participants on public.calls;
create policy calls_select_participants on public.calls
  for select to authenticated
  using (caller_id = (select auth.uid()) or callee_id = (select auth.uid()));

drop policy if exists calls_update_participants on public.calls;
create policy calls_update_participants on public.calls
  for update to authenticated
  using (caller_id = (select auth.uid()) or callee_id = (select auth.uid()))
  with check (caller_id = (select auth.uid()) or callee_id = (select auth.uid()));

drop policy if exists ice_candidates_insert_participant on public.ice_candidates;
create policy ice_candidates_insert_participant on public.ice_candidates
  for insert to authenticated
  with check (
    exists (
      select 1 from public.calls c
      where c.id = call_id
        and (c.caller_id = (select auth.uid()) or c.callee_id = (select auth.uid()))
    )
  );

drop policy if exists ice_candidates_select_participants on public.ice_candidates;
create policy ice_candidates_select_participants on public.ice_candidates
  for select to authenticated
  using (
    exists (
      select 1 from public.calls c
      where c.id = call_id
        and (c.caller_id = (select auth.uid()) or c.callee_id = (select auth.uid()))
    )
  );

drop policy if exists roulette_pool_insert_own on public.roulette_pool;
create policy roulette_pool_insert_own on public.roulette_pool
  for insert to authenticated with check (user_id = (select auth.uid()));

drop policy if exists roulette_pool_delete_own on public.roulette_pool;
create policy roulette_pool_delete_own on public.roulette_pool
  for delete to authenticated using (user_id = (select auth.uid()));

-- 9. Починка существующих строк с NULL в строковых колонках (ломают GoTrue).
update auth.users
  set confirmation_token = coalesce(confirmation_token, ''),
      recovery_token = coalesce(recovery_token, ''),
      email_change_token_new = coalesce(email_change_token_new, ''),
      email_change = coalesce(email_change, '')
  where confirmation_token is null
     or recovery_token is null
     or email_change_token_new is null
     or email_change is null;

commit;
