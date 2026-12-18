# Roadmap

Chaque étape produit quelque chose d'utilisable. Cocher au fur et à mesure.

Ordre : valider le produit avant de l'industrialiser. Maquettes, puis une première version centrée sur les plantes,
puis le risque technique (Hotwire Native et push), et le déploiement seulement quand l'app Android en a besoin. Le flux
de livraison complet (Docker, agent relecteur, staging) est gelé sur la branche `chore/flux-de-livraison`.

## Étape 0 : setup

- [x] Premier commit de l'app générée
- [x] Passage à PostgreSQL (ADR 0004) : Gemfile, `database.yml`, Dockerfile, accessory Kamal, CI
- [x] RSpec, FactoryBot, shoulda-matchers, pundit-matchers ; Capybara + Cuprite ; Vitest + happy-dom
- [x] Gems d'architecture : `dry-monads`, `view_component`, `pundit` (`ice_cube`, jamais utilisée, retirée en PR 2, ADR 0016)
- [x] Authentification Rails 8
- [x] Fuseau `Indian/Reunion`, locale `fr`, `rails-i18n`
- [x] Socle de tests et CI GitHub (garde-fous des specs, audits, budget de temps)

## Étape 1 : maquettes

- [ ] Maquettes HTML cliquables, mobile d'abord et élargies sur desktop : liste des plantes, fiche d'une plante
  (arrosage, photos, analyses), ajout d'une plante, résultat d'une analyse, ma maison (adresse, emplacements)
- [ ] Validation sur téléphone, corrections
- [x] Revue UX et maquettes v2 de la refonte (`docs/ux/revue-ux.md`, `docs/maquettes/v2/`), logo et icône
- [x] Refonte en 17 PR, dans l'ordre du découpage de `docs/ux/revue-ux.md` (mise en pause le 23 novembre 2026 ; restent
  4 questions ouvertes : rouge réservé aux confirmations, interrupteurs, écran des emplacements, report groupé)

## Étape 2 : première version, les plantes

- [x] Layout de base Tailwind, pensé mobile d'abord
- [x] Foyers créés dans l'app, plusieurs par utilisateur, foyer actif en session ; comptes créés en console
  (`bin/rails accounts:create`)
- [x] Moteur de récurrence : `Recurrence::Sliding`, testé de façon exhaustive
- [x] Ma maison : adresse avec autocomplétion, position et altitude (ADR 0009), emplacements (`Location`) avec
  exposition et abri
- [x] Plantes : `Plant` (ADR 0010), emplacement, espèce saisie ; archivage et suppression
- [x] Photos (Active Storage, ADR 0011) et suivi photo
- [x] `PlantAnalyzer` via `claude -p` (ADR 0008), job d'analyse, faux adaptateur en test ; analyse de 1 à 5 photos
  avec remarque de l'utilisateur, automatique sur la première photo
- [x] Identification de l'espèce proposée, acceptée d'un bouton ou corrigée à la main
- [x] Arrosage : tâche `plant.watering`, bouton « J'ai arrosé », journal
- [x] Tâches d'une plante : liste sur la fiche, tâche manuelle (engrais, taille…) une seule fois à une date
  (`Recurrence::Once`) ou tous les N jours après la dernière fois
- [x] Analyse d'une photo : état, observations, actions ; intervalle d'arrosage accepté, action acceptée → tâche
- [x] Discussion autour d'une analyse : questions complémentaires, avec photo jointe possible
- [x] System specs des parcours : ajouter une plante, arroser, analyser une photo

## Étape 3 : coque Hotwire Native Android et push (spike)

- [x] Projet `android/`, webview pointant vers l'app, path configuration servie par Rails
- [ ] Navigation et transitions plus naturelles dans l'app (titres, en-tête web, retours)
- [x] Résumé du matin côté Rails : réglages, enregistrement des téléphones, envoi récurrent (ADR 0012)
- [x] Notifications côté Android : Firebase, permission, enregistrement du téléphone, réception (bridge `push`)
- [x] Prendre une photo directement avec l'appareil du téléphone : fourni par la coque (sélecteur de fichiers de
  Hotwire Native, appareil photo compris), sans code dédié

## Étape 4 : déploiement minimal

- [x] Kamal vers le serveur de la maison, HTTPS public via son propre tunnel Cloudflare
- [x] CLI `claude` et jeton dans l'image (ADR 0008), IA réservée aux comptes autorisés en console
- [x] Sauvegardes chiffrées de la base et des photos (accessory `backup` : restic vers R2, alerte si absente)
- [x] App Android de production signée, à côté de la version de test (`.debug`)
- [x] Envoi des e-mails en production (mot de passe oublié) : relais SMTP de Brevo (ADR 0018)

## Étape 5 : le reste du MVP

