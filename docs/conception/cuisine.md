# Cuisine

> **Statut : validée par le propriétaire le 15 décembre 2026**, avec les maquettes
> `docs/maquettes/v4/affiches-06.html`. Décision : ADR 0031.

Besoin : un endroit pour les recettes que la famille fait vraiment, avec ce qu'elle en sait. Les idées de départ :
importer une recette, adapter les quantités au nombre de personnes, envoyer les manquants vers la liste de courses,
trier et filtrer, voter, partager. « Pour que ça fonctionne, il faut que ce soit simple à l'utilisation et efficace. »

**Proposition de valeur : le livre de cuisine du foyer.** On ne concurrence pas Marmiton ou Jow sur la découverte : ce
sont les 20 à 50 recettes de la maison, la tarte de mamie, « sans piment pour les petits ». Si celui qui cuisine
d'habitude est absent, les autres savent faire.

## 0. Périmètre

**Dans la première version, sans IA :**

- les recettes du foyer : liste, recherche, filtres, tri, et l'« idée du soir » ;
- la fiche : portions ajustables, manquants vers les courses, étapes, notes du foyer, avis, « faite le » ;
- le mode cuisine : une étape à la fois, écran allumé, minuteurs ;
- l'ajout : à la main (ou un texte collé), ou depuis un lien ;
- le partage en texte (WhatsApp, e-mail, SMS).

**Hors périmètre :**

- **l'IA** (photo d'une fiche, remplacer un ingrédient, adapter à un appareil) : elle reviendra plus tard par un
  assistant dans l'app, réservé aux membres IA, qui propose et ne fait rien sans accord. Il aura sa conception ;
- **les variantes** : une note suffit (« sans beurre : 80 g d'huile neutre ») ;
- **le menu de la semaine** et le planning des repas ;
- **les invités** : la section leur reste fermée ;
- **le partage entre foyers** dans l'app, l'export en image ou en PDF ;
- **la photo du plat** : chaque type de plat a son dessin ;
- **l'addition des quantités** dans les courses (§ 5).

## 1. Le mur

Agenda cède une ligne à Cuisine, comme prévu dans l'ADR 0029 :

```
Téléphone (4 colonnes)
┌───────────────────────┐
│ Aujourd'hui (2 lignes)│
├───────────┬───────────┤
│ Agenda    │ Plantes   │
│ (2 lignes)├───────────┤
│           │ Maison    │
├───────────┼───────────┤
│ Cuisine   │ Équip.    │
├───────────┼───────────┤
│ Infos     │ Courses   │
├───────────┤ (2 lignes)│
│ Adresses  │           │
├───────────┴───────────┤
│ Réglages              │
└───────────────────────┘
```

- Agenda passe de `[2, 3]` à `[2, 2]` et Cuisine prend `[2, 1]`. `Wall::Layout` pose chaque affiche à la première
  place libre : pour obtenir ce schéma, `:kitchen` vient **après Maison** dans `Section::ALL` (Aujourd'hui, Agenda,
  Plantes, Maison, Cuisine, Équipements…). Sa place dans `Section::LARGE_ORDER` : au-dessus de Réglages, loin d'Adresses (le corail de l'un et
  l'orange de l'autre se ressemblent).
- **Une encre de plus** : les neuf encres sont prises (l'orange par Adresses). Proposée : `:coral`, un rose saumon
  distinct du rose de Courses et de l'orange d'Adresses, à valider à l'œil de jour et de nuit.
- La maquette 06 la montre en orange, déjà pris : la couleur se valide dans la PR 2.
- Dessin d'une marmite fumante ; sous le titre, l'idée du soir (« Idée : Rougail saucisses »), sinon le nombre de
  recettes (« 12 recettes », « Aucune recette »).

## 2. La liste

- En haut, **« Qu'est-ce qu'on mange ce soir ? »** : une recette que le foyer aime et n'a pas faite depuis longtemps,
  avec « Voir la recette » et « Une autre idée ». Candidates : les plats et entrées déjà faits au moins une fois, avec
  une moyenne des avis d'au moins « On aime » (une recette sans avis n'est pas candidate) ; la plus anciennement
  faite en premier, à égalité par identifiant, pour que l'ordre ne change pas d'un chargement à l'autre. « Une autre
  idée » passe à la suivante (`?idea=1`, `2`…, en boucle). Aucune candidate : l'encadré disparaît.
