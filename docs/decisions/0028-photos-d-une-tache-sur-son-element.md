# 0028. Les photos d'une tâche appartiennent à son élément

- Statut : acceptée
- Date : 2026-12-13

## Contexte

Retour d'usage : la feuille d'une tâche offre deux façons d'ajouter une photo, qui ne vont pas au même endroit. Une
photo ajoutée avec le Comment faire appartenait à la tâche (ADR 0016) : elle n'apparaissait pas dans les photos de la
plante ou de l'équipement. Une photo jointe à un commentaire appartient à l'élément (ADR 0026). On ne savait plus où
retrouver une photo.

## Décision

- Comme un commentaire, une photo prise depuis la feuille d'une tâche **nomme la tâche** (`photos.task_id`,
  facultatif) et **appartient à l'élément** : son sujet est la plante ou l'équipement de la tâche. Une tâche de la
  maison, sans élément, reste le sujet de ses photos (`task` = `subject`).
- Les photos d'une tâche (`Task#photos`) sont celles qui la nomment : affichées avec son Comment faire. Elles sont
  aussi dans l'onglet Photos de l'élément.
- La photo jointe à un commentaire est une remarque, pas une façon de faire : elle ne nomme pas la tâche et
  n'apparaît pas avec le Comment faire, seulement dans le commentaire et les photos de l'élément.
- Les droits d'une photo qui nomme une tâche passent par la tâche (`PhotoPolicy`) : un arrosage, réglé depuis la
  plante, ne prend toujours pas de photo.
- Supprimer une tâche d'élément garde ses photos sur l'élément (`on_delete: :nullify`) ; supprimer une tâche de la
  maison supprime ses photos.
- Les photos existantes des tâches d'élément passent sur leur élément (migration de données).

## Alternatives écartées

- **Une photo liée à plusieurs sujets** (table de liaison) : plusieurs propriétaires pour une seule photo, des droits
  à croiser, pour un besoin qu'un sujet et une tâche facultative couvrent.
- **Afficher dans le Comment faire les photos des commentaires de la tâche** : on y mêlerait observations datées et
  photos de référence.

## Conséquences

- L'onglet Photos d'une plante montre aussi les photos de ses tâches ; elles peuvent servir à une analyse et de photo
  de couverture.
- `Photo#subject` ne vaut `Task` que pour une tâche de la maison.
