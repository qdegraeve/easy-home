# 0033. Le fuseau du foyer, et une échéance qui est une date

- Statut : acceptée
- Date : 2026-12-17

## Contexte

L'app doit pouvoir servir de n'importe où. Or tout était calé sur le fuseau de l'application, `Indian/Reunion` :
« aujourd'hui », les retards, les oublis, l'heure des rappels et du résumé du matin, le relevé de la pluie. La colonne
`households.time_zone` existait, mais ne servait qu'à la météo. Les ADR 0012, 0015 et 0017 l'avaient noté : un foyer
dans un autre fuseau demanderait de calculer avec `households.time_zone`.

Le jour d'échéance était de plus stocké comme un instant, `task_occurrences.due_at` = minuit à La Réunion. Relu dans
un autre fuseau, cet instant tombe la veille : le jour dépendait du fuseau dans lequel la ligne avait été écrite.

## Décision

- **Le fuseau est celui du foyer** (`households.time_zone`), pas celui de la personne. Une poubelle se sort à l'heure
  de la maison, même quand on est en voyage. Le fuseau de l'application ne sert plus que par défaut, hors foyer.
- **L'échéance est une date** : `task_occurrences.due_on` (`date`) remplace `due_at`. Les dates existantes, toutes
  écrites à minuit `Indian/Reunion` quel que soit le foyer, ont été relues dans ce fuseau
  (`BackfillDueOnOfTaskOccurrences`).
- **Le moteur de récurrence ne connaît aucun fuseau** : `next_due_on(last_completed_on:, last_due_on:, not_before:)`
  prend et rend des `Date`. L'appelant convertit l'instant d'une réalisation en jour, dans le fuseau du foyer.
- **Les rappels se calculent en SQL dans le fuseau du foyer** (`RemindersDueQuery`) : le jour du foyer, puis
  `(due_on + minutes) AT TIME ZONE households.time_zone`. L'heure d'été est donc prise en compte : 19 h reste 19 h.
- Restent des instants : `completed_at`, `last_reminded_at`, stockés en UTC et lus dans le fuseau du foyer.

## Alternatives écartées

- **Le fuseau de la personne** : la même tâche du foyer serait « aujourd'hui » pour l'un et « demain » pour l'autre,
  et les oublis dépendraient de qui regarde.
- **Garder `due_at` et réécrire les lignes quand le fuseau du foyer change** : moins de code touché, mais le piège
  reste (chaque nouvelle requête doit penser à la conversion) et un changement de fuseau réécrit tout l'historique.

## Conséquences

- Un foyer à Paris voit ses échéances, ses retards et ses rappels à l'heure de Paris, changement d'heure compris.
- Le fuseau du foyer doit être appliqué à chaque requête et à chaque job qui raisonne en jours (`Time.use_zone`).
- Une transformation de données avec sa spec ; la migration se défait (`due_at` revient, à minuit à La Réunion).
