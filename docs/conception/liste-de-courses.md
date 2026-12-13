# Liste de courses

> **Statut : validée par le propriétaire le 4 décembre 2026**, sur la maquette `docs/maquettes/v3/courses.html`. Ses
> choix : une seule liste par foyer, pas d'accès des invités par défaut (option dans leur accès), tout ne s'achète pas
> au même endroit, pas de notification ; remplir la liste doit être immédiat, avec ou sans magasin choisi, et
> l'autocomplétion ne doit pas interroger la base à chaque lettre ; un onglet « Courses » entre Agenda et Maison ; la
> puce de magasin choisie l'emporte sur le magasin retenu pour l'article.

Objectif : une liste partagée par le foyer, où chacun ajoute ce qui manque au moment où il y pense, et que celui qui
fait les courses coche au fil du magasin, les autres voyant la liste bouger **en direct**. Elle prolonge la promesse
d'Easy Home (`docs/produit.md`) : ce que sait un membre du foyer, les autres le savent aussi.

Principe repris des conceptions précédentes : **un champ, un objet ou un écran n'existe que si l'app s'en sert ou si
l'utilisateur va le relire.**

## 1. Ce que voit l'utilisateur

Un 4e onglet **« Courses »**, entre Agenda et Maison (Tâches · Agenda · Courses · Maison) : on ouvre la liste
souvent, vite, d'une main, il ne faut pas qu'elle soit cachée dans Maison.

**Exigence principale : remplir la liste doit être immédiat.** Aucune question posée à l'ajout, aucun écran
intermédiaire, le clavier ne se ferme jamais entre deux articles. Taper un nom puis Entrée suffit toujours ; tout le
reste (magasin, rayon, quantité) est facultatif, deviné par l'app ou rangé plus tard.

```
┌──────────────────────────────────────────┐
│ Courses                                   │
│ [Tout] [Supermarché] [Pharmacie] [+]      │  ← le magasin choisi
│ ┌──────────────────────────────────────┐ │
│ │ Ajouter chez Supermarché…             │ │  ← le champ dit où va l'article
│ └──────────────────────────────────────┘ │
│   lait          Supermarché · Frais      │  ← autocomplétion (locale)
│   lardons       Supermarché · Frais      │
│                                           │
│ SUPERMARCHÉ                               │
│  Frais                                    │
│   ○ Lait · 2                       Léa    │
│   ○ Beurre                                │
│  Sans rayon                               │
│   ○ Sel lave-vaisselle                    │
│ N'IMPORTE OÙ                              │
│   ○ Piles AA                              │
│                                           │
│ ✓ Pain (barré)                            │
│ [ Vider les cochés ]                      │
└──────────────────────────────────────────┘
```

### Les deux façons de remplir la liste

**Préparer les courses d'un magasin** (« je vais au supermarché, je fais ma liste ») :

