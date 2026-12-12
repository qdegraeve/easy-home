# Les affiches : architecture en composants

- Statut : **validée** le 11 décembre 2026 (ADR 0027).
- Maquette : [`docs/maquettes/v4/`](../maquettes/v4/README.md), règles visuelles dans
  [`systeme.md`](../maquettes/v4/systeme.md).

But : poser le nouveau design une seule fois, et que tout écran, présent ou futur, le reprenne sans le réécrire.

## Ce qui bloque aujourd'hui

- Il y a une dizaine de composants (ligne de tâche, commentaire...), mais presque pas de briques de base.
- Le style des boutons, des puces et des champs vit dans onze méthodes `*_class` des helpers. Chaque vue réécrit donc le
  HTML autour : rien ne garantit deux boutons identiques, ni la taille tactile, ni le nom lu par un lecteur d'écran.
- Changer de design revient à toucher une soixantaine de fichiers.

## ViewComponent ou partial

| | Choix |
|---|---|
| Brique d'interface réutilisée, ou qui a des variantes | **ViewComponent** |
| Bloc qui en contient d'autres | **ViewComponent avec des slots** |
| Mise en page propre à une seule page | **Partial** |
| Réponse Turbo Stream | Le composant lui-même, rendu par le stream |
| Champ de formulaire | Le champ Rails ordinaire : son apparence est posée une fois dans la feuille de style, sans classe à écrire |

ViewComponent est déjà dans l'app. Par rapport à un partial, il exige ses arguments, garde les conditions en Ruby et se
teste seul en quelques millisecondes. Un partial reste plus simple pour ce qui ne sert qu'une fois.

## Trois étages

Un étage ne connaît que ceux du dessous.

```
Pages et partials      today/index, plants/show...           assemblent
  └─ Composants métier TaskRowComponent, PlantSheetComponent  connaissent les modèles
       └─ Ui::         RowComponent, SheetComponent...        ne connaissent que l'apparence
            └─ jetons  encres, papier, tailles                CSS
```

**La règle qui tient tout : les classes d'apparence ne s'écrivent que dans `Ui::`.** Une page place les blocs (grille,
espace) et c'est tout. Une spec la fait respecter (voir plus bas).

### Étage `Ui::`

| Composant | Contient | Variantes |
|---|---|---|
| `IconButtonComponent` | une icône, un libellé obligatoire | nue, sur photo, dans le bandeau |
| `ButtonComponent` | texte | pleine, contour, danger |
| `ChipComponent` | un choix à toucher (magasin, vue) | choisi ou non |
| `TagComponent` | une étiquette, qui ne se touche pas | encre, retard, probable, fait |
| `DrawingComponent` | un dessin, trouvé d'après un texte | encre de son parent |
| `TileComponent` | dessin ou photo | encre |
| `RowComponent` | slots `tile`, `title`, `detail`, `actions` | faite, en retard |
| `GroupComponent` | titre et lignes | |
| `BannerComponent` | titre, slot `actions` | encre, collant sur téléphone |
| `PosterComponent` | slots `art`, `action`, `tools` | grande, petite, haut de fiche |
| `SheetComponent` | la partie de la fiche sous l'onglet ouvert, en blocs | une colonne, ou deux s'il y a la place |
| `BlockComponent` | un sujet d'une fiche, encadré, son titre sur une bande d'encre | avec ou sans titre |
| `PanelComponent` | contenu, croix collante | côté, plein écran |
| `EmptyStateComponent`, `NoteComponent`, `ToastComponent`, `ConfirmComponent` | texte, action | |

`IconButtonComponent` refuse de s'afficher sans libellé : l'icône seule reste lisible par un lecteur d'écran.

### Étage métier

Chacun est court, car il remplit des slots.

| Composant | S'appuie sur |
|---|---|
| `TaskRowComponent`, `OnDemandTaskRowComponent`, `JournalEntryComponent` | `Ui::Row` |
| `ShoppingItemRowComponent`, `HouseholdInfoRowComponent`, `MemberRowComponent` | `Ui::Row` |
| `TodayPosterComponent`, `SectionPosterComponent` | `Ui::Poster` |
| `PlantSheetComponent`, `EquipmentSheetComponent`, `TaskSheetComponent` | `Ui::Sheet` |
| `PhotoViewerComponent` | `Ui::IconButton`, posés sur la photo |
| `CommentThreadComponent`, `PhotoGridComponent` | les mêmes partout |
| `AgendaDayComponent` | `Ui::Tag` |

