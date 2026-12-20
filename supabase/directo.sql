-- Directo automático: tabla con los partidos de España que rellena la función `directo`
-- Ejecutar una vez en Supabase → SQL Editor.

create table if not exists public.directo (
  id              bigint primary key,            -- id del partido en API-Football
  inicio          timestamptz not null,
  liga            text,
  local           text not null,
  visitante       text not null,
  goles_local     smallint,
  goles_visitante smallint,
  estado          text not null default 'p' check (estado in ('p','l','f','x')), -- pendiente, en juego, final, suspendido
  minuto          smallint,
  actualizado     timestamptz not null default now()
);
create index if not exists directo_inicio_idx on public.directo (inicio);

alter table public.directo enable row level security;
drop policy if exists directo_lectura on public.directo;
create policy directo_lectura on public.directo for select to anon, authenticated using (true);
grant select on public.directo to anon, authenticated;
-- Escribe solo la función (service role, que se salta RLS).

-- Control de consumo de la API (plan gratis: 100 consultas/día)
create table if not exists public.directo_meta (
  id        smallint primary key default 1 check (id = 1),
  dia       date,
  llamadas  int not null default 0,
  ultima    timestamptz
);
alter table public.directo_meta enable row level security;  -- sin políticas: solo la función
insert into public.directo_meta (id) values (1) on conflict do nothing;

-- Temporizador: llama a la función cada minuto. La propia función decide si toca consultar la API.
create extension if not exists pg_cron;
create extension if not exists pg_net with schema extensions;

select cron.unschedule('directo-cada-minuto') where exists (select 1 from cron.job where jobname = 'directo-cada-minuto');
select cron.schedule(
  'directo-cada-minuto',
  '* * * * *',
  $$ select net.http_post(
       url     := 'https://jzmgotjhxuzidotduzyh.supabase.co/functions/v1/swift-endpoint',
       headers := '{"Content-Type":"application/json"}'::jsonb,
       body    := '{}'::jsonb
     ) $$
);

-- 2026-12-20: control de errores (evita reintentar cada minuto y agotar el plan)
alter table public.directo_meta add column if not exists calendario date;
alter table public.directo_meta add column if not exists error text;
alter table public.directo_meta add column if not exists error_en timestamptz;
