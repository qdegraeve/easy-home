# Hotwire Native (Android)

> **Statut : coque en place** (étape 3 de la roadmap) : l'app Android affiche l'app Rails, avec la navigation par
> path configuration ; la prise de photo directe fonctionne. À venir : notifications push, déploiement.
> Explication pédagogique de chaque morceau : `docs/android-coque.md`.

## Objectifs

- Une app Android qui affiche l'app Rails dans une webview Hotwire Native, sans élément natif visible (ADR 0014).
- Apprendre Hotwire Native et mesurer sa complexité réelle (développement **et** déploiement), en vue d'un autre projet en webview.

## Organisation

- Projet Android dans le dossier `android/` de ce dépôt (un seul dépôt tant que le projet est personnel).
- Kotlin, Android Studio, bibliothèques `dev.hotwire:core` et `dev.hotwire:navigation-fragments` (1.4.1).
- Identifiant de l'app : `app.easyhome.android` en production, `app.easyhome.android.debug` pour la version de test
  (« Easy Home (dev) », icône grise) : les deux s'installent côte à côte. Neutre, aucun vrai domaine.
- Build : Android Gradle Plugin 9.4 (Kotlin intégré), Gradle 9.9 (wrapper versionné), compileSdk et targetSdk 37,
  minSdk 28, Java 17. La CI construit l'APK de debug (job « Android ») ; Dependabot suit les dépendances Gradle.
