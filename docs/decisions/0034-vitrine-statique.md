# 0034. Vitrine : un site statique en Astro, dans son propre dépôt public, hébergé par Cloudflare

- Statut : acceptée
- Date : 2026-12-18

## Contexte

L'app doit s'ouvrir au-delà du foyer du développeur. Il faut une page qui dise ce qu'elle fait, donne envie de
l'essayer et rassure sur les données, en France entière. Aujourd'hui, l'app vit sur le serveur de la maison, sans page
publique en dehors de la connexion, et le dépôt doit passer en privé (conception, § 8). Conception :
`docs/conception/vitrine.md` ; maquettes : `docs/maquettes/vitrine/`.

## Décision

- **Un site statique séparé de l'app**, construit par **Astro** : HTML statique, articles en Markdown, très peu de
  JavaScript (jouer les parcours visibles, leur bouton Pause, la souris sur le mur, l'arrivée par une transition).
  Node ne sert qu'à construire le site ; rien de Node n'est mis en ligne.
- **Dans son propre dépôt GitHub, public** : le texte d'une vitrine n'a rien de secret, les minutes de CI d'un dépôt
  public sont gratuites, et le site vit à son rythme, sans lancer les tests de l'app. La conception et cet ADR
  restent ici, avec les autres décisions.
- **Hébergé par Cloudflare Workers** (assets statiques, offre gratuite) : la vitrine sur le domaine nu, l'app sur un
  sous-domaine. Elle reste en ligne quand le serveur de la maison est éteint. Cloudflare construit et met en ligne
  le site à chaque push sur `main` du dépôt (Workers Builds), et publie un aperçu de chaque branche ; la CI GitHub
  du dépôt construit le site et vérifie les liens sur chaque PR.
- **La charte des affiches** (ADR 0027) : encres, police et dessins repris de l'app ; une spec vérifie que les valeurs
  des encres sont copiées une fois. Une couleur ou un dessin qui change dans l'app est reporté à la main dans la
  vitrine : l'ADR 0027 le rappelle.
- **Le mouvement en CSS** (View Transitions entre documents, animations liées au défilement) là où le navigateur le
  connaît ; ailleurs, la page est fixe et complète. Rien ne bouge avec `prefers-reduced-motion`, et chaque boucle a
  un bouton Pause.
- **Une liste d'attente**, pas d'inscription : l'ouverture de l'app fera l'objet de son propre ADR. Un Worker
  Cloudflare reçoit le formulaire et ajoute l'adresse à une liste de contacts Brevo, **sans e-mail de confirmation**
  (pas de double opt-in) : sinon n'importe qui pourrait se servir du formulaire pour écrire à une adresse qui n'est
  pas la sienne, et épuiser les 300 e-mails par jour de l'offre gratuite, que la liste partage avec le relais SMTP
  de l'app (ADR 0018). Rien n'est envoyé avant l'ouverture : un seul e-mail ce jour-là, puis la liste est supprimée.
  Le Worker limite les essais par connexion et par adresse (conception, § 6).
- **Pas de mesure d'audience** au début, ou une mesure sans cookie, pour se passer de bandeau de consentement.

## Alternatives écartées

- **Des pages publiques dans l'app Rails** : la vitrine tomberait avec le serveur de la maison, et chaque changement
  de texte passerait par un déploiement de l'app. Le site n'a besoin d'aucune donnée de l'app.
- **Un générateur de site en Ruby** (Bridgetown, Jekyll) : la langue du propriétaire, mais moins d'intégrations
  prêtes (plan du site, images de partage) ; Bridgetown passe aussi par Node pour le CSS et le JavaScript.
- **Eleventy, Hugo** : plus de pièces à assembler soi-même, ou des gabarits en Go pénibles à écrire.
- **Le site dans `site/` de ce dépôt** : une vérification automatique des encres, mais un job de plus sur des minutes
  de CI comptées une fois le dépôt privé, et chaque phrase changée relancerait la CI de l'app.
- **Vercel** : son offre gratuite exclut l'usage commercial, il faudrait l'offre payante. **GitHub Pages** : rien ne
  tourne côté serveur pour la liste d'attente.
- **Un constructeur de sites hébergé** : pas de dessins ni de mouvement propres aux affiches, et le texte quitte le
  dépôt, où il est relu contre le code.
- **Des démos en GIF ou en vidéo** : flou ou lourd, texte illisible par les moteurs. Les parcours sont en HTML et CSS
  animés ; des captures de l'app réelle pourront les remplacer.

## Conséquences

- Un second dépôt, avec sa CI et Node pour le construire ; le nom du dépôt suivra le nom de l'app.
- Astro appartient à Cloudflare depuis janvier 2026 (licence MIT conservée) : un choix cohérent avec l'hébergement,
  qui reste remplaçable.
- Chaque phrase du site doit être vraie dans l'app le jour de la mise en ligne : une relecture contre le code avant
  chaque publication, et « Bientôt » pour ce qui n'existe pas encore.
- L'app change d'hôte à la mise en ligne : un nouvel APK (l'adresse y est figée), les liens des e-mails et le
  domaine d'expédition de Brevo.
- De nouveaux secrets : la clé d'API Brevo du Worker, propre au site et distincte de celle du relais SMTP ; Cloudflare
  construit le site lui-même (Workers Builds), sans jeton dans la CI GitHub. `docs/infrastructure.md` les décrira
  à la mise en ligne, avec Cloudflare et Brevo comme services externes.
- Des textes légaux réécrits (mentions légales, confidentialité qui nomme Cloudflare et Brevo).
- Le nom et le domaine restent à choisir avant la mise en ligne ; l'ouverture des inscriptions, avant d'ouvrir
  l'inscription (conception, § 8).