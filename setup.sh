#!/bin/sh
# Prépare le projet : récupère les pages HTML du dépôt Android (source unique)
# et génère l'icône de l'appli. À relancer après chaque modification des pages HTML.
set -e
cd "$(dirname "$0")"
rm -rf .android-src assets
git clone --depth 1 https://github.com/Titi74-prog/CallisthenieAppUniverselle.git .android-src
cp -R .android-src/app/src/main/assets assets
rm -rf .android-src
echo "Pages HTML copiées dans assets/"
python3 make_icon.py