1. un appui sur la puce **Supermarché** : la liste se limite à ce magasin (et à « N'importe où »), le champ devient
   « Ajouter chez Supermarché… » ;
2. on tape « lait », Entrée, « beurre », Entrée… Chaque article va **chez Supermarché**, sans autre geste.

Soit **1 appui**, puis un nom et Entrée par article. Le même écran sert ensuite au magasin pour cocher.

**Noter un article à la volée** (« plus de piles, je le note pour plus tard ») :

1. on ouvre l'onglet (puce **Tout**, champ « Ajouter un article… ») ;
2. on tape « piles », Entrée.

L'article va dans le magasin retenu pour lui (§ 2), sinon dans **« N'importe où »** : il sera trié plus tard, ou
jamais (« N'importe où » s'affiche avec tous les magasins). Si on veut quand même choisir tout de suite, l'article
ajouté se met en évidence quelques secondes avec ses puces de magasins : **un appui** le range, ne rien faire le
laisse où il est.

### Le reste

- **Quantité** : une case « Qté » dans chaque ligne, en texte libre (« 2 », « 500 g », « 1 pack »), remplie à la
  volée et enregistrée en quittant la case ou sur Entrée (choix du propriétaire, 6 décembre 2026). Pas de champ de
  plus à l'ajout : un nombre ou une quantité avec son unité, au début ou à la fin, la remplit tout seul (« 3 avocats »,
  « lait x2 », « 500g de riz », « 1 l d'eau », « 2 paquets de pâtes », « riz 500 g »).
- **Autocomplétion** depuis les articles que le foyer a déjà achetés : dès la 2e lettre, les plus achetés d'abord,
  avec leur magasin et leur rayon. Un appui ajoute l'article directement, avec son rangement. Voir § 7 pour la
  performance.
- **Cocher** : un appui sur l'article. Il passe en bas, barré, avec un appui pour le décocher. Les cochés restent
  jusqu'à **« Vider les cochés »**, avec « Annuler » quelques secondes dans le message qui suit.
- **Modifier** un article (nom, quantité, magasin, rayon) : un appui sur son nom ouvre sa feuille, comme la feuille
  d'une tâche ; magasins et rayons y sont des puces (un appui chacun, pas de liste déroulante).
- **Retirer** un article sans l'acheter : la croix de sa ligne (choix du propriétaire, 6 décembre 2026). La ligne
  disparaît aussitôt, le message « « Lait » retiré de la liste. » propose « Annuler », qui le remet avec sa quantité,
  son magasin et son rayon. Aussi depuis sa feuille.
- Le nom de la personne qui a ajouté l'article s'affiche discrètement quand ce n'est pas soi.
- **Liste vide** : un état vide (`Ui::EmptyStateComponent`) qui invite à ajouter le premier article.

## 2. Où l'acheter : magasins et rayons

Tout ne s'achète pas au même endroit. Deux informations distinctes, toutes deux facultatives :

- **Le magasin** : où on l'achète. Le foyer crée les siens au fil de l'eau avec la puce **[+]** (un nom, Entrée) ;
  on les renomme et les supprime depuis un petit écran « Magasins ». Supprimer un magasin remet ses articles dans
  « N'importe où ».
- **Le rayon** : où on le trouve dans le magasin. Une liste courte proposée par l'app, dans l'ordre d'un parcours de
  supermarché : fruits et légumes, boulangerie, frais, boucherie et poisson, épicerie, boissons, surgelés, hygiène,
  entretien, bébé, animaux. Le foyer peut taper un autre rayon : il est alors proposé ensuite, après la liste de l'app.
  Pas de table pour les rayons : un texte, proposé depuis la liste de l'app et les rayons déjà utilisés par le foyer.
  On ne le demande jamais à l'ajout : un article sans rayon va dans « Sans rayon », et on le range quand on veut.

D'où vient le magasin d'un nouvel article, dans cet ordre :

1. la **puce choisie** (Supermarché) : on prépare les courses de ce magasin, elle l'emporte sur tout le reste ;
2. sinon le **magasin retenu** pour cet article (le dernier où il a été rangé) ;
3. sinon **« N'importe où »**.

Le rayon vient du rayon retenu pour cet article, sinon « Sans rayon ».

Affichage :

- **« Tout »** : regroupé par magasin (dans l'ordre des magasins), puis par rayon (dans l'ordre de la liste de l'app,
  les rayons du foyer ensuite, puis « Sans rayon »). Les articles sans magasin sont dans un dernier groupe
  **« N'importe où »**.
- **Un magasin** : ses articles **et** « N'importe où » (les piles se trouvent partout). La puce se choisit dans la
  page, sans la recharger (retour du propriétaire, 7 décembre 2026) : tous les magasins sont envoyés avec la page, la
  puce cache les autres et dit au champ où va l'article. La puce choisie est retenue sur le téléphone (un cookie, pas
  en base) : on la retrouve en rouvrant l'onglet, la page étant rendue avec elle, et le texte du champ (« Ajouter
  chez Supermarché… ») rappelle toujours où va l'article. Sans magasin encore, la puce de création dit « Nouveau
  magasin » en toutes lettres.
- **Mémoire** : pour chaque article, l'app retient le dernier magasin et le dernier rayon choisis. On ne range un
  article qu'une fois : taper « lait » ensuite le range seul. Si on le change (le dentifrice cette fois à la
  pharmacie), c'est ce dernier choix qui est retenu.

