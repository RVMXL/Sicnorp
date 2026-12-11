-- Sicnorp v0.3.1 — миграция 5: уборка БД (лимиты Free Tier) и починка
-- legacy-аккаунтов.
--
-- Что делает:
--   1. Автоочистка, чтобы БД не упёрлась в лимит 500 МБ Free Tier:
--        - завершённые звонки (status не ringing/active) старше 1 часа;
--        - зависшие «ringing»-звонки старше 1 часа (на них уже не ответят);
--        - ice_candidates старше 1 часа;
--        - использованные/просроченные коды входа старше 1 суток.
--      Два независимых пути: pg_cron раз в час + statement-триггер на
--      calls (страховка, если pg_cron недоступен на тарифе).
--   2. Legacy-аккаунты (регистрация до 0.3.0 по email+пароль): GoTrue
--      отказывает в signInWithPassword, когда email_confirmed_at is null
--      («Email not confirmed»). Функции выдачи секрета устройства теперь
--      подтверждают email; уже существующие пользователи подтверждены
--      разово этим файлом. Подтверждение email не влияет на вход в
--      dashboard Supabase.
--
-- Файл идемпотентен — можно запускать повторно.

-- ---------------------------------------------------------------------------
-- 1. Разовое подтверждение legacy-аккаунтов (в проекте их единицы).
update auth.users
  set email_confirmed_at = coalesce(email_confirmed_at, now())
  where email_confirmed_at is null;

-- ---------------------------------------------------------------------------
-- 2. Фоновая уборка.
do $$
begin
  execute 'create extension if not exists pg_cron';
exception
  when others then
    raise notice 'pg_cron недоступен на этом тарифе (%), работает триггерная уборка', sqlerrm;
end $$;

create or replace function public.sicnorp_housekeeping()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.ice_candidates
    where created_at < now() - interval '1 hour';

  -- Завершённые звонки (статусы из check-констрейнта 0002, кроме живых).
  delete from public.calls
    where status not in ('ringing', 'active')
      and coalesce(ended_at, updated_at, created_at) < now() - interval '1 hour';

  delete from public.calls
    where status = 'ringing'
      and created_at < now() - interval '1 hour';

  delete from public.sicnorp_login_codes
    where (consumed_at is not null and consumed_at < now() - interval '1 day')
       or (expires_at < now() - interval '1 day');
end $$;

-- Страховка без pg_cron: уборка выполняется при каждом событии звонков
-- (statement-level: один прогон на операцию, а не на строку).
create or replace function public.sicnorp_cleanup_on_calls_event()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.sicnorp_housekeeping();
  return null;
end $$;

drop trigger if exists trg_calls_housekeeping on public.calls;
create trigger trg_calls_housekeeping
  after insert or update on public.calls
  for each statement
  execute function public.sicnorp_cleanup_on_calls_event();

-- pg_cron: раз в час в :35. Ошибки игнорируем — есть триггерная страховка.
do $$
begin
  perform cron.unschedule('sicnorp-housekeeping');
exception
  when others then null;
end $$;

do $$
begin
  perform cron.schedule('sicnorp-housekeeping', '35 * * * *',
    $$select public.sicnorp_housekeeping()$$);
exception
  when others then null;
end $$;

-- ---------------------------------------------------------------------------
-- 3. sicnorp_confirm_login_by_nickname: выдача секрета аккаунту старой
--    схемы теперь заодно подтверждает email (иначе signInWithPassword
--    с выданными кредами вернёт «Email not confirmed»).
--    Тело из 0004 + строка email_confirmed_at в update.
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

  -- Аккаунт старой схемы (без секрета): генерируем, выдаём и заодно
  -- подтверждаем email — GoTrue не пускает неподтверждённые аккаунты
  -- по паролю.
  if v_secret is null then
    v_secret := encode(extensions.gen_random_bytes(32), 'hex');
    v_login  := 'u' || replace(v_uid::text, '-', '') || '@sicnorp.device';
    update auth.users
      set encrypted_password = extensions.crypt(v_secret, extensions.gen_salt('bf', 10)),
          email_confirmed_at = coalesce(email_confirmed_at, now()),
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

-- ---------------------------------------------------------------------------
-- 4. sicnorp_claim_secret: то же подтверждение email при восстановлении
--    по почте (signInWithOtp → verifyOTP → claim_secret → далее устройство
--    входит по сохранённым кредам).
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
          email_confirmed_at = coalesce(email_confirmed_at, now()),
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
