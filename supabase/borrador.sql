-- =====================================================================
-- Mi Quiniela · jornada en curso sincronizada entre dispositivos
-- Pegar en Supabase > SQL Editor > New query > Run (una sola vez)
-- =====================================================================
-- Guarda, para cada usuario, la jornada que está rellenando (un borrador),
-- para verla igual en el móvil y en el ordenador. Solo la ve su dueño.
-- =====================================================================

create table public.borrador (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  ts      bigint not null,   -- momento de la última edición (ms), para saber cuál es más reciente
  datos   jsonb  not null    -- la jornada en curso tal como la usa la app
);

alter table public.borrador enable row level security;

create policy "borrador propio" on public.borrador
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

grant select, insert, update, delete on public.borrador to authenticated;
