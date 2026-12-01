# 0021. « Fait » depuis la notification : jeton signé par notification, messages de données seules

- Statut : proposée
- Date : 2026-12-01

## Contexte

Les rappels (ADR 0017) arrivent par Firebase (ADR 0012). Les marquer comme faits demande d'ouvrir l'app, d'attendre la
page et de trouver le bouton. On veut un bouton « Fait » dans la notification, utilisable app fermée. Il faut alors :
identifier la personne sans session, afficher un bouton (Firebase ne sait afficher que titre et texte), et éviter que
deux membres fassent la même tâche.

## Décision

- **Jeton signé dans la notification** : `[occurrence_id, user_id]`, `MessageVerifier` de Rails, but
  `push_completion`, valable 2 jours. Une notification par compte. `POST /api/v1/push_completions` l'échange contre
  la tâche faite, après avoir revérifié le droit (`TaskOccurrencePolicy#complete?`) et que l'occurrence est ouverte.
- **Messages de données seules** pour toutes les notifications : l'app construit la notification, avec ses boutons.
- **Retrait sur les autres téléphones** : quand une occurrence est faite (notification, app), un message `dismiss`
  part vers les téléphones qui ont reçu son rappel.
- **Mise à jour obligatoire** de l'app avant le déploiement : pas de double format.

## Alternatives écartées

- **Jeton d'API par téléphone** (stockage sécurisé, rotation, révocation à la déconnexion) : plus général, mais plus de
  code et un secret durable sur le téléphone, pour un seul usage aujourd'hui. À reprendre si l'API s'étend.
- **Cookie de session de la WebView** envoyé par l'app : demande de désactiver la protection CSRF sur une action
  authentifiée par cookie.
- **Double format selon la version de l'app** : du code de transition pour deux ou trois téléphones.

## Conséquences

- Le jeton transite par Firebase et reste dans la notification jusqu'à son expiration : qui l'intercepte peut faire
  cette tâche-là, au nom de ce compte, pendant 2 jours au plus. Rien d'autre.
- Une app non mise à jour n'affiche plus aucune notification.
- Une notification par compte au lieu d'une par foyer : quelques envois de plus, sans effet à cette échelle.
- La même API servira à l'app iOS.