## 3. Règles

- **Pas de doublon** : ajouter un article déjà présent et non coché ne crée pas de deuxième ligne. La ligne existante
  est mise en évidence et, si une quantité a été saisie, elle remplace l'ancienne. Ajouter un article coché le
  décoche. Pas de message d'erreur : le résultat est celui qu'on voulait, l'article est dans la liste.
- **Comparaison des noms** : sans tenir compte des majuscules, des accents, des espaces en trop ni du pluriel
  (« Œufs » = « oeuf », « Choux » = « chou », « Gâteaux » = « gâteau »), par une règle d'orthographe simple, sans
  dictionnaire ni IA (6 décembre 2026). Le nom affiché est le dernier saisi.
- **Mots proches** (une lettre de trop, en moins, changée ou inversée, dans un mot de 4 lettres ou plus) : seulement
  *proposés* par l'autocomplétion, après les correspondances exactes (« yahourt » propose « Yaourt »), jamais
  fusionnés d'office : « pain » et « bain » restent deux articles.
- **Ordre** : à l'intérieur d'un rayon, par ordre d'ajout. Pas de glisser-déposer pour l'instant.
- **Vider les cochés** supprime les articles cochés et compte un achat de plus pour chacun dans le catalogue du foyer,
  ce qui classe l'autocomplétion. Pas d'historique des courses : personne ne le relira.

### Langue

L'app n'existe qu'en français, et trois règles de la liste sont propres au français (remarque du propriétaire,
6 décembre 2026) :

- les **unités** reconnues dans une quantité (« g », « paquets », « bouteilles »…) : `Shopping::Entry::UNITS`, la
  seule liste, envoyée avec la page à l'autocomplétion ;
