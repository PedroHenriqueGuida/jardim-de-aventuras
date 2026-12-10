-- Placar online da Nave Espacial (PedroOS) — Supabase / Postgres
-- Cole tudo no SQL Editor do projeto e clique em Run.
--
-- O jogo usa a chave "anon public" (ela vai dentro do jogo, é pública de propósito).
-- Quem protege o banco são as regras abaixo: com essa chave só dá para LER o
-- placar e INSERIR pontuação nova — nunca editar nem apagar.

create table if not exists public.placar (
  id      bigint generated always as identity primary key,
  nome    text not null check (char_length(btrim(nome)) between 1 and 12),
  pontos  integer not null check (pontos between 1 and 500000),
  fase    text not null default '' check (char_length(fase) <= 40),
  versao  text not null default '' check (char_length(versao) <= 10),
  criado  timestamptz not null default now()
);

create index if not exists placar_pontos_idx on public.placar (pontos desc);

alter table public.placar enable row level security;

drop policy if exists "todos leem o placar" on public.placar;
create policy "todos leem o placar" on public.placar
  for select to anon, authenticated using (true);

drop policy if exists "jogo insere pontuacao" on public.placar;
create policy "jogo insere pontuacao" on public.placar
  for insert to anon, authenticated with check (true);

-- só ler e inserir; nada de update/delete para a chave pública
revoke all on public.placar from anon, authenticated;
grant select, insert on public.placar to anon, authenticated;
grant usage, select on all sequences in schema public to anon, authenticated;

-- Freio contra enxurrada: no máximo 30 envios por minuto no total.
create or replace function public.placar_freio() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from public.placar where criado > now() - interval '1 minute') >= 30 then
    raise exception 'muitos envios, tente daqui a pouco';
  end if;
  new.criado := now();
  new.nome := btrim(new.nome);
  return new;
end $$;

drop trigger if exists placar_freio on public.placar;
create trigger placar_freio before insert on public.placar
  for each row execute function public.placar_freio();
