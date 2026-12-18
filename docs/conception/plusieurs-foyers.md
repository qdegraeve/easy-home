# Plusieurs foyers

> **Statut : validée par le propriétaire le 2026-12-18.** Décisions : ADR 0033. Maquette :
> `docs/maquettes/v4/foyers-01.html`. Complète `docs/conception/membres-et-invites.md` (ADR 0019) et
> `docs/conception/partage-et-parrainage.md` (ADR 0024).

L'app a été pensée pour un compte qui n'a qu'un foyer. Un compte peut pourtant en avoir plusieurs : son foyer, celui
d'un proche dont il arrose les plantes (invité), une maison de vacances. Aujourd'hui :

- tout l'écran montre **le foyer actif** (`session[:household_id]`), qu'on change depuis Réglages → Mes foyers, en
  trois gestes, avec un retour sur le mur ;
- les **notifications** viennent de tous les foyers suivis, sans dire lequel (« Sortir la poubelle jaune » : où ?) ;
- ouvrir le rappel d'un autre foyer montre bien la tâche, mais le foyer actif ne change pas : le retour et les autres
  onglets montrent l'autre foyer ;
- le **résumé du matin** mélange les foyers et ouvre Aujourd'hui, qui n'en montre qu'un ;
- les **recettes** et les **adresses** n'apparaissent que pour le foyer actif : invité chez Paul, on ne voit plus ses
  propres recettes sans changer de foyer.

Rien ne change pour un compte qui n'a qu'un foyer : aucun sélecteur, aucune mention de foyer.

## 1. Le principe : sections d'un lieu, sections de recherche

| Sections **d'un lieu** | Sections **de recherche** |
|---|---|
| Aujourd'hui, Agenda, Maison, Plantes, Équipements, Courses, Infos pratiques | Cuisine, Adresses |
| On s'occupe d'une maison : la poubelle, les plantes, la liste de courses, le code wifi | On cherche quelque chose sans savoir où il est rangé : une recette, le numéro du plombier |
| Elles montrent **le foyer actif** | Elles montrent **toute la communauté**, chaque élément avec son foyer |
| On change de foyer en un geste, ou le contexte le change (§ 2, § 3) | Ouvrir un élément ne change pas le foyer actif |

**La communauté** d'un compte : les foyers où il est membre ou gestionnaire, et, pour la cuisine seulement, ceux où il
est invité avec la cuisine ouverte (§ 6). Une adresse reste celle d'un foyer (son plombier), mais on la trouve sans
changer de foyer.

Une section ajoutée plus tard choisit son camp dans sa déclaration (`Section`).

## 2. Changer de foyer en un geste

**Le nom du foyer actif s'affiche en haut** de chaque section d'un lieu, sur une petite ligne au-dessus du titre du
bandeau (« LA CASE ▾ »), dès que le compte a plus d'un foyer. Sur le mur, qui n'a pas de bandeau, la même ligne est
posée au-dessus des affiches.

Un appui ouvre **« Changer de foyer »** (le volet de l'app : en bas sur téléphone, à droite sur ordinateur) :

```
Changer de foyer
  ✓ La Case            Gestionnaire
    Chez Paul          Invité · jusqu'au 4 janvier
    Le Gîte            Membre
  Gérer mes foyers ›
```

Un foyer où l'on est invité hors de sa période (à venir ou terminée) reste dans la liste avec la mention « à partir
du… » ou « terminé » : on peut y aller, et Aujourd'hui le dit, comme aujourd'hui.

Un appui sur un foyer le rend actif **et reste dans la même section** : depuis l'Agenda de La Case, on arrive dans
l'Agenda de Chez Paul. Si la section n'existe pas pour ce foyer (un invité sans plantes ouvertes), on arrive sur
Aujourd'hui. « Gérer mes foyers » mène à la page actuelle (quitter un foyer, en créer un).

Les sections de recherche n'ont pas cette ligne : elles ont un choix « Foyer » dans la page (§ 4).

## 3. Le contexte choisit le foyer

### Les notifications disent le foyer

Quand le compte suit plus d'un foyer (Réglages → Notifications) :

- **Rappel** : le nom du foyer en tête du titre. « Chez Paul · Arroser le citronnier », « La Case · Sortir la
  poubelle jaune ». La relance aussi.
- **Résumé du matin** : le texte est groupé par foyer, dans l'ordre des noms (le résumé part d'un job, sans
  session : pas de « foyer actif » à ce moment). « Chez Paul : arroser 4 plantes. La Case : ce soir 19 h sortir la
  poubelle jaune. » Un seul foyer concerné ce jour-là : son nom seul en tête. Chaque foyer a sa part des 240
  caractères, pour qu'un foyer bavard ne fasse pas disparaître le suivant.

