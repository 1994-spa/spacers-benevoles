// ============================================================
// Sondage « Mon parcours » — Spacers Bénévoles (version courte, anonyme)
// Définition unique des questions, partagée par dashboard.html (réponses)
// et pilote.html (résultats).
// Anonymat : la réponse est enregistrée sans identifiant (table
// sondage_reponses_anonymes) ; seule la participation est nominative
// (table sondage_participations), pour masquer la carte et relancer.
// Validé par Philippe Rossard le 18/12/2026 (référent du questionnaire).
// 19/12/2026 : ajout de la partie « caisses buvette et boutique » (questions
// conditionnelles : `si` = n'afficher que si une réponse autre que `sauf` est cochée).
// Pour un nouveau sondage : changer `code` (les anciennes réponses restent).
// ============================================================
window.SONDAGE_PARCOURS = {
  code: 'parcours-2026-27',
  titre: 'Mon parcours bénévole',
  duree: '3 minutes',
  intro: "Ton avis compte pour faire grandir l'équipe des bénévoles et l'application. Environ 3 minutes, et tes réponses sont anonymes.",
  mention: "Sondage anonyme : tes réponses sont enregistrées sans ton nom ; le club sait seulement que tu as participé, pour ne plus te relancer. Une fois envoyées, elles ne peuvent plus être modifiées. Évite d'écrire ton nom dans les réponses libres. Conservation 24 mois maximum. Référent du questionnaire : Philippe Rossard. Pour exercer tes droits : contact@spacerstoulouse.fr.",
  sections: [
    {
      titre: 'Toi et le club',
      questions: [
        { id: 'connu', type: 'multi', label: 'Comment as-tu connu le club ?', obligatoire: true, autre: true, options: [
          "Bouche-à-oreille (ami, famille, collègue)", 'Un autre bénévole', 'JeVeuxAider.gouv.fr', 'Réseaux sociaux du club',
          'Site internet du club', "Spectateur ou abonné aux matchs", 'Licencié(e) ou parent de licencié', 'École, université ou service civique',
          'Mon entreprise ou mon CSE', 'Presse, radio, affichage'] },
        { id: 'anciennete', type: 'single', label: 'Depuis quand es-tu bénévole au club ?', options: [
          'Cette saison est ma première', '2e saison', '3 saisons ou plus'] },
      ],
    },
    {
      titre: 'Ton expérience de bénévole',
      questions: [
        { id: 'satisfaction', type: 'scale', label: 'Globalement, es-tu satisfait(e) de ton expérience de bénévole ?', obligatoire: true, bornes: ['Pas du tout', 'Tout à fait'] },
        { id: 'accueil', type: 'scale', label: "L'accueil et l'intégration à ton arrivée", bornes: ['Décevants', 'Excellents'] },
        { id: 'ameliorer_match', type: 'text', label: 'Ce que nous pourrions améliorer les jours de match' },
      ],
    },
    {
      titre: "L'application",
      questions: [
        { id: 'appli_facilite', type: 'scale', label: "L'application est-elle facile à utiliser ?", obligatoire: true, bornes: ['Très difficile', 'Très facile'] },
        { id: 'appli_manque', type: 'text', label: "Ce qui te manque ou ce que tu changerais dans l'application" },
      ],
    },
    {
      titre: 'Les caisses buvette et boutique',
      questions: [
        { id: 'caisse_usage', type: 'multi', label: "As-tu déjà tenu une caisse avec l'application buvette ou boutique ?", options: [
          'Oui, la buvette', 'Oui, la boutique', 'Non, jamais'] },
        { id: 'caisse_facilite', si: { id: 'caisse_usage', sauf: 'Non, jamais' }, type: 'scale', label: "L'application de caisse est-elle facile à utiliser, même quand il y a la queue ?", bornes: ['Très difficile', 'Très facile'] },
        { id: 'caisse_ameliorer', si: { id: 'caisse_usage', sauf: 'Non, jamais' }, type: 'text', label: 'Ce qui te freine ou ce que tu améliorerais sur les caisses (écran, paiement, stock, formation…)' },
      ],
    },
    {
      titre: 'La suite',
      questions: [
        { id: 'nps', type: 'nps', label: "Sur une échelle de 0 à 10, recommanderais-tu à un proche de devenir bénévole au club ?", obligatoire: true },
        { id: 'continuer', type: 'single', label: 'Comptes-tu rester bénévole la saison prochaine ?', options: ['Oui', 'Peut-être', 'Non'] },
        { id: 'responsabilites', type: 'multi', label: "Aimerais-tu prendre plus de responsabilités ?", options: [
          'Devenir référent(e) d\'un nouveau bénévole', "Tenir l'accueil des bénévoles", 'Devenir pilote', 'Aider hors match (événements, com, logistique)', 'Non, ça me va comme ça'] },
      ],
    },
  ],
}

// Liste à plat des questions (utile aux deux pages)
window.SONDAGE_PARCOURS.questions = window.SONDAGE_PARCOURS.sections.flatMap(s => s.questions)

// Une question conditionnelle est-elle visible avec ces réponses ?
window.SONDAGE_PARCOURS.visible = function (q, rep) {
  if (!q.si) return true
  const v = rep[q.si.id]
  const arr = Array.isArray(v) ? v : (v == null || v === '' ? [] : [v])
  return arr.some(x => x !== q.si.sauf)
}
