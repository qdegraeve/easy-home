# 0031. Cuisine : les recettes du foyer, sans IA, ingrédients en texte lu à l'affichage

- Statut : acceptée
- Date : 2026-12-15

## Contexte

Le propriétaire veut une section pour les recettes que la famille fait vraiment : adapter les quantités, envoyer les
manquants aux courses, trier, voter, partager, importer. « Il faut que ce soit simple à l'utilisation et efficace. »
L'IA (lecture d'une photo, remplacement d'un ingrédient, adaptation à un appareil) a été maquettée puis écartée de la
première version. Conception : `docs/conception/cuisine.md` ; maquettes : `docs/maquettes/v4/affiches-06.html`.

## Décision

- **Une section « Cuisine »** sur le mur, qui prend une ligne d'Agenda (prévu par l'ADR 0029), avec une encre de plus.
- **Aucune IA dans la première version.** Elle reviendra par un assistant dans l'app, réservé aux membres IA, qui
  propose et n'agit pas sans accord (règle de l'ADR 0008), avec sa propre décision.
- **Un modèle `Recipe`** dont les ingrédients et les étapes sont **du texte, une ligne chacun**, lu à l'affichage par
  un objet du domaine (`Recipes::IngredientLine` : quantité, unité, nom). Le recalcul des portions et l'envoi aux
  courses s'appuient sur cette lecture ; une ligne illisible s'affiche telle quelle et ne change pas.
- **Pas de variantes** : des notes, qui sont des commentaires (ADR 0026) dont le sujet est une recette.
- **Avis et « faite le »** dans deux tables : `RecipeRating` (un avis par compte) et `RecipeCooking` (une date par
  passage).
- **Courses sans addition** : un article déjà sur la liste (non vidé, à acheter ou dans le panier) n'est pas touché,
  ni décoché ni changé, et le message le dit. Un service à part, `Recipes::AddToShopping`, car `Shopping::AddItem`
  modifie un article déjà présent ; `AddItem` accepte en plus un `Shopping::Entry` déjà construit et peut différer le
  rafraîchissement de la liste.
- **Nouvelle recette en deux volets** (maquette 07) : à gauche le texte d'origine (collé, ou une adresse), à droite
  la recette ; « Transcrire » remplit la droite sans rien enregistrer, et la personne relit et corrige en gardant
  l'original sous les yeux. Un texte collé est découpé **par des règles, sans IA** (titres de partie, tableau
  Markdown, blocs, quantités), avec des avertissements (nom absent, deux ingrédients sur une ligne, valeurs
  raccourcies) ; les informations qui ne sont ni ingrédient ni étape vont dans un champ **« À savoir »** (colonne
  `good_to_know`), affiché dans Infos et ajouté au texte partagé. Une adresse seule passe par l'import ci-dessous.
  Une limite de 30 transcriptions par heure et par membre couvre les deux.
- **Import depuis un lien** par les données schema.org `Recipe` (JSON-LD) de la page, lues par le serveur derrière un
  adaptateur, avec une lecture sûre : `http(s)` sur les ports 80 et 443, connexion à l'adresse IP vérifiée, TLS
  vérifié sur le nom d'origine, seule une adresse unicast publique acceptée (à chaque redirection), temps et taille
  bornés (décompression comprise), sans cookie, limite par utilisateur. Le contenu importé est du texte brut, ramené
  aux limites du modèle ; il pré-remplit le formulaire.
- **Partage en texte** par l'API Web Share, un composant natif dans l'app Android, et « Copier le texte » partout.
- **Mode cuisine** dans la page : Screen Wake Lock (composant natif si le WebView ne la fournit pas) et minuteurs en
  JavaScript, qui ne sonnent que page visible.
- Mêmes droits que les Adresses, sauf la suppression d'une recette, qui emporte les notes et les avis des autres :
  réservée à celui qui l'a ajoutée et aux gestionnaires. La section reste fermée aux invités. Depuis l'ADR 0033, la
  liste montre les recettes de toute la communauté du compte, et un gestionnaire peut ouvrir la cuisine d'un foyer à
  un invité (voir, donner son avis, noter « faite », écrire des notes ; jamais ajouter ni modifier une recette).
- **Le lien de la source** dans sa propre colonne, limité à `http` et `https` par le modèle.

## Alternatives écartées

- **IA dans l'app dès maintenant** (photo, remplacements, variantes, adaptation aux appareils) : des écrans de
  proposition et de relecture en plus, un coût et une dépendance, pour une version qui doit d'abord être simple.
- **Un serveur MCP** pour que chacun branche son propre assistant : limité selon l'offre IA de chacun, un fournisseur
  OAuth à construire, une nouvelle porte d'entrée sur la production ; pas adapté à un usage grand public.
- **Une table d'ingrédients** (quantité, unité, nom par ligne) : un formulaire plus lourd, des lignes à synchroniser,
  une perte de ce qui a été tapé ; la lecture du texte donne le même service.
- **Des quantités recalculées dans le texte des étapes** : demande de relier chaque étape à ses ingrédients, par une
  saisie technique ou une IA.
- **Additionner les quantités** dans les courses : la quantité y est du texte libre, l'addition ne serait pas fiable.
- **Lire n'importe quelle page par heuristique** (titres, listes) : imprévisible ; la plupart des sites de recettes
  publient déjà le JSON-LD. L'heuristique est en revanche acceptable pour **un texte collé que la personne voit à
  côté de la recette** : elle relit tout avant d'enregistrer, une erreur de découpage se voit et se corrige, et rien
  n'est lu sur le réseau. C'est ce que fait « Transcrire » ; une page web, elle, n'est lue que par ses données
  structurées.

## Conséquences

- Une encre et un dessin de plus ; `Section::ALL` et `Section::LARGE_ORDER` reçoivent la section.
- `Comment::SUBJECT_TYPES` reçoit `Recipe`, et `CommentPolicy` s'appuie sur `RecipePolicy` pour ce sujet.
- Le serveur fait des requêtes HTTP sortantes vers des sites choisis par l'utilisateur : la protection contre les
  requêtes vers le réseau interne est testée.
- Un ou deux composants natifs Android (partage, écran allumé) : un nouveau build de l'app.
- Une recette sans quantités lisibles reste utilisable, mais ne profite ni des portions ni des quantités dans les
  courses.