#!/usr/bin/env bash
# Publica o Jardim de Aventuras no site (branch gh-pages):
#   tools/publicar_site.sh <pasta do gh-pages> "mensagem"            -> só o jogo Web
#   tools/publicar_site.sh <pasta do gh-pages> "mensagem" --baixar   -> Web + página de baixar
# O jogo Web fica na raiz; a página de baixar e os arquivos ficam em baixar/
# (JardimDeAventuras.apk, -windows.zip, -linux.zip), que não são apagados
# quando só o Web muda. Antes: rodar tools/exportar_web.sh e, para --baixar,
# exportar Android, Windows e Linux e montar os zips em build/ (ver docs).
set -euo pipefail
cd "$(dirname "$0")/.."
SITE="$1"; MSG="${2:-Atualização}"; BAIXAR="${3:-}"
# Web: troca tudo da raiz, menos .git, .nojekyll e baixar/
find "$SITE" -maxdepth 1 ! -path "$SITE" ! -name .git ! -name .nojekyll ! -name baixar -exec rm -rf {} +
cp -r build/jardim_web/. "$SITE/"
mkdir -p "$SITE/privacidade"   # política de privacidade (Google Play)
cp tools/pagina_privacidade.html "$SITE/privacidade/index.html"
if [ "$BAIXAR" = "--baixar" ]; then
	mkdir -p "$SITE/baixar"
	cp build/JardimDeAventuras.apk build/JardimDeAventuras-windows.zip build/JardimDeAventuras-linux.zip "$SITE/baixar/"
	cp build/JardimDeAventuras-windows32.zip build/JardimDeAventuras-linux32.zip "$SITE/baixar/"   # computadores antigos (sem SSE4.2)
	cp icone/jardim_192.png "$SITE/baixar/jardim.png"
	VER=$(grep -m1 -oP 'version/name="\K[^"]+' export_presets.cfg)
	python3 - "$SITE/baixar" "$VER" <<'PY'
import os, sys
d, ver = sys.argv[1], sys.argv[2]
mb = lambda f: "%d MB" % round(os.path.getsize(os.path.join(d, f)) / 1e6)
s = open("tools/pagina_baixar.html").read()
s = s.replace("{APK}", mb("JardimDeAventuras.apk")).replace("{WIN}", mb("JardimDeAventuras-windows.zip"))
s = s.replace("{LIN}", mb("JardimDeAventuras-linux.zip")).replace("{VER}", ver)
open(os.path.join(d, "index.html"), "w").write(s)
PY
fi
cd "$SITE"
git add -A
git commit -qm "$MSG"
git push -q origin gh-pages
