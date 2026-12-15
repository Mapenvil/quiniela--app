-- =====================================================================
-- Mi Quiniela · esquema inicial (Fase 1)
-- Pegar entero en Supabase > SQL Editor > New query > Run
-- =====================================================================
-- Idea: los datos OFICIALES de cada jornada (partidos, resultados,
-- escrutinio) son compartidos y solo se leen. Las QUINIELAS (tus signos,
-- coste y premio) son de cada usuario y solo las ve su dueño.
-- =====================================================================

-- ---------- Datos oficiales de la jornada (compartidos) ----------

create table public.jornadas (
  id          bigint generated always as identity primary key,
  numero      int  not null unique,
  fecha       date not null,
  estado      text not null default 'abierta'
              check (estado in ('abierta', 'en_juego', 'cerrada')),
  recaudacion numeric(14,2),
  bote        numeric(14,2),
  created_at  timestamptz not null default now()
);

-- posicion 1..14 = partidos; posicion 15 = Pleno al 15
create table public.partidos (
  id              bigint generated always as identity primary key,
  jornada_id      bigint   not null references public.jornadas(id) on delete cascade,
  posicion        smallint not null check (posicion between 1 and 15),
  local           text     not null,
  visitante       text     not null,
  inicio          timestamptz,
  estado          text     not null default 'pendiente'
                  check (estado in ('pendiente', 'en_juego', 'final')),
  goles_local     smallint check (goles_local >= 0),
  goles_visitante smallint check (goles_visitante >= 0),
  minuto          smallint,
  signo           text check (signo in ('1', 'X', '2')),  -- vacío en el pleno
  cuota_1         numeric(7,2),
  cuota_x         numeric(7,2),
  cuota_2         numeric(7,2),
  lae_1           numeric(5,2),   -- % de gente que apostó 1
  lae_x           numeric(5,2),
  lae_2           numeric(5,2),
  unique (jornada_id, posicion)
);

-- Premios por categoría (15 = pleno al 15 / 14 / 13 / 12 / 11 / 10 aciertos)
create table public.escrutinio (
  jornada_id  bigint   not null references public.jornadas(id) on delete cascade,
  aciertos    smallint not null check (aciertos between 10 and 15),
  acertantes  int,
  euros       numeric(14,2),
  primary key (jornada_id, aciertos)
);

-- ---------- Datos de cada usuario (privados) ----------

create table public.quinielas (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null default auth.uid()
                 references auth.users(id) on delete cascade,
  jornada_id     bigint not null references public.jornadas(id) on delete restrict,
  apuestas       int    not null check (apuestas > 0),   -- columnas que genera el múltiple
  precio_apuesta numeric(5,2) not null default 0.75,
  coste          numeric(10,2) generated always as (apuestas * precio_apuesta) stored,
  pleno_pick     text,                                    -- p. ej. '2-0' o 'M-1'
  premio         numeric(10,2) not null default 0,        -- premio neto cobrado
  creada_en      timestamptz not null default now()
);

-- Signos jugados en cada partido (1 a 3 signos por partido)
create table public.quiniela_signos (
  quiniela_id uuid     not null references public.quinielas(id) on delete cascade,
  posicion    smallint not null check (posicion between 1 and 14),
  signos      text[]   not null
              check (cardinality(signos) between 1 and 3
                     and signos <@ array['1', 'X', '2']),
  primary key (quiniela_id, posicion)
);

create index quinielas_user_idx    on public.quinielas (user_id);
create index quinielas_jornada_idx on public.quinielas (jornada_id);

-- ---------- Seguridad (RLS) ----------

alter table public.jornadas        enable row level security;
alter table public.partidos        enable row level security;
alter table public.escrutinio      enable row level security;
alter table public.quinielas       enable row level security;
alter table public.quiniela_signos enable row level security;

-- Datos oficiales: cualquiera puede leer, nadie puede escribir desde la app
create policy "lectura publica" on public.jornadas   for select to anon, authenticated using (true);
create policy "lectura publica" on public.partidos   for select to anon, authenticated using (true);
create policy "lectura publica" on public.escrutinio for select to anon, authenticated using (true);

-- Quinielas: cada usuario solo ve y modifica las suyas
create policy "propias select" on public.quinielas for select to authenticated
  using (user_id = (select auth.uid()));
create policy "propias insert" on public.quinielas for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "propias update" on public.quinielas for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "propias delete" on public.quinielas for delete to authenticated
  using (user_id = (select auth.uid()));

create policy "propios select" on public.quiniela_signos for select to authenticated
  using (exists (select 1 from public.quinielas q
                 where q.id = quiniela_id and q.user_id = (select auth.uid())));
create policy "propios insert" on public.quiniela_signos for insert to authenticated
  with check (exists (select 1 from public.quinielas q
                      where q.id = quiniela_id and q.user_id = (select auth.uid())));
create policy "propios update" on public.quiniela_signos for update to authenticated
  using (exists (select 1 from public.quinielas q
                 where q.id = quiniela_id and q.user_id = (select auth.uid())))
  with check (exists (select 1 from public.quinielas q
                      where q.id = quiniela_id and q.user_id = (select auth.uid())));
create policy "propios delete" on public.quiniela_signos for delete to authenticated
  using (exists (select 1 from public.quinielas q
                 where q.id = quiniela_id and q.user_id = (select auth.uid())));

-- ---------- Permisos de la API ----------
-- (al crear el proyecto se dejó sin marcar el acceso automático a tablas nuevas)

grant usage on schema public to anon, authenticated;
grant select on public.jornadas, public.partidos, public.escrutinio to anon, authenticated;
grant select, insert, update, delete on public.quinielas, public.quiniela_signos to authenticated;
