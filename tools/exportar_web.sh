#!/usr/bin/env bash
# Exporta a versão Web e ajusta o service worker do Godot para não usar cópias
# velhas do cache HTTP (o GitHub Pages manda guardar arquivos por 10 minutos):
#  - na instalação de uma versão nova, baixa os arquivos sempre do servidor;
#  - ao buscar index.wasm / index.pck, confirma com o servidor (304 se não mudou).
# Uso: tools/exportar_web.sh [caminho/do/godot]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"
mkdir -p build/web
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
python3 - <<'PY'
p = "build/web/index.service.worker.js"
s = open(p).read()
a = "cache.addAll(CACHED_FILES)"
b = "cache.addAll(CACHED_FILES.map((f) => new Request(f, { cache: 'reload' })))"
c = "response = await self.fetch(event.request);"
d = "response = await (event.request.mode === 'navigate' ? self.fetch(event.request) : self.fetch(event.request, { cache: 'no-cache' }));"
assert a in s and c in s, "service worker do Godot mudou: revisar tools/exportar_web.sh"
s = s.replace(a, b).replace(c, d)
open(p, "w").write(s)
print("service worker ajustado")
PY
touch build/web/.nojekyll
