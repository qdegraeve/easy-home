# 0022. Identité « Lagon » : une palette plus familiale

- Statut : acceptée
- Date : 2026-11-30, amendée le 2026-12-02 (palette « Abricot »)
- Amende : 0013 (palette ; les icônes Lucide et l'absence d'emoji restent)

## Contexte

Après usage, le propriétaire trouve le « carnet de maison » (fond papier beige, encre, vert sapin) trop « pro » pour
une application familiale. La revue UX v3 (`docs/ux/revue-ux-v3.md`, « Direction visuelle ») propose la direction
« Lagon », validée le 30 novembre 2026.

## Décision

- **Mêmes noms de jetons**, nouvelles valeurs (`app/assets/stylesheets/application.tailwind.css`) : la page passe au
  blanc franc (`paper`), les groupes sur un aplat clair (`surface`), une seule couleur d'action bleu-vert lagon
  (`action`), le rouge piment (`alert`) seulement pour ce qui ne doit pas être raté. Les vues suivent sans changement.
- **Nouveaux jetons** : `sun` et `sun-soft` (curcuma, pour marquer « aujourd'hui », jamais en texte), une couleur
  douce par domaine (`plants-soft`, `waste-soft`, `pool-soft`, `pets-soft`, `gear-soft`) pour le fond des pastilles
  d'icône, et le domaine `infos` (infos pratiques, à venir).
- **Contrastes** : chaque couleur de texte garde 4,5:1 sur `paper`, `surface` et son fond doux. Les valeurs de la
  revue ont été foncées d'un cran pour cela (`action` `#0B707A`, `alert` `#B53C0B`).
- **Formes** : groupes plus arrondis (`rounded-2xl` = 20 px), boutons en pilule.
- **Titres** : police arrondie du système quand l'appareil en a une (`ui-rounded`), la police système sinon. Une
  police dédiée (Nunito, licence OFL, servie par l'app) reste possible plus tard, en ajoutant un fichier woff2 : le
  propriétaire ne la veut que si c'est simple, ce n'est pas central.
- **Coque Android et manifeste web** reprennent les valeurs (`colors.xml`, `manifest.json`). Le logo garde ses
  couleurs pour l'instant.

## Alternatives écartées

- **« Case créole »** (crème, terracotta, montrée sur la planche `docs/maquettes/v3/identite.html`) : plus chaleureuse
  encore, mais le fond crème rapproche du beige qu'on quitte.
- **Renommer les jetons** (`paper` → `page`…) : beaucoup de vues touchées pour rien.
- **Police chargée depuis Google Fonts** : un appel à un service externe à chaque ouverture, hors ligne cassé.

## Conséquences

- La couleur Android ne change qu'à la prochaine publication de l'app.
- Les composants (case « Fait », pastilles de domaine, avatars des membres, bandeaux) suivent dans la PR suivante.

## Amendement du 2 décembre 2026 : palette « Abricot »

Retour du propriétaire après usage : « Le gris de fond n'est pas joli, les couleurs jurent, l'ensemble n'est pas
homogène ni accueillant. Il n'y a pas d'âme. » Deux palettes ont été proposées et appliquées aux vrais écrans
(`docs/maquettes/v3/palette.html`, `palette-a.css`, `palette-b.css`) ; il a choisi **A, « Abricot »**.

- **Mêmes noms de jetons**, nouvelles valeurs (`palette-a.css`), avec un fond blanc à la demande du propriétaire
  (« je préférais le fond blanc ») : page blanche (`paper` `#ffffff`), cartes ivoire très léger qui s'en détachent
  sans être grises (`surface` `#fbf5ee`), une seule action verte, celle de Lagon et du logo (`action` `#0b707a` ;
  le cobalt de la proposition A, essayé, a été écarté par le propriétaire), le bandeau d'« aujourd'hui » en miel
  (`sun-soft`), le rouge (`alert`) seulement pour un retard ou une tâche à ne pas rater.
  `line` et `field` sont tirés de la teinte ivoire ; `ink` et `muted` sont des bleu nuit.
- **Une seule famille pour les domaines** : même clarté et même intensité (OKLCH), seule la teinte change, répartie
  sur le cercle (animaux, maison, plantes, piscine, équipements, infos). Elles vont ensemble côte à côte dans une
  semaine d'agenda.
- **Contrastes** vérifiés (WCAG AA) : textes ≥ 4,5:1 sur leur fond, repères d'interface ≥ 3:1 (le tableau est dans
  `palette.html`).
- **Android et manifeste web** reprennent `action` (vert) et `paper` (blanc). Le logo du site (vert sapin) et l'icône de
  l'app Android (bleu-vert, `launcher_background`) gardent leur couleur : en changer est une décision à part.
- Les valeurs de la section « Décision » plus haut (Lagon) sont remplacées par celles-ci ; les noms et les rôles des
  jetons restent.
