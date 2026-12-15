# Stratégie de test

Le code est écrit et relu par des agents, et le chef de projet ne le lit pas : **les tests sont la preuve que l'application fonctionne.** Ils doivent donc être fiables, rapides et complets. Un test qui existe « pour faire joli » est pire que pas de test : il donne une fausse confiance.

## Exigences

### Complets

- **Tous les parcours critiques sont testés de bout en bout** (system specs) : du geste de l'utilisateur jusqu'au résultat visible à l'écran, et à l'effet en base quand il compte (journal, échéance suivante, notification programmée).
- **Chaque critère d'acceptation d'un ticket est couvert** par au moins une spec, citée dans la PR.
- Les cas d'erreur visibles par l'utilisateur sont testés au moins une fois par parcours (saisie invalide, accès refusé).

### Fiables

- Une spec attend un **état**, jamais une durée : matchers Capybara (`have_content`, `have_css`, `have_button`), et leurs formes négatives `have_no_*` (jamais `not_to have_*`, qui attend inutilement ou passe à tort). `sleep` est interdit (`bin/check-specs`).
- Le temps est figé avec `travel_to`. Jamais `Time.now` / `Date.today`.
- Aucune dépendance au réseau, à l'ordre d'exécution (ordre aléatoire) ou à des données laissées par une autre spec.
- On cible ce que voit l'utilisateur (texte, libellé, rôle) plutôt qu'une classe CSS ou une structure HTML.
- Les erreurs JavaScript font échouer la spec (`js_errors: true`).
- Une image réserve sa place (boîte de hauteur fixe, ou dimensions connues) : sinon, en arrivant, elle déplace les
  boutons en dessous, et un clic visé avant tombe à côté. C'est aussi un défaut pour l'utilisateur, dont le doigt
  peut manquer sa cible. Cause de l'échec de `equipment_spec.rb` sur la CI de `main` (fenêtre de confirmation
  introuvable après « Supprimer la photo »).
- **Une spec instable se corrige, elle ne se relance pas** : pas de `rspec-retry`. En CI, chaque system spec ajoutée ou modifiée dans une PR est exécutée trois fois en ordre aléatoire.

### Rapides

- Budget par exemple, appliqué en CI (`spec/support/time_budget.rb`) : **1 s** pour une spec non système, **8 s** pour une spec système (plus une marge pour le premier exemple de chaque sorte ; le démarrage de Chrome, très variable sur GitHub, est mesuré à part et ne compte pas). Une spec qui dépasse échoue : on la rend plus rapide, on ne relève pas le budget sans ADR.
- En test, les erreurs « rattrapables » (404, 400…) rendent la page d'erreur simple, pas le rapport détaillé de Rails
  (`consider_all_requests_local = false`) : ce rapport coûtait environ 100 ms par réponse.
- Une system spec suit **un parcours complet** avec plusieurs assertions, plutôt que plusieurs specs qui rejouent chacune la connexion et la navigation.
- Données minimales, `build` / `build_stubbed` quand la base n'est pas nécessaire, pas de `create` en cascade.
- La CI affiche les 10 specs les plus lentes (`--profile 10`) : le relecteur les regarde.

### Pertinents

- Les specs unitaires sont écrites **là où elles apportent quelque chose** : logique métier, branches d'un service, moteur de récurrence, policies, cas limites difficiles à atteindre par le navigateur. Une spec unitaire qui ne fait que redire ce qu'une spec end to end vérifie déjà est inutile.
- On teste le comportement, pas l'implémentation : pas de mock de l'objet testé, pas d'assertion sur des appels internes.

## Outils

| Couche | Outil | Emplacement |
|---|---|---|
| Domaine pur (`Recurrence::*`) | RSpec | `spec/domain/` |
| Services, formulaires, queries | RSpec + FactoryBot | `spec/services/`, `spec/forms/`, `spec/queries/` |
| Modèles | RSpec | `spec/models/` |
| Policies | RSpec + `pundit-matchers` | `spec/policies/` |
| Contrôleurs | Request specs | `spec/requests/` |
| Composants | RSpec + `ViewComponent::TestHelpers` | `spec/components/` |
| Jobs | RSpec (`have_enqueued_job`, `perform_enqueued_jobs`) | `spec/jobs/` |
| Parcours complets | System specs, Capybara + Cuprite | `spec/system/` |
| Stimulus | Vitest + happy-dom | `spec/javascript/` |
| Android natif | JUnit + MockK | projet Android (`android/`) |
| App mobile de bout en bout | Maestro (flux YAML) | projet Android (`android/`) |