## À quoi ça ressemble

Une brique, avec des emplacements :

```ruby
module Ui
  class RowComponent < ApplicationComponent
    renders_one :tile, "Ui::TileComponent"
    renders_many :actions

    def initialize(title:, detail: nil, href: nil)
      @title = title
      @detail = detail
      @href = href
    end
  end
end
```

Un composant métier, qui l'habille :

```erb
<%= render Ui::RowComponent.new(title: task.title, detail: rhythm, href: task_path(task)) do |row| %>
  <% row.with_tile(ink: :lilac, drawing: task.drawing) %>
  <% row.with_action { render Ui::IconButtonComponent.new(icon: :check, label: t(".done")) } %>
<% end %>
```

Une page, qui assemble :

```erb
<%= render Ui::GroupComponent.new(title: t(".late")) do %>
  <%= render TaskRowComponent.with_collection(@late_tasks) %>
<% end %>
```

## Quatre règles pour qu'un composant s'emboîte

1. **Il ne fixe pas ses marges extérieures.** C'est le parent qui espace ses enfants.
2. **Il s'adapte à la place qu'on lui donne, pas à l'écran** (`@container` de Tailwind 4). Une ligne de tâche est la même
   en pleine page et dans un volet étroit sur ordinateur. La maquette a montré le problème plusieurs fois.
3. **Sa couleur lui est donnée**, sous la forme d'une encre (`ink: :pink`). L'encre pose le fond, le texte et les deux
   couleurs du dessin. La nuit change la valeur des encres, jamais les composants.
4. **On lui passe ses données.** Ni requête, ni `Current`, ni droits à calculer : `can_complete: true` plutôt qu'un appel
   à la policy. `CommentComponent` et `JournalEntryComponent` sont à reprendre sur ce point.

Le comportement suit le même découpage : un composant interactif a son contrôleur Stimulus, posé sur sa racine.

## Les rubriques du mur

Une liste Ruby explicite remplace les quatre endroits où l'on inscrirait une rubrique (mur, colonne, menu « Ajouter »,
droits des invités) :

```ruby
Section.new(key: :kitchen, ink: :orange, poster: KitchenPosterComponent, size: :large)
```

Ajouter la cuisine revient à écrire cette ligne, une affiche (qui porte son lien) et ses pages. L'arrangement de chacun se garde en base ; une
rubrique inconnue de cet arrangement se range avant Réglages.

## Une chose, un geste

Retour du propriétaire : la galerie de photos n'était pas la même dans une plante et dans un équipement. La cause était
dans le code : deux contrôleurs et deux visionneuses. Il n'y en a plus qu'un (`PhotosController`, `app/views/photos`).

La règle : **une même chose s'ouvre, se parcourt et se ferme partout de la même façon.** Deux écrans qui montrent la même
chose partagent le composant, le contrôleur, l'adresse (`…/photos/:id`) et la spec.

