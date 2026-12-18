# Maquettes v4 : les affiches

Nouvelle identité de l'app, plus marquée que le Lagon (ADR 0022). Pour parcourir les maquettes, ouvrir
[`index.html`](index.html) dans un navigateur : chaque fichier se suffit à lui-même. Seules les polices viennent du web.

## Règles de version

- `recherche/` : les essais qui ont mené au choix des affiches. **Figé**, on n'y touche plus.
- `affiches-01.html`, `affiches-02.html`... : les versions à venir. **Une version montrée ne change plus** : la
  suivante part d'une copie, avec le numéro d'après.
- Chaque version a sa ligne ici (date, ce qui change, ce qui a été décidé) et son lien dans `index.html`.
- Données fictives uniquement, le dépôt est public. Les retours du sondage se notent sans nommer personne.

## Affiches

Ce que l'app sait faire et qui reste à dessiner : [`parite.md`](parite.md). Les règles du système,
et comment ajouter une rubrique : [`systeme.md`](systeme.md). Depuis la 03, les sources sont dans
[`sources/`](sources/) : `sources/construire.sh 04` assemble la page.

| Date | Version | Ce qui change | Décision |
|---|---|---|---|
| 2026-12-11 | [Affiches 01](affiches-01.html) | Le mur seul, réécrit proprement : toutes les rubriques, fiche plante, courses, nuit. Plein écran sur téléphone. Le bouton rond s'efface quand on descend. | Ne pas sacrifier l'usage au style : garder semaine et mois dans l'agenda, lisibles. |
| 2026-12-11 | [Affiches 02](affiches-02.html) | Agenda (semaine, mois, jour), aujourd'hui et historique, créer et modifier une tâche, fiche de tâche. | - |
| 2026-12-11 | [Affiches 03](affiches-03.html) | Toute l'app : courses, plantes, équipements, infos, réglages, membres, connexion. Mur à arranger soi-même, esquisse de la cuisine. Relue par un designer UX / UI. | Le « + » du bandeau remplace le bouton natif. Plus de menu « ⋮ ». Pas de version tablette. |
| 2026-12-11 | [Affiches 04](affiches-04.html) | Modifier, supprimer, favori, copier, afficher : des icônes, posées sur l'affiche ou sur la photo. | Demande : des icônes connues plutôt que du texte, plus faciles à caser. |
| 2026-12-14 | [Affiches 05](affiches-05.html) | La cuisine, première version : liste et filtres, idée du soir, fiche recette (portions, manquants vers les courses, remplacer un ingrédient, variantes, avis du foyer), import par photo, lien ou texte avec relecture, adaptation aux appareils, mode cuisine. | - |
| 2026-12-14 | [Affiches 06](affiches-06.html) | La cuisine, sans IA dans l'app : notes du foyer à la place des variantes, import depuis un lien ou écrite à la main (la photo passe par l'assistant IA de chacun), partage en texte, un ingrédient déjà dans les courses est signalé sans additionner. | - |
| 2026-12-16 | [Affiches 07](affiches-07.html) | Nouvelle recette en deux volets : le texte d'origine (collé, ou un lien) à gauche, la recette à droite ; « Transcrire » la remplit sans IA (titres de partie, sinon blocs et quantités), on corrige à côté de l'original. Deux onglets sur téléphone. Champ « À savoir » (matériel, conservation, astuces). | - |
| 2026-12-18 | [Plusieurs foyers 01](foyers-01.html) | Page à part, aux couleurs de l'app : changer de foyer en un geste (bandeau, mur, volet), le foyer dans les notifications, la fiche d'un autre foyer qui le rend actif, la cuisine et les adresses de tous ses foyers, la cuisine ouverte à un invité. Conception `docs/conception/plusieurs-foyers.md`. | - |

## Retours du sondage

Encore partiels au 11 décembre 2026 : les affiches plaisent beaucoup, et le tableau de bord des tuiles a aussi du
succès. D'où le mur d'affiches, qui reprend cette idée.

## Recherche

| Date | Maquette | Contenu | Décision |
|---|---|---|---|
| 2026-12-08 | [Premières pistes](recherche/01-premieres-pistes.html) | Plusieurs styles audacieux, jour et nuit. | Piste éditoriale écartée. |
| 2026-12-08 | [Thèmes B et C](recherche/02-themes-b-et-c.html) | Le pixel et une autre piste, plus poussés. | - |
| 2026-12-08 | [Une page par thème](recherche/03-page-par-theme.html) | Chaque thème appliqué à une liste et à une fiche. | A (première version) et C écartés. |
| 2026-12-09 | [Prototypes cliquables](recherche/04-prototypes-cliquables.html) | Les thèmes retenus deviennent manipulables. | Demande : des usages vraiment différents d'un thème à l'autre. |
| 2026-12-09 | [Un usage par thème](recherche/05-usages-differents.html) | Tuiles, maison en pixel, affiches à balayer, fiche à onglets. | Restait à régler la navigation entre rubriques. |
| 2026-12-09 | [Navigation](recherche/06-navigation.html) | Bouton rond sur téléphone, versions ordinateur. | Pixel mis de côté pour un autre projet. Restent les tuiles et les affiches. |
| 2026-12-10 | [Affiches sur ordinateur](recherche/07-affiches-ordinateur.html) | Colonne d'icônes avec « Tout voir », ou onglets alignés. | Les grandes bandes prenaient trop de place. |
| 2026-12-10 | [Sondage, version 1](recherche/08-sondage-1.html) | App actuelle, tuiles et affiches dans un seul fichier. | Retours : visuels trop prédéfinis, appui long trop lent, fiche trop simpliste. |
| 2026-12-10 | [Tâches imprévues](recherche/09-taches-imprevues.html) | Taper n'importe quelle tâche : motif calculé, titre ajusté. | Motifs calculés retenus, avec un dictionnaire d'icônes enrichi au fil du temps. |
| 2026-12-10 | [Fiche en blocs](recherche/10-fiche-en-blocs.html) | Fiche plante en blocs à déplier. | Écartée : pas de défilement suivi de dépliage. |
| 2026-12-10 | [Fiche à quatre onglets](recherche/11-fiche-quatre-onglets.html) | Soins, Photos, Échanges, Infos. | Retenue. |
| 2026-12-10 | [Sondage, version 2](recherche/12-sondage-2.html) | Quatre onglets, motifs calculés, tampon en un appui. | Les affiches plaisent beaucoup, mais le tableau de bord des tuiles aussi. |
| 2026-12-10 | [Mur d'affiches](recherche/13-mur-affiches.html) | Le tableau de bord des tuiles, en affiches bord à bord. | Retenu, à intégrer au sondage. |
| 2026-12-10 | [Sondage, version 3](recherche/14-sondage-3.html) | Le mur rejoint le sondage, les versions d'avant restent. | On avance sur les affiches. Point de départ de la suite. |