- **Recherche** sur le nom et les ingrédients, sans accents ni majuscules, filtrée dans la page à chaque frappe
  (comme l'Historique et les Adresses).
- **Filtres** en puces : Tout, Entrée, Plat, Dessert, Goûter, Apéro ; puis « 30 min ou moins », « Facile »,
  « Végétarien ». **Tri** : préférées du foyer (par défaut), pas faites depuis longtemps, les plus rapides, de A à Z.
  Filtres et tri dans la page aussi : un foyer a quelques dizaines de recettes, pas des milliers.
- **Une carte par recette** : le dessin de son type, le nom, « 55 min, facile », le nombre de membres qui l'adorent
  et le nombre de notes (§ 3). Toucher la carte ouvre la fiche. Pour l'instant, toutes les cartes portent
  le dessin de la marmite ; un dessin par type viendra plus tard.
- Liste vide : un état vide qui invite à ajouter la première recette.

## 3. La fiche

Dans le volet des détails, comme les autres fiches. En tête : le nom, « Plat, de Camille », le temps total et la
difficulté, « Faite le 2 déc. », le bouton **Cuisiner**, le crayon. Quatre onglets partout, sur
l'ordinateur aussi : le volet des détails y est étroit.

- **Ingrédients**
  - `− 4 personnes +` : les quantités suivent, arrondies proprement (§ 4). Le nombre choisi est dans l'adresse
    (`?servings=6`), recalculé par le serveur.
  - Une case par ingrédient pour cocher ce qui manque, puis **« Ajouter 2 manquants aux courses »**, et
    **« Tout ajouter »**. Un ingrédient déjà sur la liste porte « déjà dans les courses ». Le bouton compte les
    cases cochées et reste grisé tant qu'aucune ne l'est (un petit contrôleur Stimulus). Le nombre de personnes
    choisi suit d'un onglet à l'autre. Après l'ajout, le volet reste ouvert : le bloc des ingrédients est remplacé sur
    place (Turbo Stream), avec le message et « Annuler » en haut, les cases décochées et les pastilles à jour. Le
    toast de la page n'aurait été ni visible ni utilisable : la boîte de dialogue est au-dessus de tout, toasts
    compris. Sans JavaScript, retour à la liste des recettes, où le toast s'affiche.
- **Étapes** : numérotées ; une durée écrite dans le texte (« laisse mijoter 20 min ») devient une pastille
  « Minuteur : 20 min ». Puis **« Cuisiner pas à pas »**.
- **Notes**
  - Les notes du foyer, les plus récentes en haut : astuces, remplacements, ce que les enfants en pensent. Un champ
    pour en ajouter.
  - **L'avis du foyer** : une ligne par membre (On adore, On aime, Bof, Pas encore goûtée), puis « Ton avis » en
    trois puces.
  - **Déjà faite** : « 3 fois, la dernière le 2 décembre », et « On l'a faite aujourd'hui ».
- **Infos** : type, difficulté, préparation, cuisson, pour combien, végétarien, source (un lien si c'en est un), et
  **Partager**.

**Différence avec la maquette :** les quantités ne sont pas recalculées *dans le texte des étapes*. La maquette
reliait chaque étape à ses ingrédients, ce qui demanderait une saisie technique (« {oignons} ») ou une IA. Les étapes
restent du texte libre, et les quantités recalculées sont dans la liste, à côté (mode cuisine compris).

## 4. Ingrédients et quantités

Un ingrédient se tape sur une ligne, comme on l'écrit : « 4 gousses d'ail », « 400 g de riz », « 1/2 citron »,
« sel, poivre ». Le texte est gardé tel quel ; il est lu à l'affichage par un objet du domaine
(`Recipes::IngredientLine`), testé de façon exhaustive :

- **quantité** : un entier, un décimal (« 1,5 »), une fraction (« 1/2 », « ½ », « ¼ », « ¾ »), éventuellement
  accolée à l'unité (« 400g ») ;
- **unité** connue : g, kg, ml, cl, l, c. à café, c. à soupe, cuillère(s), pincée(s), gousse(s), sachet(s),
  branche(s), bouquet(s), tranche(s), boîte(s), verre(s), tasse(s) ;
- **nom** : le reste, sans le « de » ou « d' » qui suit la quantité ou l'unité (« ¼ de chou », « 1/4 de litre de
  lait ») ;
- un espace entre milliers est lu (« 1 000 g ») ; un chiffre qui reste après la quantité et l'unité (« 1 kg 500 de
  pommes de terre ») laisse la ligne telle quelle ; « rase », « bombée », « comble » après une cuillère restent avec la
  quantité (« 3 c. à soupe rases ») ;
- les unités qui ne sont pas des mesures (pincée, gousse, bouquet, tranche, verre, tasse, brin, feuille, boîte,
  sachet, cuillère) ne sont des unités que devant « de » ou « d' » : « 1 bouquet garni » est un « bouquet garni », sans
  unité ;
- **sans quantité lisible** (« sel, poivre », « du gingembre ») : la ligne s'affiche telle quelle et ne change pas avec
  les portions.

**Recalcul** pour N personnes : quantité × N ÷ portions de la recette, puis arrondi lisible. Les pièces, cuillères,
pincées, gousses et autres unités sans mesure à la demi-unité jusqu'à 3 (« 1,5 citron »), jamais moins de 0,5 (un
quart de citron s'affiche « 0,5 »), à l'unité au-dessus (3,5 donne 4) ; les poids et volumes à l'unité, à 5 près
à partir de 50 ; à partir de 1 000 g, en kilos à une décimale (« 1,3 kg »), de même pour les litres. Un arrondi
visible porte « arrondi ». On n'écrit jamais 2,25 œufs. Chaque cas limite a sa spec.

**Limite connue** : le nom reste tel qu'il est tapé, sans accord : « 1 citron » pour 8 personnes donne « 4 citron ».

**Pourquoi du texte plutôt qu'une table d'ingrédients** : le formulaire reste un simple champ, ce qu'on a tapé revient
à l'identique, il n'y a pas de lignes à synchroniser, et une recette importée ou collée passe sans transformation. La
lecture est déterministe et rapide pour quelques dizaines de lignes.

## 5. Vers la liste de courses

Un service à part, `Recipes::AddToShopping`, car `Shopping::AddItem` *modifie* un article déjà présent : il le
décoche, remplace sa quantité et son nom. Ce n'est pas ce qu'on veut depuis une recette.

- **Déjà sur la liste** = un article non vidé du foyer (`cleared_at` nul) de même clé (`Shopping::NameKey`), qu'il
  soit à acheter ou déjà dans le panier. Celui-là n'est **pas touché** : ni décoché, ni changé, ni additionné.
- Les autres sont ajoutés avec un `Shopping::Entry` construit directement (nom de l'ingrédient, quantité recalculée
  en texte : « 400 g ») : le nom n'est pas relu comme une saisie (« 7up » reste « 7up »). `Shopping::AddItem` ne prend
  aujourd'hui qu'un texte et rafraîchit la liste à chaque article : la PR 3 lui ajoute un `entry:` (à la place de
  `text:`) et une option pour ne pas rafraîchir, que `Recipes::AddToShopping` fait une seule fois à la fin. Un
  article vidé revient comme un neuf, rangé là où le foyer le range d'habitude (magasin, rayon).
- Les ajouts se font dans une transaction, un point de sauvegarde par ingrédient, avec `Shopping::AddItem` en
  `overwrite: false` : un article qui existe (non vidé) au moment de l'insertion n'est **jamais** modifié, même si un
  autre membre l'ajoute au même instant ; il est alors compté « déjà dans les courses », jamais « ajouté » (l'annulation
  ne le retire donc pas). Deux lignes de la recette pour le même article (« 50 g de beurre », « 10 g de beurre ») :
  l'article est ajouté une fois, avec la première quantité, sans rien dire de plus.
