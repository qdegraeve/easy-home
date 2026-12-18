# Décisions d'architecture (ADR)

Une décision structurante = un fichier court : contexte, décision, alternatives écartées, conséquences. On ne réécrit pas l'histoire : si une décision change, on crée un nouvel ADR qui **remplace** l'ancien, et on met à jour le statut de l'ancien.

| # | Décision | Statut |
|---|---|---|
| [0001](0001-rails-hotwire-native.md) | Monolithe Rails + Hotwire Native pour le mobile | Acceptée |
| [0002](0002-esbuild.md) | esbuild pour le JavaScript | Acceptée |
| [0003](0003-solid-queue.md) | Solid Queue plutôt que Redis / Sidekiq | Acceptée |
| [0004](0004-base-de-donnees.md) | PostgreSQL comme base de données | Acceptée |
| [0005](0005-rspec.md) | RSpec pour les tests Ruby | Acceptée |
| [0006](0006-couches-applicatives.md) | Couches : services, formulaires, queries, policies, composants | Acceptée |
| [0008](0008-modele-ia-plantes.md) | Modèle d'IA pour les plantes : forfait Claude via `claude -p`, puis API | Acceptée |
| [0009](0009-adresse-et-altitude.md) | Adresse de la maison : géocodage IGN et altitude Open-Meteo | Acceptée |
| [0010](0010-modele-par-type-et-taches-polymorphes.md) | Un modèle par type d'élément, tâches rattachées par un sujet polymorphe | Acceptée, amendée par 0016 |
| [0011](0011-stockage-des-photos.md) | Stockage des photos : Active Storage sur disque, images normalisées sans métadonnées | Acceptée |
| [0012](0012-notifications-push.md) | Notifications push : résumé du matin par action_push_native et Firebase | Acceptée |
| [0013](0013-identite-visuelle-et-icones.md) | Identité visuelle : palette en jetons Tailwind et icônes Lucide copiées | Acceptée (palette : 0022) |
| [0014](0014-bridge-components.md) | Bridge components : boutons et menus natifs pilotés par les pages | Acceptée |
| [0015](0015-arrosage-par-la-pluie.md) | La pluie compte comme un arrosage | Acceptée |
| [0016](0016-equipement-generique-et-domaines.md) | Un modèle par domaine qui calcule, un équipement générique pour le reste | Acceptée |
| [0017](0017-rappels-a-heure-fixe.md) | Rappels à heure fixe | Acceptée |
| [0018](0018-envoi-des-emails.md) | Envoi des e-mails : relais SMTP de Brevo | Acceptée |
| [0019](0019-membres-invitations-et-invites.md) | Membres, invitation par lien et invités par sujet | Acceptée (invitation par e-mail : 0020) |
| [0020](0020-authentification.md) | Authentification : générateur Rails, invitation par e-mail, mots de passe longs | Acceptée |
| [0021](0021-fait-depuis-la-notification.md) | « Fait » depuis la notification : jeton signé, données seules | Acceptée |
| [0022](0022-identite-lagon.md) | Identité « Lagon » : une palette plus familiale | Acceptée (palette « Abricot » le 2 déc. 2026) |
| [0023](0023-infos-pratiques-chiffrees.md) | Infos pratiques : valeurs chiffrées par Active Record Encryption | Acceptée |
| [0024](0024-lecture-seule-type-entier-et-parrainage.md) | Invité en lecture seule, accès à tout un type et parrainage | Acceptée (parrainage depuis le panel admin, ADR 0025) |
| [0025](0025-panel-admin-administrate.md) | Panel admin avec Administrate, comptes désactivés | Acceptée |
| [0026](0026-commentaires.md) | Commentaires sur les éléments et les tâches | Acceptée |
| [0027](0027-affiches-en-composants.md) | Les affiches, en composants | Acceptée |
| [0028](0028-photos-d-une-tache-sur-son-element.md) | Les photos d'une tâche appartiennent à son élément | Acceptée |
| [0029](0029-adresses.md) | Adresses : une section à part, un modèle en clair, le mur réarrangé | Acceptée |
| [0030](0030-recherche-google-places.md) | Retrouver l'adresse : Google Places (New), appelé par le serveur, sous garde-fous | Acceptée |
| [0031](0031-cuisine.md) | Cuisine : les recettes du foyer, sans IA, ingrédients en texte lu à l'affichage | Acceptée |
| [0032](0032-glisser-deposer-sortablejs.md) | Glisser-déposer avec SortableJS (plantes entre emplacements) | Acceptée |
| [0033](0033-plusieurs-foyers.md) | Plusieurs foyers : sections d'un lieu et de recherche, foyer actif changé en un geste ou par le contexte | Acceptée |
| [0034](0034-vitrine-statique.md) | Vitrine : un site statique en Astro, dans son propre dépôt public, hébergé par Cloudflare | Proposée |

Le numéro 0007 est réservé au flux de livraison (branche `chore/flux-de-livraison`, gelée).

## Modèle

```markdown
# NNNN. Titre

- Statut : proposée | acceptée | remplacée par NNNN
- Date : AAAA-MM-JJ

## Contexte
## Décision
## Alternatives écartées
## Conséquences
```
