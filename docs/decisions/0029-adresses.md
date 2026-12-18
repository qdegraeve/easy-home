# 0029. Adresses : une section à part, un modèle en clair, le mur réarrangé

- Statut : acceptée
- Date : 2026-12-14

## Contexte

Le propriétaire veut centraliser les adresses utiles (médecin, électricien, restaurant, magasin) pour retrouver d'un
geste le numéro, l'adresse ou le menu. Les Infos pratiques avaient un type « Contact utile » : une valeur chiffrée
qu'on copie, sans appel direct, sans adresse ni lien, et faite pour des secrets (ADR 0023). Conception :
`docs/conception/adresses.md`.

## Décision

- **Un modèle `Contact`** (nom, catégorie, téléphone, adresse, lien, « À savoir », favori), **en clair** : un numéro
  de médecin n'est pas un secret, et il doit pouvoir s'afficher et s'appeler partout.
- **Une section à part, « Adresses »**, sur le mur et dans la colonne de gauche sur ordinateur, plutôt qu'un onglet
  dans Infos : le propriétaire veut y accéder en un geste depuis le mur.
- **Le mur réarrangé** par l'ordre et la taille des sections (`Section::ALL`), le placement restant calculé par
  `Wall::Layout` : Aujourd'hui sur 2 lignes, Agenda sur 3 (une place pour Cuisine), Plantes, Maison et Équipements en
  trois petites lignes, Infos et Adresses l'une sur l'autre, Courses à droite sur le téléphone, Réglages sur toute la
  dernière ligne. La colonne de gauche sur ordinateur suit le même ordre.
- **Un ordre des affiches par écran** : celui du téléphone est `Section::ALL` (aussi l'ordre de la colonne de gauche) ;
  celui de l'ordinateur est une seconde liste, `Section::LARGE_ORDER`, car la « première place libre » de
  `Wall::Layout` ne donne pas les deux schémas depuis un seul ordre (Courses à gauche sur ordinateur, à droite sur
  téléphone).
- **Catégories au catalogue** (`config/catalogue.yml`), comme les types d'infos : Santé, Dépannage, Restos,
  Commerces, Services, Autre.
- **Un lien plutôt qu'une photo du menu** : générique (site, menu en ligne, page Facebook) et toujours à jour.
- **« Y aller » ouvre Google Maps** par son adresse universelle (`/maps/search/?api=1&query=`), qui lance l'app Maps
  du téléphone ; aucune clé ni position stockée.
- **Lien limité à `http` et `https`** : un `javascript:` ou un autre schéma est refusé par le modèle.
- Les **« Contact utile »** existants sont migrés vers les adresses, et le type sort des infos.
- Mêmes droits que les infos : membres et gestionnaires, jamais un invité pour l'instant. Depuis l'ADR 0033, la
  liste montre les adresses de tous les foyers du compte (membre ou gestionnaire), chacune avec son foyer.

## Alternatives écartées

- **Un onglet « Carnet » dans Infos** : pas de nouvelle affiche, mais deux gestes pour appeler le médecin.
- **Étendre `HouseholdInfo`** avec une adresse et un lien : un modèle pensé pour des secrets chiffrés et masqués, des
  champs qui ne servent qu'à un type.
- **Infos et Adresses côte à côte dans une case** : « Adresses » ne tient pas dans une demi-case de téléphone.

## Conséquences

- L'ordre de la colonne de gauche sur ordinateur change (Agenda en deuxième).
- Une seconde liste à tenir (`Section::LARGE_ORDER`) : une section ajoutée se place dans les deux.
- Une section de plus à cacher aux invités (`visible_sections`).
- La recherche d'une adresse chez Google, qui remplit le formulaire, a sa propre décision (ADR 0030).
