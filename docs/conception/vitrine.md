# Vitrine

> **Statut : validée le 18 décembre 2026**, avec le site dans son propre dépôt public
> (`qdegraeve/easy-home-presentation`). Décidé le 13 décembre 2026 : un site statique séparé de
> l'app, en France entière, au ton de l'app (tutoiement). Le 17 décembre : le message de « la source », l'accueil en
> mur, une sous-page par section qui sert aussi de mode d'emploi. Le nom reste ouvert : « Easy Home » est provisoire.
> Maquettes : `docs/maquettes/vitrine/index.html` (accueil) et `cuisine.html` (gabarit des sous-pages), styles
> communs dans `vitrine.css`. Décision : ADR 0034.

Le dépôt passe en privé et l'app s'ouvre au-delà du foyer. Il faut une page qui dise ce qu'elle fait, donne envie de
l'essayer et rassure sur les données.

## 1. Pour qui

| Persona | Rôle dans l'app | Sur la vitrine |
|---|---|---|
| **Celle ou celui qui pense à tout** | Gestionnaire du foyer | **La cible.** Elle installe l'app et invite les autres |
| Les autres membres du foyer | Membre | Arrivent par invitation ; « Tout le monde participe » |
| Qui passe pendant les vacances | Invité, sur une période | Une ligne : on ouvre une plante, pour deux semaines |
| Qui vient travailler (ménage, jardin) | Invité | Ce qu'on lui ouvre et le « Comment faire », pas les codes |
| Les locataires, le loueur | Pas encore servis | « Bientôt » ; une page à part le jour où l'app les sert |

Une même personne a plusieurs personas selon les foyers : l'ouverture se fait **par capillarité**, la vitrine sert
surtout à convertir la personne que l'on vient d'inviter et à qui l'app a plu.

**Les pros attendent.** Un invité ne voit ni le Wi-Fi ni les codes et doit créer un compte : l'app ne sert pas encore
la location courte. Le marché du livret d'accueil est occupé (Smoobu, Touch Stay) ; on y vient avec un livret sans
compte, et une page dédiée.

## 2. Le message

Avec la cuisine, les courses, les infos et les adresses, « Arrête d'y penser » ne parle plus que des rappels. Ce qui
relie tout, c'est l'objectif de `docs/produit.md` : **toute la connaissance de la maison, partagée par le foyer**.

- Titre de l'accueil : **« Tout ce que sait ta maison. »**, puis « Au même endroit, pour tout le monde. »
- Chaque section garde sa promesse : « Arrête d'y penser » (Agenda), « Tout le monde participe » (Maison, Courses),
  « Les recettes qu'on refait vraiment » (Cuisine), « Codes et mots de passe, chiffrés » (Infos), « Un geste pour
  appeler » (Adresses).

## 3. L'accueil : le mur

L'accueil reprend le mur de l'app, sur toute la largeur et toute la hauteur de l'écran, sans cadre : mêmes encres,
mêmes dessins, même placement (8 colonnes sur ordinateur, les 4 colonnes et l'ordre de `Section::ALL` en dessous).
L'app passe à 8 colonnes dès 768 px ; la vitrine attend 1 000 px, ses affiches portant plus de texte.
L'affiche jaune d'Aujourd'hui porte le titre et le seul bouton ; Réglages devient « Tes données ».

Puis, dans l'ordre :

1. **La boîte** : une boîte de Pandore à l'envers. La scène reste en place pendant qu'on fait défiler ; autour
   d'un téléphone traînent les papiers de la maison (le post-it de la poubelle jaune, le code du portail, la carte
   du plombier, la recette de mamie). Un à un, ils tombent dans le téléphone et le mur de l'app s'y imprime, tuile
   par tuile, pendant que la phrase change : « Quel jour passe la poubelle jaune. […] Tout ça tenait dans une seule
   tête. Maintenant, toute la maison le sait. » Sans ce mouvement, les phrases et le téléphone rempli, côte à côte.
2. **Chacun voit ce qui le concerne** : les personas, quatre affiches.
3. **Pour commencer** : décrire sa maison, inviter son foyer, oublier.
4. **Les questions générales** : prix, appareils, faut-il installer l'app, est-ce de la domotique. Les autres sont
   dans les sous-pages.
5. **La liste d'attente.**

**Règle** : chaque phrase doit être vraie dans l'app le jour de la mise en ligne. Ce qui n'existe pas encore porte
« Bientôt ». Les relectures de la première maquette ont trouvé des promesses fausses (rappels relancés sans fin, tâches
qui ne disparaissent jamais, rappels dans le navigateur) : une relecture contre le code avant chaque mise en ligne.
Les invités ne voient ni Infos, ni Adresses, ni Cuisine : les pages le disent, à revoir quand les infos s'ouvriront
aux invités (ADR 0023).

## 4. Une sous-page par section

Une affiche du mur s'ouvre sur sa page, comme dans l'app : l'affiche grandit jusqu'à devenir le haut de la page
(View Transitions entre deux documents), et les autres affiches tombent. Gabarit, maquetté pour la Cuisine :

