# 0014. Bridge components : boutons et menus natifs pilotés par les pages

- Statut : acceptée, révisée le 2026-12-11 (voir « Révision »)
- Date : 2026-11-22

## Contexte

La revue UX (changements #9 et #10) veut l'action principale d'une page (« + ») et ses actions secondaires (Modifier,
Archiver, Supprimer) dans la barre native du haut de l'app Android, comme dans une app native. La page web reste la
source : elle sait quelles actions existent, avec quels droits et quelles confirmations.

## Décision

- **Bibliothèque `@hotwired/hotwire-native-bridge`** (1.2.2, MIT, maintenue par l'équipe Hotwire) côté web : elle
  fournit `BridgeComponent` (un contrôleur Stimulus qui échange des messages avec l'app) et marque `<html>` avec les
  composants que l'app supporte. C'est le pendant officiel de Hotwire Native Android, déjà utilisé par la coque.
- **Deux composants** (puis `push`, ADR 0012) : `button` (un ou deux boutons flottants avec libellé, en bas à droite) et `menu` (les entrées
  du menu ⋮ de la barre du haut). La page déclare
  ses éléments par des attributs ; un appui côté app renvoie un message, et la page clique son propre élément : les
  confirmations, autorisations et redirections restent celles de Rails.
- **Côté Kotlin**, les messages sont lus avec `org.json` (inclus dans Android) : pas de plugin de sérialisation.
- Les éléments web pris en charge sont masqués dans l'app par une règle CSS ; dans le navigateur, rien ne change.

## Alternatives écartées

- **Écrire le pont à la main** (`window.HotwireNative`, messages) : recopie de la bibliothèque officielle, sans gain.
- **Menu natif codé en dur dans l'app** (comme l'icône Réglages) : il faudrait dupliquer en Kotlin les règles de
  chaque page (actions possibles, plante archivée, droits), et republier l'app à chaque changement.
- **« + » dans la barre du haut** (prévu par la revue UX) : essayé, puis remplacé par le bouton flottant à la demande
  du propriétaire ; la barre du haut gardait trop d'icônes (+, Réglages, ⋮).

## Conséquences

- Une dépendance npm de plus, suivie par Dependabot.
- Une nouvelle action native = des attributs dans une vue, sans republier l'app (sauf une nouvelle icône).

## Révision (2026-12-11, refonte en affiches, ADR 0027)

Les pages occupent tout l'écran : plus d'onglets, de barre du haut, de boutons flottants ni de menu ⋮ natifs. Le bandeau
de chaque page porte déjà son titre, son retour et ses actions ; les doubler en natif prenait de la place, montrait deux
navigations différentes et demandait du Kotlin à chaque changement.

- Les composants `button` et `menu` disparaissent. Restent `push` (ADR 0012), `poster` (l'affiche touchée sur le
  mur grandit jusqu'à couvrir l'écran, le temps que sa page arrive, et s'y replie au retour par le bouton du mur),
  `sheet` (le geste retour ferme la feuille d'un jour de l'agenda) et `back` : la flèche du bandeau fait le geste
  « retour » du téléphone, que seule l'app connaît.
- Une app déjà installée (0.5 et avant) garde sa barre et ses onglets au-dessus des nouvelles pages jusqu'à sa mise à
  jour : on installe la nouvelle version en même temps que l'on déploie.