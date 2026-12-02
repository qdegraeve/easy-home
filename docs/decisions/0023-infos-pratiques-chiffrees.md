# 0023. Infos pratiques : valeurs chiffrées par Active Record Encryption

- Statut : acceptée
- Date : 2026-12-02

## Contexte

Les infos pratiques (`docs/ux/revue-ux-v3.md`, « Organisation en trois onglets » et décisions 4 à 6) gardent le
Wi-Fi, le code du portail, celui de l'alarme : les secrets les plus sensibles du foyer. Le propriétaire a décidé de
les chiffrer dès la première PR, et de marquer certaines infos « Sensible ».

## Décision

- **`HouseholdInfo#value` chiffrée** par Active Record Encryption (`encrypts :value`), non déterministe : on ne
  cherche jamais par valeur. Le titre et le détail (le réseau, l'emplacement d'un compteur) restent en clair.
- **Clés** (`primary_key`, `deterministic_key`, `key_derivation_salt`) dans les credentials Rails de chaque
  environnement, sous `active_record_encryption` : celles de développement sont dans
  `config/credentials/development.yml.enc`, celles de production à ajouter par le propriétaire (voir Conséquences).
  En test, des clés fixes et sans valeur dans `config/environments/test.rb`.
- **Jamais dans un journal** : `household_info.value` est filtré des paramètres (`filter_parameter_logging.rb`). Une
  valeur n'entre ni dans une notification ni dans un e-mail.
- **« Sensible »** (case de l'info, décochée par défaut, décision 5) : masquée dans la liste jusqu'à « Afficher ».
  La page n'est jamais gardée dans un cache (Turbo ni navigateur), pour qu'une valeur affichée ne revienne pas. La
  valeur est dans la page (le masque est un confort, pas une protection) : la protection est l'accès, limité aux
  membres ; un invité n'en voit aucune, même avec « Tout ouvrir », jusqu'à la PR suivante (ouverture info par info).

## Alternatives écartées

- **Gem de chiffrement** (lockbox…) : Rails le fait déjà.
- **Chiffrer le titre et le détail** : rien de secret, et ils servent à lire la liste.
- **Valeur jamais envoyée dans la page, chargée à « Afficher »** : une requête de plus pour un gain nul (qui voit la
  page a le droit de voir la valeur).

## Conséquences

- **Avant le déploiement**, ajouter les clés de production :
  `bin/rails db:encryption:init` affiche trois clés à coller sous `active_record_encryption:` dans
  `bin/rails credentials:edit --environment production`. Sans elles, l'app démarre, mais lire ou écrire une info
  lève une erreur (500).
- Perdre la clé maîtresse des credentials de production rend les valeurs illisibles, comme le reste des credentials :
  elle est déjà sauvegardée hors du Mac (`docs/infrastructure.md`).
- Une sauvegarde de la base ne contient que des valeurs chiffrées.