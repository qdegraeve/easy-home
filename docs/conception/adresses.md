# Adresses

> **Statut : validée par le propriétaire le 14 décembre 2026** (maquettes du mur, de la liste, de la fiche et du
> formulaire). Décisions : ADR 0029 (section et modèle), ADR 0030 (recherche Google Places).

Besoin : « une section regroupant les adresses utiles de la maison, un restaurant, un électricien, un magasin
préféré, le médecin… L'objectif est de centraliser, de retrouver facilement le numéro, l'adresse, le menu
éventuellement. La simplicité d'utilisation prime. »

Aujourd'hui, les Infos pratiques ont un type « Contact utile » (téléphone chiffré, « qui, pour quoi ») : on peut copier
le numéro mais pas appeler d'un geste, et il n'y a ni adresse, ni lien. Les Adresses le remplacent.

## 1. Le mur

Une section à part, **Adresses**, plus rapide d'accès qu'un onglet dans Infos. Le mur est réarrangé pour la loger
sans défiler :

```
Téléphone (4 colonnes)                 Ordinateur (8 colonnes)
┌───────────────────────┐              ┌───────────────┬───────┬───────┐
│ Aujourd'hui (2 lignes)│              │ Aujourd'hui   │Agenda │Plantes│
├───────────┬───────────┤              │ (2 lignes)    │(3 lig)├───────┤
│ Agenda    │ Plantes   │              │               │       │Maison │
│ (3 lignes)├───────────┤              ├───────┬───────┤       ├───────┤
│           │ Maison    │              │Courses│Infos  │       │Équip. │
│           ├───────────┤              │(2 lig)├───────┼───────┴───────┤
│           │ Équip.    │              │       │Adress.│ Réglages      │
├───────────┼───────────┤              └───────┴───────┴───────────────┘
│ Infos     │ Courses   │
├───────────┤ (2 lignes)│
│ Adresses  │           │
├───────────┴───────────┤
│ Réglages (toute la ligne)
└───────────────────────┘
```

- Aujourd'hui passe de 3 à 2 lignes. Agenda prend 3 lignes : une partie ira à la future section Cuisine.
- Plantes, Maison et Équipements : trois petites lignes. Courses à droite sur le téléphone, près du pouce.
- Infos et Adresses l'une sur l'autre sur téléphone ; l'affiche Infos dit « Wi-Fi, codes » (après la migration, § 6).
- Le placement reste calculé par `Wall::Layout` : seul l'ordre et la taille des sections changent, plus un repli : si
  une case reste vide, Réglages passe sur une ligne à lui sous les autres.
- **Un ordre par écran**, car la « première place libre » ne peut pas donner les deux schémas depuis un seul ordre
  (vérifié sur toutes les permutations). Téléphone : `Section::ALL` (Courses à droite, près du pouce), qui reste
  l'ordre de la colonne de gauche sur ordinateur (Aujourd'hui, Agenda, Plantes, Maison, Équipements, Infos, Courses,
  Adresses, Réglages). Ordinateur : `Section::LARGE_ORDER` (Aujourd'hui, Agenda, Plantes, Maison, Courses, Infos,
  Équipements, Adresses, Réglages) : Courses à gauche, Infos et Adresses au milieu, les trois petites lignes
  empilées à droite, comme dans le schéma ci-dessus.
- Encre orange, dessin d'un carnet ; sous le titre, le nombre d'adresses (« 9 adresses », « Aucune adresse »).

## 2. La liste

```
┌──────────────────────────────────────────┐
│ ⊞ Adresses                           (+) │
├──────────────────────────────────────────┤
│ (🔍 Chercher : médecin, pizza, plombier…) │
│ ☆ Favoris                                │
│ [♡] Dr Payet ★                         › │
│     Médecin généraliste                  │
│ (📞 Appeler) (📍 Y aller)                 │
│ Santé                                    │
│ [♡] Pharmacie du Centre                › │
│ (📞 Appeler) (📍 Y aller) (🌐 Site)       │
│ Restos                                   │
│ [🍴] Snack Chez Lulu                    › │
│ (📞 Appeler) (📍 Y aller) (🌐 Menu)       │
└──────────────────────────────────────────┘
```