1. **L'affiche** de la section : sa promesse en titre, deux phrases, le retour au mur.
2. **Deux ou trois parcours** : le texte et ses étapes d'un côté, un téléphone de l'autre où l'écran de l'app se
   joue en boucle. En HTML et CSS animés plutôt qu'en GIF : net à toutes les tailles, léger, le texte reste lisible
   par les moteurs. Le parcours ne joue que visible, a un bouton Pause, et reste figé sur une image parlante avec
   `prefers-reduced-motion`. Des captures vidéo de l'app réelle pourront les remplacer plus tard. Chaque écran
   reprend les libellés et le comportement réels de l'app : la démo de la transcription a été passée dans
   `RecipeImport::TextTranscription`.
3. **Ce que la section garde en plus** (pour la Cuisine : notes, avis, « faite le »).
4. **Les questions de la section**, qui servent de **mode d'emploi** : « Comment j'importe une recette ? », « Qui voit
   nos recettes ? ». Ce sont aussi les pages qui ramènent du trafic de recherche (§ 5).
5. **Le reste de la maison** : les autres affiches, en petit, puis la liste d'attente.

Pages construites : une par affiche du mur, `/agenda` (tâches, rappels, poubelles), `/plantes`, `/maison`,
`/courses`, `/equipements`, `/cuisine`, `/infos`, `/adresses` et `/confiance` (les données, les membres et les
invités : ce que chacun voit). Une page par affiche plutôt que des pages qui en regroupent deux : l'affiche grandit
toujours en une seule page. Pas de page `/partager` : membres et invités sont dans `/confiance`, et le parrainage
n'existe pas encore. La page confiance dit aussi les limites : les infos sont chiffrées dans la base,
avec une clé sur le serveur, ce n'est pas du chiffrement de bout en bout ; le masque est un confort (ADR 0023).

**Le mouvement**, repris de l'app : les affiches s'impriment l'une après l'autre au chargement, la seconde passe du
dessin trouve sa place (le décalage du riso), les mots du titre arrivent un à un avec leur passe rose. Sur
ordinateur, les dessins suivent la souris et leur seconde passe part dans l'autre sens. Au défilement, les affiches
se décollent du mur, chacune à son rythme ; en ouvrant une section, l'affiche choisie grandit et les autres tombent,
elles reviennent au retour. Quelques affiches vivent en boucle (le tampon « Fait » sur la poubelle,
les plantes arrosées, les courses cochées, l'idée du soir, le code révélé), trois tours puis elles s'arrêtent. Un
bouton Pause sur le mur et sur chaque parcours (WCAG 2.2.2), et rien ne bouge avec `prefers-reduced-motion`. Sur
téléphone et tablette, un menu remplace les liens de la barre.

## 5. Être trouvé

- **Le nom de la marque** n'est cherché par personne tant qu'elle est inconnue : le bouche-à-oreille et les
  invitations font l'essentiel au début.
- **Des articles qui répondent à une question réelle**, un par tâche du catalogue : « quand changer l'anode du
  chauffe-eau », « tous les combien nettoyer le filtre du lave-vaisselle », « hiverner sa piscine ». Chacun
  finit sur la tâche toute prête de l'app. Trois pour commencer, une dizaine ensuite, en Markdown.
- **Plus tard, la piste la plus forte** : « jour de collecte poubelle jaune + commune » est une recherche massive. Une
  page par commune suppose les calendriers de collecte (hors MVP, `docs/produit.md`) : à étudier à part.
- **Les questions des sous-pages** : chacune répond à une recherche (« importer une recette depuis un site »,
  « partager le code wifi avec sa famille »). Sans balisage `FAQPage` ni `HowTo` : Google a retiré les résultats
  enrichis `HowTo` et réserve ceux des FAQ aux sites officiels.
- **Technique** : titre et description par page, données structurées `SoftwareApplication` (accueil) et `Article`
  (conseils), plan du site écrit à la main (une page Astro, sans dépendance), images de partage par page, HTML
  lisible sans JavaScript, Core Web Vitals verts. Les adresses absolues attendent le domaine (`SITE_URL`).

## 6. La liste d'attente

Une adresse e-mail et une case à cocher (« recevoir un e-mail le jour de l'ouverture, et rien d'autre »), rien
d'autre. Deux possibilités étudiées :

| | Formulaire Brevo | Worker Cloudflare qui appelle l'API Brevo |
|---|---|---|
| Où vont les adresses | Une liste de contacts Brevo (déjà notre relais SMTP, ADR 0018) | La même liste |
| Code | Aucun : formulaire hébergé par Brevo, double opt-in compris | Une fonction, une clé API en secret du Worker |
| Style | Celui de Brevo, intégré par iframe ou script | Le nôtre, sans script tiers |

**Retenu : le Worker, sans double opt-in.** Le site reste sans script tiers et la page garde son style. Pas d'e-mail
de confirmation : il permettrait d'écrire à n'importe quelle adresse depuis le formulaire, et d'épuiser les 300
e-mails par jour de l'offre gratuite que la liste partage avec le relais SMTP (l'ADR 0018 ne couvre que lui). Rien
n'est envoyé avant l'ouverture, un seul e-mail ce jour-là, puis la liste est supprimée ; le Worker limite les essais
par connexion et par adresse. Une adresse saisie par erreur ne reçoit donc qu'un e-mail, le jour de l'ouverture.

