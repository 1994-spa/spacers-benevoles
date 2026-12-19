-- Email de suppression de compte demandée par un pilote : contenu HTML direct
-- (l'ancien modèle Mailjet 8019083 n'est plus lu depuis le passage à Resend)
CREATE OR REPLACE FUNCTION public.request_account_deletion(p_target_email text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE

  v_caller_email     TEXT;
  v_caller_id        UUID;
  v_caller_role      TEXT;
  v_caller_fullname  TEXT;
  v_target_id        UUID;
  v_target_email     TEXT;
  v_target_prenom    TEXT;
  v_target_nom       TEXT;
  v_already_pending  TIMESTAMPTZ;
  v_scheduled_for    TIMESTAMPTZ;
  v_is_self          BOOLEAN;
  v_reason_display   TEXT;
BEGIN
  v_caller_email := auth.email();
  IF v_caller_email IS NULL THEN
    RAISE EXCEPTION 'Non authentifié';
  END IF;

  SELECT id, role, COALESCE(prenom,'') || ' ' || COALESCE(nom,'')
  INTO v_caller_id, v_caller_role, v_caller_fullname
  FROM public.benevoles WHERE email = v_caller_email;

  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Profil bénévole introuvable pour %', v_caller_email;
  END IF;

  IF p_target_email IS NULL OR p_target_email = v_caller_email THEN
    v_target_email := v_caller_email;
    v_target_id    := v_caller_id;
  ELSE
    IF v_caller_role NOT IN ('admin', 'pilote') THEN
      RAISE EXCEPTION 'Seuls les pilotes/admins peuvent supprimer un autre compte';
    END IF;
    SELECT id INTO v_target_id FROM public.benevoles WHERE email = p_target_email;
    IF v_target_id IS NULL THEN
      RAISE EXCEPTION 'Bénévole cible introuvable : %', p_target_email;
    END IF;
    v_target_email := p_target_email;
  END IF;

  v_is_self := (v_caller_id = v_target_id);

  SELECT prenom, nom INTO v_target_prenom, v_target_nom
  FROM public.benevoles WHERE id = v_target_id;

  SELECT deletion_requested_at INTO v_already_pending
  FROM public.benevoles WHERE id = v_target_id;
  IF v_already_pending IS NOT NULL THEN
    RAISE EXCEPTION 'Une demande de suppression est déjà en cours pour ce compte (depuis %)',
      to_char(v_already_pending, 'DD/MM/YYYY');
  END IF;

  v_scheduled_for := NOW() + INTERVAL '30 days';
  UPDATE public.benevoles
  SET
    deletion_requested_at  = NOW(),
    deletion_scheduled_for = v_scheduled_for,
    deletion_requested_by  = v_caller_id,
    deletion_reason        = p_reason,
    statut_compte          = 'pending_deletion'
  WHERE id = v_target_id;

  INSERT INTO public.consents (
    benevole_email, consent_type, consent_version, granted, user_agent, metadata
  ) VALUES (
    v_target_email,
    'deletion_request',
    '1.0',
    true,
    'rpc_function',
    jsonb_build_object(
      'requested_by_email', v_caller_email,
      'requested_by_role',  v_caller_role,
      'is_self_request',    v_is_self,
      'scheduled_for',      v_scheduled_for,
      'reason',             p_reason
    )
  );

  -- F09 : si demande par un tiers, notifier la victime
  IF NOT v_is_self THEN
    -- Fallback "Non précisée" si raison vide/null (le template n'a pas de conditionnel)
    v_reason_display := COALESCE(NULLIF(TRIM(p_reason), ''), 'Non précisée');

    INSERT INTO public.email_outbox (
      to_email, to_name, subject, type_email, body_html, body_text, variables, benevole_id, status
    ) VALUES (
      v_target_email,
      TRIM(COALESCE(v_target_prenom,'') || ' ' || COALESCE(v_target_nom,'')),
      'Votre compte Spacers Bénévoles va être supprimé',
      'deletion_requested_by_admin',
      '<div style="font-family:Arial,sans-serif;max-width:560px;margin:0 auto;color:#042C53;">'
        || '<div style="background:#042C53;color:#fff;padding:20px 24px;border-radius:12px 12px 0 0;font-size:18px;font-weight:bold;">Spacer''s Toulouse Volley · Bénévoles</div>'
        || '<div style="background:#f5f7fa;padding:24px;border-radius:0 0 12px 12px;font-size:15px;line-height:1.6;">'
        || '<p>Bonjour ' || replace(replace(replace(COALESCE(v_target_prenom,''),'&','&amp;'),'<','&lt;'),'>','&gt;') || ',</p>'
        || '<p>Votre compte sur l''application Spacers Bénévoles n''a pas été utilisé pour participer aux matchs ces derniers mois. Dans le cadre de la mise à jour de notre équipe de bénévoles, il sera <strong>supprimé le ' || to_char(v_scheduled_for, 'DD/MM/YYYY') || '</strong>, avec l''ensemble de vos données personnelles.</p>'
        || '<p><strong>Vous souhaitez rester bénévole ?</strong> Il vous suffit de vous connecter à l''application avant cette date et d''annuler la suppression depuis votre profil :</p>'
        || '<p style="text-align:center;margin:24px 0;"><a href="https://benevoles.spacerstoulouse.fr/dashboard.html" style="background:#F5C842;color:#042C53;text-decoration:none;font-weight:bold;padding:12px 24px;border-radius:24px;display:inline-block;">Garder mon compte</a></p>'
        || '<p>Sans action de votre part, aucune autre démarche n''est nécessaire. Merci pour l''intérêt que vous avez porté au club, et à bientôt au Palais des Sports !</p>'
        || '<p>Pour toute question : <a href="mailto:contact@spacerstoulouse.fr">contact@spacerstoulouse.fr</a></p>'
        || '<p>Sportivement,<br>L''équipe du Spacer''s Toulouse Volley</p></div></div>',
      'Bonjour ' || COALESCE(v_target_prenom,'') || ', votre compte Spacers Bénévoles sera supprimé le ' || to_char(v_scheduled_for, 'DD/MM/YYYY')
        || ' avec vos données personnelles. Pour rester bénévole, connectez-vous avant cette date sur https://benevoles.spacerstoulouse.fr/dashboard.html et annulez la suppression depuis votre profil. Questions : contact@spacerstoulouse.fr. L''équipe du Spacer''s Toulouse Volley',
      jsonb_build_object('reason', v_reason_display, 'scheduled_for_date', to_char(v_scheduled_for, 'DD/MM/YYYY'), 'requested_by_email', v_caller_email),
      v_target_id,
      'pending'
    );
  END IF;

  RETURN jsonb_build_object(
    'success',         true,
    'target_email',    v_target_email,
    'scheduled_for',   v_scheduled_for,
    'days_remaining',  30,
    'requested_by',    v_caller_email,
    'is_self_request', v_is_self,
    'email_notified',  NOT v_is_self
  );
END;
$function$;
