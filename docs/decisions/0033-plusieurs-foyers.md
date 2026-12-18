# 0033. Plusieurs foyers : sections d'un lieu et sections de recherche, foyer actif changé en un geste ou par le contexte

- Statut : acceptée
- Date : 2026-12-18

## Contexte

Un compte peut appartenir à plusieurs foyers (le sien, celui d'un proche comme invité, une maison de vacances), mais
l'app montre tout depuis un seul foyer actif, mémorisé en session et changé depuis Réglages → Mes foyers. Les
notifications viennent pourtant de tous les foyers suivis, sans dire lequel ; ouvrir le rappel d'un autre foyer ne
change pas le foyer actif ; invité chez un proche, on ne voit plus ses propres recettes. Conception :
`docs/conception/plusieurs-foyers.md` ; maquette : `docs/maquettes/v4/foyers-01.html`.

## Décision

- **Deux sortes de sections.** Celles **d'un lieu** (Aujourd'hui, Agenda, Maison, Plantes, Équipements, Courses,
  Infos pratiques) montrent le foyer actif. Celles **de recherche** (Cuisine, Adresses) montrent toute la
  **communauté** du compte, chaque élément avec le nom de son foyer et un filtre par foyer. `Section` le déclare
  (`across_households`).
- **Le foyer actif reste en session**, et se change **en un geste** : son nom en haut des sections d'un lieu et du
  mur, qui ouvre un volet « Changer de foyer » ; on reste dans la même section.
- **Le contexte change le foyer actif** : ouvrir une tâche, une plante ou un équipement d'un autre foyer le rend
  actif, avec un message et « Revenir à… ». Une recette ou une adresse ne le change pas.
- **Les notifications disent le foyer** quand le compte en suit plusieurs : en tête du titre d'un rappel, et le
  résumé du matin groupé par foyer. Aujourd'hui signale les autres foyers suivis qui ont des tâches dues.
- **La cuisine peut s'ouvrir à un invité** (`HouseholdMember#guest_kitchen_access`) : il voit les recettes, donne son
  avis, note « faite » et écrit des notes, sans ajouter ni modifier de recette ; en lecture seule (ADR 0024), il
  voit seulement. « Tout ouvrir » ne l'inclut pas.
- **Les manquants d'une recette vont aux courses du foyer actif**, là où l'on cuisine, quel que soit le foyer de la
  recette.
- Plus tard, **« Copier dans mon foyer »** plutôt qu'un partage en direct d'une recette entre foyers.
- Rien ne change pour un compte qui n'a qu'un foyer.

## Alternatives écartées

- **Tout réunir partout** (Aujourd'hui et Agenda de tous les foyers) : le plus confortable, mais chaque écran est
  construit autour d'un foyer (droits, ajout, courses, pluie) ; le signalement en haut d'Aujourd'hui couvre le besoin.
- **Simplifier seulement le changement de foyer** : il ne règle pas la recherche, où l'on ne sait pas dans quel foyer
  est rangée la recette ou l'adresse.
- **Un foyer actif dans l'URL** (`/households/:id/...`) : toutes les routes changent, pour un besoin que la session et
  la bascule par le contexte couvrent.
- **Un partage de recette en direct entre foyers** : des droits croisés et la question de ce que devient une recette
  supprimée par son foyer ; la copie est indépendante.

## Conséquences

- L'ADR 0031 change : la cuisine n'est plus fermée à tous les invités, et la liste n'est plus limitée au foyer.
- L'ADR 0029 change : la liste des adresses réunit les foyers du compte.
- Une consultation (GET) d'une fiche ou de `/today?household=` peut écrire la session : un onglet ouvert sur un
  autre foyer change de foyer à la visite suivante. Assumé, et dit par le message. Jamais pour un préchargement
  Turbo.
- Le foyer d'une nouvelle recette ou adresse peut être choisi : il est relu et autorisé côté serveur, jamais pris
  tel quel des paramètres.
- Les policies des recettes et des notes de recette reçoivent un cas invité, avec leurs specs.
- Une colonne de plus sur `household_members`.
