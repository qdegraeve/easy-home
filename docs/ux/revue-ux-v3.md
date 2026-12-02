# Revue UX v3 : agenda, tâches, infos de la maison, identité plus familiale

> Revue du 30 novembre 2026, sur la branche `membres` (après la refonte v2, les autres domaines et les membres), à
> partir des retours du propriétaire après usage. Lecture du code (`config/routes.rb`, `app/views/`, `app/domain/`,
> `android/…/MainTabs.kt`, jetons de `application.tailwind.css`) ; l'app n'a été regardée que sur l'écran de connexion,
> la base de développement contenant des données réelles. Maquettes : `docs/maquettes/v3/index.html`, données fictives.
> Précédente revue : `docs/ux/revue-ux.md`.

## Résumé exécutif

1. **L'onglet du haut devient un « Agenda »** à deux vues, Liste (le « Aujourd'hui » actuel, prolongé vers hier et
   la semaine) et Mois (calendrier où l'on touche un jour pour ajouter une tâche). Le passé y est visible ; **l'onglet
   Journal disparaît** : l'historique complet reste une page, ouverte depuis l'agenda et depuis chaque fiche.
2. **Trois onglets : Agenda · Tâches · Maison.** « Tâches » répond au manque d'accès direct : toutes les tâches, leur
   rythme et leur prochaine date, quel que soit leur sujet. Réglages reste une icône en haut, hors onglets.
3. **Les plantes deviennent un sujet comme un autre** : une ligne dans Maison quand il y en a, rien sinon. Les
   emplacements suivent les plantes ; l'adresse passe dans Réglages. « Lieux de la maison » disparaît.
4. **Je ne range pas le code Wi-Fi dans les Réglages** : c'est de la connaissance de la maison, pas une préférence.
   Proposition : **« Infos pratiques » dans Maison**, valeurs sensibles masquées et chiffrées, ouvertes à un invité
   info par info, comme les sujets aujourd'hui.
5. **Rythme « certains jours »** (lun., mer., sam.) : une extension de `Recurrence::Fixed`, sans migration de schéma,
   complexité moyenne. **Identité « Lagon »** : fond blanc franc, bandeaux colorés à plat, titres arrondis, avatars des
   membres, tutoiement ; sans emoji, dégradé ni carte ombrée. À livrer **avant** les nouveaux écrans, pour ne pas
   restyler deux fois.

## Ce qui a changé depuis la v2 (constat rapide)

- La v2 a posé trois onglets natifs `Aujourd'hui · Maison · Journal` (`MainTabs.kt`, `shared/_tab_bar.html.erb`),
  les réglages en icône (`layouts/application.html.erb`), la palette « carnet de maison » (ADR 0013).
- Depuis, le produit a changé de centre de gravité : il ne sert plus d'abord les plantes, mais **toute la maison**
  (poubelles, équipements, tâches de la maison, membres, invités). Plusieurs écrans portent encore la trace « plantes
  d'abord » :
  - `home/show` : l'état vide dit « Aucune plante pour l'instant » et propose « Ajouter une plante » ;
  - `house/show` : la ligne « Plantes · Aucune plante » est toujours affichée, alors qu'Équipements et Tâches de la
    maison n'apparaissent qu'à partir d'un élément ;
  - « Lieux de la maison » (adresse et emplacements) ne sert qu'aux plantes (exposition, pluie, contexte de l'IA) ;
  - les tâches de la maison sont rangées sous Maison, à deux niveaux, et les tâches d'un équipement seulement dans sa
    fiche : il n'existe aucune liste de toutes les tâches (retour 5).
- Le journal (`journal/show`) montre 60 jours d'échéances fermées, par jour. Il répond à « qui a fait quoi » et
  permet d'annuler une erreur ; il ne montre ni l'avenir, ni une vue d'ensemble.

## Réponse aux retours

### 1. « Les plantes doivent être un item comme un autre »

**Diagnostic.** D'accord sans réserve : c'est l'héritage de la première version. Trois écrans en parlent même quand
le foyer n'en a pas (accueil vide, Maison, Lieux).

**Proposition.**

- Maison liste ce qu'on entretient : chaque équipement sur sa ligne, et **une ligne « Plantes · 12 »** à côté, du
  même poids visuel qu'un équipement. Sans plante, pas de ligne. On garde le regroupement : douze plantes en lignes
  séparées noieraient les trois équipements.
- Le seul endroit où le mot « plante » apparaît sans plante : la feuille « Ajouter » (Une tâche, Un équipement, Une
  plante, Une info), parce qu'il faut pouvoir ajouter la première.
- État vide de l'agenda : « Rien de prévu pour l'instant » + « Ajouter une tâche » + 2 suggestions (poubelles), pas
  de plante.
- **Emplacements** : déplacés dans la liste des plantes (« Gérer les emplacements », en bas), seul endroit où ils
  servent. **Adresse** : Réglages → Le foyer. La section « Lieux de la maison » disparaît.
