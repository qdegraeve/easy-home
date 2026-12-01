# « Fait » depuis la notification

> **Statut : validée par le propriétaire le 1er décembre 2026.** Ses choix (1er décembre 2026) : un jeton signé dans chaque
> notification, les notifications d'une tâche faite disparaissent des autres téléphones, mise à jour de l'app
> obligatoire. Décisions : ADR 0021.

Objectif : marquer un rappel comme fait d'un appui sur la notification, sans ouvrir l'app. C'est le geste le plus
fréquent (« la poubelle est sortie ») et, aujourd'hui, il demande d'ouvrir l'app, d'attendre la page (environ 1 s par
le tunnel) et de trouver le bouton.

## 1. Ce que voit l'utilisateur

```
┌──────────────────────────────────────────┐
│ 🔔 Easy Home · maintenant                 │
│ Sortir la poubelle jaune                  │
│ [ Fait ]                                  │
└──────────────────────────────────────────┘
```

- **Rappel d'une tâche** (et ses relances) : un bouton **« Fait »**. Un appui sur le reste de la notification ouvre la
  feuille de la tâche, comme aujourd'hui.
- Après « Fait » : la notification disparaît. Si la tâche était déjà faite, elle est remplacée par « Déjà faite par
  Léa » (ou « Déjà faite »), qui disparaît d'elle-même. En cas d'échec (pas de réseau, droit retiré, lien trop
  ancien), elle est remplacée par « Pas pu la marquer comme faite », qui ouvre la tâche.
- **Sur les autres téléphones** du foyer, la notification de cette tâche disparaît dès qu'elle est faite, depuis une
  notification ou depuis l'app.
- **Résumé du matin** : pas de bouton (il liste plusieurs tâches) ; il ouvre l'app comme aujourd'hui.
- Pas de « Plus tard » ni de « Reporter » pour l'instant : un seul bouton, le plus utile.

## 2. Qui fait la tâche : un jeton dans la notification

L'app peut être fermée quand on appuie sur « Fait » : pas de page, pas de session. Rails met donc dans chaque
notification de rappel un **jeton signé** qui dit seulement « ce compte fait cette occurrence ».

- Jeton : `MessageVerifier` de Rails, but `push_completion`, contenu `[occurrence_id, user_id]`, **valable 2 jours**.
  Rien à stocker en base ni sur le téléphone, rien à révoquer.
- **Une notification par compte** : aujourd'hui, une même notification part vers tous les téléphones du foyer. Elle
  devient une par compte (chacun son jeton), envoyée aux téléphones de ce compte.
- Au moment de l'appui, Rails revérifie tout : le compte a toujours le droit de faire cette tâche
  (`TaskOccurrencePolicy#complete?`, donc un invité dont l'accès a expiré ne peut plus), l'occurrence est toujours
  ouverte. Faire deux fois ne fait rien (`Tasks::Complete` le refuse déjà).
- Le journal note la personne, comme depuis l'app, avec la source `notification`.

## 3. Le format des notifications

Pour avoir un bouton, l'app doit **construire elle-même** la notification : Firebase ne sait afficher que titre et
texte. Toutes les notifications deviennent des messages de **données seules** (`kind`, `title`, `body`, `path`,
`thread`, et `token` pour un rappel) que l'app affiche, que l'app soit ouverte ou fermée.

| `kind` | Envoyé quand | L'app |
|---|---|---|
| `reminder` | rappel, relance | notification avec « Fait », qui remplace la précédente de la tâche (`thread`) |
| `digest` | résumé du matin | notification sans bouton |
| `test` | « M'envoyer une notification de test » | notification sans bouton |
| `dismiss` | une occurrence est faite | retire la notification de cette tâche, sans rien afficher |

**Mise à jour obligatoire** : une app qui n'a pas été mise à jour ignore ces messages et n'affiche plus rien. Il faut
installer la nouvelle app sur chaque téléphone **avant** de déployer le serveur.

## 4. L'API

`POST /api/v1/push_completions`, corps `{ "token": "…" }`, sans session ni cookie.

| Réponse | Cas |
|---|---|
| `200 {"status":"done"}` | faite |
| `200 {"status":"already_done","by":"Léa"}` | déjà faite (`by` absent si personne, la pluie par exemple) |
| `403 {"status":"forbidden"}` | plus le droit (retiré du foyer, accès d'invité terminé) |
| `410 {"status":"expired"}` | jeton expiré ou invalide |
| `409 {"status":"closed"}` | plus rien à faire : tâche arrêtée, occurrence manquée |

Limitée en débit comme la connexion. Le préfixe `api/v1` est versionné comme la path configuration : un changement
incompatible aura un `v2`, les apps installées gardent le `v1`.

## 5. Découpage

1. **Cette conception et l'ADR 0021**.
2. **Rails** : notifications en données seules, une par compte pour les rappels, jeton, `POST
   /api/v1/push_completions`, message `dismiss` envoyé quand une occurrence est faite. Specs de service et de requête.
3. **Android** : affichage des quatre `kind`, bouton « Fait » (appel de l'API en arrière-plan, sans ouvrir l'app),
   retrait sur `dismiss`. Compilé en CI ; testé par le propriétaire sur son téléphone.

Ordre de déploiement : installer l'app de la PR 3 sur les téléphones, puis déployer le serveur avec les PR 2 et 3.

## Hors périmètre

- « Reporter » ou « Plus tard » depuis la notification.
- Action depuis le résumé du matin.
- iOS : le même jeton et la même API serviront (ADR 0021), mais l'app n'existe pas encore.
