#!/bin/sh
# Assemble style.css et les fichiers .js en une page unique. Usage : ./construire.sh 03
set -eu
cd "$(dirname "$0")"
{
  cat <<HTML
<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Affiches $1</title>
<link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,500;12..96,800&display=swap" rel="stylesheet">
<style>
HTML
  cat style.css
  cat <<HTML
</style>
</head>
<body>
<div class="ctl" role="group" aria-label="Affichage">
  <button data-d="desk">Ordinateur</button><button data-d="phone">Téléphone</button>
  <button id="n" data-night aria-pressed="false">Nuit</button>
</div>
<div id="st" class="desk"><div class="fitb"><div class="W wall"></div></div></div>
<script>
HTML
  cat ./*.js
  printf '</script>\n</body>\n</html>\n'
} > "../affiches-$1.html"
