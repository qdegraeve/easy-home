# Parité : ce que l'app sait faire, et où on en est

Règle : **l'affiche accroche, la page travaille**. Le mur et les titres portent le style. Les écrans où l'on lit et où
l'on saisit passent sur fond clair, avec des champs, des boutons et des textes ordinaires. Aucune fonction ne disparaît
sans être notée ici comme une concession, à valider.

État : **fait** (dans la dernière version), **simplifié** (présent, à compléter), **à dessiner**.

| Fonction de l'app | État | Depuis |
|---|---|---|
| Agenda : semaine, avec les tâches lisibles sans ouvrir le jour | fait | 02 |
| Agenda : mois | fait, voir concessions | 02 |
| Agenda : ouvrir un jour (volet sur ordinateur), y ajouter une tâche | fait | 02 |
| Agenda : badge des retards, tâche probable, faite ou manquée, légende | fait | 02 |
| Aujourd'hui : retards en tête, à faire, fait par qui, prochains jours, quand il le faut | fait | 02 |
| Aujourd'hui : faire, annuler, reporter, arrosages groupés | fait | 02 |
| Aujourd'hui : pluie qui remplace l'arrosage, messages aux invités | fait | 03 |
| Historique avec recherche | fait | 02 |
| Tâche : créer, modifier, supprimer, tous les champs et les suggestions | fait | 02 |
| Tâche : fiche (quand, consignes, commentaires, passages, ajout aux courses) | fait | 02 |
| Tâche : photos | fait | 03 |
| Plantes : liste, fiche, arrosage, commentaires | fait | 03 |
| Plantes : créer, modifier, photos, analyse et questions, archives | fait | 03 |
| Équipements : liste et tâches | fait | 03 |
| Équipements : fiche, créer, photos, notes, tâches suggérées | fait | 03 |
| Courses : liste, cocher, ajouter | fait | 03 |
| Courses : magasins, rayons, quantités, panier, hors ligne | fait | 03 |
| Infos pratiques | fait | 03 |
| Réglages, foyers, membres, invités, notifications, adresse | fait | 03 |
| Connexion, invitations, page vide du premier jour | fait | 03 |
| Mur : choisir l'ordre, la taille et les affiches montrées | nouveau, hors app | 03 |
| Cuisine : recettes, filtres, idée du soir, portions, manquants vers les courses | proposé, hors app | 06 |
| Cuisine : import depuis un lien avec relecture, notes du foyer (remplacements, astuces) | proposé, hors app | 06 |
| Cuisine : avis du foyer, « faite le », mode cuisine avec minuteurs, partage en texte | proposé, hors app | 06 |

## Concessions

| Version | Concession | Pourquoi | Validée |
|---|---|---|---|
| 02 | Sur téléphone, le mois montre des carrés de couleur au lieu de titres coupés. Le jour touché se lit en dessous. | Le texte coupé en 10 px est illisible. | oui |
| 02 | Sur téléphone, la fiche d'un jour du mois ne s'ouvre plus dans un volet. | Elle est déjà sous la grille. | oui |
| 03 | Sur ordinateur, au-delà de treize rubriques, les dernières ne sont que sur le mur. | Une colonne d'icônes sans nom ne se lit pas. | oui |

## À décider avant de coder

- **Android, bouton « + »** : décidé, celui du bandeau remplace le bouton natif.
- **Android, menu « ⋮ »** : décidé, il disparaît. Ses actions deviennent des icônes sur l'affiche ou la photo.
  Archiver, moins parlant en icône, reste en toutes lettres dans le formulaire. À la fabrication, revoir l'ADR 0014.
- **Android, notifications refusées** : l'écran reste à dessiner.
- **Tablette** : décidé, pas de version, personne ne s'en sert.
- **Cuisine** : la 06 retire l'IA de l'app (variantes, remplacements, adaptation aux appareils, import par photo), en attendant la décision sur un serveur MCP. Menu de la semaine et invités hors périmètre. Voir `docs/conception/cuisine.md` une fois écrite.
