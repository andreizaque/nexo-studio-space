-- Nexo Stats: acesso independente e rápido às métricas agregadas,
-- sem abrir o site e sem expor dado privado de aluno.
-- Execute uma vez no Supabase > SQL Editor do projeto do Nexo.
-- Depois, a primeira chamada do script local (em até 15 min, com o código
-- de enrollment local) cadastra o hash do token que fica no cofre.
-- O token em si nunca é guardado no banco, só o hash SHA-256.

create table if not exists public.nexo_stats_access (
  id boolean primary key default true check (id),
  token_hash text,
  enroll_code_hash text,
  enroll_until timestamptz,
  enrolled_at timestamptz,
  fail_count int not null default 0,
  locked_until timestamptz
);
alter table public.nexo_stats_access enable row level security;
-- Sem policy: ninguém lê/escreve pelo cliente; só as funções abaixo.

insert into public.nexo_stats_access (id, enroll_code_hash, enroll_until)
values (true, 'd0e16a7c89d43f24956e178954475c7f27f70500f26ee5ba4929e753cd69cf65', now() + interval '15 minutes')
on conflict (id) do update
  set enroll_code_hash = excluded.enroll_code_hash,
      enroll_until = excluded.enroll_until
  where public.nexo_stats_access.token_hash is null;

