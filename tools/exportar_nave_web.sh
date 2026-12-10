#!/usr/bin/env bash
# Exporta a Nave Espacial sozinha para o navegador (a mesma edição da Play:
# abre direto no jogo, com os grupos de fases dentro). Vai para .../PedroStore/nave/.
# Uso: tools/exportar_nave_web.sh [caminho/do/godot]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"
rm -rf build/nave_web
mkdir -p build/nave_web
"$GODOT" --headless --path . --export-release "Nave Web" build/nave_web/index.html
python3 - <<'PY'
import json
d = "build/nave_web/"
p = d + "index.service.worker.js"
s = open(p).read()
a = "cache.addAll(CACHED_FILES)"
b = "cache.addAll(CACHED_FILES.map((f) => new Request(f, { cache: 'reload' })))"
c = "response = await self.fetch(event.request);"
e = "response = await (event.request.mode === 'navigate' ? self.fetch(event.request) : self.fetch(event.request, { cache: 'no-cache' }));"
assert a in s and c in s, "service worker do Godot mudou: revisar tools/exportar_nave_web.sh"
s = s.replace(a, b).replace(c, e)
# cache separado do PedroOS (mesmo site): um não apaga o do outro
s = s.replace("const CACHE_PREFIX = 'PedroOS-sw-cache-';", "const CACHE_PREFIX = 'NaveEspacial-sw-cache-';")
assert "NaveEspacial-sw-cache-" in s
open(p, "w").write(s)
m = d + "index.manifest.json"
j = json.load(open(m))
j["name"] = j["short_name"] = "Nave Espacial"
json.dump(j, open(m, "w"), ensure_ascii=False)
h = d + "index.html"
t = open(h).read()
import re
t = re.sub(r"<title>.*?</title>", "<title>Nave Espacial</title>", t, count=1)
open(h, "w").write(t)
from PIL import Image
ic = Image.open("icone/nave_512.png").convert("RGBA")
ic.resize((128, 128)).save(d + "index.icon.png")
ic.resize((180, 180)).save(d + "index.apple-touch-icon.png")
print("nave web pronta")
PY
