# Le système des affiches

Ce qui permet d'ajouter une rubrique (la cuisine, puis d'autres) sans refaire le design.

## Principe

**L'affiche accroche, la page travaille.** Le style fort vit sur le mur, l'en-tête des pages et le haut des fiches. Les
listes, les formulaires et les textes sont sur fond papier, avec des composants ordinaires.

## Ajouter une rubrique

Dans la maquette, une rubrique est une déclaration (`rubrique({...})`), et rien d'autre ne change :

| Élément | Exemple pour la cuisine |
|---|---|
| Clé, nom court (11 lettres au plus) | `kitchen`, « Cuisine » |
| Couleur, parmi les encres | orange |
| Dessin : deux aplats, deux encres | une marmite |
| Taille par défaut : grande ou petite | grande |
| Ajout : sa ligne dans « Que veux-tu ajouter ? » | « Une recette » |
| Invité : peut-il la voir ? | non |
| Mini : une seule information utile aujourd'hui | « Ce soir : rougail saucisses » |
| Page de travail | menu de la semaine, recettes |

`sources/09-cuisine.js` sert de preuve : une rubrique entière, écrite avec les seuls composants existants.

## Le mur

- Aujourd'hui vient toujours en premier et en grand. Les autres se rangent dans l'ordre choisi.
- Les affiches qui bordent un trou s'étirent : n'importe quel nombre remplit le mur. Au-delà de l'écran, il défile.
- Chacun arrange son mur (ordre, taille, affiches cachées) dans Réglages. Une affiche ne bouge jamais d'elle-même.
- Une nouvelle rubrique arrive en fin de mur, avant Réglages.
- Sur ordinateur, la colonne de gauche garde chaque rubrique à la même place, avec son nom : treize au plus, Réglages
  toujours en bas. Les suivantes s'ouvrent depuis le mur.
- Sur téléphone, le mur se rejoint par le bouton à gauche du titre. Rien ne flotte au-dessus des listes.

## Couleurs

Encres : jaune, bleu, rose, vert, orange, crème, ciel, lilas, nuit. Chacune a sa couleur de texte et ses deux couleurs
de dessin. Quand toutes sont prises, on réutilise une encre avec un autre dessin : c'est le dessin et le nom qui
identifient une rubrique, jamais la couleur seule. **Le rouge est réservé au retard et au danger.**

## Composants

| Composant | Usage |
|---|---|
| Ligne | Toute liste : vignette, titre, détail, action à droite |
| Groupe | Un titre et des lignes |
| Fiche à onglets | Plante, équipement : les mêmes onglets sur téléphone et sur ordinateur, un bloc encadré par sujet |
| Affiche de fiche | Haut d'une tâche, d'une recette |
| Icône seule | Modifier, supprimer, favori, date, copier, afficher, appeler. 48 px, nom lu par les lecteurs d'écran. Sinon, du texte |
| Icônes de fiche | En bas à droite de l'affiche ou de la photo. Supprimer demande confirmation ou propose Annuler |
| Volet | À droite sur ordinateur, plein écran sur téléphone |
| Formulaire | Libellé, champ, aide, erreur sous le champ |
| Commentaires et photos | Les mêmes partout |
| Message éphémère | Toute action annulable propose Annuler |
| Confirmation | Seulement pour ce qui ne s'annule pas |

## Dessins

Un dictionnaire associe des mots à un dessin. Le reste reçoit un motif calculé à partir du texte, toujours le même pour
le même mot. Ajouter un dessin au dictionnaire ne demande rien d'autre.
