-- Gar-Gar POS: tablas del punto de venta en Supabase.
-- No toca las tablas del programa de recompensas (clientes, ventas, canjes, config, avisos_log).
-- Se puede volver a correr sin borrar datos.

-- Personal autorizado: solo los correos de esta lista pueden usar el POS,
-- aunque alguien logre crear una cuenta en Supabase Auth.
create table if not exists public.pos_staff (
  email text primary key check (email = lower(email)),
  nota  text,
  creado timestamptz not null default now()
);
alter table public.pos_staff enable row level security;
revoke all on public.pos_staff from anon, authenticated;

create or replace function public.pos_es_staff()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from pos_staff where email = lower(auth.jwt() ->> 'email'));
$$;
revoke all on function public.pos_es_staff() from public, anon;
grant execute on function public.pos_es_staff() to authenticated;

-- Documentos del POS (mismo modelo que tenía en Firestore):
--   config/catalogo, config/sucursales, config/usuarios, turnos/<id>, inventario/<sucursal>
create table if not exists public.pos_docs (
  coleccion  text not null check (coleccion in ('config','turnos','inventario')),
  id         text not null,
  data       jsonb not null,
  suc        text    generated always as (data ->> 'suc') stored,
  abierto    boolean generated always as ((data ->> 'abierto')::boolean) stored,
  opened_at  bigint  generated always as ((data ->> 'openedAt')::bigint) stored,
  updated_at timestamptz not null default now(),
  primary key (coleccion, id)
);
create index if not exists pos_docs_turno_abierto_idx on public.pos_docs (coleccion, suc, abierto);
create index if not exists pos_docs_opened_idx on public.pos_docs (coleccion, opened_at);

create or replace function public.pos_docs_touch() returns trigger
language plpgsql set search_path = '' as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists pos_docs_touch on public.pos_docs;
create trigger pos_docs_touch before update on public.pos_docs
  for each row execute function public.pos_docs_touch();

alter table public.pos_docs enable row level security;
revoke all on public.pos_docs from anon;
grant select, insert, update, delete on public.pos_docs to authenticated;

drop policy if exists pos_docs_staff on public.pos_docs;
create policy pos_docs_staff on public.pos_docs
  for all to authenticated
  using ((select public.pos_es_staff()))
  with check ((select public.pos_es_staff()));

-- Cambios en vivo (menú, usuarios y turno se actualizan solos en todas las cajas)
do $$ begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'pos_docs') then
    alter publication supabase_realtime add table public.pos_docs;
  end if;
end $$;

-- Puente POS -> Recompensas: el personal con sesión iniciada registra la venta
-- sin que la clave de caja (pos_key) viaje al navegador.
create or replace function public.pos_registrar_venta(
  p_sucursal text, p_total numeric, p_items jsonb default '[]'::jsonb,
  p_pos_ref text default null, p_whatsapp text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
begin
  if not pos_es_staff() then
    raise exception 'Usuario no autorizado para el POS' using errcode = '42501';
  end if;
  return registrar_venta(cfg('pos_key'), p_sucursal, p_total, p_items, p_pos_ref, p_whatsapp);
end $$;
revoke all on function public.pos_registrar_venta(text, numeric, jsonb, text, text) from public, anon;
grant execute on function public.pos_registrar_venta(text, numeric, jsonb, text, text) to authenticated;
