# 0026. Commentaires sur les éléments et les tâches

- Statut : acceptée
- Date : 2026-12-07

## Contexte

Le foyer veut noter ce qu'il observe sur une plante ou un équipement, y compris au moment de faire une tâche (« en
taillant, j'ai vu des cochenilles »), et le retrouver sur l'élément. Conception : `docs/conception/commentaires.md`.

## Décision

- Une table `comments` : foyer, auteur, **sujet polymorphe** (plante, équipement, ou tâche de la maison), **tâche
  d'origine** facultative, photo facultative, texte. Un commentaire écrit depuis la tâche d'un élément appartient à
  l'élément et mentionne la tâche : il apparaît dans les deux sections sans être copié.
- La photo jointe est une `Photo` du même sujet (ADR 0011, 0016) : un seul suivi photo, le commentaire la référence.
- Droits par `CommentPolicy` : écrire demande de voir le sujet et de pouvoir faire les tâches du foyer
  (`HouseholdPolicy#do_tasks?` : tout le monde sauf l'invité en lecture seule, ADR 0024). Chacun modifie et supprime
  les siens, un gestionnaire supprime tous ceux du foyer.
- L'auteur supprimé devient nul (`on_delete: :nullify`), comme le journal et les questions à l'IA (ADR 0019).
- Fil le plus récent en haut, dans l'onglet Historique des fiches et dans la feuille de la tâche.

## Alternatives écartées

- **Une table de commentaires par sujet**, ou un commentaire copié sur la tâche et sur l'élément : deux vérités à
  garder d'accord, pour une seule information.
- **Commentaires sur les échéances** (`TaskOccurrence`, la note d'un « Fait ») : le besoin est de parler de l'élément,
  pas d'un passage ; la note d'un passage reste possible plus tard.
- **Un onglet Commentaires** sur la fiche : quatre onglets ne tiennent pas sur un téléphone.
- **Notification à chaque commentaire** : bruit pour un foyer ; à reconsidérer si un invité doit être prévenu.
- **Pièce jointe propre au commentaire** (Active Storage sur `Comment`) : la photo n'apparaîtrait pas dans le suivi
  photo de l'élément, et le traitement des images (normalisation, sans EXIF) serait dupliqué.

## Conséquences

- Les invités actifs écrivent sur ce qui leur est ouvert, et leur photo rejoint le suivi photo de l'élément, qu'ils ne
  peuvent pas supprimer eux-mêmes (la photo reste gérée par les membres).
- Les fiches de l'équipement et de la tâche se rafraîchissent par morph, comme la fiche plante.
- Supprimer une tâche d'élément garde ses commentaires sur l'élément.