Le nom du foyer est celui que lui ont donné ses gestionnaires : on le tronque au besoin (24 caractères dans un titre).
« Plusieurs foyers » se compte **par destinataire** : un rappel part en une notification par compte, et chacun a son
propre nombre de foyers suivis (un invité hors de sa période ne compte pas).

### Ouvrir une fiche d'un autre foyer le rend actif

Ouvrir une **tâche**, une **plante** ou un **équipement** d'un autre foyer de la communauté (depuis une notification,
un lien, l'historique) rend ce foyer actif. Un message le dit, avec de quoi revenir :

```
Tu es dans le foyer Chez Paul.                        [Revenir à La Case]
```

Le retour, les onglets et le mur montrent alors Chez Paul. Une recette ou une adresse ne change rien (§ 1).
« Revenir à La Case » est un appui sur la sélection de La Case : le message porte le foyer quitté, rien n'est
mémorisé de plus. Un lien **préchargé** par Turbo (survol, en-tête `X-Sec-Purpose: prefetch`) ne change jamais le
foyer : seule la visite réelle le fait. Comme Turbo montrerait au clic la page préchargée au survol, les fiches
d'une tâche, d'une plante et d'un équipement ne sont jamais préchargées.

### Aujourd'hui signale les autres foyers

En haut d'Aujourd'hui, quand un autre foyer suivi a des tâches pour aujourd'hui ou en retard :

```
Chez Paul aussi : 4 tâches aujourd'hui                         [Y aller]
```

« Y aller » change de foyer (comme le sélecteur). Le résumé du matin ouvre Aujourd'hui sur le premier foyer qu'il
cite (ordre des noms) ; les autres y sont signalés ainsi. Une ligne par foyer, au plus trois, dans l'ordre des noms.
Le compte ne porte que sur ce que le compte peut faire : les tâches ouvertes à un invité, pendant sa période.

## 4. La cuisine de la communauté

- **La section s'affiche** dès qu'une cuisine est ouverte au compte dans un de ses foyers, quel que soit le foyer
  actif : invité chez Paul, on voit ses propres recettes.