- Une seule mise à jour de la liste à la fin, pas une par ingrédient. Un ingrédient refusé (nom trop long) est cité
  dans le message, les autres sont ajoutés.
- Le message : « 3 ingrédients dans les courses. Déjà dans les courses : riz, tomates. » Si tout y était : « Déjà
  dans les courses : riz, tomates. »
- **Annuler** (un bouton du message, en haut du bloc des ingrédients ; `DELETE /recettes/:id/courses`) retire les articles que cet ajout
  a créés ou fait revenir, s'ils sont encore à acheter.
- Un ingrédient sans quantité lisible part sans quantité. Les cas « déjà coché », « déjà vidé », « nom refusé » ont
  leur spec.

## 6. Le mode cuisine

Une page plein écran, sans volet : `Étape 2 sur 4` en titre de l'étape, l'étape en très grand, « Ensuite : … »,
Précédente et Suivante, **Terminé** à la dernière (qui note « faite aujourd'hui »). Les ingrédients à cocher au fur et à mesure : à gauche sur
l'ordinateur, derrière un bouton sur le téléphone, pour le nombre de personnes choisi sur la fiche.

- **Écran allumé** : l'API Screen Wake Lock du navigateur (Chrome, Safari 16.4+, Firefox 126+), demandée à
  l'ouverture et redemandée au retour sur l'onglet. Dans l'app Android, si le WebView ne la fournit pas, un petit
  composant natif (bridge, ADR 0014) garde l'écran allumé. Une pastille « Écran allumé » le montre.
- **Minuteurs** : « Lancer le minuteur : 20 min » ; ceux en cours restent visibles en haut ; à la fin, un son et un
  message. Ils vivent dans la page : écran verrouillé ou onglet caché, rien ne sonne. Une vraie notification Android à
  l'heure dite viendra plus tard si le besoin se confirme.
- Tout est dans la page (Stimulus) : rien n'est enregistré en route, sauf « Terminé ».

**Choix de la PR 5.** La page est `GET /recettes/:id/cuisiner?servings=6` (`Recipes::CookingModesController`, droits
de la fiche) ; sans étape, retour à la fiche avec un message. « Terminé » est `POST /recettes/:id/cuisiner` : il note
« faite aujourd'hui » (`Recipe#mark_cooked_by!`, une fois par membre et par jour, comme le bouton de la fiche) et
revient à la liste avec un message, car le Turbo Stream de « On l'a faite aujourd'hui » n'aurait rien à remplacer
ici. Toutes les étapes sont dans la page, une seule est visible. Le bouton « Cuisiner » est dans l'en-tête de la fiche
et sous les étapes. Les minuteurs se règlent à l'horloge (pas au nombre de tops), donc un onglet resté caché sonne
dès qu'on le revoit ; le son est un bip Web Audio, sans fichier. Dans l'app, le tirer-pour-rafraîchir est coupé sur
cette page, et « Terminé » y quitte l'écran de cuisine (le bouton Retour de l'app), la liste montrant le message. Un bouton « Plein écran » (API Fullscreen, sur un geste, jamais à l'ouverture) n'apparaît que si le navigateur le permet (pas sur Safari iPhone) et jamais dans l'app. L'écran allumé vient du navigateur ; le composant `awake` n'agit que sans l'API ou si elle est refusée.

## 7. Ajouter une recette

Le « + » du bandeau et le menu « Ajouter » du mur ouvrent **Nouvelle recette** :

- **Depuis un lien** : on colle l'adresse d'un site de recettes. Le serveur lit la page et cherche la recette décrite
  au format schema.org `Recipe` (JSON-LD) : nom, ingrédients, étapes, temps, portions, catégorie. Le formulaire
  s'ouvre pré-rempli, avec la source ; on relit, on corrige, on enregistre. Rien n'est enregistré sans le bouton.
  Page sans recette lisible : « Ce site ne décrit pas sa recette. Copie-la à la main. »
- **L'écrire ou la coller** : le formulaire vide. Un texte reçu par message se colle dans Ingrédients et Étapes, une
  ligne par ingrédient, une par étape.

L'encadré de la maquette 06 qui renvoie une photo vers « ton assistant IA relié à Easy Home » n'est pas construit : il
supposait un serveur MCP, écarté. La photo reviendra avec l'assistant dans l'app.

**Le formulaire** : nom (obligatoire), type en puces (Plat par défaut), difficulté en puces (Facile par défaut),
préparation et cuisson en minutes, pour combien (4 par défaut), végétarien, ingrédients (une ligne chacun), étapes (une
ligne chacune), source (texte, « La recette de mamie ») et lien de la source. La suppression est dans le formulaire,
après confirmation (§ 9).

**Lire une page d'un autre site** demande des précautions (ADR 0031), derrière un adaptateur
(`RecipeImport::Fetcher`), avec un faux en test : aucun appel réseau dans la suite.

- **Pas d'accès au réseau du serveur** :
  - `http` et `https` seulement, ports 80 et 443 ;
  - le nom est résolu, chaque adresse IP vérifiée, et la connexion se fait **à l'IP vérifiée** (pas de seconde
    résolution qu'un DNS piégé pourrait changer), en gardant le nom d'origine pour le TLS (SNI et vérification du
    certificat) ;
  - **seule une adresse unicast publique est acceptée**. Sont refusées notamment : `0.0.0.0/8`, boucle locale,
    réseaux privés (RFC 1918), lien local (dont `169.254.0.0/16`, les métadonnées d'un hébergeur), CGNAT,
    multicast, `240.0.0.0/4` et diffusion, et en IPv6 `::`, `::1`, `fc00::/7`, `fe80::/10`, multicast, ainsi que
    l'IPv4 encapsulée (IPv4 dans IPv6, NAT64 `64:ff9b::/96`, 6to4 `2002::/16`), vérifiée comme une IPv4 ;
  - 3 redirections au plus, chacune revérifiée de la même façon.
- **Bornes** : 10 secondes ; 2 Mo lus au fil de l'eau, décompression comprise ; `text/html` seulement ; aucun cookie.
  Le JSON-LD retenu est borné en taille et en profondeur.
- **Le contenu importé est du texte brut** : balises retirées, entités décodées, jamais affiché sans échappement. Les
  valeurs sont ramenées aux limites du modèle (§ 10) : durées ISO 8601 (`PT1H30M`) en minutes, `recipeYield` lu
  comme un nombre de portions (sinon 4), `recipeInstructions` en texte, en `HowToStep` ou en sections. Un texte trop
  long est coupé et signalé dans la relecture.
- **Limite** : 20 imports par heure et **par utilisateur** (`rate_limit ... by: -> { Current.user.id }`, et non par
  IP, qui serait celle du proxy).
- Gem dédiée ou code maison : voir « Choix de la PR 6 » ci-dessous.

**Choix de la PR 6.**

- **Code maison, aucune gem de plus.** Nokogiri est déjà là (Rails) et suffit pour trouver les
  `<script type="application/ld+json">` ; le reste est du `JSON.parse` et quelques règles. Les gems d'import de
  recettes lisent aussi le microdata et les heuristiques, ce que l'ADR écarte, et un client HTTP « sûr » de plus
  serait une dépendance à vérifier pour ce qui tient en un adaptateur de 150 lignes avec `Net::HTTP`, testé contre un
  vrai serveur TLS local.
- **Où** : `RecipeImport::Fetcher` (adaptateur, `app/adapters`) lit la page, avec `RecipeImport.fetcher` et un
  `FakeRecipeFetcher` dans toutes les specs. Le domaine pur (`app/domain/recipe_import`) : `PublicAddress` (la liste
  des adresses refusées), `IsoDuration`, `PlainText`, `JsonLd` (trouve la recette), `DraftBuilder` (la ramène aux
  attributs de `Recipe` et aux limites du modèle). Le service `Recipes::ImportFromLink` les enchaîne (`Failure[:code]`).
- **Connexion à l'IP vérifiée, TLS sur le nom** : `Net::HTTP#ipaddr=` fait ouvrir la socket vers l'IP vérifiée alors que
  l'adresse de l'objet reste le nom d'origine : c'est ce nom que le client envoie en SNI, dans `Host`, et contre lequel
  `post_connection_check` vérifie le certificat (`VERIFY_PEER`). Aucun proxy d'environnement (`Net::HTTP.new(…, nil)`).
  Plusieurs IP : chacune est vérifiée, une seule refusée refuse l'adresse ; on essaie ensuite chacune dans l'ordre si la
  connexion échoue (un AAAA mort ne bloque pas un site).
- **Taille et compression** : `Accept-Encoding: gzip, identity` posé à la main, donc `Net::HTTP` ne décompresse pas ; la
  lecture est faite morceau par morceau et le gzip est décompressé ici (`Zlib::Inflate` avec un bloc), en comptant les
  octets reçus et ceux décompressés (une « bombe » de 3 Ko qui donne 40 Mo est refusée). Tout autre codage est refusé.
  10 secondes pour l'ensemble (résolution, connexion, redirections, lecture), mesurées à l'horloge monotone : le
  `read_timeout` de `Net::HTTP` ne vaut que par lecture, un serveur qui goutte ses en-têtes ou ses morceaux le
  remettrait à zéro, donc chaque échange est aussi enveloppé dans `Timeout.timeout` avec ce qu'il reste du délai
  (spec contre un serveur local qui goutte). Un charset annoncé inconnu ou factice (UTF-7) est lu comme de l'UTF-8.
- **IP refusées** : en plus de la liste ci-dessus, les plages de documentation, de test et d'IETF (`192.0.0.0/24`,
  `192.0.2.0/24`, `198.18.0.0/15`, `198.51.100.0/24`, `203.0.113.0/24`, `192.88.99.0/24`), et en IPv6 tout ce qui n'est pas
  dans `2000::/3` (donc `::ffff:0:0:0/96` et `64:ff9b:1::/48` aussi), `2001::/23` (Teredo compris), `2001:db8::/32`,
  `3fff::/20` et `::/96`. L'IPv4 mappée, NAT64 `64:ff9b::/96` et 6to4 est vérifiée comme IPv4. Le nom écrit comme une IP
  (`2130706433`, `0x7f.1`) est résolu par le système puis vérifié : on ne l'interprète pas nous-mêmes.
- **Lecture du JSON-LD** : 20 scripts, 500 000 caractères chacun, imbrication de 20, 2 000 nœuds, 4 niveaux de
  `@graph` ou de `mainEntity`, un JSON tolérant (retours à la ligne bruts, virgule finale, enveloppe `<!-- -->` ou
  CDATA). Un champ imbriqué trop profond pour être lu vaut vide ; un champ échappé deux fois est nettoyé deux fois. La page est lue en HTML5 (Nokogiri, profondeur bornée). `@type` en chaîne ou en tableau, `Recipe`, une adresse
  schema.org ou un préfixe. Une recette sans ingrédients ni étapes n'en est pas une (« Ce site ne décrit pas sa recette »).
- **Correspondances** : `recipeYield` : le premier nombre (« 6-8 parts » donne 6, « Makes 12 cookies » donne 12), sinon 4 ;
  `recipeCategory` : le premier élément qui dit un type (dessert, apéro, goûter, entrée ; sinon Plat) ; `totalTime`
  sert de cuisson seulement si le site ne donne ni préparation ni cuisson ; une durée en années ou en mois n'est pas
  lue (0) ; la source est le nom d'hôte sans `www.`, le lien l'adresse finalement lue (après redirections, sans
  ancre). Les étapes : une par ligne, la numérotation du site (« 1. », « Étape 2 : ») retirée ; les noms de section
  (« La pâte ») ne sont pas gardés. Ingrédients et étapes sont coupés **à la ligne** (jamais au milieu d'un ingrédient)
  quand ils dépassent la limite ; une valeur ramenée aux limites est annoncée au-dessus du formulaire.
- **Parcours** : « Une recette » (`/recettes/new`) offre les deux départs ; le formulaire à la main est
  `/recettes/new?write=1`. « Depuis un lien » est `GET /recettes/import/new`, puis `POST /recettes/import`, qui rend le
  formulaire de création pré-rempli avec le statut 422 (Turbo l'exige pour une page rendue sans redirection) ; les
  échecs rendent l'adresse avec le message. Les deux écrans sont des pages `/new`, donc des modales dans l'app Android
  (`android_v1.json`), sans changement.
- **Limite** : un `MemoryStore` propre au contrôleur (le cache de test est nul), donc par processus : un seul Puma ici.

## 8. Partager

Depuis l'onglet Infos, **Partager** montre le texte de la recette (nom et portions, ingrédients, étapes, notes), avec :

- **Partager** : le menu de partage du téléphone (WhatsApp, e-mail, SMS). Dans le navigateur, l'API Web Share ; dans
  l'app Android, dont le WebView ne la fournit pas, un composant natif qui ouvre le partage d'Android ;
- **Copier le texte**, partout, et seule option là où le partage n'existe pas (navigateur d'ordinateur sans Web
  Share).

Le texte se lit partout, même sans Easy Home. Rien ne sort de l'app sans ce geste.

**Choix de la PR 7.** Le texte est construit côté serveur par `Recipes::ShareText` (domaine pur, testé à part) à
l'affichage de l'onglet Infos : nom et nombre de personnes (celui de l'adresse, `?servings=`), ingrédients un par
ligne avec les quantités recalculées comme dans l'onglet Ingrédients, étapes numérotées telles quelles, notes avec le
prénom de leur auteur (« Un ancien membre » sans compte), source et lien. Il est affiché échappé dans un `<pre>`, et
lu depuis la page (`textContent`) par les contrôleurs : rien n'est renvoyé au serveur. Mêmes droits que la fiche
(un autre foyer ou un invité : 404). Le contrôleur Stimulus `share` montre **Partager** si `navigator.share` existe
(`{ title, text }`, la fermeture du menu, `AbortError`, reste silencieuse) et gère **Copier le texte** (API
Clipboard, sinon sélection et `execCommand("copy")`, sinon un message qui invite à copier à la main ; confirmation
« Texte copié » pendant 4 s). Dans l'app, le contrôleur `bridge--share` montre **Partager** (il ne se charge que dans
l'app) quand le WebView n'a pas Web Share et envoie `share` au composant natif, qui ouvre le menu d'Android. Comme
pour `awake`, aucun test de `enabled` : au démarrage à froid, le pont garde le message. Sur ordinateur sans Web
Share, seul « Copier le texte » apparaît.

## 9. Droits

Comme les Adresses : les membres et les gestionnaires voient, ajoutent et modifient les recettes de leur foyer
(`RecipePolicy`, `HouseholdPolicy#manage?`) ; la suppression a sa règle, ci-dessous. Chacun donne son avis et note
« faite ». Les notes suivent les règles des commentaires (ADR 0026) : chacun modifie et supprime les siennes, un
gestionnaire peut aussi supprimer celles des autres. Un invité ne voit pas la section (`visible_sections`). Jamais
les recettes d'un autre foyer.

**Supprimer une recette** emporte les notes des autres, les avis et les « faite le ». Elle est donc réservée à **celui
qui l'a ajoutée et aux gestionnaires**, après une confirmation qui le dit (« Ses 3 notes et les avis du foyer
disparaissent aussi »). Les autres membres la modifient.

**Les notes sur une recette** demandent d'adapter les commentaires : `Recipe` dans `Comment::SUBJECT_TYPES`,
`Recipe#archived?` (toujours faux), `CommentPolicy` qui s'appuie sur `RecipePolicy#show?` (qui refuse les invités),
`has_many :comments, as: :subject, dependent: :destroy` sur `Recipe` avec sa spec, et `recipe_id` dans les cibles
de `CommentsController` (et ses routes). Le `Scope` de `CommentPolicy` n'a pas besoin de clause pour `Recipe` : un
invité ne voit pas la section, et les membres passent par les foyers qu'ils gèrent.

**Choix de la PR 4.** Une note de recette n'a pas de photo (le champ est absent et le serveur l'ignore) : une recette
n'a pas de photos, la photo du plat est hors périmètre, et `Photo` n'accepte pas `Recipe` comme sujet. Un avis
(`RecipeRating`) disparaît avec le compte (`on_delete: :cascade`) : plus personne n'est là pour le porter ; un « faite
le » (`RecipeCooking`) garde son jour (`nullify`), comme une tâche faite par un ancien membre (ADR 0019). La moyenne
compte tous les avis restants, y compris ceux d'un membre sorti du foyer sans supprimer son compte. Les gestes de
l'onglet Notes (note, avis, « faite aujourd'hui ») répondent par un Turbo Stream qui remplace le bloc et la ligne
« Faite le » de l'en-tête ; sans JavaScript, retour à la fiche.