- Code : `EasyHomeApplication` (configuration Hotwire, chargement de la path configuration), `MainActivity` (une pile de
  pages) et `WebFragment` (une page sur tout l'écran).
- **Le Kotlin reste de la plomberie** : navigation, notifications, stockage sécurisé, bridge. Toute logique métier vit dans Rails.

## Ce qui est web et ce qui est natif

| Web (Rails, dans la webview) | Natif (Kotlin) |
|---|---|
| Tous les écrans métier : tâches, journal, éléments, foyer, réglages | Pile d'écrans, transitions, modals |
| Formulaires | Réception des notifications push et bouton d'action « Fait » |
| | Stockage sécurisé du jeton d'API |
| | Bridge components : retour, notifications |

## Path configuration

- Fichier JSON **servi par Rails** (`GET /configurations/android_v1`, source `config/hotwire/android_v1.json`), avec
  une copie embarquée dans l'app en secours (`android/app/src/main/assets/json/path-configuration.json`). Une spec
  vérifie que les deux sont identiques.
- Ordre de chargement : la copie embarquée, puis la version en cache, puis celle du serveur, téléchargée en arrière-plan
  et mise en cache.
- Les motifs sont des expressions régulières cherchées dans le chemin **et la query string** (`/plants/new?x=1`) :
  on termine donc un chemin par `($|\?)` plutôt que par `$`.
- Règles actuelles (la dernière règle qui correspond l'emporte) :
  - tout : écran web normal, tirer pour rafraîchir ;
  - chemins finissant par `/new` ou `/edit` : formulaire en modal plein écran, sans tirer pour rafraîchir ;
  - `/`, `/session/new`, `/passwords/new` : remplacent toute la pile (`replace_root`). Sans cette règle, la connexion
    s'ouvrait en modal (elle finit par `/new`) et l'app restait figée après la connexion.
- Avantage : on modifie la navigation sans republier l'app. Le chemin est versionné (`android_v1`) pour ne pas casser
  les anciennes versions installées.

## Développer sur un vrai téléphone

1. Sur le téléphone : options pour les développeurs, puis « Débogage USB » ; brancher au Mac et accepter.
2. Sur le Mac : `bin/dev`, puis `adb reverse tcp:3000 tcp:3000` (à refaire à chaque branchement). Le téléphone joint
   ainsi le serveur du Mac par le câble, sur `http://localhost:3000` : aucune adresse IP dans le dépôt, rien d'ouvert
   sur le Wi-Fi. Le http en clair n'est autorisé qu'en debug et que pour `localhost`
   (`android/app/src/debug/res/xml/network_security_config.xml`).
3. Construire et installer : `cd android && ./gradlew installDebug` (ou depuis Android Studio).
4. Journaux : `adb logcat --pid=$(adb shell pidof app.easyhome.android.debug)` ; la webview se débogue depuis Chrome
   (`chrome://inspect`).

`android/local.properties` (jamais versionné) contient `sdk.dir` et, au besoin, `easyhome.baseUrl` pour viser un autre
serveur, sans `/` final. En debug, le http en clair n'est permis que vers `localhost` : un autre serveur doit être en
https.

### Tester hors de la maison (tunnel)

Sans câble, le téléphone joint le Mac par un tunnel rapide Cloudflare (`cloudflared`, sans compte) :

1. `bin/dev` tourne (assets, jobs) ; dans un autre terminal, `bin/tunnel`. Il lance un second serveur sur le port 3001
   avec `DEV_TUNNEL=1` et affiche une adresse `https://….trycloudflare.com`, aléatoire, qui change à chaque lancement.
   Le Mac reste éveillé (`caffeinate`) jusqu'à Ctrl-C, qui arrête tout.
2. Mettre cette adresse dans `android/local.properties` (`easyhome.baseUrl=…`), puis `./gradlew installDebug`.
3. Au retour : retirer la ligne, réinstaller, `adb reverse tcp:3000 tcp:3000`.

L'adresse est publique : le mot de passe reste exigé, et avec `DEV_TUNNEL` le serveur n'accepte que les hôtes
`trycloudflare.com` et ne montre jamais la page d'erreur détaillée (sa console web serait une console Ruby sur le Mac,
ouverte à Internet), ni les e-mails de dev (`/letter_opener`, qui contiennent les liens d'invitation et de mot de
passe oublié). L'adresse ne va jamais dans le dépôt.

## Côté Rails

- `hotwire_native_app?` (fourni par `turbo-rails`) pour adapter le rendu, le moins possible : les pages sont les mêmes que dans un navigateur.
- Pas de dépendance à `hover` ; cibles tactiles d'au moins 44 px ; pas de `target="_blank"`.
- Les bridge components ont une partie Stimulus (`app/javascript/controllers/bridge/`), basée sur `@hotwired/hotwire-native-bridge`.
- **`awake`** (`AwakeComponent`) : garde l'écran allumé pendant le mode cuisine d'une recette
  (`docs/conception/cuisine.md`, § 6). Le navigateur, lui, utilise l'API Screen Wake Lock
  (`wake_lock_controller.js`) ; le composant natif ne prend le relais que si le WebView n'a pas cette API ou la refuse
  (événement `wake-lock:refused`). La page dit `keepOn` à l'ouverture et `release` en partant ; le composant pose
  `FLAG_KEEP_SCREEN_ON` sur la fenêtre, et le retire quand l'écran n'est plus affiché (`onStop`). La page du mode
  cuisine est sans tirer-pour-rafraîchir (`path-configuration.json`) : un geste ne doit pas perdre les minuteurs.
- **`share`** (`ShareComponent`) : ouvre le menu de partage d'Android avec le texte d'une recette
  (`docs/conception/cuisine.md`, § 8), car le WebView n'a pas l'API Web Share (que `share_controller.js` utilise dans
  un navigateur). Sur le geste « Partager » seulement, la page envoie `share` avec `{ title, text }` ; le composant
  lance `Intent.ACTION_SEND` (`text/plain`) dans un `Intent.createChooser`. Aucune réponse.

## Authentification

Deux canaux coexistent :

1. **Webview** : session Rails classique par cookie (générateur d'authentification de Rails 8).
2. **Actions natives** (bouton « Fait » d'une notification, app pas forcément ouverte) : pas de cookie. Chaque
   notification de rappel porte un **jeton signé** « ce compte fait cette occurrence », valable 2 jours, que l'app
   renvoie à `POST /api/v1/push_completions` (ADR 0021). Rien n'est stocké sur le téléphone. L'endpoint appelle **le
   même service** que le web (`Tasks::Complete`) et revérifie la policy.

## Notifications push

Décision : ADR 0012 (résumé du matin, gem `action_push_native`, appareil rattaché à la session).

**Chaîne complète** :

1. `SendDigestsJob`, récurrent toutes les 5 minutes, s'exécute.
2. `Notifications::SendDigests` retient les utilisateurs dont l'heure est passée ; `DueOccurrencesQuery` sélectionne
   leurs échéances du jour et en retard.
3. `Notifications::SendDigest` envoie une notification `ApplicationPushNotification` à chaque téléphone, via Firebase
   Cloud Messaging.

**Côté serveur** :

- Gem `action_push_native` ; envoi désactivé en test par la gem, les specs vérifient les jobs mis en file.
- Messages de données seules (`ApplicationPushNotification.data_only`, ADR 0021) : `kind`, `title`, `body`, `path`
  (l'accueil pour le résumé), `thread`, et `token` pour un rappel. Priorité haute pour passer le mode Doze, sauf
  `dismiss` qui n'affiche rien.
- Enregistrement : `POST /push_devices` (jeton Firebase), appelé dans la session de l'utilisateur ; l'appareil
  appartient à cette session.
- Réglages : page « Notifications » (Réglages), avec un bouton « M'envoyer une notification de test ».

**Côté Android** :

- Permission `POST_NOTIFICATIONS` (Android 13+) demandée depuis la page Notifications, sur un geste de l'utilisateur,
  jamais au premier lancement (bridge component `push`, `PushComponent`).
- Enregistrement : la page envoie le jeton Firebase à `POST /push_devices` ; chaque page de l'app le redonne et ne le
  poste que s'il manque à la session (reconnexion, jeton renouvelé).
- Un canal « Rappels » (`reminders`). Rails envoie des messages de données seules (ADR 0021) :
  `EasyHomeMessagingService` les reçoit, app ouverte ou non, et `PushNotifications` construit la notification selon
  `data.kind` : `reminder` (avec le bouton « Fait »), `digest` et `test` (sans bouton), `dismiss` (retire la
  notification de la tâche, faite ailleurs). `data.thread` sert d'étiquette : une relance remplace le rappel.
- Bouton « Fait » : `CompletionReceiver` (un `BroadcastReceiver`) envoie le jeton à l'API en arrière-plan, sans ouvrir
  l'app. Faite : la notification disparaît. Déjà faite : « Déjà faite par Léa », qui s'efface seule. Échec (réseau,
  droit retiré, jeton expiré) : « Pas pu la marquer comme faite », qui ouvre la tâche.
- Un message à l'ancien format (serveur pas encore à jour) s'affiche encore : l'app peut être installée avant le
  déploiement.
- Toucher la notification ouvre son `data.path` au-dessus du mur.

**Configuration** :

- Projet Firebase avec deux apps Android (`app.easyhome.android` et `app.easyhome.android.debug`) ; leur
  `google-services.json` dans `android/app/`, jamais versionné. Sans lui, le plugin n'est pas appliqué : l'app se
  construit sans Firebase (CI).
- Compte de service Firebase dans les credentials Rails (`action_push_native.fcm`, `encryption_key` = le JSON entier,
  `project_id`), de production et de développement.

**Points de vigilance** : les restrictions d'arrière-plan des constructeurs (économies de batterie) sont à tester sur l'appareil réel.

## Déploiement

- **Rails** : Kamal (`config/deploy.yml`). Il faut une URL HTTPS publique pour l'app mobile et Firebase. Si l'app est auto-hébergée, passer par un tunnel (ex. Cloudflare Tunnel).
- **Android, usage privé** : APK de production signé, installé à la main (voir « Version de production » dans
  `docs/android-coque.md`). Piste de test interne de la Play Console possible plus tard (compte développeur requis).
- La publication publique impose des contraintes supplémentaires (test fermé obligatoire pour les comptes personnels) : hors périmètre pour l'instant.
- La clé de signature et ses mots de passe restent hors du dépôt (`android/local.properties`, copie de secours dans
  le gestionnaire de secrets). La perdre oblige à désinstaller l'app pour la mettre à jour.

## Journal d'apprentissage

Noter ici ce qui a été plus simple ou plus compliqué que prévu : c'est l'un des objectifs du projet.

- **Mise en place (novembre 2026)** : rien n'était installé sur le Mac (ni Java, ni SDK). Android Studio par Homebrew
  apporte un JDK (JetBrains Runtime 25) ; le SDK s'installe ensuite avec `sdkmanager`. Compter environ une heure.
- **Plus simple que prévu** : la coque tient en deux classes Kotlin et un layout. Connexion par cookie, formulaires,
  redirections et rafraîchissements Turbo marchent sans rien toucher côté Rails.
- **Piège** : les motifs de la path configuration s'appliquent aussi aux écrans d'authentification. `/session/new`
  ouvert en modal a figé l'app après la connexion (la modal se ferme sur une page qui n'existe plus).
- **`adb reverse`** évite d'exposer le serveur de dev sur le réseau et de mettre une IP dans le code.
- **Photo directe gratuite** : le sélecteur de fichiers de Hotwire Native propose l'appareil photo ; le champ
  `accept="image/*"` existant suffit, sans bridge ni permission à déclarer.
- **À revoir** : transitions entre écrans et navigation jugées peu intuitives au premier essai (barre native avec
  « Easy Home » partout, en-tête web en double, liens « ← retour » web en plus du retour Android).