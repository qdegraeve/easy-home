# Liste de courses

> **Statut : proposée, à valider par le propriétaire.** Ses choix (3 décembre 2026) : une seule liste par foyer, pas
> d'accès des invités par défaut (option dans leur accès), tout ne s'achète pas au même endroit, pas de notification.
> Onglet « Courses » proposé, à confirmer.

Objectif : une liste partagée par le foyer, où chacun ajoute ce qui manque au moment où il y pense, et que celui qui
fait les courses coche au fil du magasin, les autres voyant la liste bouger **en direct**. Elle prolonge la promesse
d'Easy Home (`docs/produit.md`) : ce que sait un membre du foyer, les autres le savent aussi.

Principe repris des conceptions précédentes : **un champ, un objet ou un écran n'existe que si l'app s'en sert ou si
l'utilisateur va le relire.**

## 1. Ce que voit l'utilisateur

Un 4e onglet **« Courses »**, à côté de Tâches, Agenda et Maison : on ouvre la liste souvent, vite, d'une main, il ne
faut pas qu'elle soit cachée dans Maison.

```
┌──────────────────────────────────────────┐
│ Courses                                   │
│ ┌──────────────────────────────┐ [ + ]   │
│ │ Ajouter un article…           │         │
│ └──────────────────────────────┘         │
│ Souvent acheté : (lait) (pain) (œufs)     │
│                                           │
│ [Tout] [Leclerc] [Pharmacie] [Jardinerie] │
│                                           │
│ LECLERC                                   │
│  Frais                                    │
│   ○ Lait · 2 L                     Léa    │
│   ○ Beurre                                │
│  Entretien                                │
│   ○ Sel lave-vaisselle                    │
│ PHARMACIE                                 │
│   ○ Dentifrice                            │
│ N'IMPORTE OÙ                              │
│   ○ Piles AA                              │
│                                           │
│ ✓ Pain (barré)                            │
│ [ Vider les cochés ]                      │
└──────────────────────────────────────────┘
```

- **Ajout rapide** : un champ toujours en haut. On tape « lait », Entrée : l'article est ajouté, le champ reste prêt
  pour le suivant. Une quantité libre est possible (« 2 L », « 3 », « un gros »), facultative.
- **Autocomplétion** depuis les articles que le foyer a déjà saisis, et une rangée **« Souvent acheté »** (les plus
  achetés qui ne sont pas déjà dans la liste) qui ajoute en un appui.
- **Cocher** : un appui sur l'article. Il passe en bas, barré, avec un appui pour le décocher. Les cochés restent
  jusqu'à **« Vider les cochés »**, avec « Annuler » quelques secondes dans le message qui suit.
- **Modifier** un article (nom, quantité, magasin, rayon) : un appui long ou un bouton discret ouvre sa feuille, comme
  la feuille d'une tâche. On y supprime aussi l'article.
- Le nom de la personne qui a ajouté l'article s'affiche discrètement quand ce n'est pas soi.
- **Liste vide** : un état vide (`EmptyStateComponent`) qui invite à ajouter le premier article.

## 2. Où l'acheter : magasins et rayons

Tout ne s'achète pas au même endroit. Deux informations distinctes, toutes deux facultatives :

- **Le magasin** : où on l'achète. Le foyer crée les siens au fil de l'eau (« Leclerc », « Pharmacie »,
  « Jardinerie »), depuis la feuille d'un article (« Nouveau magasin… ») ; on les renomme et les supprime depuis un
  petit écran « Magasins » accessible depuis la liste. Supprimer un magasin remet ses articles dans « N'importe où ».
- **Le rayon** : où on le trouve dans le magasin. Une liste courte proposée par l'app, dans l'ordre d'un parcours de
  supermarché : fruits et légumes, boulangerie, frais, boucherie et poisson, épicerie, boissons, surgelés, hygiène,
  entretien, bébé, animaux. Le foyer peut taper un autre rayon : il est alors proposé ensuite, après la liste de l'app.
  Pas de table pour les rayons : un texte, proposé depuis la liste de l'app et les rayons déjà utilisés par le foyer.

Affichage :

- **Par défaut (« Tout »)** : regroupé par magasin (dans l'ordre des magasins), puis par rayon (dans l'ordre de la
  liste de l'app, les rayons du foyer ensuite, puis « Sans rayon »). Les articles sans magasin sont dans un dernier
  groupe **« N'importe où »**.
- **Au magasin** : une puce par magasin filtre la liste sur ce magasin **et** « N'importe où » (les piles se trouvent
  partout). Le filtre choisi est retenu sur le téléphone (pas en base) : on le retrouve en rouvrant l'onglet.
