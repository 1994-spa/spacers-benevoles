-- ============================================================
-- Sondage « Mon parcours » des bénévoles (16/12/2026)
-- Réponses nominatives, une ligne par bénévole et par sondage.
-- Lecture : le bénévole (ses réponses) et les pilotes (toutes).
-- Conservation : 24 mois (purge mensuelle).
-- Idempotent : peut être rejoué sans risque.
-- ============================================================

create table if not exists public.sondage_reponses (
  id            uuid primary key default gen_random_uuid(),
  sondage_code  text not null,
  benevole_id   uuid not null references public.benevoles(id) on delete cascade,
  reponses      jsonb not null default '{}'::jsonb,
  complete      boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  constraint sondage_reponses_unique unique (sondage_code, benevole_id)
);

create index if not exists sondage_reponses_code_idx on public.sondage_reponses (sondage_code);

alter table public.sondage_reponses enable row level security;

drop policy if exists sondage_select_self_or_pilote on public.sondage_reponses;
create policy sondage_select_self_or_pilote on public.sondage_reponses
  for select to authenticated
  using (benevole_id = auth.uid() or public.is_admin_or_pilote());

drop policy if exists sondage_insert_self on public.sondage_reponses;
create policy sondage_insert_self on public.sondage_reponses
  for insert to authenticated
  with check (benevole_id = auth.uid());

drop policy if exists sondage_update_self on public.sondage_reponses;
create policy sondage_update_self on public.sondage_reponses
  for update to authenticated
  using (benevole_id = auth.uid())
  with check (benevole_id = auth.uid());

drop policy if exists sondage_delete_pilote on public.sondage_reponses;
create policy sondage_delete_pilote on public.sondage_reponses
  for delete to authenticated
  using (public.is_admin_or_pilote());

-- updated_at automatique
create or replace function public.tg_sondage_updated_at()
returns trigger language plpgsql set search_path = public as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists trg_sondage_updated_at on public.sondage_reponses;
create trigger trg_sondage_updated_at before update on public.sondage_reponses
  for each row execute function public.tg_sondage_updated_at();

-- Relance push des bénévoles actifs qui n'ont pas encore répondu (pilotes uniquement).
-- Renvoie le nombre de notifications mises en file ; l'envoi passe par send-push.
create or replace function public.sondage_relancer(p_code text, p_titre text, p_message text)
returns integer
language plpgsql security definer set search_path = public as $$
declare v_n integer;
begin
  if not public.is_admin_or_pilote() then raise exception 'Réservé aux pilotes'; end if;
  insert into public.push_outbox (benevole_id, title, body, url, tag)
  select b.id, coalesce(nullif(p_titre, ''), 'Ton avis compte'),
         coalesce(nullif(p_message, ''), '5 minutes pour nous raconter ton parcours de bénévole.'),
         '/dashboard.html#sondage', 'sondage-' || p_code
  from public.benevoles b
  where b.statut_compte = 'actif'
    and exists (select 1 from public.push_subscriptions s where s.benevole_id = b.id)
    and not exists (select 1 from public.sondage_reponses r
                    where r.benevole_id = b.id and r.sondage_code = p_code and r.complete);
  get diagnostics v_n = row_count;
  begin
    perform net.http_post(
      url := 'https://xphuolvbamdkizydveij.supabase.co/functions/v1/send-push',
      headers := '{"Content-Type":"application/json"}'::jsonb, body := '{}'::jsonb);
  exception when others then null;  -- le cron push-outbox-secours prend le relais
  end;
  return v_n;
end $$;

revoke all on function public.sondage_relancer(text, text, text) from public, anon;
grant execute on function public.sondage_relancer(text, text, text) to authenticated;

-- Purge mensuelle des réponses de plus de 24 mois
do $$
begin
  if exists (select 1 from cron.job where jobname = 'sondage-reponses-purge') then
    perform cron.unschedule('sondage-reponses-purge');
  end if;
  perform cron.schedule('sondage-reponses-purge', '29 3 1 * *',
    $c$delete from public.sondage_reponses where updated_at < now() - interval '24 months'$c$);
end $$;