## Règles

- **Nouveau code = nouvelle spec.** Un service, une query ou une policy n'est pas terminé sans sa spec unitaire. Un formulaire ou un composant est couvert par sa spec unitaire ou par une spec end to end, selon la logique qu'il contient.
- **Pas de controller specs** : les request specs testent statuts HTTP, redirections, autorisations et effets en base.
- **Services** : tester chaque branche `Success` / `Failure`. Vérifier le résultat monadique (`be_success`, `be_failure`, ou pattern matching), pas les détails d'implémentation.
- **Temps** : toujours `travel_to` (inclure `ActiveSupport::Testing::TimeHelpers`), jamais de dépendance à l'heure réelle.
- **Factories** : minimales et valides par défaut, avec des traits pour les variantes (`:guest`, `:done`, `:overdue`). Éviter les `create` en cascade inutiles, préférer `build` / `build_stubbed` quand la base n'est pas nécessaire.
- **Effets externes** (Firebase, API IA) : toujours derrière un adaptateur, avec un faux adaptateur injecté en test. Aucun appel réseau dans la suite de tests.

## Moteur de récurrence : cas à couvrir

- Récurrence fixe « une semaine sur deux » : continuité sur un changement d'année et sur une année bissextile.
- Échéance sautée ou manquée : une récurrence fixe ne se décale pas, une récurrence glissante repart de la réalisation.
- Récurrence basée sur l'usage : calcul initial, puis recalibrage après un feedback « voyant allumé » et après un feedback « voyant éteint ».
- Fuseau `Indian/Reunion` (UTC+4, sans heure d'été) : une échéance « la veille à 19h » tombe bien le bon jour en UTC.
- Changement des propriétés d'un élément (ex. cycles par semaine) : recalcul de l'intervalle.

## Parcours critiques (system specs obligatoires)

Liste maintenue à jour : une PR qui crée ou modifie un parcours critique l'ajoute ici avec le chemin de sa spec.

| Parcours | Spec | État |
|---|---|---|
| Connexion, déconnexion, mauvais mot de passe | `spec/system/authentication_spec.rb` | Fait |
| Premier foyer à la première connexion, second foyer, changement de foyer | `spec/system/households_spec.rb` | Fait |
| Mot de passe oublié jusqu'à la reconnexion | `spec/system/password_reset_spec.rb` | À faire |
| Adresse de la maison (Réglages) choisie dans les suggestions, altitude affichée ; emplacements, sous la liste des plantes : ajout et suppression | `spec/system/house_spec.rb` | Fait |
| Ajout rapide d'une plante (emplacement créé avec la première plante, photo d'abord, arrosage prérempli à 7 jours, espèce et dernier arrosage repliés), arrosage unique du jour, aussi depuis la liste des plantes, annulation, intervalle, archivage et restauration | `spec/system/plants_spec.rb` | Fait |
| Tâches d'une plante : ajout (unique, répétée), fait depuis l'accueil et la fiche, annulation, modification depuis la feuille de la tâche, suppression depuis sa modification | `spec/system/plant_tasks_spec.rb` | Fait |
| Suivi photo : photo à l'ajout d'une plante (sélecteur en français, datée par l'EXIF), ajout en un geste depuis l'onglet Photos, fichier refusé, galerie par mois, visionneuse sans rechargement (position, flèches, touches du clavier, actions et adresse qui suivent la photo), date corrigée dans sa page, photo de couverture (en tête de fiche, marquée dans la galerie), suppression puis photo suivante; même galerie pour un équipement ou une tâche (groupe d'exemples `a photo gallery`) | `spec/system/plant_photos_spec.rb`, `spec/system/equipment_spec.rb` | Fait |
| Analyse : automatique sur la première photo, résumée sur la fiche, puis sélection de photos (la vignette entière se coche), photos prises dans le formulaire (aperçu, une retirée) et remarque, résultat affiché, historique | `spec/system/plant_analyses_spec.rb` | Fait |
| Analyse en échec : message visible, relance avec les mêmes photos et la même remarque | `spec/system/plant_analyses_spec.rb` | Fait |
| Discussion sur une analyse : question avec photo jointe, réponse affichée, question suivante avec le fil | `spec/system/plant_analyses_spec.rb` | Fait |
| Propositions d'une analyse acceptées dans le volet par-dessus la fiche : espèce, intervalle d'arrosage, action devenue tâche, la fiche à jour une fois le volet fermé ; une analyse, son lancement et sa discussion restent dans le volet | `spec/system/plant_analyses_spec.rb`, `spec/requests/plant_analyses_spec.rb`, `spec/javascript/modal_controller.test.js` | Fait |
| Dans l'app Android : les pages sur tout l'écran, le mur mène aux réglages, aux notifications et à la déconnexion ; la flèche fait le retour du téléphone ; un jour de l'agenda (semaine ou mois) dans une feuille qui monte, l'agenda restant en place ; la coque n'a ni onglets ni barre | `spec/system/native_app_spec.rb`, `spec/requests/native_app_spec.rb`, `spec/javascript/back_controller.test.js`, `spec/android/shell_spec.rb` | Fait |
| Aujourd'hui : tout l'arrosage en retard en un geste depuis la section « En retard · 3 » de la page, annulé depuis le toast, puis détail par emplacement avec une plante décochée ; « Fait aujourd'hui » avec l'auteur et Annuler | `spec/system/today_spec.rb` | Fait |
| Aujourd'hui : une affiche par chose à faire (fait, reporter, détails ; détails seulement en lecture seule), bonjour et reste à faire du jour, « En retard » puis « Aujourd'hui », « Quand il le faut » en bas avec Fait et la dernière fois, sans la semaine ni les vues de l'agenda ; sélecteur Aujourd'hui | Historique ; un invité n'y voit que ce qui lui est ouvert | `spec/requests/home_spec.rb`, `spec/system/today_spec.rb`, `spec/system/on_demand_spec.rb`, `spec/system/history_spec.rb` | Fait |
| Agenda, vue Semaine : les 7 jours en pastilles (4 sur un téléphone, 6 sur un ordinateur, puis « +N »), à part d'Aujourd'hui ; semaine précédente / suivante, date illisible ; chaque jour s'ouvre par-dessus la semaine, comme dans le mois (une feuille qui monte, dans l'app Android aussi) ; hier ouvert par-dessus la semaine et Annuler qui remet la tâche en retard ; passer à Mois et revenir ; un invité n'y voit que ce qui lui est ouvert | `spec/requests/agenda_weeks_spec.rb`, `spec/system/agenda_spec.rb` | Fait |
| Agenda, modales : un jour passé (qui, quand, Annuler, non fait, historique), aujourd'hui (Fait, Reporter), à venir (rythme, arrosages groupés, « Prévu si fait à temps »), rien ce jour-là ; les retards (à ne pas rater d'abord, Fait, Reporter) ; invité | `spec/requests/agenda_days_spec.rb` | Fait |
| Agenda, vue Mois : passer à Mois, mois suivant, toucher un jour (une feuille qui monte sur le mois, fermée d'un clic à côté, sans changer de page, dans l'app Android aussi) et ouvrir la tâche prévue ; les tâches de chaque jour en points sur un téléphone, en pastilles sur un ordinateur (3, puis « +N ») : à faire dans la couleur de leur domaine, probables en pointillé, en retard ou à ne pas rater oubliées en rouge, faites ou passées barrées ; badge des retards ; mois illisible ignoré ; un invité n'y voit que ce qui lui est ouvert | `spec/requests/agenda_months_spec.rb`, `spec/system/agenda_spec.rb` | Fait |
| Ajouter une tâche depuis Tâches et l'Agenda : bouton « Ajouter une tâche » (le « + » flottant dans l'app), « Ajouter le sam 12 déc. » dans la modale d'un jour à venir (jamais passé), « Pour » (la maison, chaque équipement, les plantes actives) qui recharge le formulaire, la date du jour reprise, retour là où l'on était (fermeture de la modale dans l'app, jamais un autre site) ; rien pour un invité | `spec/requests/add_task_spec.rb`, `spec/system/add_task_spec.rb` | Fait |
| Infos pratiques : ajoutée depuis le « + » du mur (type d'abord, ses libellés : réseau et mot de passe du Wi-Fi), groupées par le catalogue, une valeur sensible masquée puis « Afficher » / « Masquer », « Copier », modifiée (le type ne change pas) puis supprimée ; valeur chiffrée en base et filtrée des journaux ; type inconnu et titre manquant refusés ; inaccessibles à un autre foyer et, pour l'instant, à un invité | `spec/requests/household_infos_spec.rb`, `spec/system/household_infos_spec.rb`, `spec/javascript/secret_controller.test.js` | Fait |
| Adresses : ajoutée depuis le « + » du mur (restaurant favori avec téléphone, adresse, lien) et depuis le bandeau (médecin), liste groupée (Favoris d'abord, puis catégories du catalogue, ordre alphabétique sans accents), boutons Appeler (`tel:`), Y aller (Google Maps) et Menu / Site seulement si remplis, ouverts hors de l'app ; recherche dans la page (sans accents ni majuscules, groupe vide masqué, « Aucune adresse ne correspond. ») ; fiche dans le volet par-dessus la liste (numéro avec Copier, adresse, « À savoir »), étoile d'un appui qui range l'adresse dans Favoris, modifiée puis supprimée ; poster du mur avec le nombre d'adresses ; « Retrouver l'adresse » (faux adaptateur : on tape, on choisit, nom, téléphone, adresse, lien et catégorie remplis, rien d'enregistré avant le bouton, un seul jeton de session, panne : message et formulaire utilisable ; sans clé ou au plafond mensuel : bloc absent, 404 / 403 ; 3 caractères, 400 ms, annulation, jeton renouvelé, 429 par minute, entrées hors format refusées, adaptateur Google sous WebMock sans appel réseau) ; migration des « Contact utile » des infos (valeur déchiffrée en téléphone, trop longue en notes, infos supprimées) ; lien `javascript:` et catégorie inconnue refusés ; inaccessibles à un autre foyer et à un invité | `spec/system/contacts_spec.rb`, `spec/requests/contacts_spec.rb`, `spec/policies/contact_policy_spec.rb`, `spec/models/contact_spec.rb`, `spec/queries/contact_groups_query_spec.rb`, `spec/javascript/contact_search_controller.test.js`, `spec/migrations/move_useful_contacts_to_contacts_spec.rb`, `spec/requests/place_suggestions_spec.rb`, `spec/models/places_usage_spec.rb`, `spec/adapters/places/google_spec.rb`, `spec/javascript/place_search_controller.test.js` | Fait |
| Cuisine : recette ajoutée depuis le « + » du mur (type, difficulté, temps, portions, ingrédients, étapes, source et lien), retrouvée dans la liste (« 55 min, moyen »), poster du mur avec le nombre de recettes ; fiche dans le volet par-dessus la liste : « Plat, de Camille », ingrédients ligne par ligne, étapes numérotées avec la pastille « Minuteur : 20 min », infos et lien de la source ouvert dans un nouvel onglet ; modifiée, puis supprimée après une confirmation qui dit que les notes et les avis partent aussi ; lien `javascript:` refusé ; suppression réservée à l'auteur et aux gestionnaires ; inaccessible à un autre foyer et à un invité | `spec/system/recipes_spec.rb`, `spec/requests/recipes_spec.rb`, `spec/policies/recipe_policy_spec.rb`, `spec/models/recipe_spec.rb`, `spec/domain/recipes/step_timer_spec.rb`, `spec/domain/wall/layout_spec.rb` | Fait |
| L'app sur ordinateur : les sections dans une colonne à gauche (le mur en haut), des icônes qui montrent leur nom au survol, celle de la page marquée ; « Ajouter une tâche » dans le bandeau de la page, son formulaire avec les libellés à gauche et « Annuler » ; Aujourd'hui sur deux colonnes : à faire à gauche, les 5 prochains jours à droite (un jour s'ouvre dans une boîte de dialogue, jamais dans l'app Android) | `spec/system/desktop_frame_spec.rb`, `spec/requests/sections_spec.rb`, `spec/requests/home_spec.rb` | Fait |
| Agenda sur ordinateur : un jour du mois ou de la semaine et les retards dans le même volet à droite par-dessus l'agenda (celui des détails d'une fiche), fermé d'un clic en dehors, par Échap ou sa croix, en repartant par où il est venu ; « Fait » la ferme et met l'agenda à jour. La semaine sur toute la largeur, une pastille par plante à arroser | `spec/system/agenda_dialog_spec.rb`, `spec/requests/agenda_weeks_spec.rb`, `spec/javascript/modal_controller.test.js` | Fait |
| Le mur : une affiche par section (celles d'un invité seulement si elles lui sont ouvertes), sans trou quel que soit leur nombre ; la première chose à faire, en retard d'abord, les arrosages ensemble, faite d'un « C'est fait » avec son tampon (jamais pour un invité en lecture seule) ; plantes qui ont soif, courses, équipement en retard, demain | `spec/system/sections_spec.rb`, `spec/requests/wall_spec.rb`, `spec/domain/wall/layout_spec.rb`, `spec/domain/today_item_spec.rb`, `spec/javascript/stamp_controller.test.js` | Fait |
| Fiches sur ordinateur (plante, équipement, tâche de la maison) : la liste à côté, celle affichée marquée, un onglet à la fois, Échap remonte ; un téléphone garde la fiche seule | `spec/system/sheets_spec.rb`, `spec/requests/sheets_spec.rb`, `spec/javascript/escape_controller.test.js` | Fait |
| Retour dans un navigateur : la flèche d'une fiche ramène à la page d'où on l'a ouverte (Aujourd'hui), à travers ses onglets ; à la liste après un rechargement ou un formulaire envoyé | `spec/system/sections_spec.rb`, `spec/javascript/way_back.test.js`, `spec/javascript/back_controller_browser.test.js` | Fait |
| Transitions : une affiche du mur devient sa page, une vignette devient la fiche, et retour au mur | `spec/system/transitions_spec.rb`, `spec/javascript/page_transitions.test.js` | Fait |
| Sections : Aujourd'hui, une plante, puis Historique ; une validation annulée depuis « Fait aujourd'hui », refaite depuis le mur | `spec/system/sections_spec.rb` | Fait |
| Historique : une ligne par tâche, la plus récemment faite en haut (par qui), « Jamais fait » à la fin, « souvent en retard » (3 retards ou oublis en 2 mois, jamais pour « quand il le faut »), l'arrosage sur une ligne et celui d'une plante trouvé par la recherche (sans accents ni majuscules, aussi dans le « Comment faire ») ; l'ancien `/journal` y mène ; un invité n'y voit que ce qui lui est ouvert ; la fiche d'une tâche liste ses passages (à temps, jours de retard, non fait, reporté) | `spec/requests/history_spec.rb`, `spec/queries/task_history_query_spec.rb`, `spec/requests/tasks_spec.rb`, `spec/javascript/history_search_controller.test.js`, `spec/system/history_spec.rb` | Fait |
| Emplacement modifié : analyse signalée à revoir (Plantes, fiche), relance avec la remarque pré-remplie | `spec/system/location_change_spec.rb` | Fait |
| Importance et tolérance : tâche « à ne pas rater » en tête et en rouge, puis manquée le lendemain ; arrosage en retard manqué au-delà de sa marge et de nouveau dû ; lignes « manquée » dans le journal et l'historique ; « Reporter » décale une tâche à demain, tracé dans le journal | `spec/system/task_importance_spec.rb` | Fait |
| Dans l'app : actions de la plante dans la page (modifier, archiver, supprimer) ; couverture et suppression d'une photo | `spec/system/native_app_spec.rb` | Fait |
| Pluie : emplacement marqué « Reçoit la pluie », forte pluie le soir, arrosage noté fait (ligne sur Aujourd'hui, « par la pluie » dans la modale du jour), annulé | `spec/system/rain_spec.rb` | Fait |
| Tâche de la maison : ajoutée depuis le « + » du mur avec son Comment faire, à ne pas rater, visible dans « Aujourd'hui » sans plante, feuille ouverte depuis la ligne (Comment faire), faite depuis la feuille, au journal ; supprimée depuis la feuille, sans retour possible sur la tâche supprimée | `spec/system/house_tasks_spec.rb` | Fait |
| Poubelle jaune : ajoutée depuis sa suggestion (jour fixe, une semaine sur deux, à ne pas rater), faite le soir, suivante dans 2 semaines, suggestion plus proposée ; oubliée, manquée au journal et la collecte suivante ouverte | `spec/system/bins_spec.rb` | Fait |
| Rythme « certains jours » : la piscine lundi, mercredi et samedi, l'aperçu des 3 prochaines dates suit chaque jour coché, la tâche enregistrée garde ses jours à la modification | `spec/system/rhythm_spec.rb` | Fait |
| Rappels à une heure : rappel de la poubelle pré-réglé à 19 h, sous-titre « ce soir 19 h » dans Aujourd'hui ; envoi, relances, 22 h, panne, destinataires, envoi unique en specs de requête, de service et de job | `spec/system/bins_spec.rb`, `spec/queries/reminders_due_query_spec.rb`, `spec/services/notifications/send_reminder_spec.rb` | Fait |
| Rythmes « après la dernière fois » en jours, semaines, mois ou ans : choisis dans le formulaire (unité « jours » par défaut pour une tâche de plante, « semaines » pour la maison), libellé « Tous les 3 mois », mois refusés pour un jour fixe ; migration des tâches existantes | `spec/system/house_tasks_spec.rb`, `spec/system/plant_tasks_spec.rb`, `spec/requests/tasks_spec.rb`, `spec/migrations/move_sliding_interval_to_unit_spec.rb` | Fait |
| Équipement : ajouté depuis le « + » du mur (type, nom, À savoir), tâche d'entretien ajoutée depuis sa fiche avec son Comment faire et une photo, faite depuis Aujourd'hui, photo de l'équipement (sous-titre = nom de l'équipement), historique, supprimé avec ses tâches | `spec/system/equipment_spec.rb` | Fait |
| Quand il le faut : le sel du lave-vaisselle ajouté sans date, sous « Quand il le faut » dans Aujourd'hui, fait depuis la fiche de l'équipement (« dernière fois »), annulé depuis « Fait aujourd'hui », puis passé à « tous les mois » avec une échéance | `spec/system/on_demand_spec.rb` | Fait |
| Suggestions d'un équipement : lave-vaisselle ajouté, ses tâches proposées décochées avec leur première date, filtre et sel cochés et ajoutés avec leur Comment faire, rien dans Aujourd'hui | `spec/system/equipment_suggestions_spec.rb` | Fait |
| Affichage de jour, de nuit ou celui du téléphone, choisi dans les réglages, appliqué tout de suite et gardé sur ce téléphone | `spec/system/theme_spec.rb`, `spec/requests/settings_spec.rb`, `spec/javascript/theme_controller.test.js` | Fait |
| Réglages des notifications, enregistrés à chaque changement : résumé coupé, heure, « seulement ce qui ne doit pas être raté », foyers inclus | `spec/system/notification_settings_spec.rb` | Fait |
| Dans l'app : enregistrer ce téléphone pour les notifications depuis la page Notifications (permission sur un geste), puis de nouveau tout seul après une reconnexion | `spec/system/native_app_spec.rb` | Fait |
| Résumé du matin : à l'heure choisie, une fois par jour, rien sans tâche, foyers suivis seulement ; pour un invité, ses tâches ouvertes, dans sa période (de même pour les rappels) | `spec/services/notifications/` (le téléphone ne se teste pas en system spec) | Fait |
| Supprimer son compte (exigé par les stores) : ce qui part avec lui dit avant, mot de passe et confirmation, foyer où l'on est seul supprimé ; refusé au dernier gestionnaire d'un foyer partagé ; « par un ancien membre » au journal | `spec/system/account_deletion_spec.rb`, `spec/services/accounts/destroy_spec.rb`, `spec/requests/accounts_spec.rb` | Fait |
| Tableau de bord : tâches en retard, du jour, à venir | | Étape 5 |
| Création d'une tâche récurrente : l'échéance apparaît au bon jour | | Étape 5 |
| Validation d'une tâche : journal mis à jour, échéance suivante créée | | Étape 5 |
| Saut d'une échéance | | Étape 5 |
| Ajout d'un élément du catalogue : les tâches sont générées | | Étape 5 |
| Échéance manquée : marquée comme telle par le job, visible dans le journal | | Étape 5 |
| Membres : un gestionnaire invite par e-mail (en attente dans la liste), la personne crée son compte depuis le lien reçu, avec l'adresse invitée, et voit le foyer ; le lien ne sert plus ; rejoindre avec un compte existant après connexion ; autre compte refusé ; mot de passe de 15 caractères | `spec/system/invitations_spec.rb`, `spec/requests/invitations_spec.rb`, `spec/domain/password_policy_spec.rb` | Fait |
| Gérer les membres : un second gestionnaire nommé, un membre retiré (il perd le foyer, son nom reste au journal) ; quitter un foyer, jamais le dernier gestionnaire | `spec/system/members_spec.rb`, `spec/requests/members_spec.rb`, `spec/services/members/` | Fait |
| Liste de courses : trois articles ajoutés d'affilée au clavier (« 3 avocats », « 500g de riz » lus comme une quantité ; « avocat » reconnu comme « Avocats »), le champ vide et toujours actif entre deux ; cocher (dans le panier, caché sur téléphone derrière son bouton dont le nombre grandit, ouvert dans une fenêtre qui reste ouverte quand on décoche ; dans le panier, pas de rond : une flèche remet l'article dans la liste, à son magasin et son rayon, sur téléphone et sur ordinateur, une poubelle le retire), la quantité tapée dans la case de la ligne (Entrée ou en quittant la case, envoyée une fois, rétablie si l'envoi échoue), « Vider le panier » puis « Annuler », retirer un article par la poubelle de sa ligne puis « Annuler » (quantité, magasin et rayon retrouvés), et depuis sa feuille ; un article jamais en double, envoyé en arrière-plan sans attendre (affiché aussitôt, estompé), la case cochée aussitôt ; cocher sans réseau : la coche reste, le nombre du panier grandit, « Pas de réseau : 1 coche partira à son retour », envoyée au retour du réseau (gardée sur le téléphone, réaffichée après un rafraîchissement ou une réouverture, oubliée si le serveur la refuse) ; deux membres : ce que l’un ajoute, coche et vide apparaît chez l’autre sans recharger ; fermée aux invités et aux autres foyers | `spec/system/shopping_spec.rb`, `spec/requests/shopping_items_spec.rb`, `spec/requests/shopping_quantities_spec.rb`, `spec/services/shopping/`, `spec/javascript/background_submit_controller.test.js`, `spec/javascript/basket_controller.test.js`, `spec/javascript/waiting_checks.test.js`, `spec/system/shopping_uncheck_spec.rb` | Fait |
| Liste de courses, magasins et rayons : un magasin créé depuis le « + » des puces (choisi aussitôt), trois articles tapés dedans sans autre geste, « Tout » puis un article noté à la volée dans « N’importe où », rangé d’un appui (« Où l’acheter ? »), un rayon choisi dans la feuille (groupes par rayon) ; puce retenue sur le téléphone (cookie), groupes par magasin puis rayon, renommer et supprimer un magasin (ses articles restent), jamais les magasins d’un autre foyer | `spec/system/shopping_stores_spec.rb`, `spec/requests/stores_spec.rb`, `spec/domain/shopping/groups_spec.rb` | Fait |
| Liste de courses, choix du magasin sans recharger la page : un appui sur une puce ne montre que ce magasin et « N’importe où » (les autres cachés, la page jamais rechargée), l’article tapé y va, un rafraîchissement par morph garde le choix, retrouvé au retour sur la page (cookie écrit par la page) ; « Tout » ramène tout ; sans magasin, « Nouveau magasin » en toutes lettres | `spec/system/shopping_store_filter_spec.rb`, `spec/javascript/store_filter_controller.test.js`, `spec/requests/shopping_columns_spec.rb`, `spec/requests/stores_spec.rb` | Fait |
| Liste de courses sur ordinateur : une colonne par magasin, même vide (« Rien à acheter ici. »), un article tapé au pied d'une colonne rangé chez ce magasin, coché il passe au panier ; une affiche par magasin, son encre donnée à tour de rôle, « N'importe où » en crème ; puces cachées sauf quand une est choisie (alors seul ce magasin, sans champ de colonne, les autres rendus cachés) | `spec/system/shopping_columns_spec.rb`, `spec/requests/shopping_columns_spec.rb`, `spec/helpers/shopping_helper_spec.rb` | Fait |
| Liste de courses, catalogue du foyer : des lardons achetés chez Leclerc, proposés dès « LA » (accents et majuscules ignorés, les plus achetés d’abord, « déjà dans la liste »), choisis d’un appui et rangés seuls chez Leclerc ; dernier magasin et rayon retenus par article (puce, « Où l’acheter ? », feuille), achats comptés au vidage et décomptés à l’annulation ; catalogue envoyé avec la page, jamais celui d’un autre foyer ; même clé Ruby et JavaScript | `spec/system/shopping_catalogue_spec.rb`, `spec/services/shopping/catalogue_spec.rb`, `spec/requests/shopping_catalogue_spec.rb`, `spec/javascript/shopping_autocomplete_controller.test.js` | Fait |
| Liste de courses depuis une tâche et pour un invité : « Aux courses » sur la feuille d’une tâche (son nom proposé, modifiable, retour à la tâche) ; la case « Liste de courses » de l’accès d’un invité : il voit l’onglet, ajoute, coche et range, jamais les magasins ; fermée sans la case (même avec « Tout ») et après sa période | `spec/system/shopping_guests_spec.rb`, `spec/requests/shopping_guests_spec.rb`, `spec/requests/task_shopping_spec.rb`, `spec/policies/shopping_item_policy_spec.rb` | Fait |
| Invité (le voisin pendant les vacances) : invité avec une plante et les tâches de la maison ouvertes et une période, il voit et fait ces tâches seulement, la fiche en lecture ; plus rien après la période | `spec/system/guests_spec.rb`, `spec/requests/guests_spec.rb`, `spec/queries/guest_visibility_query_spec.rb` | Fait |
| Panel admin et parrainage (ADR 0024, 0025) : un administrateur invite depuis Réglages → Administration, la personne crée son compte avec l'adresse parrainée puis son foyer ; lien ouvert avec un autre compte (se déconnecter ramène au lien) ; renvoyer, annuler ; adresse déjà inscrite refusée ; administrateur et IA modifiables, pas son propre rôle ; désactiver (plus de connexion, sessions et téléphones supprimés, « Fait » depuis une notification refusé), réactiver ; panel introuvable pour les autres ; lien expiré supprimé la nuit | `spec/system/sponsorships_spec.rb`, `spec/requests/admin/`, `spec/requests/sponsorship_links_spec.rb`, `spec/requests/sessions_spec.rb`, `spec/services/invitations/`, `spec/services/accounts/disable_spec.rb` | Fait |
| Invité avec toutes les plantes (ADR 0024) : coché sur sa fiche, il voit une plante ajoutée ensuite, pas les équipements ; un seul accès par type, jamais celui d'un autre foyer | `spec/system/guests_spec.rb`, `spec/queries/guest_visibility_query_spec.rb`, `spec/models/guest_access_spec.rb` | Fait |
| Commentaires (ADR 0026) : écrit depuis la feuille d'une tâche d'une plante avec une photo, visible dans la feuille, sur la fiche de la plante (onglet Échanges, « via Tailler ») et dans ses photos ; modifié en place, supprimé ; texte et photo refusés, sur une tâche de la maison ; membre, gestionnaire, auteur, invité actif, invité en lecture seule, autre foyer | `spec/system/comments_spec.rb`, `spec/requests/comments_spec.rb`, `spec/services/comments/add_spec.rb`, `spec/policies/comment_policy_spec.rb`, `spec/models/comment_spec.rb` | Fait |
| Invité en lecture seule (le propriétaire du logement, ADR 0024) : réglé sur sa fiche, il voit ses tâches sans Fait, Reporter ni Annuler (refusés par le serveur), et ne reçoit ni rappel ni résumé | `spec/system/guests_spec.rb`, `spec/requests/guests_spec.rb`, `spec/policies/task_policy_spec.rb`, `spec/services/notifications/` | Fait |

Les specs système tournent dans un viewport mobile (390 × 844) : l'app est utilisée dans une webview Android.

## Migrations et données existantes

- Une migration qui transforme des données a sa spec : créer les données dans l'ancien format, lancer la migration, vérifier le résultat.
- Le staging rejoue chaque migration sur une copie de la prod : c'est le test d'intégration final, pas un substitut aux specs.
- Les seeds décrivent un foyer réaliste avec de l'historique et sont rejouées en CI.

## Stimulus

Tester avec Vitest uniquement les contrôleurs qui contiennent de la logique (calculs, états). Un contrôleur qui ne fait que basculer une classe CSS est couvert par les system specs.

## Mobile

- Le Kotlin reste mince, donc peu de tests natifs : le gestionnaire de l'action « Fait » d'une notification, le stockage du jeton. Les bridge components sont testés depuis le web : messages en Vitest (`spec/javascript/back_controller.test.js`), parcours dans un navigateur qui joue l'app (`spec/system/native_app_spec.rb`).
- Maestro : 2 ou 3 tests de fumée (lancement, connexion, validation d'une tâche).
- Notifications push : un bouton « m'envoyer une notification de test » dans les réglages, plus une checklist manuelle avant chaque release.

## CI

`bin/ci` (défini dans `config/ci.rb`) lance en local ce que lance la GitHub Action `.github/workflows/ci.yml` : lint, garde-fous des specs (`bin/check-specs`), audits de sécurité, tests Ruby (dont end to end), tests JavaScript, seeds. Les deux doivent rester alignés.