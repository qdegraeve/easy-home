# 0011. Stockage des photos : Active Storage sur disque, images normalisées sans métadonnées

- Statut : acceptée
- Date : 2026-11-20

## Contexte

Le suivi des plantes passe par des photos prises au téléphone. Une photo de téléphone pèse plusieurs Mo et porte des
métadonnées EXIF, dont souvent la position GPS : elle révèle l'adresse de la maison. Les photos serviront aussi à
l'analyse par l'IA (ADR 0008), qui ne doit recevoir ni l'adresse ni les métadonnées.

## Décision

- **Active Storage**, service disque (`storage/`), sur le volume Kamal `easy_home_storage` en production.
- **Contrôle du fichier sur son contenu** (`PhotoUpload`, détection par Marcel) : JPEG, PNG ou WebP, 15 Mo maximum.
  Le nom ou le type annoncé par le navigateur ne comptent pas. Les dimensions sont lues dans l'en-tête avant tout
  traitement : au-delà de 100 mégapixels (bombe de décompression), le fichier est refusé. Le chargement est strict :
  une image aux données corrompues ou tronquées est refusée au lieu d'être enregistrée abîmée.
- **Normalisation à l'envoi** (`Photos::Add`, libvips via `image_processing`) : rotation selon l'orientation du
  téléphone, 2048 px maximum, réenregistrement en JPEG qualité 85 **sans aucune métadonnée**. Seule cette version est
  stockée : l'original n'est pas conservé.
- **Limite en amont** : Thruster refuse toute requête de plus de 20 Mo (`MAX_REQUEST_BODY` dans `config/deploy.yml`),
  avant qu'elle n'atteigne Rails : un envoi géant ne remplit ni la mémoire ni le disque du serveur.
- **Poids stocké** : une photo de téléphone 4000×3000 de 11 Mo est stockée en 2048×1536, environ 1,6 Mo dans le pire
  cas (image très détaillée), traitée en 0,2 s.
- **Date de prise de vue** : lue dans l'EXIF (`DateTimeOriginal`, avec son décalage horaire s'il existe) avant de
  retirer les métadonnées ; sans date plausible (absente, dans le futur, avant 2000), la photo est datée de l'envoi.
  Elle se corrige à la main (jour seulement, jamais dans le futur).
- **Variantes** pour l'affichage : vignette carrée 320 px et grand format 1600 px.
- **Accès** : liens signés standard d'Active Storage, impossibles à deviner mais accessibles sans connexion à qui
  possède le lien. Acceptable parce que les photos ne portent plus de métadonnées.

## Alternatives écartées

- **Conserver l'original** : plus de place et le GPS stocké ; aucune utilité identifiée.
- **Contrôleur de fichiers authentifié** : plus strict, mais plus de code pour un risque faible (lien partagé par
  erreur, photo sans métadonnées). À reconsidérer si des photos sensibles apparaissent.
- **Gem de validation** (`active_storage_validations`) : une dépendance pour deux règles simples.

## Conséquences

- Une photo stockée pèse quelques centaines de Ko au plus.
- libvips est nécessaire partout où l'app tourne (déjà dans l'image Docker et la CI).
- Une photo illisible malgré un type valide est refusée avec le même message qu'un fichier qui n'est pas une image.

## Complément (23 novembre 2026)

Les photos ont un sujet polymorphe (ADR 0016) : plante, équipement ou tâche. La correction de la date à la main
reste propre aux photos de plante pour l'instant ; pour un équipement ou une tâche, la date est celle de l'EXIF ou de
l'envoi.


## Complément (1er décembre 2026) : cache et miniatures préparées

Chaque requête vers le serveur de la maison passe par le tunnel Cloudflare, servi depuis un point de présence lointain
(Madrid) : environ 1 s par requête, même pour une page vide. Avec le mode « redirection » d'Active Storage, une
miniature coûtait deux allers-retours, à une adresse temporaire que ni le téléphone ni Cloudflare ne gardaient.

- **Photos servies par l'app** (`resolve_model_to_route = :rails_storage_proxy`) : adresse permanente, réponse
  `Cache-Control: public, immutable` sans cookie. Le téléphone et Cloudflare la gardent ; une photo déjà vue ne
  repasse plus par la maison. L'accès ne change pas : un lien signé, comme avant.
- **Conséquence acceptée** : une photo supprimée peut rester dans le cache de Cloudflare jusqu'à son éviction, pour
  qui possède déjà son lien.
- **Miniatures préparées à l'envoi** (`preprocessed: true`) : un job calcule la vignette et le grand format dès
  l'enregistrement. Les versions restent déclarées dans le modèle ; une version ajoutée plus tard, ou pas encore
  prête, est calculée à la demande au premier affichage, comme avant. Pas d'originale affichée en attendant : elle
  pèse jusqu'à plusieurs centaines de Ko par photo, à faire passer par le tunnel.
