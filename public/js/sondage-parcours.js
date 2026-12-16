// ============================================================
// Sondage « Mon parcours » — Spacers Bénévoles
// Définition unique des questions, partagée par dashboard.html (réponses)
// et pilote.html (résultats). Réponses nominatives, table sondage_reponses.
// Pour un nouveau sondage : changer `code` (les anciennes réponses restent).
// ============================================================
window.SONDAGE_PARCOURS = {
  code: 'parcours-2026-27',
  titre: 'Mon parcours bénévole',
  duree: '5 minutes',
  intro: "Ton avis compte pour faire grandir l'équipe des bénévoles et l'application. Quelques minutes suffisent, aucune question n'est piège.",
  mention: "Réponses nominatives, lues uniquement par les pilotes du club pour améliorer l'accueil des bénévoles et l'application. Conservées 24 mois maximum. Référent RGPD : Didier CONJEAUD (contact@spacerstoulouse.fr).",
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
        { id: 'motivations', type: 'multi', label: "Qu'est-ce qui t'a donné envie de devenir bénévole ?", autre: true, options: [
          'La passion du volley', 'Soutenir le club', 'Rencontrer du monde', "L'ambiance des matchs",
          'Me sentir utile', 'Une expérience à valoriser (CV, études)', 'Découvrir Toulouse'] },
      ],
    },
    {
      titre: 'Ton expérience de bénévole',
      questions: [
        { id: 'satisfaction', type: 'scale', label: 'Globalement, es-tu satisfait(e) de ton expérience de bénévole ?', obligatoire: true, bornes: ['Pas du tout', 'Tout à fait'] },
        { id: 'accueil', type: 'scale', label: "L'accueil et l'intégration à ton arrivée", bornes: ['Décevants', 'Excellents'] },
        { id: 'consignes', type: 'scale', label: 'La clarté des consignes et de ton poste les jours de match', bornes: ['Floues', 'Très claires'] },
        { id: 'reconnaissance', type: 'scale', label: 'Te sens-tu reconnu(e) et remercié(e) pour ton engagement ?', bornes: ['Pas du tout', 'Tout à fait'] },
        { id: 'prefere', type: 'text', label: "Ce que tu préfères dans ton rôle de bénévole" },
        { id: 'ameliorer_match', type: 'text', label: 'Ce que nous pourrions améliorer les jours de match' },
      ],
    },
    {
      titre: "L'application",
      questions: [
        { id: 'appli_facilite', type: 'scale', label: "L'application est-elle facile à utiliser ?", obligatoire: true, bornes: ['Très difficile', 'Très facile'] },
        { id: 'appli_fonctions', type: 'multi', label: 'Quelles fonctions utilises-tu ?', options: [
          "M'inscrire aux matchs", 'Voir mon poste et mon planning', 'Mon accréditation', 'Mes points et mon palier',
          'Les cadeaux', 'Les événements', 'Le forum', 'Les offres d\'emploi', 'Les bons plans Toulouse', 'La FAQ', 'Le kit de com'] },
        { id: 'appli_utile', type: 'short', label: 'La fonction qui te sert le plus' },
        { id: 'appli_manque', type: 'text', label: "Ce qui te manque ou ce que tu changerais dans l'application" },
        { id: 'notifications', type: 'single', label: 'Les notifications et emails que tu reçois sont…', options: [
          'Trop nombreux', 'Juste ce qu\'il faut', 'Pas assez nombreux', 'Je ne les reçois pas'] },
      ],
    },
    {
      titre: 'La suite',
      questions: [
        { id: 'nps', type: 'nps', label: "Sur une échelle de 0 à 10, recommanderais-tu à un proche de devenir bénévole au club ?", obligatoire: true },
        { id: 'continuer', type: 'single', label: 'Comptes-tu rester bénévole la saison prochaine ?', options: ['Oui', 'Peut-être', 'Non'] },
        { id: 'responsabilites', type: 'multi', label: "Aimerais-tu prendre plus de responsabilités ?", options: [
          'Devenir référent(e) d\'un nouveau bénévole', "Tenir l'accueil des bénévoles", 'Devenir pilote', 'Aider hors match (événements, com, logistique)', 'Non, ça me va comme ça'] },
        { id: 'mot_libre', type: 'text', label: 'Un dernier mot pour le club ?' },
      ],
    },
  ],
}

// Liste à plat des questions (utile aux deux pages)
window.SONDAGE_PARCOURS.questions = window.SONDAGE_PARCOURS.sections.flatMap(s => s.questions)
