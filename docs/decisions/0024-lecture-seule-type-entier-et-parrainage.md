# 0024. Invité en lecture seule, accès à tout un type et parrainage

- Statut : acceptée
- Date : 2026-12-03

## Contexte

Les rôles et les invités de l'ADR 0019 servent le conjoint (membre) et le voisin pendant les vacances (invité qui fait
les tâches ouvertes). Trois besoins sont apparus à l'usage : inviter le propriétaire du logement qui regarde sans rien
faire ni recevoir, ouvrir à un invité toutes les plantes sans les cocher une à une, et faire découvrir l'app à un
proche pour son propre foyer. Conception : `docs/conception/partage-et-parrainage.md`.

## Décision

- **Invité en lecture seule** (`household_members.guest_read_only`) : il voit ce qui lui est ouvert, ne fait rien
  (ni Fait, ni Reporter, ni Annuler) et ne reçoit ni rappel ni résumé, sans pouvoir le réactiver. Réglé par le
  gestionnaire sur la fiche de l'invité.
- **Accès à tout un type** : un `GuestAccess` sans `subject_id` ouvre toutes les plantes (ou tous les équipements) du
  foyer de l'invité, y compris celles ajoutées ensuite.
- **Parrainage** : une `Invitation` sans place (`household_member_id` nul) crée un compte, puis la personne crée son
  foyer. Réservé aux administrateurs (`users.admin`, nommés en console). Mêmes garanties que les invitations
  (ADR 0020) : e-mail, jeton haché, usage unique, 7 jours, cette adresse seule.

## Alternatives écartées

- **Niveaux de droits pour tous** (lecture, faire, modifier) **et écriture limitée à certains sujets** : sans cas réel
  (un jardinier qui gère les plantes), c'est une refonte de toutes les policies pour rien. Un drapeau sur l'invité
  suffit au seul besoin réel.
- **Un 4e rôle « lecteur »** : il partagerait tout de l'invité (sujets ouverts, période), sauf faire les tâches ; il
  faudrait le traiter partout où le code teste `guest?`.
- **Notifications comme droit réglable** : on ne rappelle pas une tâche à qui ne peut pas la faire ; pour les autres,
  c'est déjà une préférence de la personne (`household_members.digest`).
- **Parrainage ouvert à tous les comptes** : le serveur et les sauvegardes sont ceux de la maison du propriétaire ; il
  choisit qui y entre.
- **Fermer aussi « Créer un foyer »** aux comptes non parrainés : une règle de plus pour un risque faible aujourd'hui.

## Conséquences

- Nuance de l'ADR 0019 (« l'app sert un foyer, pas un public ») : l'app peut servir quelques foyers, choisis par
  l'administrateur. L'invitation reste la seule porte d'inscription.
- Limite assumée : un compte créé peut créer son foyer et inviter des proches ; le parrainage contrôle le premier
  cercle seulement.
- `bin/rails accounts:admin EMAIL=… ENABLED=1` nomme un administrateur, à lancer en production pour le propriétaire.
- Le parrainage s'envoie depuis le panel admin (ADR 0025), qui remplace l'écran « Parrainer quelqu'un » de Mon compte.
- L'unicité des accès d'un invité devient `NULLS NOT DISTINCT` (PostgreSQL 15 et plus).