- le petit mot entre la quantité et le nom (« 500 g **de** riz », « 1 l **d'**eau ») : `Shopping::Entry` et
  `shopping_search.js` ;
- la **règle du pluriel** (« avocats » = « avocat ») : `Shopping::NameKey` et sa copie JavaScript
  (`shopping_name_key.js`, vérifiées sur les mêmes exemples).

Le jour où l'app parle une autre langue, ces règles devront dépendre de la langue du foyer (une règle par langue,
choisie par une colonne `locale` du foyer) : sinon « 2 bottles of milk » reste un nom, et « glasses » et « glass »
deux articles. Les clés déjà en base seraient alors à recalculer, comme l'a fait la migration `MergeShoppingPlurals`.
Les mots proches (une lettre d'écart) ne dépendent d'aucune langue.

## 4. Qui voit la liste

| Rôle | Liste de courses |
|---|---|
| Gestionnaire, membre | Tout : voir, ajouter, cocher, modifier, supprimer, gérer les magasins |
| Invité | Rien par défaut. La case **« Liste de courses »** de son accès : tout sauf les magasins |

Comme ses autres accès, la case ne vaut que pendant la période de l’invité. Elle est distincte de « Tout »
(`guest_full_access`) : « Tout » ouvre les tâches de tous les sujets, la liste de courses est d'une autre nature (le
pet-sitter n'a pas à la voir, la grand-mère qui garde les enfants peut-être).

Pundit : `ShoppingItemPolicy` et `StorePolicy`, `policy_scope` pour les lectures, `authorize` sur chaque action.

## 5. Modèle de données

```
Store                       ShoppingItem                    ShoppingProduct (catalogue du foyer)
- household_id              - household_id                  - household_id
- name                      - name                          - key (nom normalisé, unique par foyer)
- position                  - quantity (texte, facultatif)  - name (dernier nom saisi)
                            - store_id (facultatif)         - store_id (dernier choisi, facultatif)
                            - aisle (texte, facultatif)     - aisle (dernier choisi, facultatif)
                            - key (nom normalisé)           - purchases_count
                            - added_by_id (User)            - last_added_at
                            - checked_at, checked_by_id
```

- `HouseholdMember#guest_shopping_access` (booléen, `false` par défaut) pour la case de l'invité.
- Index unique sur `shopping_items (household_id, key)` : un article n'est qu'une fois dans la liste (§ 3).
- `ShoppingProduct` est rempli automatiquement à chaque ajout et à chaque changement de magasin ou de rayon ; il n'a
  pas d'écran. `store_id` y passe à `null` quand le magasin est supprimé.
- Pas de modèle `ShoppingList` : une seule liste par foyer, c'est l'ensemble de ses `ShoppingItem`.
- Supprimer le foyer supprime tout ; supprimer un compte (`added_by`, `checked_by`) met ces colonnes à `null`.

Services (`app/services/shopping/`) : `Shopping::AddItem` (doublons, catalogue, magasin et rayon retenus),
`Shopping::CheckItem` / `UncheckItem`, `Shopping::UpdateItem`, `Shopping::ClearChecked`. Chacun diffuse le
rafraîchissement (§ 6). La normalisation des noms vit dans le domaine pur (`app/domain/shopping/name_key.rb`).

## 6. Temps réel

- La page s'abonne au foyer : `turbo_stream_from household, :shopping`. Le flux dit seulement « rafraîchis » :
  la page redemande ensuite la liste, avec les droits de celui qui la regarde.
- Chaque service appelle explicitement `Shopping::RefreshList` (`broadcast_refresh_to(household, :shopping)`, en
  direct, une fois le changement enregistré, jamais en cas d'échec) : pas de `broadcasts_refreshes` dans le modèle
  (pas de callback à effet de bord, `docs/architecture.md`). Solid Cable est déjà en place.
- **Envoi en arrière-plan** (`background_submit_controller.js`) : Turbo annule un envoi de formulaire dès que le
  suivant part. Les gestes partent donc un par un, dans l'ordre, sans attendre la réponse pour le suivant (environ
  1 s par le tunnel), et chacun attend 15 s au plus.
- **Ajouts en rafale** : à Entrée, le champ se vide et garde le focus (le clavier reste ouvert) ; l'article apparaît
  aussitôt, estompé, en fin de liste, puis confirmé.
- **Case cochée aussitôt**, avant la réponse ; un second appui annule le premier.
- **Rafraîchissement** : le contrôleur redemande la page et la morphe lui-même, sans visite Turbo (une visite
  rechargerait toute la page hors réseau, couperait une navigation de l'utilisateur, ou serait ignorée pendant une
  autre). Le champ, le texte en cours de saisie et la position dans la liste sont conservés. Celui diffusé par un
  autre membre attend que les gestes en cours soient envoyés (il défairait des coches pas encore parties), puis un
  seul rafraîchissement a lieu.
- **Échec** (pas de réseau, ou refus du serveur, session expirée comprise) : ce qui avait été affiché d'avance est
  défait (la case revient, le texte retourne dans le champ s'il est vide), un message dit lequel des deux, et nomme
  les articles non ajoutés jusqu'à ce qu'ils le soient. La page n'est jamais rechargée.
- « Vider les cochés » attend que les coches faites avant lui soient envoyées. De retour à l'écran (téléphone en
  veille), la liste est redemandée : les changements diffusés pendant la veille ne sont pas rejoués.
- Pas de mode hors ligne complet (voir § 9).
- L'app Android rafraîchit la liste en revenant sur l'onglet, comme les autres pages.

## 7. Autocomplétion sans requête

Pas d'appel au serveur à chaque lettre : le catalogue du foyer est **envoyé avec la page**, puis filtré en
JavaScript, dans le téléphone.

- **Chargement** : une seule requête au rendu de la page, sur `shopping_products` du foyer (index
  `household_id, last_added_at`), limitée aux 1 000 plus récents. Elle est sérialisée en JSON dans la page
  (`<script type="application/json">`) : nom, clé, magasin, rayon, nombre d'achats. Quelques centaines d'articles
  pour un foyer, soit quelques dizaines de Ko, compressés par Thruster.
- **Filtrage** (contrôleur Stimulus `shopping-autocomplete`) : à partir de la 2e lettre, sur le début d'un mot du nom
  normalisé (« lar » trouve « lardons » et « pâtes au lard »), classé par nombre d'achats puis par nom, 5 résultats
  au plus. Les articles déjà dans la liste et non cochés sont signalés (« déjà dans la liste »). Instantané, et
  fonctionne même quand le réseau est mauvais.
- **Fraîcheur** : chaque rafraîchissement de la page (§ 6) renvoie le catalogue : un article ajouté par un autre
  membre est proposé aussitôt.
- **Même clé des deux côtés** : la normalisation existe en Ruby (`Shopping::NameKey`) et en JavaScript. Un seul
  fichier d'exemples (`spec/fixtures/files/shopping_name_keys.json`, « Œufs » → « oeufs »…) est vérifié par RSpec et
  par Vitest, pour qu'elles ne divergent jamais.
- **Si le catalogue grossit un jour** au-delà de la limite, les articles les plus anciens ne sont plus proposés : il
  suffit de les retaper. Pas d'endpoint de recherche tant que ce n'est pas un vrai problème.

## 8. Lien avec les tâches

Sur la feuille d'une tâche (par exemple « Sel du lave-vaisselle », quand il le faut), une puce **« Ajouter aux
courses »**, sous « Fait » (2026-12-13 : plus de bloc à part, la plupart des tâches n'ont besoin de rien), ajoute le nom saisi (par défaut le nom de la tâche, modifiable) avec les règles du § 3. C'est ce qui
distingue la liste d'Easy Home d'une application de courses à part. Rien n'est stocké sur la tâche.

## 9. Hors de cette série

- Plusieurs listes (bricolage, cadeaux).
- Mode hors ligne complet (service worker, file d'attente) : difficile dans la webview Hotwire Native, à reconsidérer
  si le réseau du magasin pose vraiment problème.
- Notifications (« Léa a ajouté 3 articles ») : refusées, trop de bruit.
- Glisser-déposer, photos d'un article, prix, classement par IA.
- Ajout à la voix ou depuis un widget Android.

## 10. Tests

- **Parcours critique** ajouté à `docs/tests.md` : deux membres, deux sessions Capybara (`using_session`). L'un ajoute
  un article, l'autre le voit apparaître sans recharger, le coche ; le premier le voit coché ; « Vider les cochés »
  le retire chez les deux.
- System specs des deux façons de remplir (§ 1) : choisir Supermarché puis ajouter trois articles d'affilée au clavier,
  sans autre geste, et les retrouver chez Supermarché ; ajouter un article depuis « Tout », le retrouver dans
  « N'importe où », le ranger d'un appui ; l'ajouter de nouveau plus tard et le retrouver rangé seul.
- System spec de l'autocomplétion : choisir une proposition ajoute l'article avec son magasin et son rayon, sans
  requête pendant la frappe.
- Unitaires : normalisation des noms et lecture de la quantité (« 3 avocats », « lait x2 »), `Shopping::AddItem`
  (ordre puce, magasin retenu, « N'importe où » ; doublon, décochage, catalogue), `ClearChecked` (compteur
  d'achats), policies (membre, invité avec et sans la case, invité hors période).
- Vitest : la case cochée (optimiste, retour en cas d'échec), les ajouts en rafale, le filtrage de l'autocomplétion,
  la normalisation (fichier d'exemples partagé avec RSpec).

## 11. Découpage en PR

1. **Cette conception**, puis `docs/domaine.md` et `docs/produit.md` mis à jour.
2. **Liste de base** : onglet « Courses » (web et Android, `MainTabs.kt`, nouvelle version de l'app à installer),
   ajouter, cocher, décocher, modifier, supprimer, vider les cochés ; doublons ; policies.
3. **Temps réel** entre membres, case optimiste, spec à deux sessions.
4. **Magasins et rayons** : puces des magasins (filtre et magasin des ajouts), écran des magasins, groupes, rangement
   d'un appui après l'ajout.
5. **Catalogue du foyer** : mémoire du magasin et du rayon, autocomplétion chargée avec la page.
6. **Invités** (case « Liste de courses ») et **« Ajouter aux courses »** depuis une tâche.

Pas d'ADR prévu : aucune gem, aucun choix structurant nouveau (Turbo et Solid Cable sont déjà là). Si le hors ligne
revient un jour, il en faudra un.
