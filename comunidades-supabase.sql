-- Nexo Comunidades: salas por objetivo com chat da sala, sem DM privada e sem dado privado.
-- Regras do chat ficam nos Termos de uso/Privacidade do Nexo (sem checkbox na tela).
-- Execute uma vez no Supabase > SQL Editor do projeto do Nexo.
-- Requer as tabelas existentes de conta/sincronização; não usa chave secreta no cliente.

create extension if not exists pgcrypto;

create table if not exists public.nexo_community_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 2 and 40),
  goal text not null default '' check (char_length(goal) <= 80),
  study_window text not null default '' check (study_window ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' or study_window = ''),
  visibility text not null default 'private' check (visibility in ('private','community')),
  share_stats boolean not null default false,
  duo_opt_in boolean not null default false,
  rules_accepted_at timestamptz,
  updated_at timestamptz not null default now()
);

create table if not exists public.nexo_community_rooms (
  id text primary key check (id ~ '^[a-z0-9-]{2,60}$'),
  title text not null check (char_length(title) between 2 and 80),
  kind text not null check (kind in ('objetivo','materia')),
  subject text not null default '' check (char_length(subject) <= 80),
  sort_order int not null default 0
);

insert into public.nexo_community_rooms (id,title,kind,subject,sort_order) values
  ('enem','ENEM e vestibular','objetivo','',1),
  ('escola','Passar de ano','objetivo','',2),
  ('notas','Melhorar as notas','objetivo','',3),
  ('concurso','Concurso','objetivo','',4),
  ('matematica','Matemática','materia','Matemática',5),
  ('portugues','Português','materia','Português',6),
  ('ciencias','Ciências','materia','Ciências',7),
  ('humanas','Humanas','materia','Humanas',8),
  ('ingles','Inglês','materia','Inglês',9)
on conflict (id) do update set title=excluded.title, kind=excluded.kind,
  subject=excluded.subject, sort_order=excluded.sort_order;

create table if not exists public.nexo_community_members (
  room_id text not null references public.nexo_community_rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (room_id,user_id)
);

create table if not exists public.nexo_community_presence (
  user_id uuid primary key references auth.users(id) on delete cascade,
  room_id text references public.nexo_community_rooms(id) on delete set null,
  studying boolean not null default false,
  updated_at timestamptz not null default now()
);

create table if not exists public.nexo_community_posts (
  id uuid primary key default gen_random_uuid(),
  room_id text not null references public.nexo_community_rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('duvida','flashcards','ciclo')),
  title text not null check (char_length(title) between 3 and 120),
  body text not null default '' check (char_length(body) <= 1200),
  subject text not null default '' check (char_length(subject) <= 80),
  payload jsonb not null default '{}'::jsonb check (pg_column_size(payload) <= 65536),
  resolved boolean not null default false,
  created_at timestamptz not null default now(),
  check (title !~* '(https?://|www\.)' and body !~* '(https?://|www\.)')
);

create table if not exists public.nexo_community_answers (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.nexo_community_posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(body) between 2 and 1000),
  created_at timestamptz not null default now(),
  check (body !~* '(https?://|www\.)')
);

create table if not exists public.nexo_community_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users(id) on delete cascade,
  post_id uuid references public.nexo_community_posts(id) on delete cascade,
  answer_id uuid references public.nexo_community_answers(id) on delete cascade,
  reason text not null check (reason in ('spam','ofensa','dado-pessoal','outro')),
  created_at timestamptz not null default now(),
  check ((post_id is null) <> (answer_id is null))
);

create table if not exists public.nexo_community_blocks (
  blocker_id uuid not null references auth.users(id) on delete cascade,
  blocked_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id,blocked_id),
  check (blocker_id <> blocked_id)
);

create table if not exists public.nexo_community_stats (
  user_id uuid primary key references auth.users(id) on delete cascade,
  week_key text not null check (week_key ~ '^[0-9]{4}-W[0-9]{2}$'),
  minutes int not null default 0 check (minutes between 0 and 10080),
  questions int not null default 0 check (questions between 0 and 100000),
  reviews int not null default 0 check (reviews between 0 and 10000),
  streak int not null default 0 check (streak between 0 and 3650),
  updated_at timestamptz not null default now()
);

create table if not exists public.nexo_community_duo_requests (
  requester_id uuid not null references auth.users(id) on delete cascade,
  target_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (requester_id,target_id),
  check (requester_id <> target_id)
);

create index if not exists nexo_community_posts_room_created_idx
  on public.nexo_community_posts(room_id,created_at desc);
create index if not exists nexo_community_answers_post_created_idx
  on public.nexo_community_answers(post_id,created_at);
