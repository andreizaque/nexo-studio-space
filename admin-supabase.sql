-- Nexo Admin: métricas agregadas, sem expor dados pessoais.
-- Execute uma vez no Supabase > SQL Editor do projeto do Nexo.
create table if not exists public.nexo_analytics_events (
  id bigint generated always as identity primary key,
  event_type text not null check (event_type in ('visit','login','signup','study_session')),
  visitor_id text not null check (char_length(visitor_id) between 8 and 80),
  user_id uuid references auth.users(id) on delete set null,
  value numeric not null default 0 check (value >= 0 and value <= 100000),
  created_at timestamptz not null default now()
);
create index if not exists nexo_analytics_events_created_idx
  on public.nexo_analytics_events (created_at desc);
create index if not exists nexo_analytics_events_type_created_idx
  on public.nexo_analytics_events (event_type, created_at desc);
alter table public.nexo_analytics_events
  add column if not exists source text not null default 'direto';
-- Origens antigas fora do formato viram 'outro' (sem guardar host arbitrário).
update public.nexo_analytics_events set source='outro'
  where source !~ '^[a-z0-9_-]{1,60}$';
alter table public.nexo_analytics_events enable row level security;
drop policy if exists "nexo_analytics_insert" on public.nexo_analytics_events;
create policy "nexo_analytics_insert"
  on public.nexo_analytics_events for insert
  to anon, authenticated
  with check (
    event_type in ('visit','login','signup','study_session')
    and visitor_id ~ '^[A-Za-z0-9-]{8,80}$'
    and source ~ '^[a-z0-9_-]{1,60}$'
    and ((event_type = 'study_session' and value between 0 and 1440)
         or (event_type <> 'study_session' and value = 0))
    and (user_id is null or user_id = auth.uid())
  );
-- Sem policy de SELECT: ninguém lê eventos crus pelo cliente.

create or replace function public.nexo_admin_metrics()
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  result jsonb;
begin
  if lower(coalesce(auth.jwt() ->> 'email','')) <> 'andre.paixao1844@gmail.com' then
    raise exception 'Acesso restrito ao administrador do Nexo' using errcode = '42501';
  end if;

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
revoke all on function public.nexo_admin_metrics() from public;
grant execute on function public.nexo_admin_metrics() to authenticated;

-- Atualização 19/12/2026: origem agregada + exclusão da própria conta.
create index if not exists nexo_analytics_events_source_created_idx
  on public.nexo_analytics_events (source, created_at desc);
-- Limpeza periódica simples ao consultar métricas: eventos com mais de 180 dias.
create or replace function public.nexo_delete_own_account()
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'Entre na conta para excluir' using errcode = '42501';
  end if;
  delete from public.nss_data where user_id = uid;
  delete from public.nexo_analytics_events where user_id = uid;
  delete from auth.users where id = uid;
end;
$$;
revoke all on function public.nexo_delete_own_account() from public;
grant execute on function public.nexo_delete_own_account() to authenticated;

-- Endurecimento 19/12/2026 (auditoria): formato, valor por tipo e anti-spam.
do $$ begin
  alter table public.nexo_analytics_events
    add constraint nexo_analytics_source_format check (source ~ '^[a-z0-9_-]{1,60}$');
exception when duplicate_object then null; end $$;
do $$ begin
  alter table public.nexo_analytics_events
    add constraint nexo_analytics_visitor_format check (visitor_id ~ '^[A-Za-z0-9-]{8,80}$');
exception when duplicate_object then null; end $$;
do $$ begin
  alter table public.nexo_analytics_events
    add constraint nexo_analytics_value_by_type check (
      (event_type = 'study_session' and value between 0 and 1440)
      or (event_type <> 'study_session' and value = 0));
exception when duplicate_object then null; end $$;
-- Remove visitas duplicadas do mesmo navegador no mesmo dia (mantém a 1ª),
-- para a contagem não inflar e o índice único poder ser criado.
delete from public.nexo_analytics_events a
  using public.nexo_analytics_events b
  where a.event_type = 'visit' and b.event_type = 'visit'
    and a.visitor_id = b.visitor_id
    and (a.created_at at time zone 'America/Sao_Paulo')::date = (b.created_at at time zone 'America/Sao_Paulo')::date
    and a.id > b.id;
create unique index if not exists nexo_analytics_visit_unique_day
  on public.nexo_analytics_events (visitor_id, ((created_at at time zone 'America/Sao_Paulo')::date))
  where event_type = 'visit';

-- Correção 23/12/2026: dia do Admin em America/Sao_Paulo (antes UTC virava
-- às 21h de Brasília e o cartão 'acessos hoje' divergia do gráfico).
-- Recria o índice único de visita/dia no fuso certo em bancos já ativados.
drop index if exists public.nexo_analytics_visit_unique_day;
delete from public.nexo_analytics_events a
  using public.nexo_analytics_events b
  where a.event_type = 'visit' and b.event_type = 'visit'
    and a.visitor_id = b.visitor_id
    and (a.created_at at time zone 'America/Sao_Paulo')::date = (b.created_at at time zone 'America/Sao_Paulo')::date
    and a.id > b.id;
create unique index nexo_analytics_visit_unique_day
  on public.nexo_analytics_events (visitor_id, ((created_at at time zone 'America/Sao_Paulo')::date))
  where event_type = 'visit';
