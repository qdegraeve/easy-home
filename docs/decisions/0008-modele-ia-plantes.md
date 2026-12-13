# 0008. Modèle d'IA pour les plantes : forfait Claude via `claude -p`, puis API si besoin

- Statut : acceptée
- Date : 2026-11-19

## Contexte

Le module plantes a besoin d'un modèle de vision pour deux choses : proposer l'espèce depuis une photo, et analyser l'état
d'une plante (observations, gravité, actions). Volume attendu : une dizaine de plantes, quelques analyses par semaine.
Contrainte : coût nul ou minimal.

## Décision

- Pendant le développement et tant que l'usage reste personnel, on utilise le **forfait Claude** du développeur via
  Claude Code en mode non interactif (`claude -p`), en lui passant une photo et un prompt qui exige une réponse JSON.
- L'appel passe par un **adaptateur** (`PlantAnalyzer`, implémentation `PlantAnalyzer::ClaudeCli`) avec une interface
  unique, `analyze(images:, text:)`. Le reste de l'app ne connaît pas le fournisseur. Le modèle se règle par
  `PLANT_ANALYSIS_MODEL` (Sonnet par défaut), l'exécutable par `CLAUDE_BIN`.
- Une **analyse porte sur une plante** et regarde de 1 à 5 de ses photos datées (la plus récente par défaut), avec un
  texte facultatif de l'utilisateur. La première photo d'une plante est analysée d'office (identification) ; ensuite,
  l'analyse se lance à la main.
- Un **prompt de jardinier** spécialiste du jardinage bio et écologique (`PlantAnalyzer::SYSTEM_PROMPT`, passé en
  `--system-prompt`) fixe ce qu'il faut regarder et interdit les traitements de synthèse ; les réponses sont en
  français.
- L'analyse tourne dans un **job** Solid Queue ; à la fin, le job rafraîchit les pages ouvertes de la plante
  (`broadcast_refresh`, rafraîchissement Turbo par morphing). Un rafraîchissement plutôt qu'un fragment diffusé : les
  formulaires de la page gardent un jeton CSRF valide.
- Une analyse reste **courte** (2026-12-03) : un diagnostic de 1 à 3 phrases (600 caractères au plus) et seulement
  les actions qui comptent, **3 au plus** (le plus souvent 0 ou 1). Les premières analyses étaient trop bavardes et
  proposaient trop d'actions. Les bornes (`PlantAnalyzer::MAX_*`) servent au schéma imposé au modèle comme à la
  validation de la réponse.
- Chaque action dit **comment la faire** (2026-12-13) : une phrase pour un geste simple, quelques lignes courtes quand
  le geste le demande (tailler : où couper, avec quoi, ce qu'il faut éviter), 700 caractères au plus. Une phrase seule
  (250 caractères) ne suffisait pas pour une taille, relue des semaines plus tard.
- Une analyse **ne modifie rien d'elle-même** : l'espèce, l'intervalle d'arrosage et les actions conseillées sont des
  propositions que l'utilisateur accepte une à une, d'un bouton. Une action acceptée devient une tâche ponctuelle, son
  explication devient le Comment faire de la tâche, avec la date de l'analyse : le titre seul ne dit plus grand-chose
  quand on fait la tâche.
  L'IA aide à remplir la fiche sans jamais l'écrire seule (une réponse détournée ne change pas la plante).
- On peut **poser des questions** sur une analyse terminée, comme dans une discussion, avec une photo jointe
  facultative (ajoutée au suivi photo). Le même jardinier répond en texte libre (`answer(images:, text:)`,
  `PlantAnalyzer::FOLLOW_UP_PROMPT`, sans schéma), sans nouvelle proposition à valider. `claude -p` ne garde aucune
  session : chaque question renvoie les photos de l'analyse et celles des questions, le résultat de l'analyse et tout
  le fil (`PlantAnalyzer::FollowUpContext`). D'où une question à la fois et 10 questions au plus par analyse ; au-delà,
  une nouvelle analyse repart des photos du moment. La réponse est bornée (5 000 caractères) et affichée échappée.
- En test, un **faux adaptateur** renvoie une réponse fixe : aucun appel réel.

### Sécurité de l'appel

`claude` est un agent qui dispose d'outils, et une image peut contenir du texte qui tente de le détourner (injection de
prompt). L'appel est donc contraint :

- **photo envoyée** : une copie redimensionnée (environ 1568 px) et **sans métadonnées**. Le GPS EXIF d'une photo prise
  au jardin donnerait la position exacte de la maison. La copie réduit aussi la consommation du quota ;
- **photo dans le message** : les images voyagent dans le message lui-même (`--input-format stream-json`, en base64).
  Aucun fichier n'est lu par l'agent ;
- **commande** : lancée avec un tableau d'arguments, sans shell (`Open3`), dans un répertoire temporaire vide, avec un
  timeout de 3 minutes ;
- **outils** : **aucun** (`--tools ""`), ni lecture de fichier, ni shell, ni web ; aucun serveur MCP
  (`--strict-mcp-config`), aucun réglage ni hook chargé (`--setting-sources ""`), pas de commandes, pas de session
  sauvegardée. La réponse est contrainte par `--json-schema`. Vérifié sur le CLI 2.1.328 : la session n'expose que
  l'outil de sortie structurée. `--bare` n'est pas utilisable avec le forfait (il exige une clé API) ;
- **réponse** : validée par un schéma strict (états connus, longueurs bornées, intervalle de 1 à 60 jours) et affichée
  échappée. Une réponse invalide met l'analyse en échec, avec un message.

## Alternatives écartées

- **API Claude dès maintenant** (Haiku : environ 0,05 centime par analyse) : la plus propre et quasi gratuite à ce
  volume. Gardée comme cible si le forfait ne convient plus.
- **Modèle local** (vision via Ollama) : gratuit, mais nettement moins bon pour diagnostiquer, et lent sans GPU.
- **Pl@ntNet** : bon pour identifier l'espèce, mais ne fait pas de diagnostic. Un second fournisseur pour un seul usage.
- **Clé API fournie par l'utilisateur** (« bring your own key », idée initiale) : inutile pour un usage privé.

## Conséquences

- Le serveur qui exécute les jobs doit avoir le CLI `claude` installé et authentifié. En local, c'est la session du
  développeur. En production (2026-11-30) : CLI dans l'image en version figée (`CLAUDE_CODE_VERSION`, installeur
  officiel, mises à jour automatiques coupées), jeton d'un an (`claude setup-token`) dans les secrets Kamal
  (`CLAUDE_CODE_OAUTH_TOKEN`), à renouveler chaque année.
- **Comptes autorisés** : l'IA consomme le forfait du propriétaire, donc seul lui décide qui s'en sert
  (`users.ai_enabled`, réglé en console : `bin/rails accounts:ai EMAIL=… ENABLED=1`). Désactivée par défaut ; la
  migration l'a activée pour le premier compte. Un compte sans IA voit les analyses des autres et accepte leurs
  propositions (aucun appel à l'IA), mais n'en lance pas et ne pose pas de question ; l'analyse automatique de la
  première photo ne part que pour un compte autorisé.
- Le quota du forfait est partagé avec le développement : une analyse peut échouer ou attendre. L'échec est un statut
  affiché, la relance est manuelle : pas de nouvelles tentatives automatiques. Une seule analyse à la fois
  (`limits_concurrency`).
- Le forfait vise un usage personnel. On passe à l'API Claude (nouvel adaptateur, nouvel ADR) si le quota gêne, si
  d'autres personnes utilisent l'app, ou si les conditions d'usage l'exigent.