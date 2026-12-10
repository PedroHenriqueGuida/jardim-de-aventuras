#!/usr/bin/env bash
# Exporta o Jardim de Aventuras para o navegador (build/jardim_web/).
# Uso: tools/exportar_web.sh [caminho/do/godot]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"
rm -rf build/jardim_web
mkdir -p build/jardim_web
"$GODOT" --headless --path . --export-release "Jardim Web" build/jardim_web/index.html
python3 - <<'PY'
import json, re
d = "build/jardim_web/"
p = d + "index.service.worker.js"
s = open(p).read()
a = "cache.addAll(CACHED_FILES)"
b = "cache.addAll(CACHED_FILES.map((f) => new Request(f, { cache: 'reload' })))"
c = "response = await self.fetch(event.request);"
e = "response = await (event.request.mode === 'navigate' ? self.fetch(event.request) : self.fetch(event.request, { cache: 'no-cache' }));"
assert a in s and c in s, "service worker do Godot mudou: revisar tools/exportar_web.sh"
s = s.replace(a, b).replace(c, e)
s = re.sub(r"const CACHE_PREFIX = '[^']*';", "const CACHE_PREFIX = 'JardimDeAventuras-sw-cache-';", s)
open(p, "w").write(s)
m = d + "index.manifest.json"
j = json.load(open(m))
j["name"] = j["short_name"] = "Jardim de Aventuras"
json.dump(j, open(m, "w"), ensure_ascii=False)
h = d + "index.html"
t = open(h).read()
t = re.sub(r"<title>.*?</title>", "<title>Jardim de Aventuras</title>", t, count=1)
# Celular: desenha numa resolução menor (devicePixelRatio no máximo 1,5). Uma
# tela de celular tem ~2,75 pixels por ponto: são ~3x mais pixels para pintar
# a cada quadro (várias camadas de cenário transparentes) sem diferença que
# se note no jogo. Tem que vir antes do motor do Godot carregar.
dpr = """<script>(function(){try{var mob=/Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent);
var cap=mob?1.5:2.0;var r=window.devicePixelRatio||1;if(r>cap){Object.defineProperty(window,"devicePixelRatio",
{get:function(){return cap;},configurable:true});}}catch(e){}})();</script>"""
t = t.replace("<head>", "<head>" + dpr, 1)
assert "devicePixelRatio" in t
open(h, "w").write(t)
print("jardim web pronto")
PY
