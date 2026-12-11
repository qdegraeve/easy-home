# Commentaires

> **Statut : validée par le propriétaire le 7 décembre 2026.** Décisions : ADR 0026.

Retour d'usage : « Ajouter des commentaires dans les éléments, ou depuis une tâche (mais qui est reporté dans la
section commentaires de l'élément). » On note ce qu'on observe (« les feuilles du bas jaunissent », « bruit bizarre
au démarrage de la pompe ») là où on le voit, et chacun du foyer le retrouve sur l'élément.

## 1. Où

| Écrit depuis | Appartient à | Visible dans |
|---|---|---|
| La fiche d'une plante ou d'un équipement | l'élément | sa section Commentaires |
| La feuille d'une tâche d'une plante ou d'un équipement | l'élément, en mentionnant la tâche | la section de l'élément (« via Tailler ») et celle de la tâche |
| La feuille d'une tâche de la maison (poubelles) | la tâche | la section de la tâche |

- **Fiche d'une plante ou d'un équipement** : la section Commentaires ouvre l'onglet **Historique**, au-dessus du
  journal. Le téléphone garde trois onglets (un quatrième, « Commentaires », ne tient pas en 390 px) ; un commentaire
  est un fait daté, comme les lignes du journal.
  Depuis les affiches (ADR 0027), les commentaires ont leur propre onglet, **Échanges**, partout.
- **Feuille de la tâche** (modale dans l'app) : une section Commentaires sous le Comment faire, avant les passages.
- **Fil chronologique, le plus récent en haut**, sous le formulaire : comme le journal et l'historique, on lit d'abord
  ce qui vient de se passer, et le formulaire reste à portée du pouce sans faire défiler tout le fil.

## 2. Un commentaire

```
┌──────────────────────────────────────────┐
│ [Écris un commentaire…                 ] │
│ [📷 Ajouter une photo]       [ Publier ] │
├──────────────────────────────────────────┤
│ (L) Léa · il y a 2 h · via Tailler       │
│     Les feuilles du bas jaunissent.      │
│     [vignette]          Modifier Suppr.  │
└──────────────────────────────────────────┘
```

- Un texte (2 000 caractères au plus), son auteur (pastille de couleur et prénom ; « Un ancien membre » après la
  suppression de son compte), sa date relative (la date exacte au survol), et une **photo facultative**.
- La photo devient aussi une **photo de l'élément** (onglet Photos), ou de la tâche de la maison : la vignette du
  commentaire mène à sa page. Supprimer le commentaire garde la photo ; supprimer la photo garde le commentaire.
- Ajout sans quitter la page : la page se rafraîchit en place (morph, défilement gardé), le toast confirme. Un texte
  refusé (photo illisible) revient dans une page avec le texte saisi et l'erreur.
- Modifier : le texte seulement, en place (Turbo Frame). Pas de notification.

## 3. Droits (Pundit, `CommentPolicy`)

| | Lire | Écrire | Modifier | Supprimer |
|---|---|---|---|---|
| Gestionnaire | tout le foyer | oui | les siens | tous ceux du foyer |
| Membre | tout le foyer | oui | les siens | les siens |
| Invité, pendant sa période | ce qui lui est ouvert | oui | les siens | les siens |
| Invité en lecture seule | ce qui lui est ouvert | non | non | non |
| Autre foyer, invité hors période | non | non | non | non |

Pas de nouveau commentaire sur une plante archivée ou une tâche arrêtée (comme les photos) ; ceux qui existent restent
visibles, modifiables et supprimables.

## 4. Modèle

```
Comment
  household (lecture seule)        # droits et listes passent par lui
  author (User, optionnel)         # nul après la suppression du compte (« Un ancien membre »)
  subject (Plant, Equipment, Task) # l'élément, ou la tâche de la maison
  task (optionnel)                 # la tâche d'où il a été écrit : sa section liste ses commentaires
  photo (optionnelle)              # une Photo du même sujet ; supprimée -> null
  body (2 000 caractères au plus)
```

- Écrit depuis une tâche, `task` est toujours rempli (pour une tâche de la maison, `task` = `subject`) : la section
  d'une tâche est `where(task:)`, celle d'un élément `where(subject:)`.
- Supprimer l'élément ou la tâche de la maison supprime ses commentaires ; supprimer une tâche d'élément garde ses
  commentaires sur l'élément, sans la mention « via ».
- `Comments::Add` crée la photo (`Photos::Add`) et le commentaire dans une transaction.