**Avis des enfants** : un avis par compte. Les enfants sans compte passent par une note (« Léo adore ») ; noter
« pour » quelqu'un reste possible plus tard.

## 10. Modèle

```
Recipe
  household
  created_by      (utilisateur, nul si le compte disparaît)
  name            (100, obligatoire)
  course          (starter, main, dessert, snack, apero ; main par défaut)
  difficulty      (easy, medium, hard ; easy par défaut)
  prep_minutes    (0 à 1 440)
  cook_minutes    (0 à 1 440)
  servings        (1 à 50, 4 par défaut)
  vegetarian      (booléen)
  ingredients     (texte, une ligne par ingrédient, 5 000)
  steps           (texte, une ligne par étape, 10 000)
  source          (texte, 300 : « La recette de mamie », « recettes.example.com »)
  source_url      (500, http ou https seulement, validé par le modèle : jamais de « javascript: »)

RecipeRating      recipe, user, value (0 Bof, 1 On aime, 2 On adore), unique par recette et utilisateur
RecipeCooking     recipe, cooked_by (nul si le compte disparaît), cooked_on (date du foyer)
Comment           subject_type « Recipe » ajouté (ADR 0026) : les notes
```

- Types et difficultés : des clés fixes dans le modèle, leurs noms dans les locales. Une recette se supprime avec ses
  avis, ses « faite le » et ses notes.
