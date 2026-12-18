# 0027. Les affiches, en composants

- Statut : acceptée
- Date : 2026-12-11

## Contexte

Le thème « affiches » (maquettes dans `docs/maquettes/v4/`) remplace l'identité lagon (ADR 0022). Aujourd'hui, le style
vit dans des helpers `*_class` et dans chaque vue : changer de design touche une soixantaine de fichiers, et deux écrans
qui montrent la même chose peuvent diverger (la galerie de photos d'une plante et celle d'un équipement).
Conception : `docs/conception/affiches-composants.md`.

## Décision

- **Deux étages de ViewComponent**, au-dessus des jetons CSS : `Ui::` ne connaît que l'apparence, les composants métier
  remplissent ses slots. Les classes d'apparence ne s'écrivent que dans `Ui::`.
- **Des encres** (`Ui::Inks`) plutôt que des couleurs : un composant reçoit `ink: :pink`, posé en `data-ink`. La nuit ne
  change que la valeur des encres. Le rouge n'est pas une encre : il dit « en retard » ou « dangereux ».
- **La nuit** se choisit dans les réglages (automatique, jour, nuit) et se garde sur le téléphone, dans le cookie `theme`
  posé en `data-theme` sur `<html>` ; automatique suit le téléphone (`prefers-color-scheme`).
- **Une même chose s'ouvre, se parcourt et se ferme partout de la même façon**, prouvé par des exemples RSpec partagés.
- **Des dessins en SVG** dans le dépôt, choisis d'après le texte (`Drawings::Dictionary`), ou un motif calculé, toujours
  le même pour le même texte (`Drawings::Pattern`). Une tâche n'a pas de vignette à elle : elle reprend celle de sa
  plante ou de son équipement (sa photo, sinon son dessin) ; seule une tâche liée à rien dessine son titre. Dans la
  fiche d'un élément, ses tâches n'ont pas de vignette : ce serait encore la sienne.
- **Bricolage Grotesque** (licence OFL) servie par l'app, jamais par Google (ADR 0022).
- **Une galerie** : les previews de ViewComponent (`/rails/view_components`), en développement et en test.

## Alternatives écartées

- **Tout en partials** : arguments non vérifiés, pas de slots.
- **Des classes CSS partagées** (`.btn`) : elles n'uniformisent ni le HTML, ni l'accessibilité.
- **Lookbook** pour la galerie : une gem de plus, quand les previews suffisent.

## Conséquences

- Onze PR dans `refonte/affiches`. L'ADR 0022 reste vraie jusqu'à la fusion dans `main`.
- Ajouter un dessin : son fichier dans `app/assets/images/drawings` et ses mots dans le dictionnaire.
- Ajouter une brique demande sa preview : une spec échoue sinon.
- La vitrine (ADR 0034) copie les encres, la police et les dessins : un changement ici s'y reporte à la main.