-- Métricas agregadas (mesmo conteúdo do Admin). Não executável pelo cliente.
create or replace function public.nexo_metrics_internal()
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  result jsonb;
begin
  delete from public.nexo_analytics_events where created_at < now() - interval '180 days';
  select jsonb_build_object(
    'visits_today', (select count(*) from public.nexo_analytics_events where event_type='visit' and created_at >= (date_trunc('day', now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo')),
    'visits_7d', (select count(*) from public.nexo_analytics_events where event_type='visit' and created_at >= now() - interval '7 days'),
    'visits_30d', (select count(*) from public.nexo_analytics_events where event_type='visit' and created_at >= now() - interval '30 days'),
    'unique_visitors_30d', (select count(distinct visitor_id) from public.nexo_analytics_events where event_type='visit' and created_at >= now() - interval '30 days'),
    'users_total', (select count(*) from auth.users),
    'signups_today', (select count(*) from auth.users where created_at >= (date_trunc('day', now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo')),
    'signups_7d', (select count(*) from auth.users where created_at >= now() - interval '7 days'),
    'signups_30d', (select count(*) from auth.users where created_at >= now() - interval '30 days'),
    'active_users_7d', (select count(*) from auth.users where last_sign_in_at >= now() - interval '7 days'),
    'syncing_users', (select count(*) from public.nss_data),
    'synced_recently_7d', (select count(*) from public.nss_data where updated_at >= now() - interval '7 days'),
    'study_sessions_synced', (select coalesce(sum((case when jsonb_typeof(data->'sessions')='array' then jsonb_array_length(data->'sessions') else 0 end)+(case when jsonb_typeof(data->'focusSessions')='array' then jsonb_array_length(data->'focusSessions') else 0 end)),0) from public.nss_data),
    'study_minutes_synced', (select coalesce(sum(coalesce((select sum(case when jsonb_typeof(s->'minutes')='number' then (s->>'minutes')::numeric else 0 end) from jsonb_array_elements(case when jsonb_typeof(data->'sessions')='array' then data->'sessions' else '[]'::jsonb end) s),0)+coalesce((select sum(case when jsonb_typeof(s->'minutes')='number' then (s->>'minutes')::numeric else 0 end) from jsonb_array_elements(case when jsonb_typeof(data->'focusSessions')='array' then data->'focusSessions' else '[]'::jsonb end) s),0)),0) from public.nss_data),
    'study_sessions_events_30d', (select count(*) from public.nexo_analytics_events where event_type='study_session' and created_at >= now() - interval '30 days'),
    'sources', (
      select coalesce(jsonb_agg(jsonb_build_object('source', source, 'visits', visits) order by visits desc), '[]'::jsonb)
      from (
        select coalesce(nullif(source,''),'direto') as source, count(*) as visits
        from public.nexo_analytics_events
        where event_type='visit' and created_at >= now() - interval '30 days'
        group by 1 order by 2 desc limit 12
      ) src
    ),
    'daily', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'day', to_char(d.day at time zone 'America/Sao_Paulo','YYYY-MM-DD'),
        'visits', (select count(*) from public.nexo_analytics_events e where e.event_type='visit' and e.created_at >= d.day and e.created_at < d.day + interval '1 day'),
        'signups', (select count(*) from auth.users u where u.created_at >= d.day and u.created_at < d.day + interval '1 day')
      ) order by d.day), '[]'::jsonb)
      from generate_series((date_trunc('day', now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo') - interval '13 days', (date_trunc('day', now() at time zone 'America/Sao_Paulo') at time zone 'America/Sao_Paulo'), interval '1 day') as d(day)
    )
  ) into result;
  return result;
end;
$$;
revoke all on function public.nexo_metrics_internal() from public, anon, authenticated;

-- Admin do site continua igual, agora chamando a função interna.
create or replace function public.nexo_admin_metrics()
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if lower(coalesce(auth.jwt() ->> 'email','')) <> 'andre.paixao1844@gmail.com' then
    raise exception 'Acesso restrito ao administrador do Nexo' using errcode = '42501';
  end if;
  return public.nexo_metrics_internal();
end;
$$;
revoke all on function public.nexo_admin_metrics() from public;
grant execute on function public.nexo_admin_metrics() to authenticated;

-- Rota independente: token no header x-nexo-stats-token (só hash no banco).
create or replace function public.nexo_stats_metrics()
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  headers jsonb := coalesce(nullif(current_setting('request.headers', true), '')::jsonb, '{}'::jsonb);
  token text := coalesce(headers ->> 'x-nexo-stats-token', '');
  enroll text := coalesce(headers ->> 'x-nexo-enroll-code', '');
  row_access public.nexo_stats_access%rowtype;
  presented_hash text := encode(sha256(convert_to(token, 'UTF8')), 'hex');
begin
  select * into row_access from public.nexo_stats_access where id = true for update;
  if not found then
    raise exception 'Acesso de estatísticas não configurado' using errcode = '42501';
  end if;
  if row_access.locked_until is not null and row_access.locked_until > now() then
    raise exception 'Acesso de estatísticas temporariamente bloqueado' using errcode = '42501';
  end if;

  -- Enrollment único: primeira chamada com o código local cadastra o token.
  if row_access.token_hash is null then
    if length(token) >= 32
       and row_access.enroll_until is not null and row_access.enroll_until > now()
       and encode(sha256(convert_to(enroll, 'UTF8')), 'hex') = coalesce(row_access.enroll_code_hash, '') then
      update public.nexo_stats_access
        set token_hash = presented_hash, enrolled_at = now(),
            enroll_code_hash = null, enroll_until = null, fail_count = 0
        where id = true;
      return public.nexo_metrics_internal();
    end if;
    raise exception 'Enrollment de estatísticas fechado ou inválido' using errcode = '42501';
  end if;

  if presented_hash <> row_access.token_hash then
    update public.nexo_stats_access
      set fail_count = fail_count + 1,
          locked_until = case when fail_count + 1 >= 10
                              then now() + interval '15 minutes' else locked_until end
      where id = true;
    raise exception 'Token de estatísticas inválido' using errcode = '42501';
  end if;

  if row_access.fail_count > 0 then
    update public.nexo_stats_access set fail_count = 0, locked_until = null where id = true;
  end if;
  return public.nexo_metrics_internal();
end;
$$;
revoke all on function public.nexo_stats_metrics() from public;
grant execute on function public.nexo_stats_metrics() to anon, authenticated;