- **La liste montre toutes les recettes de la communauté**, avec le nom du foyer sur chaque ligne (une étiquette,
  foncée pour un autre foyer que l'actif), et un choix **« Foyer »** sous les filtres, comme le tri : « Tous les
  foyers », « La Case », « Chez Paul »… Une liste déroulante plutôt que des pastilles, qui prendraient deux lignes de
  plus sur un téléphone. Ni étiquette ni choix pour qui n'a qu'une cuisine.
- **L'idée du soir** pioche dans la communauté, en préférant le foyer actif.
- **Nouvelle recette** : dans le foyer actif si on peut y ajouter une recette ; sinon dans le premier foyer où on le
  peut. Un champ « Foyer » n'apparaît que s'il y a le choix. Le foyer envoyé est relu par `policy_scope(Household)`
  puis la recette construite passe `authorize … :create?` : choisir un foyer où l'on est invité répond 403. Le même
  défaut s'applique à une recette importée ou transcrite (`Recipes::TranscriptionsController`).
- **La fiche d'une recette d'un autre foyer** porte le nom du foyer sous son titre. Les droits sont ceux de son foyer
  (§ 6) : sans droit de modifier, ni crayon ni corbeille.
- **Les manquants vont aux courses du foyer actif**, celui où l'on cuisine, si on peut y ajouter un article ; une
  ligne sous le bouton le dit (« Dans la liste de La Case, où tu es. »). Sinon, pas de bouton.
- **« Copier dans mon foyer »** (plus tard, § 8) : sur une recette d'un autre foyer, une copie dans un foyer où l'on
  peut ajouter une recette. La copie est indépendante : nom, ingrédients, étapes, « À savoir », source, temps,
  portions ; ni notes, ni avis, ni passages.

## 5. Les adresses de la communauté

- **La section s'affiche** dès que le compte est membre ou gestionnaire d'un foyer (les invités ne voient toujours
  pas les adresses).
- **La liste montre toutes les adresses de la communauté**, rangées par catégorie comme aujourd'hui, avec le nom du
  foyer sur chaque ligne, et le même choix « Foyer ». La recherche porte sur toutes.
- **Les favoris** restent ceux de chaque foyer ; le groupe « Favoris » réunit ceux de tous.
- **Nouvelle adresse** : même règle que pour une recette (foyer actif si on peut, sinon le premier où l'on peut,
  champ « Foyer » s'il y a le choix, relu et autorisé côté serveur). Invité dans le foyer actif, on arrive donc sur
  ses propres adresses, sans 403.
- Ouvrir une adresse ne change pas le foyer actif.

## 6. La cuisine ouverte à un invité

Sur la fiche d'un invité, à côté des courses, une option de plus :

```
Ce qu'il voit
  [x] Tout ouvrir
  [x] La liste de courses
  [x] La cuisine        Voir les recettes, donner son avis, noter « faite »
  …
```

Un invité qui a la cuisine :

- **voit** les recettes du foyer, pendant sa période, comme une recette de sa communauté (§ 4) ;
- **donne son avis, note « faite »** et écrit des notes, comme un membre ;
- **n'ajoute, ne modifie, ne supprime aucune recette** ;
- **peut faire le reste** de ce qui lui est ouvert, indépendamment : la voisine qui arrose les plantes et regarde les
  recettes ;
- s'il est **en lecture seule** (ADR 0024), il voit les recettes et leurs notes, mais ne donne pas d'avis, ne note
  pas « faite » et n'écrit pas de note ;
- **hors de sa période**, il ne voit plus rien de la cuisine (404), comme pour ses tâches.

« Tout ouvrir » n'ouvre pas la cuisine, comme il n'ouvre pas les courses : chaque partage se choisit. Devenir membre
efface l'option, comme les autres accès.

## 7. Modèle et code

```
HouseholdMember
  guest_kitchen_access  bool, false        # invité : voit les recettes, avis, « faite », notes

Section
  across_households  bool                  # vrai pour kitchen et addresses : toute la communauté
```

- **Foyer actif** : `ApplicationController#current_household` ne change pas ; un `switch_household!(household)` écrit
  la session et oublie le `@current_household` mémorisé, appelé par `Households::SelectionsController`, par
  `/today?household=` et par les fiches d'un lieu (`TasksController#show`, `PlantsController#show`,
  `EquipmentController#show`), avec le message flash. Jamais pour une requête de préchargement (`X-Sec-Purpose:
  prefetch`, déjà traité dans `Authentication`). La sélection redirige vers `params[:return_to]` (chemin sûr,
  `safe_return_path`) ramené à la racine de sa section, calculée avec les sections visibles du nouveau foyer, sinon
  Aujourd'hui.
- **Sections visibles** (`SectionsHelper#visible_sections`) : une section d'un lieu selon le foyer actif, comme
  aujourd'hui ; une section de recherche si la policy en ouvre au moins un foyer au compte.
- **Recettes** : `GuestVisibilityQuery#kitchen_household_ids` (invités avec la cuisine, pendant leur période,
  `guests_on`) ; `RecipePolicy::Scope` et `show?` s'en servent, `rate?` et `cook?` aussi hors lecture seule ;
  `create?`, `update?`, `destroy?` restent aux membres. `CommentPolicy::Scope` ajoute les notes des recettes de ces
  foyers, `create?` les refuse à la lecture seule. L'option passe par `Members::SetGuestAccess`, le formulaire, et
  `Members::ChangeRole` l'efface. `RecipesController#index` ne filtre plus par foyer actif ; le filtre par foyer
  est fait dans la page (`recipe-list`).
- **Courses depuis une recette** : `Recipes::ShoppingAdditionsController` et `RecipesController#listed_shopping_keys`
  visent aujourd'hui `recipe.household`. Ils prennent le foyer actif, passé en paramètre par la page (deux onglets
  peuvent différer), relu par `policy_scope(Household)` et autorisé sur `ShoppingItem#create?`.
