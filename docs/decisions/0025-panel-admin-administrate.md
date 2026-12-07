# 0025. Panel admin avec Administrate, comptes désactivés

- Statut : acceptée
- Date : 2026-12-04

## Contexte

Le parrainage (ADR 0024) passait par un lien « Parrainer quelqu'un » dans Mon compte, peu visible et peu clair au
test. Le propriétaire veut un **panel admin** qui ne montre pour l'instant que les utilisateurs : en inviter un (par
parrainage), modifier ses droits, renvoyer l'e-mail d'un lien en attente, et **désactiver** un compte plutôt que le
supprimer.

## Décision

- **Administrate** (`administrate ~> 1.0`, thoughtbot), réservé aux administrateurs (`users.admin`) : tout autre
  compte reçoit une 404. Lien « Administration » dans Réglages, pour eux seulement. Le préfixe du chemin vient de
  `ADMIN_NAMESPACE` (`nimda` par défaut), réglé en production dans `config/application.yml`, hors du dépôt : le
  chemin réel n'est pas public.
- **Utilisateurs** : liste et fiche (e-mail, prénom, administrateur, IA, désactivé, nombre de foyers) ; « Inviter
  quelqu'un » demande une adresse et envoie un lien de parrainage (`Invitations::Sponsor`) ; la modification se limite
  à « Administrateur » et « IA activée ». Un administrateur ne retire pas son propre rôle.
- **Invitations en attente** : les parrainages encore utilisables, à renvoyer (nouveau lien) ou annuler. Les
  invitations à un foyer restent gérées par ses gestionnaires.
- **Désactiver** (`users.disabled_at`, `Accounts::Disable`) : le compte ne se connecte plus (« Ce compte est
  désactivé »), ses sessions se terminent et ses téléphones avec elles (plus aucune notification), un ancien « Fait »
  depuis une notification est refusé. Son adresse reste prise : ni parrainage ni nouveau compte avec elle. Ses places
  dans les foyers et son journal restent. « Réactiver » le rend. Un administrateur ne se désactive pas lui-même.
- Le premier administrateur se nomme toujours en console (`bin/rails accounts:admin EMAIL=… ENABLED=1`) ;
  `accounts:ai` reste aussi, le panel fait la même chose.

## Alternatives écartées

- **Écrans faits main** (la première version du parrainage) : chaque action admin demande contrôleur, vue, styles ;
  Administrate donne liste, fiche, recherche et formulaires.
- **Avo, ActiveAdmin** : plus lourds (DSL, licence payante pour une partie d'Avo, dépendances) pour deux écrans.
- **Madmin** : actif aussi, mais il dépend d'`importmap-rails` alors que l'app bundle son JS avec esbuild.
- **Supprimer un compte depuis le panel** : la suppression a des effets (foyer supprimé s'il est seul) qu'il vaut
  mieux laisser à la personne ; désactiver suffit et se défait.

## Conséquences

- Nouvelles gems : `administrate` (1.0.0, assets précompilés, compatible Propshaft) et `kaminari` (pagination).
- Le panel a l'apparence d'Administrate, pas celle de l'app. Une feuille `admin/narrow.css` le rend utilisable sur un
  téléphone (menu au-dessus, tableaux défilants).
- `admin/application/_javascript` surcharge le partial d'Administrate : son extrait réservé aux tests appelle jQuery
  avant le chargement du script, une erreur dans les system specs.
- À la mise à jour d'Administrate, vérifier ces deux surcharges et `admin/users/show`.