- Groupes par catégorie, dans l'ordre du catalogue ; **Favoris** en tête (une adresse favorite n'est que là).
  Dans un groupe, ordre alphabétique sans tenir compte des accents ni des majuscules.
- Une ligne : la vignette de la catégorie, le nom (étoile si favori), la première ligne de « À savoir », puis ses
  boutons, en toutes lettres et sous la ligne (toute la largeur du téléphone) :
  - **Appeler** (plein) : `tel:` ; seulement s'il y a un téléphone ;
  - **Y aller** : l'adresse dans Google Maps (`https://www.google.com/maps/search/?api=1&query=…`, qui ouvre l'app
    Maps du téléphone) ; seulement s'il y a une adresse ;
  - **Menu** (catégorie Restos) ou **Site** (les autres) : le lien ; seulement s'il y en a un.
- Toucher la ligne ouvre la **fiche** (§ 3). Ordinateur : deux colonnes de groupes, comme les Infos.
- **Recherche** en haut de la liste, filtrée dans la page à chaque frappe, sans requête : nom, catégorie, « À
  savoir » et adresse, sans accents ni majuscules (comme l'Historique). Un groupe vide disparaît ; rien trouvé :
  « Aucune adresse ne correspond. »
- Liste vide : un état vide qui invite à ajouter la première adresse.

## 3. La fiche

Dans le volet des détails (à droite sur ordinateur, la feuille qui monte sur le téléphone et dans l'app), jamais
une nouvelle page :

- le nom, l'étoile (un appui l'ajoute ou la retire des favoris), la catégorie ;
- une ligne par moyen : **Appeler** avec le numéro (et « Copier »), **Y aller** avec l'adresse entière, **le site ou
  le menu** ; une ligne n'apparaît que si elle est remplie ;
- **À savoir** en entier (horaires, qui demander, n° client) ;
- **Modifier** (crayon) ouvre le formulaire ; la suppression est dans le formulaire, après confirmation.

## 4. Le formulaire

- **Nom** (obligatoire) ; **Catégorie** en puces (Santé, Dépannage, Restos, Commerces, Services, Autre ; Autre par
  défaut) ; **Téléphone** (clavier numérique) ; **Adresse** (texte libre) ; **Lien** (« site, menu, page Facebook »,
  `http` ou `https` seulement) ; **À savoir** ; **Favori**.
- Ajouté depuis le « + » du bandeau d'Adresses et depuis le menu « Ajouter » du mur.
- Une adresse vit par le lien (« Juste un lien, c'est plus générique et c'est à jour ») : pas de photo du menu.
- **Retrouver l'adresse** (§ 7) en tête du formulaire, quand la recherche Google est configurée.

## 5. Droits

Comme les Infos pratiques : les membres et les gestionnaires voient, ajoutent, modifient et suppriment les adresses
de leur foyer (`ContactPolicy`, `HouseholdPolicy#manage?`). Un invité ne voit pas la section (plus tard, peut-être :
ouvrir une adresse à un invité, le vétérinaire au pet-sitter). Jamais celles d'un autre foyer.

## 6. Modèle

```
Contact
  household
  name        (100 caractères, obligatoire)
  category    (clé du catalogue : health, repairs, restaurants, shops, services, other)
  phone       (30)
  address     (300)
  url         (500, http ou https)
  notes       (1 000) # « À savoir »
  favorite    (booléen, faux par défaut)
```

- En clair : un numéro de médecin n'est pas un secret, contrairement au code du portail (ADR 0023).
- Catégories dans `config/catalogue.yml` (`contact_categories` : icône) et leurs noms dans
  `config/locales/catalogue.fr.yml`, comme les types d'infos. Une clé disparue du catalogue s'affiche « Autre ».
- **Migration des « Contact utile »** : chaque info de type `contact` devient une adresse (titre → nom, valeur
  déchiffrée → téléphone, détail → À savoir, catégorie Autre), puis est supprimée (une valeur trop longue pour un
  téléphone passe en tête de « À savoir » ; une info dont le texte ne tiendrait pas dans une adresse n'est jamais coupée
  : elle reste une info, de type « Autre ») ; le type `contact` sort du catalogue des infos. Migration de données avec
  sa spec.

## 7. Retrouver l'adresse (Google Places)

En tête du formulaire : « Tape le nom : on remplit le téléphone, l'adresse et le site. » On tape « chez lulu
saint », on choisit dans la liste, le formulaire se remplit ; on corrige si besoin et on enregistre. Rien n'est
enregistré sans le bouton.

- **Google Places API (New)** : Autocomplete, puis Place Details du lieu choisi (nom, adresse, téléphone, site). Les
  autres sources n'ont pas les téléphones des commerces à La Réunion (OpenStreetMap, IGN).
- Derrière un adaptateur (`Places::Google`, `Places.client`), un faux en test (`FakePlaces`) ; appelé par le serveur (la clé ne va jamais dans la
  page). Biais vers la position de la maison (ADR 0009), langue `fr`, région `RE`.
- **Sans clé dans les credentials, le bloc n'apparaît pas** : le formulaire reste entier à la main.
- **Le quota** (ADR 0030) :
  1. un **jeton de session** par ouverture du formulaire, envoyé à chaque suggestion puis au détail : une recherche
     terminée par un choix ne facture que le détail ;
  2. une requête à partir de **3 caractères** et **400 ms** sans frappe, la précédente annulée ;
  3. **`rate_limit`** par utilisateur : 30 suggestions et 10 détails par minute ;
  4. **plafonds mensuels** par foyer : 500 détails (`config.x.places.monthly_details_limit`) et 3 000 suggestions
     (`config.x.places.monthly_suggestions_limit`, une session abandonnée facture chaque suggestion), comptés dans la
     table `places_usages` (le cache est vide en test et perdu au redémarrage) ; l'un ou l'autre atteint, les
     recherches sont refusées et le bloc disparaît jusqu'au mois suivant ;
  5. côté Google Cloud, un quota sur la clé et une alerte de budget, réglés par le propriétaire (`docs/infrastructure.md`).
- Routes : `GET /adresses/suggestions?q=&session=` (liste des choix, HTML) et `GET /adresses/suggestions/:id?session=`
  (champs du lieu, JSON), réservées à qui peut ajouter une adresse ; 404 sans clé, 422 si l'entrée est hors format,
  403 au plafond, 429 au `rate_limit`.
- Ce que l'on tape part chez Google : dit dans l'ADR.

## 8. Hors de cette série

- **Partager vers Easy Home depuis Android** (une fiche de Contacts en vCard : nom, numéro, adresse sans Google ;
  un lieu de Google Maps : nom, adresse et lien).
- Ouvrir une adresse à un invité.
- Photos d'une adresse.

## 9. Tests

- System spec du parcours : ajout depuis le « + », liste groupée avec Favoris, Appeler / Y aller / Menu, fiche dans
  le volet, favori d'un appui, modification, suppression ; recherche dans la page ; Retrouver l'adresse avec le faux
  adaptateur.
- Request specs : droits (membre, invité, autre foyer), lien `javascript:` refusé, rate limit, plafond mensuel, bloc
  absent sans clé.
- `Wall::Layout` : le nouveau mur sans trou, sur 4 et 8 colonnes, et avec les sections d'un invité.
- Migration des contacts : spec de la migration (valeur déchiffrée, info supprimée).
- Vitest : filtre de la recherche, et la recherche Google (attente, 3 caractères, jeton de session, choix qui
  remplit les champs).
- Adaptateur Google : requêtes et réponses avec WebMock (aucun appel réseau).

## 10. Découpage en PR

Dans la branche d'intégration `adresses`, branches `adresses-N-…` :

1. Conception et ADR 0029.
2. La section : modèle, catalogue des catégories, liste groupée, Appeler / Y aller / Site, fiche dans le volet,
   formulaire (case Favori, groupe Favoris), droits, mur réarrangé et affiche Adresses.
3. Recherche dans la page, et l'étoile de la fiche qui ajoute ou retire un favori d'un appui.
4. Migration des « Contact utile » vers les adresses, type retiré des infos, affiche Infos « Wi-Fi, codes ».
5. Retrouver l'adresse avec Google Places et ses garde-fous (ADR 0030).