| Chose | Partout pareil |
|---|---|
| Photo | Grille, toucher pour agrandir, glisser pour la suivante, mêmes icônes (couverture si elle existe, date, corbeille) |
| Ajouter une photo | Même bouton, même attente, même erreur |
| Fiche | Affiche en haut, crayon et corbeille au même endroit, bouton d'action, onglets dans le même ordre |
| Détail d'une fiche | Une analyse, sa discussion, ses propositions s'ouvrent par-dessus la fiche, qui reste derrière : un volet à droite sur ordinateur, une feuille qui monte sur un téléphone et dans l'app. Fermé (croix, Échap, clic à côté), la fiche se met à jour de ce qu'on y a fait. Une analyse ouverte depuis son adresse reste une page |
| Onglets | Même composant, l'adresse suit l'onglet, « retour » quitte la fiche et non l'onglet, l'encre de la fiche plus claire d'un onglet à l'autre (jamais celle d'une autre rubrique) |
| Commentaires | Même fil, crayon et corbeille sur les siens |
| Ligne | Toucher la ligne ouvre, l'action est à droite |
| Formulaire | Plein écran ou volet, « Annuler » à gauche, « Enregistrer » à droite, champ refusé encadré de rouge, message en haut |
| E-mail | Un seul layout (`layouts/mailer`) : le mur en bandeau en haut (logo) et en bas, le titre et le texte dans un cadre blanc. Un e-mail n'écrit que son contenu, son titre en `content_for(:mail_title)` |
| Supprimer | Confirmation si c'est définitif, sinon « Annuler » dans le message |
| Revenir | La croix ou « retour » ramène exactement d'où l'on vient, à la même hauteur |

Une exception demande une raison écrite ici. Aujourd'hui, une seule : une tâche et un équipement n'ont pas de photo de
couverture choisie, donc pas d'étoile.

**Preuve** : chaque chose partagée a un groupe d'exemples RSpec (`it_behaves_like "a photo gallery"`), joué pour chaque
sujet. Une plante qui gagne un geste sans l'équipement fait échouer la CI.

**Fluidité** : d'un écran à l'autre, l'affiche touchée grandit jusqu'à devenir la page pendant que les autres se rangent
dans la colonne, et la vignette touchée devient la photo de la fiche (View Transitions,
`app/javascript/lib/page_transitions.js`). D'une fiche à l'autre par la liste à côté, la liste reste en place,
défilée où elle était. Rien ne bouge quand la page se rafraîchit sur place. Coupées si l'appareil
demande moins de mouvement.

**Colonne** (retour du propriétaire) : des icônes seules, chacune dans son encre ; au survol ou au clavier, elle
s'étire pour montrer son nom. **Fiches** (retour du
propriétaire, « beaucoup d'infos assez mal délimitées ») : des onglets sur ordinateur aussi, et un bloc encadré par
sujet. **Courses** : chaque magasin est une affiche entière, de jour comme de nuit.

## Ce qui garde l'uniformité

- **Une galerie** : les previews de ViewComponent, déjà incluses, montrent chaque brique dans chaque variante, jour et
  nuit. Pas de gem en plus.
- **Une spec par brique** : variantes, slots, libellé obligatoire.
- **Une spec gardienne**, dans l'esprit de `bin/check-specs` : elle échoue si une vue écrit une couleur, un arrondi ou un
  bouton à la main, ou si un `*_class` de style revient dans les helpers.
- **Les parcours existants** (specs système) ne changent pas : ils prouvent que rien ne s'est perdu. Le tableau
  [`parite.md`](../maquettes/v4/parite.md) sert de liste à cocher.

## Ordre proposé

Une branche d'intégration `refonte/affiches`, pour que l'app ne soit jamais à moitié repeinte en production.

| PR | Contenu |
|---|---|
| 1 | Encres, police, dessins, `ApplicationComponent`, galerie, premières briques (bouton, icône, puce, vignette) |
| 2 | Ligne, groupe, bandeau, état vide, champs, couleurs posées sur toute l'app |
| 3 | Mur, colonne, liste des rubriques, nuit |
| 4 | Fiche, volet, affiche, commentaires, **une seule galerie de photos** pour tous les sujets |
| 5 | Aujourd'hui, tâches, historique |
| 6 | Agenda |
| 7 | Courses |
| 8 | Plantes |
| 9 | Équipements, maison, infos |
| 10 | Réglages, membres, écrans hors connexion |
| 11 | Android (plus de barre native, plus de « ⋮ »), spec gardienne, retrait de l'ancien style |

« Arranger le mur » vient après, seul. La cuisine aussi : ce sera le premier test de l'architecture.

Les PR 5 à 10 ne créent presque plus de style : si l'une d'elles en a besoin, c'est qu'il manque une brique.

## Écarté

- **Tout en partials** : arguments non vérifiés, conditions dans le HTML, pas de slots.
- **Un composant pour tout** : une mise en page qui ne sert qu'une fois devient plus longue à lire sans rien y gagner.
- **L'héritage entre composants** : `TaskRow` contient un `Row`, il n'en hérite pas. Une brique qui change ne casse pas
  ses descendants de façon cachée.
- **Des classes CSS partagées** (`.btn`, `@apply`) : elles uniformisent la couleur, mais ni le HTML, ni l'accessibilité.
