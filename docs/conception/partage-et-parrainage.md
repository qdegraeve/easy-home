# Partage et parrainage

> **Statut : validée par le propriétaire le 3 décembre 2026.** Décisions : ADR 0024. Complète
> `docs/conception/membres-et-invites.md` (ADR 0019), qui reste la référence pour les rôles et les invitations.

Après quelques jours d'usage, trois besoins que les membres et invités ne couvrent pas :

1. Inviter le **propriétaire du logement** : il regarde, sans rien faire ni recevoir.
2. Ouvrir à un invité **toutes les plantes** (ou tous les équipements), même celles ajoutées ensuite, sans tout
   ouvrir.
3. Faire découvrir l'app à un proche **pour son propre foyer** : le parrainage.

Écarté : des niveaux de droits pour tous (lecture, faire, modifier) et une écriture limitée à certains sujets (un
jardinier qui gère les plantes). Pas de cas réel aujourd'hui ; les trois rôles restent ceux de l'ADR 0019.

## 1. L'invité en lecture seule

Sur la fiche d'un invité (à l'invitation comme après), sous ce qui lui est ouvert :

```
Ce qu'il peut faire
  (•) Faire les tâches ouvertes      Fait, Reporter ; rappels et résumé du matin
  ( ) Lecture seule                  Il regarde, sans rien faire ni recevoir
```

Un invité en lecture seule :

- **voit** ce qui lui est ouvert, pendant sa période, comme un autre invité (Aujourd'hui, Agenda, Historique, Maison,
  fiches en lecture) ;
- **ne fait rien** : ni « Fait », ni « Reporter », ni « Annuler » un passage. Les boutons ne s'affichent pas, et le
  serveur refuse (policies) ;
- **ne reçoit rien** : ni rappel, ni résumé du matin. Ce n'est pas une préférence qu'il peut réactiver : le foyer
  n'apparaît pas dans ses réglages de notifications.

La liste des membres le dit : « Invité · lecture seule ». Devenir membre efface la lecture seule, comme les accès.

## 2. Ouvrir tout un type

En tête de chaque groupe de la liste des sujets ouverts à un invité : **« Toutes les plantes »**, **« Tous les
équipements »**. Coché, le type est ouvert entier, y compris ce qui sera ajouté (comme « Tout ouvrir », pour un
seul type). Les plantes cochées une à une restent possibles, et inutiles quand le type est coché.

Le propriétaire du logement aura plutôt « Tout ouvrir » ; « Toutes les plantes » sert à la voisine qui arrose.

## 3. Le parrainage

Réservé aux **administrateurs** de l'app : le propriétaire, nommé en console (`bin/rails accounts:admin
EMAIL=… ENABLED=1`). Depuis le **panel admin** (Réglages → Administration → Inviter quelqu'un, ADR 0025) : l'e-mail
de la personne (son prénom, elle le donne en créant son compte).

- Le même lien que les invitations (ADR 0020) : e-mail, jeton à usage unique, 7 jours, seule cette adresse peut
  créer son compte. Il dit « Léa t’invite à utiliser Easy Home », sans foyer.
- **Une adresse qui a déjà un compte**, même désactivé, est refusée à l'envoi (« a déjà un compte »). Ouvert par
  quelqu'un de connecté avec cette adresse, le lien dit « Tu as déjà un compte » ; avec une autre, « Se déconnecter »
  ramène au lien. Il n'est pas consommé.
- Le lien ouvre « Créer ton compte » (l'e-mail affiché, un prénom, un mot de passe), puis **« Créer un foyer »**, qui
  existe déjà pour un compte sans foyer.
- Les parrainages en attente sont dans le panel admin (« Invitations en attente »), avec « Renvoyer » et « Annuler ».
  Expirés, ils sont supprimés la nuit.
- Le compte parrainé est un compte comme un autre : il n'est pas administrateur, et l'analyse par IA n'y est pas
  activée (`ai_enabled`, réglée dans le panel admin).

**Limite assumée** : un compte créé, par parrainage ou par invitation dans un foyer, peut créer son foyer et y
inviter des proches. Le parrainage contrôle le premier cercle, pas les suivants. On ferme le jour où ça pose
problème (réserver « Créer un foyer » aux administrateurs et aux parrainés).

## 4. Modèle

```
User
  admin  bool, false                       # peut parrainer ; en console

HouseholdMember
  guest_read_only  bool, false             # invité : voit, ne fait rien, ne reçoit rien

GuestAccess
  subject_type, subject_id (nul)           # (Plant, nul) = toutes les plantes du foyer de l'invité
  unique (household_member, subject_type, subject_id) NULLS NOT DISTINCT

Invitation
  household_member (nul = parrainage)      # sans place : création de compte seule
```

- **Lecture seule** : `HouseholdPolicy#do_tasks?` (membre du foyer, pas invité en lecture seule), lu par
  `TaskPolicy#record_done?` et donc par `TaskOccurrencePolicy` ; les vues lisent `can_do_tasks?(household_id)`. Les
  rappels et le résumé ignorent ces places (`HouseholdMember.notified`).
- **Type entier** : `GuestVisibilityQuery` ajoute « le sujet de la tâche est de ce type, dans le foyer de
  l'invité ». Supprimer un sujet ne touche pas un accès de type.
- **Parrainage** : `Invitations::Sponsor` (sans place), `Invitations::Accept` qui ne rejoint aucun foyer quand
  l'invitation n'a pas de place, `SponsorshipPolicy` (administrateur). `PurgeExpired` supprime le parrainage expiré
  lui-même.

## 5. Découpage en PR

Dans une branche d'intégration `partage` ; le propriétaire teste la fin et merge dans `main`.

| PR | Contenu |
|---|---|
| 0 | Cette conception, ADR 0024, mises à jour de l'ADR 0019, de `docs/domaine.md` et de la roadmap |
| 1 | Invité en lecture seule : la case, les policies, les boutons masqués, pas de notification |
| 2 | Ouvrir tout un type (« Toutes les plantes », « Tous les équipements ») |
| 3 | Parrainage : `users.admin`, « Parrainer quelqu'un », le lien qui crée le compte puis le foyer |

Parcours critiques ajoutés à `docs/tests.md` : un invité en lecture seule voit ses tâches sans pouvoir les faire ;
un invité avec toutes les plantes voit une plante ajoutée après ; parrainer quelqu'un qui crée son compte puis son
foyer.
