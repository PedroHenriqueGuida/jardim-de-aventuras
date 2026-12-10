#!/usr/bin/env bash
# Publica uma versão nova do PedroOS.
#  1. exporta APK (Android), .exe (Windows, em .zip), Linux (.zip) e Web;
#  2. manda o APK e os zips para o robô da PedroStore (ramo temporário envio/vX.Y):
#     ele cria o Release vX.Y com nomes fixos (PedroOS.apk, PedroOS-windows.zip,
#     PedroOS-linux.zip)
#     e apaga o ramo — os instaláveis não ficam no histórico do git;
#  3. espera o Release ficar pronto;
#  4. site (gh-pages da PedroStore): versão Web na raiz, página de download em
#     baixar/ e versao.json (versão, código, sha256, tamanhos, notas) apontando
#     para os arquivos do Release. Os apps instalados leem esse versao.json.
# Links fixos para divulgar (sempre a última versão):
#   https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-windows.zip
#   https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS.apk
#   https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-linux.zip
#   (e PedroOS-windows32.zip / PedroOS-linux32.zip: 32 bits, computador antigo sem SSE4.2)
#   https://pedrohenriqueguida.github.io/PedroStore/baixar/
# Uso: tools/publicar_versao.sh <godot> <pasta do gh-pages> "notas" [pasta da PedroStore]
# Precisa das variáveis GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD.
# Antes: suba PedroUpdate.VERSION/CODE e as versões do export_presets.cfg
# (tests/test_update.gd confere se estão iguais). Depois: commit e push do site.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="$1"; SITE="$2"; NOTAS="${3:-}"
STORE="${4:-$(dirname "$SITE")/pedrostore}"
REPO="PedroHenriqueGuida/PedroStore"
V=$(grep -oP 'const VERSION := "\K[^"]+' scripts/core/pedro_update.gd)
C=$(grep -oP 'const CODE := \K[0-9]+' scripts/core/pedro_update.gd)
TAG="v$V"

# 1. exportar
mkdir -p build/windows
"$GODOT" --headless --path . --export-release "Android" build/PedroOS.apk
rm -rf build/windows && mkdir -p build/windows
"$GODOT" --headless --path . --export-release "Windows" build/windows/PedroOS.exe
rm -rf build/linux && mkdir -p build/linux
"$GODOT" --headless --path . --export-release "Linux" build/linux/PedroOS.x86_64
# 32 bits (computadores antigos: o Godot 4.5+ de 64 bits exige SSE4.2)
rm -rf build/windows32 build/linux32 && mkdir -p build/windows32 build/linux32
"$GODOT" --headless --path . --export-release "Windows 32" build/windows32/PedroOS.exe
"$GODOT" --headless --path . --export-release "Linux 32" build/linux32/PedroOS.x86_32
tools/exportar_web.sh "$GODOT"
tools/exportar_nave_web.sh "$GODOT"   # a Nave sozinha no navegador (.../nave/)
rm -f build/PedroOS-windows.zip build/PedroOS-linux.zip build/PedroOS-windows32.zip build/PedroOS-linux32.zip
(cd build/windows32 && zip -q9 ../PedroOS-windows32.zip PedroOS.exe *.dll)
chmod +x build/linux32/PedroOS.x86_32
(cd build/linux32 && zip -q9 ../PedroOS-linux32.zip PedroOS.x86_32 *.so)
(cd build/windows && zip -q9 ../PedroOS-windows.zip PedroOS.exe *.dll)   # .dll: plugin WebRTC
chmod +x build/linux/PedroOS.x86_64
(cd build/linux && zip -q9 ../PedroOS-linux.zip PedroOS.x86_64 *.so)   # .so: plugin WebRTC (zip guarda o +x)

# 2. enviar para o robô do Release
(
	cd "$STORE"
	git checkout -q main
	git branch -D -q "envio/$TAG" 2>/dev/null || true
	git checkout -q -b "envio/$TAG"
	mkdir -p envio
	cp "$OLDPWD/build/PedroOS.apk" envio/PedroOS.apk
	cp "$OLDPWD/build/PedroOS-windows.zip" envio/PedroOS-windows.zip
	cp "$OLDPWD/build/PedroOS-linux.zip" envio/PedroOS-linux.zip
	cp "$OLDPWD/build/PedroOS-windows32.zip" envio/PedroOS-windows32.zip
	cp "$OLDPWD/build/PedroOS-linux32.zip" envio/PedroOS-linux32.zip
	printf '%s\n' "$NOTAS" > envio/NOTAS.txt
	git add envio
	git commit -qm "envio $TAG"
	git -c push.negotiate=true push -q -f origin "envio/$TAG" 2>&1 | grep -viE "moved|location|github.com|^remote:|^$" || true
	git checkout -q main
	git branch -D -q "envio/$TAG"
)

# 3. esperar o Release com os cinco arquivos
ok=""
for i in $(seq 1 40); do
	n=$(gh api "repos/$REPO/releases/tags/$TAG" --jq '[.assets[] | select(.state == "uploaded")] | length' 2>/dev/null || echo 0)
	if [ "$n" = "5" ]; then ok=1; break; fi
	sleep 6
done
[ -n "$ok" ] || { echo "ERRO: o Release $TAG não ficou pronto"; exit 1; }

# 4. site + página de download + versao.json
rm -rf "$SITE/baixar"
mkdir -p "$SITE/baixar"
cp -a build/web/. "$SITE/"
cp tools/pagina_baixar.html "$SITE/baixar/index.html"
# a Nave sozinha: troca os arquivos do jogo, mantém a página de privacidade
mkdir -p "$SITE/nave"
find "$SITE/nave" -maxdepth 1 -type f ! -name 'privacidade.html' -delete
cp -a build/nave_web/. "$SITE/nave/"
python3 - "$SITE" "$V" "$C" "$NOTAS" "$TAG" <<'PY'
import hashlib, json, os, sys
site, v, c, notas, tag = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5]
base = f"https://github.com/PedroHenriqueGuida/PedroStore/releases/download/{tag}/"
def entry(local, name):
    return {"codigo": c, "url": base + name, "tamanho": os.path.getsize(local),
            "sha256": hashlib.sha256(open(local, "rb").read()).hexdigest()}
m = {"versao": v, "codigo": c, "notas": notas,
     "android": entry("build/PedroOS.apk", "PedroOS.apk"),
     "windows": entry("build/PedroOS-windows.zip", "PedroOS-windows.zip"),
     "linux": entry("build/PedroOS-linux.zip", "PedroOS-linux.zip"),
     "windows32": entry("build/PedroOS-windows32.zip", "PedroOS-windows32.zip"),
     "linux32": entry("build/PedroOS-linux32.zip", "PedroOS-linux32.zip"),
     "baixar": "https://pedrohenriqueguida.github.io/PedroStore/baixar/"}
json.dump(m, open(os.path.join(site, "versao.json"), "w"), ensure_ascii=False, indent=1)
print("versao.json:", v, c, "->", tag)
PY