## 7. Technique

- **Astro**, dans son propre dépôt public : HTML statique, articles en Markdown. Le seul JavaScript : jouer les
  parcours quand ils sont visibles, leur bouton Pause, les dessins qui suivent la souris, et marquer l'arrivée
  par une transition pour ne pas réimprimer le mur (`pagereveal`), quelques lignes.
  Version la plus récente datant d'au moins deux semaines au moment de l'installer.
- **Charte des affiches** (ADR 0027) : les encres et la police viennent des mêmes valeurs que
  `app/assets/stylesheets/application.tailwind.css`, les dessins sont copiés depuis `app/assets/images/drawings`.
  Copiés une fois : un changement dans l'app est reporté à la main (ADR 0027).
- **Cloudflare Workers** (assets statiques), gratuit : la vitrine sur le domaine nu, l'app sur un sous-domaine. Elle
  reste en ligne quand le serveur de la maison est éteint.
- **Le mouvement en CSS** : `@view-transition` entre les pages (`view-transition-class` pour les affiches qui
  tombent), animations par images clés, animations liées au défilement (`animation-timeline`, la boîte et le mur
  qui se décolle) là où le navigateur le connaît (Chrome, Edge, Safari 26) ; ailleurs, la page est simplement fixe.
- **CI** : la CI GitHub du dépôt construit le site et vérifie les liens sur chaque PR ; Cloudflare construit et
  met en ligne à chaque push sur `main`, avec un aperçu par branche.
- **Pas de mesure d'audience** au début, ou une mesure sans cookie (Cloudflare Web Analytics), pour se passer de
  bandeau de consentement.

## 8. Avant l'ouverture (hors de la vitrine)

Le nom et le domaine (1) conditionnent la mise en ligne de la vitrine. Le reste est à régler avant d'ouvrir
l'inscription, pas avant de publier la liste d'attente :

1. **Le nom** et les domaines, vérifiés à l'INPI. « BeMyGuest » est pris par une société de réservation pour
   l'hôtellerie, dans le même secteur : écarté.
2. **Un ADR d'ouverture** : l'app sert aujourd'hui « un foyer, pas un public » (ADR 0019), au plus quelques foyers
   parrainés (ADR 0024). Pas d'inscription publique : le bouton reste « Être prévenu » jusque-là.
3. **L'IA** sur une clé API dédiée, avec un plafond par compte (`docs/roadmap.md`).
4. **L'hébergement** : le serveur de la maison ne suffit pas pour les données d'inconnus.
5. **La métropole** : l'app vit à l'heure de La Réunion (`config.time_zone`), `Household#time_zone` ne sert
   qu'à la pluie, et le catalogue suit l'hémisphère sud (hiver austral au 1er mai, saison cyclonique au
   1er novembre). Un foyer de métropole recevrait ses rappels avec deux à trois heures de décalage : fuseau par foyer
   et catalogue par région.
6. **Les notifications hors Android** : iPhone, ou Web Push pour le navigateur.
7. **Les textes légaux** : mentions légales, confidentialité réécrite (elle parle d'une app privée, et doit nommer
   Cloudflare et Brevo pour la liste d'attente), RGPD du formulaire.
8. **Le dépôt privé** : environ 390 passages de la CI du 8 octobre au 11 décembre 2026, environ 9 minutes
   facturées chacun (5 jobs), soit à peu près 1 700 minutes par mois pour 2 000 gratuites, avant le job du site.
   À confirmer sur la page de facturation de GitHub. Le jour du passage, la règle « dépôt public » de `CLAUDE.md`
   et `docs/infrastructure.md` sont à mettre à jour.

## 9. Découpage en PR

| PR | Contenu |
|---|---|
| 0 | Cette conception, ADR 0034, roadmap, maquettes |
| 1 | Le dépôt de la vitrine : Astro, l'accueil en mur, la charte, le mouvement, la CI |
| 2 | Le gabarit des sous-pages et la Cuisine, la transition depuis le mur |
| 3 | La liste d'attente (le Worker, § 6), consentement, mentions légales |
| 4 | Les autres sous-pages, deux ou trois par PR, chaque phrase relue contre le code |
| 5 | SEO : données structurées, plan du site, images de partage, trois premiers articles |
| 6 | Mise en ligne : Workers, domaine (le jour où le nom est choisi), voir ci-dessous |

L'app passe alors sur un sous-domaine du nouveau domaine : un nouvel APK (l'adresse y est figée), les liens des
e-mails, le domaine d'expédition Brevo (ADR 0018).

## Points ouverts

- Le nom.
- Le prix, à afficher dans la FAQ.
- Parcours animés en HTML, ou captures vidéo de l'app réelle.