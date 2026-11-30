# 0021. Identité « Lagon » : une palette plus familiale

- Statut : acceptée
- Date : 2026-11-30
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