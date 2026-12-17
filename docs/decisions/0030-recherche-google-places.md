# 0030. Retrouver l'adresse : Google Places (New), appelé par le serveur, sous garde-fous

- Statut : acceptée
- Date : 2026-12-14

## Contexte

Ajouter une adresse (ADR 0029) demande de taper le nom, le téléphone, l'adresse et le site. Le propriétaire veut taper
« chez lulu saint » et que le formulaire se remplisse. Il faut une source qui connaisse les **téléphones des commerces et
des médecins de La Réunion** : OpenStreetMap et l'IGN (déjà utilisé pour l'adresse de la maison, ADR 0009) n'ont que
rarement ces numéros. Conception : `docs/conception/adresses.md` § 7.

## Décision

- **Google Places API (New)**, appelée **par le serveur** derrière un adaptateur (`Places::Google`, `Places.client`),
  remplacé par un faux en test (`FakePlaces`). Sans `Net::HTTP` en plus : aucune nouvelle gem.
- Deux appels, sous **un même jeton de session** généré par le navigateur à l'ouverture du formulaire :
  1. **Autocomplete** (`POST places:autocomplete`) à chaque recherche : texte tapé, langue `fr`, région `RE`, biais
     circulaire de 30 km autour de la position de la maison (ADR 0009) quand elle est connue ;
  2. **Place Details** (`GET places/{id}`) du lieu choisi, avec un **masque de champs** :
     `id,displayName,formattedAddress,nationalPhoneNumber,websiteUri,types`. Les types servent à deviner la catégorie
     (une table explicite, `Places::Google::CATEGORIES_BY_TYPE`).
- **Facturation** ([tarifs](https://developers.google.com/maps/billing-and-pricing/pricing), [sessions](https://developers.google.com/maps/documentation/places/web-service/session-pricing)) :
  - une session terminée par un Place Details de niveau Pro ou Enterprise ne facture **aucune** requête Autocomplete
    (« Autocomplete Session Usage », illimité) ;
  - le téléphone et le site sont des champs du niveau **Enterprise** : 1 000 requêtes gratuites par mois, puis environ
    20 $ les 1 000 ;
  - une session abandonnée (on tape, on ne choisit rien) facture ses requêtes Autocomplete à l'unité (10 000
    gratuites par mois, puis environ 2,83 $ les 1 000).
  Les chiffres sont ceux des pages officielles à la date de cette décision, à relire avant d'activer la clé.
- **Cinq garde-fous** pour ne jamais sortir du gratuit sans le vouloir :
  1. le **jeton de session** (ci-dessus), renouvelé après chaque choix ;
  2. une requête à partir de **3 caractères**, après **400 ms** sans frappe, la précédente **annulée**
     (`AbortController`) ; côté serveur, requête de 3 à 100 caractères, jeton au format UUID et identifiant de lieu au
     format attendu, sinon rien ne part chez Google ;
  3. **`rate_limit`** par utilisateur : 30 suggestions et 10 détails par minute (réponse 429), dans un cache
     mémoire dédié (le cache de l'app est vide en test et partagé en production) ;
  4. deux **plafonds mensuels par foyer** : 500 détails (`config.x.places.monthly_details_limit`) et 3 000 suggestions
     (`config.x.places.monthly_suggestions_limit`, car une session abandonnée facture chaque suggestion), par
     environnement. Comptés dans la table `places_usages` (une ligne par foyer et par mois, incrémentée
     atomiquement), seulement quand Google est réellement appelé. L'un ou l'autre atteint, le serveur refuse et le
     formulaire cache le bloc jusqu'au mois suivant ;
  5. **côté Google Cloud**, réglé par le propriétaire (`docs/infrastructure.md`) : clé restreinte à la seule API
     Places (New), quotas bas par minute et par méthode (Autocomplete, Place Details), alerte de budget à 1 € (elle
     prévient seulement, elle n'arrête rien : la limite dure est celle de l'app, garde-fou 4).
- **Sans clé** dans les credentials (`google_places.api_key`), `Places.enabled?` est faux : les routes répondent 404 et
  le bloc n'apparaît pas. Le formulaire reste entier à la main.
- **Confidentialité** : ce que l'on tape (le nom d'un commerce) et la position de la maison, en biais, partent chez
  Google, depuis le serveur. La clé ne va jamais dans la page. Les journaux ne contiennent ni le texte tapé (paramètre `q` filtré, ainsi
  que le jeton de session), ni la clé, ni le lieu. Rien n'est enregistré avant le bouton « Ajouter l'adresse ».
- Toute panne (réseau, quota, réponse illisible) donne une liste vide ou un message court : le formulaire reste
  utilisable.

## Alternatives écartées

- **OpenStreetMap (Nominatim, Overpass)** : gratuit, mais presque aucun téléphone ni site pour les commerces de l'île.
- **POI de l'IGN** : bonne couverture des adresses, pas des numéros.
- **Widget Maps JavaScript côté navigateur** : plus simple, mais la clé est dans la page (même restreinte par domaine,
  elle se copie) et le quota échappe au serveur : ni limite par utilisateur, ni plafond par foyer.
- **Saisir le téléphone seulement à la main** : c'est l'état sans clé, conservé comme repli.

## Conséquences

- Un compte Google Cloud avec facturation activée, créé par le propriétaire, et une clé dans les credentials de
  production ; le quota se règle chez Google, pas dans le code.
- Une table de plus (`places_usages`) et un réglage par environnement.
- Les tests n'appellent jamais Google : `FakePlaces` partout, WebMock pour l'adaptateur.
- Les tarifs de Google changent : les plafonds mensuels (500 détails, 3 000 suggestions) restent sous le gratuit (1 000 et 10 000) et se règle en une ligne.
