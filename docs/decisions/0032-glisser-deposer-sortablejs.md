# 0032. Glisser-déposer avec SortableJS

- Statut : acceptée
- Date : 2026-12-15

## Contexte

Retour d'usage : dans la liste des plantes, rangée par emplacement, on veut changer une plante d'emplacement en la
glissant d'un bloc à l'autre, plutôt qu'en ouvrant sa fiche puis sa modification. L'app tourne surtout dans la WebView
Android : le geste doit marcher au doigt, et laisser la page défiler.

## Décision

- Le glisser-déposer passe par **SortableJS** (paquet npm `sortablejs`), dans un contrôleur Stimulus
  (`plant_move_controller.js`). Son mode de repli (`forceFallback`) sert partout : souris et doigt suivent le même
  chemin, au lieu du glisser-déposer du navigateur, qu'un doigt ne lance pas dans la WebView.
- Au doigt, la plante se prend par un **appui long** (300 ms) : un geste court fait défiler la page ou ouvre la plante.
  À la souris, le glisser part après quelques pixels : un clic ouvre toujours la plante.
- Dans l'app Android, le « tirer pour recharger » est coupé sur les listes de plantes
  (`data-native-prevent-pull-to-refresh`, prévu par Hotwire Native) : la coque décide dès que le doigt touche l'écran,
  avant l'appui long, et un glisser vers le bas rechargeait la page. On recharge toujours en tirant depuis le haut de
  la page (bandeau, nombre de plantes). Dans le navigateur d'un téléphone, la page ne se recharge pas pendant un
  glisser (`overscroll-behavior-y: contain`).
- La plante déposée est envoyée en formulaire (`PATCH /plants/:id/location`, `Plants::LocationsController`) ; Turbo
  suit la redirection vers la liste, rendue par morphing. Les comptes, « Analyse à revoir » et le message viennent du
  serveur.
- Seuls ceux qui gèrent les plantes (`PlantPolicy#update?`) peuvent glisser. Ils voient aussi les **emplacements
  vides** (« Glisse une plante ici »), où déposer une plante.
- Dans son propre emplacement, une plante ne bouge pas : les plantes restent triées par nom.

## Alternatives écartées

- **Glisser-déposer HTML5 natif** : pas fiable au doigt dans la WebView Android, la cible principale.
- **Contrôleur maison sur les pointer events** : appui long, fantôme, défilement pendant le glisser, détection de la
  liste survolée : beaucoup de JS à écrire et maintenir pour ce qu'un paquet éprouvé fait déjà.
- **Un sélecteur d'emplacement sur chaque ligne** : encombre la liste pour un geste rare.

## Conséquences

- Une dépendance npm de plus (`sortablejs`, sans dépendance, maintenue, très utilisée), réutilisable pour un autre
  rangement par glisser (articles de la liste de courses, ordre des emplacements).
- La spec système relâche la souris une fois la ligne arrivée dans la liste cible : en mode repli, SortableJS ne
  cherche la liste sous le pointeur que toutes les 50 ms.
