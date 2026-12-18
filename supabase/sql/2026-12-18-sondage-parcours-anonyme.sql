-- ============================================================
-- Sondage « Mon parcours » des bénévoles — version ANONYME (18/12/2026)
-- Deux tables séparées, sans lien entre elles :
--   sondage_participations : QUI a répondu (pour masquer la carte et relancer)
--   sondage_reponses_anonymes : CE QUI a été répondu, sans identifiant ni heure
-- L'envoi passe uniquement par la RPC sondage_envoyer (une seule fois).
-- Les pilotes lisent les réponses sans pouvoir les rattacher à une personne.
-- Conservation : 24 mois (purge mensuelle). Idempotent.
-- ============================================================

-- Ancienne version nominative (jamais mise en ligne, vide)
drop function if exists public.sondage_relancer(text, text, text);
drop table if exists public.sondage_reponses;

create table if not exists public.sondage_participations (
  sondage_code  text not null,
  benevole_id   uuid not null references public.benevoles(id) on delete cascade,
  repondu_le    date not null default ((now() at time zone 'Europe/Paris')::date),
  primary key (sondage_code, benevole_id)
);

create table if not exists public.sondage_reponses_anonymes (
  id            uuid primary key default gen_random_uuid(),
  sondage_code  text not null,
  reponses      jsonb not null,
  -- semaine de réponse seulement : pas d'heure, pour ne pas pouvoir
  -- rapprocher une réponse d'une participation
  semaine       date not null default (date_trunc('week', now() at time zone 'Europe/Paris')::date)
);
create index if not exists sondage_rep_anon_code_idx on public.sondage_reponses_anonymes (sondage_code);

alter table public.sondage_participations enable row level security;
alter table public.sondage_reponses_anonymes enable row level security;

drop policy if exists sondage_part_select on public.sondage_participations;
create policy sondage_part_select on public.sondage_participations
  for select to authenticated
  using (benevole_id = auth.uid() or public.is_admin_or_pilote());

drop policy if exists sondage_anon_select_pilote on public.sondage_reponses_anonymes;
create policy sondage_anon_select_pilote on public.sondage_reponses_anonymes
  for select to authenticated
  using (public.is_admin_or_pilote());

drop policy if exists sondage_anon_delete_pilote on public.sondage_reponses_anonymes;
create policy sondage_anon_delete_pilote on public.sondage_reponses_anonymes
  for delete to authenticated
  using (public.is_admin_or_pilote());
-- Aucune politique INSERT/UPDATE : écriture uniquement via la RPC ci-dessous.

-- Envoi des réponses : enregistre la participation et la réponse anonyme en
-- une seule transaction. Refuse un second envoi du même bénévole.
create or replace function public.sondage_envoyer(p_code text, p_reponses jsonb)
returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if p_reponses is null or jsonb_typeof(p_reponses) <> 'object' then raise exception 'Réponses invalides'; end if;
  if length(p_reponses::text) > 20000 then raise exception 'Réponses trop longues'; end if;
  insert into public.sondage_participations (sondage_code, benevole_id) values (p_code, auth.uid());
  insert into public.sondage_reponses_anonymes (sondage_code, reponses) values (p_code, p_reponses);
  return true;
exception when unique_violation then
  raise exception 'Tu as déjà répondu à ce sondage, merci !';
end $$;

revoke all on function public.sondage_envoyer(text, jsonb) from public, anon;
grant execute on function public.sondage_envoyer(text, jsonb) to authenticated;

-- Relance push des bénévoles actifs qui n'ont pas encore répondu (pilotes uniquement).
create or replace function public.sondage_relancer(p_code text, p_titre text, p_message text)
returns integer
language plpgsql security definer set search_path = public as $$
declare v_n integer;
begin
  if not public.is_admin_or_pilote() then raise exception 'Réservé aux pilotes'; end if;
  insert into public.push_outbox (benevole_id, title, body, url, tag)
  select b.id, coalesce(nullif(p_titre, ''), 'Ton avis compte'),
         coalesce(nullif(p_message, ''), '3 minutes, anonyme : raconte-nous ton parcours de bénévole.'),
         '/dashboard.html#sondage', 'sondage-' || p_code
  from public.benevoles b
  where b.statut_compte = 'actif'
    and exists (select 1 from public.push_subscriptions s where s.benevole_id = b.id)
    and not exists (select 1 from public.sondage_participations p
                    where p.benevole_id = b.id and p.sondage_code = p_code);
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

-- Purge mensuelle au-delà de 24 mois
do $$
begin
  if exists (select 1 from cron.job where jobname = 'sondage-reponses-purge') then
    perform cron.unschedule('sondage-reponses-purge');
  end if;
  perform cron.schedule('sondage-reponses-purge', '29 3 1 * *',
    $c$delete from public.sondage_reponses_anonymes where semaine < now() - interval '24 months';
       delete from public.sondage_participations where repondu_le < now() - interval '24 months'$c$);
end $$;