- Dans l'agenda et la liste des tâches, l'arrosage reste groupé (« Arroser · 3 »).
- Rien ne change dans le code métier : `Plant` reste un domaine qui calcule (ADR 0016). C'est de la présentation.

### 2. Renommer « Aujourd'hui », ajouter un calendrier, repenser l'historique

**Diagnostic.** « Aujourd'hui » décrit bien l'usage du matin, mais l'écran montre déjà « Bientôt » et « Fait
aujourd'hui » : il déborde de son nom. Un calendrier répond à deux besoins réels que la liste ne couvre pas :
**anticiper** (« quand passe la prochaine poubelle jaune ? », « qu'est-ce qui tombe pendant les vacances ? ») et
**planifier** (« samedi, je nettoie la clim »).

**Nom de l'onglet.** Options :

- **Agenda** (recommandé) · pour : familier (agenda papier, Google Agenda), couvre passé et futur, court · contre :
  évoque des rendez-vous à heure fixe.
- **Planning** · pour : courant dans les familles (« le planning des corvées ») · contre : sonne un peu « travail ».
- **À faire** · pour : le plus explicite sur l'usage · contre : faux pour la vue mois et le passé.

« Tableau de bord » : je déconseille, c'est le vocabulaire du travail, exactement ce que le retour 7 veut quitter.

**Proposition.** Un onglet **Agenda** avec un sélecteur **Liste | Mois** en haut (mémorisé par appareil).

- **Liste** (vue par défaut, celle du matin) : un **bandeau de la semaine** (7 jours, un point par jour chargé), puis
  En retard, **Aujourd'hui**, Demain, Cette semaine. Au-dessus, replié, **« Hier · 4 faits, 1 non fait »** : le passé
  proche, là où on le cherche. On garde le principe « dix secondes » : Aujourd'hui reste visible sans défiler.
- **Mois** : grille du mois, des points colorés par domaine (3 au plus, puis « +2 »). Jours passés : une coche pour
  « tout fait », un anneau brique pour un « non fait » à ne pas rater. **Toucher un jour** ouvre son détail sous la
  grille (ce qui était prévu, fait, ou manqué, avec qui l'a fait) et un bouton **« Ajouter le sam. 12 déc. »** ; un
  appui long sur un jour ouvre directement le formulaire.
- **Pas de vue semaine à créneaux horaires**, contrairement à Google Agenda : nos tâches sont des tâches **du jour**
  (l'échéance est une date, ADR 0017), l'heure n'est qu'un rappel. Une grille horaire serait vide à 95 % et
  laisserait croire qu'on peut planifier « mardi 14 h ». Le jour est le bon grain. Le bandeau de la semaine de la
  vue liste couvre le besoin « semaine ».
- **Dates futures estimées** : une tâche « à jour fixe » a des dates certaines ; une tâche « après la dernière fois »
  n'a que des dates **probables** (si on la fait à temps). Les secondes s'affichent en contour pointillé, avec
  « prévu si fait à temps » dans le détail du jour. Projection limitée à 3 mois.

**Historique : mon avis.** Le retour a raison, le calendrier rend l'onglet Journal redondant **comme lieu**, mais pas
comme **fonction**. Trois besoins restent : savoir qui a fait quoi, annuler une erreur, voir ce qui a été raté.
Proposition :

- **Supprimer l'onglet Journal.** Le passé devient une direction dans l'agenda (Hier, jours passés du mois), pas un
  lieu séparé.
- **Garder une page « Historique »** (renommée, voir retour 3), ouverte depuis le menu ⋮ de l'agenda : la liste
  complète, filtrable par personne et par sujet, avec « Annuler ». Elle sert sur ordinateur, et pour les questions
  « depuis quand on n'a pas… ».
- Les fiches (plante, équipement) gardent leur onglet Historique, qui est le plus utile au quotidien (« quand a-t-on
  changé le filtre ? »).
- **Annuler** se fait aussi depuis une ligne faite de l'agenda (aujourd'hui et hier), là où l'on voit l'erreur.
- **Les manqués** : dans le détail d'un jour passé, en brique pour les tâches à ne pas rater, en gris pour les
  souples ; dans « Hier » en tête de liste. Une tâche souple manquée est déjà rouverte (« En retard »), inutile de la
  signaler deux fois.

### 3. « Journal » n'est pas clair

D'accord : « journal » évoque un journal intime ou un quotidien. **« Historique »** est le mot que tout le monde
connaît (navigateur, banque). Il est déjà utilisé pour l'onglet des fiches : un seul mot partout. Si l'onglet
disparaît (retour 2), le renommage ne touche que la page et les textes (« Voir l'historique »).

### 4. Une vue « Réglages » plutôt que « Lieux de la maison », avec code Wi-Fi, code d'entrée…

**Diagnostic.** Deux choses différentes sont mêlées dans ce retour, et je recommande de **ne pas les ranger
ensemble** :

- la **configuration** (compte, notifications, foyers, membres, adresse) : on y va rarement, elle concerne *moi* ou
  le *paramétrage* de l'app ;
- les **infos de la maison** (Wi-Fi, code du portail, alarme, boîte à clés, où est le compteur d'eau, numéro du
  plombier) : on y va souvent, on les **partage**, et c'est exactement la promesse du produit (« toute la
  connaissance de la maison partagée », `docs/produit.md`). Ranger le Wi-Fi dans Réglages, c'est le cacher.

**Proposition.**

- **Réglages** (icône en haut à droite de chaque racine d'onglet, comme aujourd'hui) : Mon compte ; Le foyer (nom,
  adresse, membres et invités) ; Notifications ; Mes foyers ; Se déconnecter.
- **Infos pratiques**, section de **Maison**, sous ce qu'on entretient : une liste d'infos, chacune avec un titre,
  une valeur, un détail, une photo facultative. Prédéfinies (catalogue, comme les suggestions de tâches) : Wi-Fi
  (réseau + mot de passe), Code d'entrée, Alarme, Boîte à clés, Compteurs (eau, électricité), Contact utile ; et
  « Autre » pour le reste.
- **Valeurs sensibles masquées** (`••••`, « Afficher », « Copier »), **jamais** dans une notification, un e-mail ou
  un log, et **chiffrées en base** (Active Record Encryption, déjà dans Rails : pas de gem).
- Nom : « Infos pratiques » (recommandé), « À savoir » (cohérent avec les équipements, mais flou seul), « Carnet de
  la maison » (joli, plus long).

**Invités et code d'entrée.** C'est le cas d'usage roi des invités (le pet-sitter a besoin du portail et du Wi-Fi),
et le plus risqué. Proposition :

- une info s'ouvre à un invité **comme un sujet** : `GuestAccess` gagne le sujet `HouseholdInfo` ; la fiche de
  l'invité liste ses tâches **et** ses infos à cocher ; même période (du / au) ;
- **« Tout ouvrir » n'ouvre pas les infos sensibles** : elles se cochent une à une (on ne donne pas le code de
  l'alarme par défaut) ;
- à la fin de la période d'un invité qui avait un code, l'app propose une tâche « Changer le code du portail ? »
  (une fois, facultative).
- Sa page d'accueil devient **« Pendant ton séjour »** : ses tâches du jour et ses infos (Wi-Fi, portail) au même
  endroit.

### 5. Pas de lien direct vers les tâches

**Diagnostic.** Exact : les tâches de la maison sont à deux niveaux sous Maison, celles d'un équipement dans sa
fiche, celles d'une plante dans la sienne. Personne ne peut répondre à « qu'est-ce qu'on a comme tâches, et à quel
rythme ? ».

**Proposition.** Un **onglet Tâches** (`/tasks`) : toutes les tâches actives du foyer, groupées par sujet (La
maison, puis chaque équipement, puis « Plantes : arrosage · 12 » sur une ligne), chacune avec son rythme en clair
(« lun., mer., sam. », « toutes les 2 semaines, après la dernière fois ») et sa prochaine date. Filtres en pastilles
(Toutes, La maison, un sujet). En bas, « Quand il le faut » avec son bouton « Fait ». Le + de l'onglet crée une
tâche. L'agenda répond à « quand », Tâches à « quoi », Maison à « avec quoi ».

### 6. Récurrence plusieurs fois par semaine

**Diagnostic.** Aujourd'hui `Recurrence::Fixed` = une ancre + un pas de N semaines ; le jour vient de l'ancre. Pour
« lundi, mercredi et samedi », il faut trois tâches identiques, ce qui triple les lignes et l'historique.

**Proposition (écran).** Le choix du rythme passe de quatre phrases longues à **quatre pastilles** courtes :

- **Une fois** ;
- **Régulièrement** : tous les N jours / semaines / mois / ans **après la dernière fois** ;
- **Certains jours** : toutes les N semaines, **le** L M M J V S D (pastilles, plusieurs possibles), ou chaque année
  le… ; « À partir du » (prérempli par le jour touché dans le calendrier) ;
- **Quand il le faut**.

Sous le choix, un **aperçu des trois prochaines dates** (« sam. 12, lun. 14, mer. 16 déc. ») : on vérifie sans
comprendre le moteur.

**Proposition (moteur).** Une clé `weekdays` dans la config de `fixed` (voir « Impact »). Je propose d'ajouter en même
temps **« chaque mois le N »** (le loyer du jardinier, l'entretien mensuel), qui manque et coûte peu.

### 7. Le design « blanc cassé » fait trop pro

**Diagnostic.** Le carnet de maison a fait son travail (sortir du style « IA »), mais il est **sobre jusqu'à
l'austère** : fond papier beige, encre, un seul vert sombre, texte gris, aucun visage. Ce qui manque pour une app
familiale : de la **couleur à plat**, des **formes rondes**, des **gens** (qui a fait quoi) et un **ton**.

**Proposition : direction « Lagon »** (planche : `docs/maquettes/v3/identite.html`). Détail plus bas, section
« Direction visuelle ». Je garde les acquis de la v2 : icônes Lucide au trait, une seule couleur d'action, rouge
réservé à ce qui compte, pas d'emoji dans l'interface, pas de dégradé, pas d'ombre sur les listes.

## Propositions additionnelles

1. **Avatars des membres** (pastille ronde, initiale, couleur attribuée à la personne) sur les lignes faites, dans
   l'historique et le détail d'un jour. C'est ce qui rend une app « de famille » : on y voit les gens.
2. **Bandeau de la semaine** en tête de la vue liste : passe d'un jour à l'autre sans ouvrir le mois.
3. **Ajout rapide contextuel** : le + de l'agenda préremplit le jour affiché ; celui d'une fiche, le sujet.
4. **Accueil invité « Pendant ton séjour »** (retour 4) : ses tâches + ses infos, la période en tête.
5. **Partage du Wi-Fi par QR code** (le téléphone d'un visiteur le scanne) : plus tard, demande une gem de QR
   (`rqrcode`, à vérifier au moment voulu) et un ADR.
6. **Phrase de fin de journée** selon l'heure : « Tout est fait. Bonne soirée ! » plutôt que « Tout est à jour dans
   la maison ».
7. **« Chaque mois le N »** dans « Certains jours » (retour 6).
8. Plus tard : « Je m'en occupe » sur une tâche du jour (évite que deux personnes la fassent), avant les tournantes.

## Architecture de l'information et navigation

```
Agenda (onglet 1)                 ← ouverture, notification du matin
  ├─ [Liste | Mois]
  │    Liste : bandeau semaine · Hier (replié) · En retard · Aujourd'hui · Demain · Cette semaine
  │    Mois  : grille · détail du jour touché · « Ajouter le … »
  ├─ feuille d'une tâche (modale) ; « Arroser · 3 » (modale)
  └─ ⋮ : Historique (page : tout, filtres personne / sujet, Annuler)

Tâches (onglet 2)                 ← accès direct à toutes les tâches
  ├─ filtres : Toutes · La maison · <sujet>
  ├─ groupes par sujet, rythme en clair, prochaine date ; « Quand il le faut » en bas
  └─ + : nouvelle tâche (Pour : la maison par défaut, ou un sujet)

Maison (onglet 3)                 ← avec quoi : ce qu'on entretient et ce qu'on sait
  ├─ Ce qu'on entretient : équipements, « Plantes · 12 » (si plantes) → liste → fiche
  │                        (liste des plantes → « Gérer les emplacements »)
  ├─ Infos pratiques : Wi-Fi, code d'entrée, alarme, compteurs, contacts…
  └─ + : Une tâche · Un équipement · Une plante · Une info

Réglages (icône en haut, sur chaque racine d'onglet)
  Mon compte · Le foyer (nom, adresse, membres et invités) · Notifications · Mes foyers · Se déconnecter
```

**Noms des onglets** (options, recommandation en gras) :

| Position | Options |
|---|---|
| 1 | **Agenda** · Planning · À faire |
| 2 | **Tâches** · Corvées (familier, mais péjoratif pour l'arrosage) · Liste |
| 3 | **Maison** · Ma maison · Le foyer |

**Variante écartée** : Agenda · Maison · Réglages (Tâches dans Maison). Elle met en onglet ce qu'on ouvre une fois par
mois et laisse les tâches à deux niveaux, ce que le retour 5 reproche justement. Une variante à quatre onglets
(Agenda · Tâches · Maison · Réglages) est possible sur Android, mais Réglages n'a pas sa place dans la barre.

**Invités** : mêmes trois onglets, filtrés (`GuestVisibilityQuery`) ; Maison montre seulement les sujets et infos
ouverts. Les onglets d'un invité sans rien d'ouvert affichent la phrase existante (« Rien ne vous est encore confié
dans … »).

**Coque Android** : `MainTabs.kt` change de libellés, d'icônes (`calendar-days`, `list-todo`, `house`) et de chemin du
deuxième onglet (`/tasks` au lieu de `/journal`). Il faut **publier une nouvelle version de l'app** : à faire avec la
PR des onglets. La path configuration (servie par Rails) ajoute `/tasks` et `/history` ; `/journal` redirige vers
`/history` pour les anciennes versions de l'app le temps de la mise à jour.

## Direction visuelle « Lagon »

Idée : la maison un dimanche à La Réunion. Fond blanc franc, des **aplats de couleurs claires** pour se repérer, un
**bleu-vert lagon** pour agir, un **jaune curcuma** pour « aujourd'hui », des formes rondes, des prénoms. Planche
complète et alternative : `docs/maquettes/v3/identite.html`.

**Palette** (contrastes calculés sur blanc ; AA texte = 4,5:1)

| Jeton (Tailwind `@theme`) | Valeur | Rôle |
|---|---|---|
| `--color-paper` | `#FFFFFF` | Fond d'écran (blanc franc, fin du papier beige) |
| `--color-surface` | `#F5F3F0` | Groupes de listes, champs (aplat, sans bordure ni ombre) |
| `--color-subtle` | `#ECE8E2` | Appui, puces, fond d'icône neutre |
| `--color-line` | `#E6E1DA` | Séparateurs |
| `--color-field` | `#8C857A` | Contour des champs et cases (3,6:1) |
| `--color-ink` | `#1F2430` | Texte (15,5:1) |
| `--color-muted` | `#5B6170` | Texte secondaire (6,2:1) |
| `--color-action` | `#0E7C86` | Lagon : bouton principal, onglet actif, liens, coche « Fait » (4,9:1) |
| `--color-action-strong` | `#0A626A` | Appui sur le bouton principal |
| `--color-action-soft` | `#DDF1F2` | Fond du bouton secondaire (texte `action-strong`, 6,0:1), onglet actif |
| `--color-sun` | `#FFD54A` | Curcuma : jour courant (calendrier, bandeau semaine), jamais du texte |
| `--color-sun-soft` | `#FFF4CC` | Bandeau de l'agenda |
| `--color-alert` | `#C2410C` | Piment : seulement « à ne pas rater » en retard ou manqué (5,2:1) |
| `--color-alert-soft` | `#FFE6DA` | Fond de la ligne correspondante (texte en `#A8360A`, 5,5:1) |
| `--color-warn` | `#8A6200` | À surveiller (5,5:1) |

**Domaines** (icône / fond ; pastilles de 40 px et icônes seulement, jamais les boutons) : plantes `#2A7030` /
`#E3F3DF` ; maison et poubelles `#8A6500` / `#FFF0BF` ; piscine `#0B6E78` / `#D9F1F3` ; animaux `#A64B23` /
`#FDE3D6` ; équipements `#4A55A2` / `#E6E8FA` ; **infos pratiques** (nouveau) `#8E3A6E` / `#F9E1EF`. Icône sur son
fond : 4,4 à 5,7:1.

**Membres** : `#0E7C86`, `#C2410C`, `#4A55A2`, `#2A7030`, `#8E3A6E`, `#8A6500`, attribuées à l'arrivée dans le foyer ;
avatar = initiale blanche en Nunito 800 sur la couleur de la personne. C'est une nouvelle donnée d'affichage
(`household_members.color`, ou calculée depuis l'id : à trancher en PR).

Bandeaux d'en-tête : un aplat clair par onglet (Agenda `sun-soft`, Tâches `action-soft`, Maison `#FDE3D6`), qui porte
le titre et la date : on sait où l'on est sans lire. Toujours à plat.

**Typographie** : titres en **Nunito** (rond, chaleureux, très lisible, licence OFL), graisses 700 et 800,
**auto-hébergée** (`app/assets/fonts/`, un fichier woff2 variable, pas d'appel à Google Fonts depuis l'app) ; corps en
police système (Roboto). Échelle : titre d'écran 28/34 Nunito 800 ; titre de groupe 16/20 Nunito 800 encre (plus en
gris) ; corps 16/22 ; méta 14/20 ; chiffres du calendrier en Nunito, tabulaires.

**Formes** : rayons 20 px (groupes), 24 px (bandeaux), 28 px (feuilles), 14 px (pastilles de domaine de 40 px),
pilules pour boutons et puces ; bouton principal hauteur 52. **Case « Fait »** : cercle 36 px (zone d'appui 48),
contour 2 px, se remplit en lagon avec une coche qui « se dessine » (150 ms, désactivée si `prefers-reduced-motion`).
Pas d'ombre, sauf feuilles modales, toast et bouton flottant.

**Ton** :

- **Tutoiement** (à trancher) : « Tu as tout fait aujourd'hui », « Pendant ton séjour ».
- Les prénoms plutôt que les rôles : « Fait par Tom à 7 h 40 », « par toi ».
- Phrases de clôture selon le moment : « Bonne soirée ! », jamais d'exclamation ailleurs.
- Les actions restent à l'infinitif (« Sortir la poubelle jaune »).

**Ce qu'on ne fait pas** (travers « IA » de la revue v2) : emoji d'interface, dégradés, cartes blanches ombrées sur
fond gris, capitales espacées, bulles de chat, textes d'aide longs. La couleur vient des aplats et des personnes, pas
des effets.

**Thème sombre** : toujours plus tard ; les jetons restent les mêmes, à redéfinir. Le changement passe par un ADR qui
amende l'ADR 0013 (palette et police), le logo pouvant reprendre le lagon.

## Impact sur le modèle et le moteur

- **Certains jours** (complexité moyenne : ~1 jour pour le domaine et ses specs). Config de `fixed` :
  `{ anchor_on, interval, unit: "weeks", weekdays: [1, 3, 6] }` (ISO, lundi = 1). Absente, `weekdays` vaut le jour de
  l'ancre : compatible, aucune migration. `next_due_at` : premier jour ≥ plancher dont le jour est dans `weekdays` et
  dont la semaine (comptée depuis celle de l'ancre) est un multiple de `interval` ; boucle bornée à `7 × interval`
  jours. `period_days` = `7 × interval / weekdays.size`, arrondi (tolérance de 0 jour pour 3 fois par semaine, juste
  pour une tâche aussi fréquente). Une ancre hors des jours choisis est normalisée à la première date valide. Après un
  oubli : la règle actuelle de `fixed`. Specs exhaustives : semaine à cheval sur deux mois, `interval` 2, report,
  faite en avance, oubli selon l'importance.
- **Chaque mois le N** (faible) : unité `months` (1 à 12) pour `fixed` ; un 31 tombe le dernier jour d'un mois plus
  court, comme `Sliding`.
- **Formulaire du rythme** (moyenne) : `TaskForm#weekdays` (tableau), quatre choix courts, aperçu des 3 prochaines
  dates (rendu serveur dans un Turbo Frame à chaque changement : le calcul reste dans le moteur, pas en JavaScript).
  Un helper décrit le rythme en clair, partagé avec la liste Tâches.
- **Calendrier** (moyenne à forte), sans schéma : `#dates_between(from:, to:, first_on:)` sur chaque règle (Ruby pur :
  `Fixed` certain, `Sliding` probable, `Once` sa date, `OnDemand` rien) et `CalendarQuery` (échéances fermées du
  mois, échéances ouvertes, projections). Une cinquantaine de tâches sur 3 mois : calcul en mémoire, pas de cache.
- **Ajout depuis un jour** (moyenne) : `/tasks/new?on=2026-12-12` ; `TaskForm` gagne « Pour » (la maison ou un sujet
  du foyer, vérifié par la policy) au lieu d'une route par sujet.
- **Historique** (faible) : route `/history` (`/journal` redirige), filtres par personne et par sujet.
- **Infos pratiques** (moyenne) : table `household_infos` (`household_id`, `kind` du catalogue ou `other`, `title`,
  `value` chiffrée par `encrypts`, `detail`, `sensitive`, `position`), `has_many :photos, as: :subject`. Policy :
  les membres lisent et écrivent, les invités lisent ce qui leur est ouvert. Clés de chiffrement dans les
  credentials, jamais dans le dépôt.
- **Infos et invités** (faible à moyenne) : `GuestAccess#subject` accepte `HouseholdInfo`, `GuestVisibilityQuery`
  étendu, « Tout ouvrir » exclut les infos `sensitive`.
- **Plantes discrètes** (faible) : vues seulement (Maison, agenda vide, emplacements déplacés).
- **Onglets** (faible, mais publication de l'app) : `_tab_bar`, path configuration, `MainTabs.kt` (chaînes,
  icônes).
- **Identité** (moyenne) : valeurs des jetons, police auto-hébergée, rayons, composants (case Fait, avatar,
  bandeau). Les noms des jetons ne changent pas : la plupart des vues suivent seules.

`docs/domaine.md` (glossaire : Agenda, Historique, Info pratique ; config `fixed`) et `docs/tests.md` (parcours
critiques : ajouter une tâche depuis le calendrier, partager une info à un invité) suivent chaque PR.

## Découpage en PR (dans l'ordre)

L'identité passe **tôt** : les écrans neufs (agenda, mois, Tâches, Infos) se construisent directement dans le nouveau
style, au lieu d'être restylés ensuite.

1. **Plantes discrètes** : ligne Plantes masquée sans plante, état vide de l'agenda neutre, emplacements sous la liste
   des plantes, adresse dans Réglages → Le foyer, « Lieux de la maison » supprimé.
2. **Page Tâches** (`/tasks`) : toutes les tâches par sujet, rythme en clair, prochaine date, filtres ; lien depuis
   Maison en attendant l'onglet.
3. **Identité Lagon, jetons** : ADR (amende 0013), couleurs, police Nunito auto-hébergée, rayons.
4. **Identité Lagon, composants et ton** : case Fait, avatars, bandeaux, tutoiement (si validé) dans `fr.yml`.
5. **Moteur « certains jours »** et « chaque mois le N » : domaine et specs exhaustives.
6. **Formulaire du rythme** : quatre pastilles, jours de la semaine, aperçu des prochaines dates.
7. **Agenda, vue liste** : renommage, bandeau de la semaine, Hier replié, Annuler sur une ligne faite.
8. **Projection des dates** : `dates_between` et `CalendarQuery`, en Ruby pur, specs.
9. **Agenda, vue mois** : grille, détail du jour, navigation de mois en mois (Turbo Frame).
10. **Ajouter depuis un jour** : `?on=`, champ « Pour », appui long.
11. **Onglets Agenda · Tâches · Maison**, page Historique (ex-Journal, menu ⋮ de l'agenda), redirection, Android
    (`MainTabs.kt`) et publication de l'app.
12. **Infos pratiques** : modèle chiffré, catalogue, masquer / afficher / copier, photos.
13. **Infos et invités** : accès par info, « Tout ouvrir » sans les sensibles, accueil « Pendant ton séjour ».

Chaque PR a ses system specs (parcours dans `docs/tests.md`) et met à jour la doc concernée.

## Questions au propriétaire

1. **Nom de l'onglet 1** : Agenda, Planning ou À faire ? *Recommandation : Agenda.*
2. **Onglet Journal supprimé**, l'historique devenant une page ouverte depuis l'agenda et les fiches ? *Recommandation :
   oui.*
3. **Onglets** : Agenda · Tâches · Maison (Réglages en icône) ou Agenda · Maison · Réglages ? *Recommandation : la
   première.*
4. **Infos pratiques dans Maison**, séparées des Réglages ? *Recommandation : oui.*
5. **Invités et infos** : ouvertes info par info, avec « Tout ouvrir » qui exclut les infos sensibles ?
   *Recommandation : oui.*
6. **Chiffrer les valeurs des infos** (Active Record Encryption, clés dans les credentials) ? *Recommandation : oui,
   dès la première PR.*
7. **Calendrier** : vue mois + liste, sans semaine à créneaux horaires ? *Recommandation : oui.*
8. **Dates futures probables** des tâches « après la dernière fois » dans le mois (en pointillé) ? *Recommandation :
   oui, sur 3 mois.*
9. **« Chaque mois le N »** ajouté avec « certains jours » ? *Recommandation : oui.*
10. **Tutoiement** dans toute l'app ? *Recommandation : oui (usage familial ; les e-mails d'invitation aussi).*
11. **Direction visuelle** : Lagon (blanc, lagon, curcuma) ou l'alternative Case créole (crème, terracotta) de la
    planche ? *Recommandation : Lagon.*
12. **Police Nunito auto-hébergée** pour les titres (un fichier de ~40 Ko) ? *Recommandation : oui.*
13. **Identité avant les nouveaux écrans** (PR 3-4 avant l'agenda) ? *Recommandation : oui.*
14. **Proposer « Changer le code »** à la fin du séjour d'un invité qui avait un code ? *Recommandation : oui, une
    suggestion facultative.*

## Décisions du propriétaire (30 novembre 2026)

Ces décisions priment sur les propositions ci-dessus.

1. **Agenda**, comme nom de l'onglet 1.
2. **L'onglet Journal disparaît** ; l'historique devient une page « Historique » (menu de l'agenda, onglet des fiches).
3. **Pas d'onglet Tâches.** Le bouton « Ajouter » de l'agenda (comme Google Agenda) est déjà l'accès direct aux
   tâches ; la liste de toutes les tâches devient **une vue de l'agenda** : sélecteur `Liste | Mois | Tâches`, avec
   une recherche plus tard si besoin. Onglets : **Agenda · Maison · Réglages**.
4. **Infos pratiques dans Maison**, séparées des Réglages.
5. **Une info porte une case « Sensible »**, décochée par défaut. « Tout ouvrir » à un invité n'ouvre pas les infos
   sensibles ; elles s'ouvrent une à une.
6. **Valeurs des infos chiffrées** dès la première PR.
7. **Vue Mois et Liste**, sans vue semaine à heures.
8. **Dates probables en pointillé** pour les tâches « après la dernière fois », sur 3 mois.
9. **« Chaque mois le N »** ajouté avec « certains jours ».
10. **Tutoiement** dans toute l'app.
11. **Direction Lagon.**
12. **Nunito seulement si c'est simple** (un fichier woff2 servi par Propshaft) ; sinon une police plus simple ou la
    police système. Ce n'est pas central.
13. **Identité livrée avant les nouveaux écrans.**
14. **Pas de tâche « Changer le code »** à la fin d'un séjour : trop pour l'instant.

### Découpage ajusté

1. Plantes discrètes.
2. Identité Lagon, jetons (ADR qui amende 0013, police si simple).
3. Identité Lagon, composants et ton (case Fait, avatars, bandeaux, tutoiement).
4. Moteur « certains jours » et « chaque mois le N ».
5. Formulaire du rythme (pastilles, jours de la semaine, aperçu des prochaines dates).
6. Agenda, vue liste (renommage, bandeau de la semaine, Hier replié, Annuler sur une ligne faite).
7. Agenda, vue Tâches (toutes les tâches par sujet, rythme en clair, prochaine date).
8. Projection des dates (`dates_between`, `CalendarQuery`).
9. Agenda, vue mois.
10. Ajouter depuis un jour (`?on=`, champ « Pour »).
11. Onglets Agenda · Maison · Réglages, page Historique, Android et publication de l'app.
12. Infos pratiques (modèle chiffré, case Sensible, catalogue).
13. Infos et invités (accès par info, « Tout ouvrir » sans les sensibles, accueil « Pendant ton séjour »).

## Retour après les vues Liste et Mois (1er décembre 2026)

Constat du propriétaire : la vue Liste et la vue Mois se recouvrent ; les jours du bandeau de la semaine font défiler
la page sans qu'on comprenne pourquoi ; dans la vue Mois, ce qui est en retard n'est pas en rouge.

Décisions (elles priment sur la section 2 et sur la décision 7) :

1. **Sélecteur `Semaine | Mois | Tâches`**. La vue Liste disparaît ; Tâches reste la troisième vue.
2. **Semaine** (vue par défaut) : la bande des 7 jours (flèches de semaine en semaine, les mêmes marques que la grille
   du mois), puis **aujourd'hui directement dessous** (Fait, Reporter, « Fait aujourd'hui » avec Annuler) : le geste du
   matin ne demande aucun appui de plus. Hier, Demain et Cette semaine disparaissent de la page : hier et les jours à
   venir s'ouvrent depuis la bande.
3. **Toucher un jour** (bande de la semaine ou grille du mois) **ouvre le jour dans une modale** : ce qui est à faire
   (Fait, Reporter), fait (par qui, Annuler), non fait, reporté, prévu ou probable. Plus de détail sous la grille du
   mois, plus de défilement. « Ajouter le … » s'y ajoutera (PR 10).
4. **Badge « N en retard »** en rouge en haut de l'agenda (Semaine et Mois) : il ouvre la liste des tâches en retard
   dans une modale (Fait, Reporter, « Arroser · 3 »). Les retards ne sont plus mélangés à la journée.
5. **Grille du mois** : un jour passé avec une tâche encore en retard, ou une tâche à ne pas rater oubliée, a un anneau
   **rouge** ; l'anneau gris ne reste que pour un oubli souple déjà réglé.

Modale : comme la feuille d'une tâche, une page (`/agenda/days/2026-12-12`, `/agenda/late`) que l'app Android présente
en modale native (path configuration) et que le navigateur affiche avec un lien retour.

## Organisation en trois onglets (1er décembre 2026, après la vue Mois en pastilles)

Constat du propriétaire : la vue Tâches de l'agenda est inutile ou redondante avec l'Historique ; « Aujourd'hui »
mérite sa place hors de l'agenda, mais quatre onglets, c'est trop. Maquettes retenues : `docs/maquettes/v3/`
`taches-onglet.html` et `agenda-semaine.html`. Ces décisions priment sur les sections précédentes (onglets, vue
Tâches, semaine avec aujourd'hui dessous, page Historique en fil).

1. **Onglets : Tâches · Agenda · Maison**, Réglages en icône en haut à droite. Tâches répond à « qu'est-ce que je
   fais » (onglet par défaut, celui des notifications), Agenda à « quand », Maison à « avec quoi ».
2. **Tâches** a un sélecteur `Aujourd'hui | Historique`, qui revient toujours sur Aujourd'hui.
   - **Aujourd'hui** : en retard, à faire (Fait, Reporter), fait aujourd'hui (Annuler), puis « Quand il le faut » avec
     son bouton Fait.
   - **Historique** : une recherche en haut, puis une ligne par tâche (« Fait lun. 7 par Tom »), de la plus récente à
     la plus ancienne, les tâches jamais faites en fin de liste. Pas de fil chronologique : la modale d'un jour de
     l'agenda le montre. L'arrosage tient en une ligne (« Arrosage · 12 plantes ») ; chercher une plante montre le
     sien. Signal **« souvent en retard »** : au moins 3 passages en retard sur 2 mois, jamais pour « quand il le
     faut ».
   - Toucher une ligne ouvre la **fiche de la tâche** : tous ses passages (à temps, en retard, par qui), le rythme,
     le « Comment faire », Modifier, Supprimer.
3. **Agenda** : bascule `Semaine | Mois` seule ; la vue Tâches disparaît, aujourd'hui n'est plus sous la semaine.
   La **semaine** est une grille de pastilles comme le mois, du lundi au dimanche : **2 jours par ligne sur téléphone**
   (libellés entiers, 4 pastilles puis « +N »), **7 colonnes sur ordinateur** (6 pastilles puis « +N »). Le badge
   « N en retard » reste en haut de l'agenda. Un jour à venir s'ouvre sans bouton Fait.
4. **Chaque ligne de tâche** porte l'icône de l'élément (poubelle, plante, équipement, maison) dans une pastille de la
   couleur de son domaine, la même que les pastilles du mois ; une tâche à ne pas rater y ajoute une marque rouge.
5. **Supprimés** : la vue Tâches de l'agenda (`/agenda/tasks`), le Journal en fil, les filtres par sujet (la recherche
   les remplace).

### Découpage ajusté (suite)

10. Agenda : semaine en grille de pastilles, bascule `Semaine | Mois`, vue Tâches retirée.
11. Lignes de tâche avec l'icône du domaine en pastille colorée.
12. Historique : une ligne par tâche, recherche, « souvent en retard », fiche de la tâche avec ses passages ; Journal
    et `/agenda/tasks` supprimés.
13. Onglets Tâches · Agenda · Maison, sélecteur `Aujourd'hui | Historique`, Android et publication de l'app.
14. Ajouter depuis un jour (`?on=`, champ « Pour »).
15. Infos pratiques. 16. Infos et invités. 17. Passe palette avec un designer.