- [x] Conception des autres domaines : `docs/conception/equipements-et-taches.md`, ADR 0016 et 0017
- [x] Tâches de la maison, Comment faire et feuille de la tâche (PR 1)
- [x] Récurrence à jour fixe et suggestion poubelles (PR 2)
- [x] Rappels à une heure et relances (PR 3)
- [x] Unités semaines, mois, ans (PR 4) ; photos polymorphes (PR 5)
- [x] Équipements, photos d'une tâche (PR 6) ; « quand il le faut » (PR 7) ; suggestions par type (PR 8)
- [x] Nettoyage (PR 9) : sujet des photos requis en base, ancien format d'intervalle abandonné
- [ ] Suppression de la colonne `photos.plant_id`, ignorée par le modèle
- [ ] Un animal
- [x] Tableau de bord : en retard, aujourd'hui, à venir ; job des échéances manquées
- [x] Notifications avec relance
- [x] Action « Fait » depuis la notification : `docs/conception/fait-depuis-la-notification.md`, ADR 0021
- [x] Conception des membres et invités : `docs/conception/membres-et-invites.md`, ADR 0019
- [x] Membres et invités, en 6 PR (gestionnaires, invitation par lien, invités par sujet, suppression du compte),
  dans la branche `membres` (#111 à #117), à tester avant le merge dans `main`
- [ ] Liste de courses partagée, en 6 PR : `docs/conception/liste-de-courses.md`
- [x] Conception du partage : `docs/conception/partage-et-parrainage.md`, ADR 0024
- [x] Invité en lecture seule, accès à tout un type, parrainage, panel admin (ADR 0024, 0025)
- [x] Commentaires sur les plantes, les équipements et les tâches, avec une photo : `docs/conception/commentaires.md`,
  ADR 0026
- [x] Adresses utiles (médecin, artisans, restos) : `docs/conception/adresses.md`, ADR 0029 et 0030, en 5 PR
  dans la branche `adresses`
- [x] Cuisine, les recettes du foyer sans IA : `docs/conception/cuisine.md`, ADR 0031, en 7 PR dans la branche
  `cuisine` (partie de `adresses`). Les 7 PR sont faites (jusqu'au partage en texte), puis la nouvelle recette en deux
  volets avec transcription d'un texte collé (PR 9) : en attente du test du propriétaire avant la fusion dans `main`
- [ ] Plusieurs foyers (ADR 0033) : `docs/conception/plusieurs-foyers.md`, en PR directement dans `main` : changer
  de foyer en un geste, le foyer dans les notifications, le contexte choisit le foyer, la cuisine et les adresses de
  la communauté, la cuisine ouverte à un invité ; « Copier dans mon foyer » plus tard
- [ ] Distribution des apps : Play Store en test interne, puis app iOS
- [ ] Vitrine, un site statique séparé de l'app, dans le dépôt `easy-home-presentation` :
  `docs/conception/vitrine.md`, ADR 0034, maquettes dans `docs/maquettes/vitrine/`. PR 1 à 5 faites (le mur, les
  neuf pages, la liste d'attente, le référencement, trois conseils) ; la mise en ligne attend la relecture du
  propriétaire et le nom. L'ouverture des inscriptions attend son propre ADR

## L'IA sans le forfait du propriétaire

Aujourd'hui, l'IA passe par le forfait Claude personnel du propriétaire (`claude -p`, ADR 0008), réservée aux comptes
qu'il autorise. Ce forfait vise un usage personnel : dès que d'autres foyers ou d'autres personnes s'en servent
vraiment, il faut en sortir. Piste, à décider par un nouvel ADR :

- [ ] **API Claude** avec une clé d'une organisation Anthropic dédiée à l'app (paiement à l'usage, quelques centimes
  par mois à ce volume) : un nouvel adaptateur `PlantAnalyzer::Api` (SDK Ruby officiel `anthropic`), même interface
  `analyze` / `answer`, sortie structurée par schéma JSON, photos en base64 comme aujourd'hui. Plus de CLI dans
  l'image ni de jeton d'un an à renouveler, et un vrai `system` prompt sans outils à désactiver.
- [ ] Choix de l'adaptateur par configuration (`PLANT_ANALYZER=cli|api`), pour passer de l'un à l'autre sans
  changer le code appelant ; le faux adaptateur reste pour les tests.
- [ ] Garder l'interrupteur par compte (`ai_enabled`), et ajouter un plafond de dépense (nombre d'analyses par
  compte et par mois) avant d'ouvrir l'IA à d'autres foyers.
- [ ] Clé API dans le gestionnaire de secrets (Kamal), jamais dans le dépôt ; budget plafonné côté Anthropic.

## Après le MVP

Voir la section « Hors MVP » de `docs/produit.md`.