create index if not exists nexo_community_presence_updated_idx
  on public.nexo_community_presence(updated_at desc) where studying;

alter table public.nexo_community_profiles enable row level security;
alter table public.nexo_community_rooms enable row level security;
alter table public.nexo_community_members enable row level security;
alter table public.nexo_community_presence enable row level security;
alter table public.nexo_community_posts enable row level security;
alter table public.nexo_community_answers enable row level security;
alter table public.nexo_community_reports enable row level security;
alter table public.nexo_community_blocks enable row level security;
alter table public.nexo_community_stats enable row level security;
alter table public.nexo_community_duo_requests enable row level security;

-- Perfis: privado por padrão; só aparece para logados se visibility='community'.
drop policy if exists "community_profiles_read" on public.nexo_community_profiles;
create policy "community_profiles_read" on public.nexo_community_profiles
  for select to authenticated
  using (user_id = auth.uid() or visibility = 'community');
drop policy if exists "community_profiles_write_own" on public.nexo_community_profiles;
create policy "community_profiles_write_own" on public.nexo_community_profiles
  for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "community_rooms_read" on public.nexo_community_rooms;
create policy "community_rooms_read" on public.nexo_community_rooms
  for select to authenticated using (true);

drop policy if exists "community_members_own" on public.nexo_community_members;
create policy "community_members_own" on public.nexo_community_members
  for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Presença crua nunca é lida pelo cliente; só o total agregado pela função abaixo.
drop policy if exists "community_presence_own" on public.nexo_community_presence;
create policy "community_presence_own" on public.nexo_community_presence
  for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "community_posts_read" on public.nexo_community_posts;
create policy "community_posts_read" on public.nexo_community_posts
  for select to authenticated
  using (not exists (
    select 1 from public.nexo_community_blocks b
    where b.blocker_id = auth.uid() and b.blocked_id = user_id));
drop policy if exists "community_posts_insert_own" on public.nexo_community_posts;
create policy "community_posts_insert_own" on public.nexo_community_posts
  for insert to authenticated with check (
    user_id = auth.uid()
    and exists (select 1 from public.nexo_community_members m
      where m.room_id = room_id and m.user_id = auth.uid()));
drop policy if exists "community_posts_update_own" on public.nexo_community_posts;
create policy "community_posts_update_own" on public.nexo_community_posts
  for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "community_posts_delete_own" on public.nexo_community_posts;
create policy "community_posts_delete_own" on public.nexo_community_posts
  for delete to authenticated using (user_id = auth.uid());

drop policy if exists "community_answers_read" on public.nexo_community_answers;
create policy "community_answers_read" on public.nexo_community_answers
  for select to authenticated
  using (not exists (
    select 1 from public.nexo_community_blocks b
    where b.blocker_id = auth.uid() and b.blocked_id = user_id));
drop policy if exists "community_answers_insert_own" on public.nexo_community_answers;
create policy "community_answers_insert_own" on public.nexo_community_answers
  for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "community_answers_delete_own" on public.nexo_community_answers;
create policy "community_answers_delete_own" on public.nexo_community_answers
  for delete to authenticated using (user_id = auth.uid());

-- Denúncias: cliente só cria; leitura fica para moderação no painel.
drop policy if exists "community_reports_insert_own" on public.nexo_community_reports;
create policy "community_reports_insert_own" on public.nexo_community_reports
  for insert to authenticated with check (reporter_id = auth.uid());

drop policy if exists "community_blocks_own" on public.nexo_community_blocks;
create policy "community_blocks_own" on public.nexo_community_blocks
  for all to authenticated
  using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());

-- Estatísticas cruas só do dono; ranking sai pela função agregada/opt-in.
drop policy if exists "community_stats_own" on public.nexo_community_stats;
create policy "community_stats_own" on public.nexo_community_stats
  for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "community_duo_own" on public.nexo_community_duo_requests;
create policy "community_duo_own" on public.nexo_community_duo_requests
  for all to authenticated
  using (requester_id = auth.uid() or target_id = auth.uid())
  with check (requester_id = auth.uid());

-- Data API: RLS acima continua decidindo quem lê/escreve; sem grant o PostgREST nem enxerga.
grant select, insert, update, delete on public.nexo_community_profiles, public.nexo_community_members, public.nexo_community_presence, public.nexo_community_posts, public.nexo_community_answers, public.nexo_community_blocks, public.nexo_community_stats, public.nexo_community_duo_requests to authenticated;
grant select on public.nexo_community_rooms to authenticated;
grant insert on public.nexo_community_reports to authenticated;