- « Faite aujourd'hui » deux fois le même jour par le même membre n'ajoute pas de ligne (index unique sur la
  recette, le membre et le jour). Un passage d'un compte supprimé garde sa date, sans membre.
- La recherche porte sur le nom et le texte des ingrédients ; les filtres et tris lisent ces colonnes, la moyenne des
  avis et la dernière date de « faite ».

## 11. Découpage en PR

Dans une branche d'intégration `cuisine`, partie de `adresses` (pas encore dans `main`) : le mur et la numérotation
des ADR en dépendent.

1. Conception, ADR 0031, maquettes 05 et 06.
2. Section Cuisine, mur, modèle `Recipe`, liste, fiche (Ingrédients, Étapes, Infos), formulaire, suppression.
3. Lecture des ingrédients, portions ajustables, manquants vers les courses.
4. Notes (commentaires adaptés, § 9), avis, « faite le », idée du soir, recherche, filtres et tri.
5. Mode cuisine : étapes, minuteurs, écran allumé (et composant natif si besoin).
6. Import depuis un lien (schema.org, lecture sûre de la page, relecture).
7. Partage en texte (Web Share, composant natif Android, copier).

Parcours critiques à ajouter dans `docs/tests.md` : créer une recette et la retrouver ; changer les portions puis
envoyer les manquants aux courses ; importer depuis un lien ; cuisiner pas à pas jusqu'à « Terminé ».