#!/bin/bash
# Esporta il gioco (Godot web) in build/web e ci copia accanto la pagina dei telefoni con carte, mappa e dati.
# Uso: tools/costruisci_web.sh [comando godot]
set -e
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
rm -rf build/web
mkdir -p build/web
$GODOT --headless --path . --import >/dev/null 2>&1 || true
$GODOT --headless --path . --export-release "Web" build/web/index.html
test -f build/web/index.pck
cp -r web/telefono.html web/js web/css build/web/
mkdir -p build/web/font build/web/img/carte build/web/img/vuote build/web/img/meraviglie build/web/img/emblemi build/web/dati
cp assets/fonts/*.ttf build/web/font/
cp assets/cards/fate/*.webp build/web/img/carte/
cp assets/cards/vuote/*.webp build/web/img/vuote/
cp assets/cards/wonder/*.webp build/web/img/meraviglie/
cp assets/civs/emblema_*.png build/web/img/emblemi/
cp assets/boards/aree.png build/web/img/aree.png
python3 tools/web_immagini.py build/web
cp data/carte.json data/mappa.json build/web/dati/
find build/web -name "*.import" -delete
V=$(date -u +%Y%m%d%H%M)
sed -i "s/__VERSIONE__/$V/g" build/web/index.html
sed -i "s#js/telefono.js#js/telefono.js?v=$V#; s#css/telefono.css#css/telefono.css?v=$V#" build/web/telefono.html
sed -i -E "s#from '\./rete\.js'#from './rete.js?v=$V'#g" build/web/js/ponte.js build/web/js/telefono.js
touch build/web/.nojekyll
echo "Pronto in build/web"