-- Anti-spam no banco, mesmo se alguém chamar a API direto.
create or replace function public.nexo_community_rate_limit()
returns trigger language plpgsql security definer set search_path = public as $$
declare recent int; max_allowed int;
begin
  if tg_table_name = 'nexo_community_posts' then
    if new.kind = 'duvida' and coalesce(new.payload->>'chat','') = 'true' then
      max_allowed := 120;
      select count(*) into recent from public.nexo_community_posts
        where user_id = new.user_id and kind = 'duvida'
          and coalesce(payload->>'chat','') = 'true'
          and created_at >= now() - interval '1 hour';
    else
      max_allowed := 5;
      select count(*) into recent from public.nexo_community_posts
        where user_id = new.user_id and created_at >= now() - interval '1 hour';
    end if;
  elsif tg_table_name = 'nexo_community_answers' then
    max_allowed := 20;
    select count(*) into recent from public.nexo_community_answers
      where user_id = new.user_id and created_at >= now() - interval '1 hour';
  else
    max_allowed := 20;
    select count(*) into recent from public.nexo_community_reports
      where reporter_id = new.reporter_id and created_at >= now() - interval '1 hour';
  end if;
  if recent >= max_allowed then
    raise exception 'Limite temporário atingido. Tente de novo mais tarde.' using errcode = 'P0001';
  end if;
  return new;
end; $$;

drop trigger if exists nexo_community_posts_rate on public.nexo_community_posts;
create trigger nexo_community_posts_rate before insert on public.nexo_community_posts
  for each row execute function public.nexo_community_rate_limit();
drop trigger if exists nexo_community_answers_rate on public.nexo_community_answers;
create trigger nexo_community_answers_rate before insert on public.nexo_community_answers
  for each row execute function public.nexo_community_rate_limit();
drop trigger if exists nexo_community_reports_rate on public.nexo_community_reports;
create trigger nexo_community_reports_rate before insert on public.nexo_community_reports
  for each row execute function public.nexo_community_rate_limit();

-- Quem está estudando agora: só totais por sala, sem nomes.
create or replace function public.nexo_community_presence_counts()
returns jsonb language sql security definer set search_path = public as $$
  select coalesce(jsonb_object_agg(room_id,total),'{}'::jsonb)
  from (
    select room_id,count(*)::int as total
    from public.nexo_community_presence
    where studying and room_id is not null and updated_at >= now() - interval '15 minutes'
    group by room_id
  ) counts;
$$;
revoke all on function public.nexo_community_presence_counts() from public;
grant execute on function public.nexo_community_presence_counts() to authenticated;

-- Ranking saudável e desafio: só quem ligou share_stats e perfil comunitário.
create or replace function public.nexo_community_week(p_week text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare result jsonb;
begin
  if p_week !~ '^[0-9]{4}-W[0-9]{2}$' then
    raise exception 'Semana inválida' using errcode = '22023';
  end if;
  select jsonb_build_object(
    'ranking', coalesce((
      select jsonb_agg(row_to_json(r)::jsonb order by r.minutes desc,r.questions desc)
      from (
        select p.display_name,s.minutes,s.questions,s.reviews,s.streak
        from public.nexo_community_stats s
        join public.nexo_community_profiles p on p.user_id = s.user_id
        where s.week_key = p_week and p.visibility = 'community' and p.share_stats
          and not exists (select 1 from public.nexo_community_blocks b
            where b.blocker_id = auth.uid() and b.blocked_id = s.user_id)
        order by s.minutes desc,s.questions desc limit 20
      ) r),'[]'::jsonb),
    'challenge', jsonb_build_object(
      'people',(select count(*) from public.nexo_community_stats s
        join public.nexo_community_profiles p on p.user_id=s.user_id
        where s.week_key=p_week and p.visibility='community' and p.share_stats),
      'minutes',(select coalesce(sum(s.minutes),0) from public.nexo_community_stats s
        join public.nexo_community_profiles p on p.user_id=s.user_id
        where s.week_key=p_week and p.visibility='community' and p.share_stats),
      'questions',(select coalesce(sum(s.questions),0) from public.nexo_community_stats s
        join public.nexo_community_profiles p on p.user_id=s.user_id
        where s.week_key=p_week and p.visibility='community' and p.share_stats),
      'reviews',(select coalesce(sum(s.reviews),0) from public.nexo_community_stats s
        join public.nexo_community_profiles p on p.user_id=s.user_id
        where s.week_key=p_week and p.visibility='community' and p.share_stats)
    )
  ) into result;
  return result;
end; $$;
revoke all on function public.nexo_community_week(text) from public;
grant execute on function public.nexo_community_week(text) to authenticated;