- **Adresses** : `ContactsController#index` et `ContactGroupsQuery` prennent la communauté (`policy_scope(Contact)`)
  au lieu du foyer actif, et `index` n'autorise plus `manage?` sur le foyer actif mais « au moins un foyer » ; le
  filtre par foyer, dans la page (`contact-search`). `create` suit la règle du foyer choisi (§ 5).
- **Notifications** : `SendReminder#notification` (par compte) et `SendDigest` ajoutent le nom du foyer quand ce
  compte suit plusieurs foyers (`HouseholdMember.notified`, hors invités hors période). `SendDigest` groupe par
  foyer et ouvre `/today?household=<id>` sur le premier cité (sélection du foyer si `policy_scope(Household)` le
  contient, ignoré sinon).
- **Aujourd'hui** : les autres foyers suivis qui ont des échéances dues, comptées en une requête
  (`DueOccurrencesQuery` sur `TaskOccurrencePolicy::Scope`, comme `SendDigest`, puis `group(:household_id).count`).
- **App Android** : a priori rien dans le Kotlin, à vérifier sur le téléphone : une fiche s'ouvre en modale sur
  l'écran d'avant, qui doit se recharger après un changement de foyer pour ne pas garder l'ancien bandeau.

## 8. Découpage en PR

Directement dans `main`, une PR à la fois ; le propriétaire teste au fil de l'eau.

| PR | Contenu |
|---|---|
| 0 | Cette conception, l'ADR 0033, la maquette ; une fois validées : mises à jour des ADR 0029 et 0031, de `docs/domaine.md`, de `docs/tests.md`, de la roadmap |
| 1 | Changer de foyer en un geste : la ligne du bandeau et du mur, le volet, le retour dans la même section |
| 2 | Le foyer dans les notifications : rappels, relances, résumé groupé par foyer |
| 3 | Le contexte choisit le foyer : fiches d'un lieu, message « Tu es dans le foyer… », autres foyers en haut d'Aujourd'hui |
| 4 | La cuisine de la communauté : section, liste, filtre, étiquettes, foyer d'une nouvelle recette, courses |
| 5 | Les adresses de la communauté : section, liste, filtre, étiquettes, foyer d'une nouvelle adresse (fait) |
| 6 | La cuisine ouverte à un invité (fait) |
| 7 | « Copier dans mon foyer » (plus tard) |

Parcours critiques ajoutés à `docs/tests.md` (avec, en request specs : choisir un foyer où l'on est invité pour une
nouvelle recette ou adresse répond 403 ; un invité hors période n'a ni recette, ni note, ni avis ; un préchargement
ne change pas de foyer) : changer de foyer depuis l'Agenda et rester dans l'Agenda ; ouvrir la
tâche d'un autre foyer depuis un lien et voir le foyer changer, puis revenir ; voir ses recettes et celles d'un
autre foyer, invité chez lui avec la cuisine ouverte, et filtrer par foyer ; trouver une adresse d'un autre foyer
sans en changer.

## Hors périmètre

- Une vue Aujourd'hui ou Agenda qui réunit tous les foyers : le message d'Aujourd'hui (§ 3) couvre le besoin.
- Partager une recette précise en direct avec un autre foyer : la copie (§ 4) ou la cuisine ouverte (§ 6).
- Ouvrir les adresses à un invité.
- Un foyer actif différent par onglet du navigateur : la session est commune.