- **Mémoire** : pour chaque article, l'app retient le dernier magasin et le dernier rayon choisis. On ne classe un
  article qu'une fois : taper « lait » ensuite le range seul. Si on le change (le dentifrice cette fois à la
  pharmacie), c'est ce dernier choix qui est retenu.

## 3. Règles

- **Pas de doublon** : ajouter un article déjà présent et non coché ne crée pas de deuxième ligne. La ligne existante
  est mise en évidence et, si une quantité a été saisie, elle remplace l'ancienne. Ajouter un article coché le
  décoche.
- **Comparaison des noms** : sans tenir compte des majuscules, des accents ni des espaces en trop
  (« Œufs » = « oeufs »).
  Le nom affiché est le dernier saisi.
- **Ordre** : à l'intérieur d'un rayon, par ordre d'ajout. Pas de glisser-déposer pour l'instant.
- **Vider les cochés** supprime les articles cochés et compte un achat de plus pour chacun dans le catalogue du foyer,
  ce qui nourrit « Souvent acheté ». Pas d'historique des courses : personne ne le relira.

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

- La page s'abonne au foyer : `turbo_stream_from household, :shopping`.
- Chaque service appelle explicitement `broadcast_refresh_later_to(household, :shopping)` : pas de
  `broadcasts_refreshes` dans le modèle (pas de callback à effet de bord, `docs/architecture.md`). Solid Cable est
  déjà en place.
- Rafraîchissement par **morphing** Turbo (`turbo_refreshes_with method: :morph, scroll: :preserve`) : le champ
  d'ajout, le texte en cours de saisie et la position dans la liste sont conservés.
- **Réactivité au magasin**, où le réseau est souvent faible : un contrôleur Stimulus coche la case tout de suite,
  puis le serveur confirme. En cas d'échec, la case revient et un message le dit. Testé avec Vitest.
- Pas de mode hors ligne complet (voir § 8).
- L'app Android rafraîchit la liste en revenant sur l'onglet, comme les autres pages.

## 7. Lien avec les tâches

Sur la feuille d'une tâche (par exemple « Sel du lave-vaisselle », quand il le faut), un bouton **« Ajouter aux
courses »** ajoute le nom saisi (par défaut le nom de la tâche, modifiable) avec les règles du § 3. C'est ce qui
distingue la liste d'Easy Home d'une application de courses à part. Rien n'est stocké sur la tâche.

## 8. Hors de cette série

- Plusieurs listes (bricolage, cadeaux).
- Mode hors ligne complet (service worker, file d'attente) : difficile dans la webview Hotwire Native, à reconsidérer
  si le réseau du magasin pose vraiment problème.
- Notifications (« Léa a ajouté 3 articles ») : refusées, trop de bruit.
- Glisser-déposer, photos d'un article, prix, classement par IA.
- Ajout à la voix ou depuis un widget Android.

## 9. Tests

- **Parcours critique** ajouté à `docs/tests.md` : deux membres, deux sessions Capybara (`using_session`). L'un ajoute
  un article, l'autre le voit apparaître sans recharger, le coche ; le premier le voit coché ; « Vider les cochés »
  le retire chez les deux.
- System spec : ajouter avec magasin et rayon, filtrer par magasin (les « N'importe où » restent), retrouver le
  classement en ajoutant de nouveau l'article.
- Unitaires : normalisation des noms, `Shopping::AddItem` (doublon, décochage, catalogue), `ClearChecked` (compteur
  d'achats), policies (membre, invité avec et sans la case, invité hors période).
- Vitest : le contrôleur Stimulus de la case cochée (optimiste, retour en cas d'échec).

## 10. Découpage en PR

1. **Cette conception**, puis `docs/domaine.md` et `docs/produit.md` mis à jour.
2. **Liste de base** : onglet « Courses » (web et Android, `MainTabs.kt`, nouvelle version de l'app à installer),
   ajouter, cocher, décocher, modifier, supprimer, vider les cochés ; doublons ; policies.
3. **Temps réel** entre membres, case optimiste, spec à deux sessions.
4. **Magasins et rayons** : écran des magasins, groupes, filtre au magasin.
5. **Catalogue du foyer** : mémoire du magasin et du rayon, autocomplétion, « Souvent acheté ».
6. **Invités** (case « Liste de courses ») et **« Ajouter aux courses »** depuis une tâche.

Pas d'ADR prévu : aucune gem, aucun choix structurant nouveau (Turbo et Solid Cable sont déjà là). Si le hors ligne
revient un jour, il en faudra un.
