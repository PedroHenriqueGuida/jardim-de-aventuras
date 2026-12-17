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
# Atualização: o service worker do Godot entrega tudo do cache primeiro, e o
# novo só assume quando todas as abas fecham (recarregar não basta no Chrome do
# Android). Então: o novo assume na hora (skipWaiting + claim) e o jogo
# (index.html, .js, index.pck) vem da rede primeiro, com o cache só para quando
# estiver sem internet. Só o index.wasm (o motor, que não muda) fica cache-first.
f = "let cached = await cache.match(event.request);"
g = """if (!url.endsWith('.wasm')) {
					try {
						return await fetchAndCache(event, cache, isCacheable);
					} catch (e) {
						const old = await cache.match(event.request);
						if (old != null) return old;
						if (isNavigate) return caches.match(OFFLINE_URL);
						throw e;
					}
				}
				let cached = await cache.match(event.request);"""
i1 = "self.addEventListener('install', (event) => {"
i2 = "self.addEventListener('install', (event) => {\n\tself.skipWaiting();"
k1 = "self.addEventListener('activate', (event) => {"
k2 = "self.addEventListener('activate', (event) => {\n\tevent.waitUntil(self.clients.claim());"
assert f in s and i1 in s and k1 in s, "service worker do Godot mudou: revisar tools/exportar_web.sh"
s = s.replace(f, g, 1).replace(i1, i2, 1).replace(k1, k2, 1)
s = re.sub(r"const CACHE_PREFIX = '[^']*';", "const CACHE_PREFIX = 'JardimDeAventuras-sw-cache-';", s)
open(p, "w").write(s)
m = d + "index.manifest.json"
j = json.load(open(m))
j["name"] = j["short_name"] = "Jardim de Aventuras"
json.dump(j, open(m, "w"), ensure_ascii=False)
h = d + "index.html"
t = open(h).read()
t = re.sub(r"<title>.*?</title>", "<title>Jardim de Aventuras</title>", t, count=1)
# Celular fraco (placa de vídeo simples / pouca memória): avisa o jogo
# (window.jardimFraco -> modo econômico) e dá mais folga para o som não
# picotar quando um quadro demora. #leve no endereço força, #forte desliga.
fraco = """(function () {
	try {
		var ua = navigator.userAgent;
		var mob = /Android|iPhone|iPad|Mobile/i.test(ua);
		var mem = navigator.deviceMemory || 8;
		var gpu = '';
		var gl = document.createElement('canvas').getContext('webgl');
		if (gl) {
			var ext = gl.getExtension('WEBGL_debug_renderer_info');
			gpu = String(gl.getParameter(ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER));
		}
		var weakGpu = /PowerVR|Mali-(400|450|T\\d|G31|G51|G52|G57 MC1)|Adreno \\(TM\\) ([1-5]\\d\\d|60\\d|61[0-3])/i.test(gpu);
		var fraco = mob && (weakGpu || mem <= 2);
		if (/leve/.test(location.hash)) fraco = true;
		if (/forte/.test(location.hash)) fraco = false;
		window.jardimGpu = gpu;
		window.jardimFraco = fraco;
		if (fraco) GODOT_CONFIG.args.push('--audio-output-latency', '130');
		// Resolução da fase (o jogo chama jardimEscala): desenha menos pixels e o
		// navegador estica. 1 = a resolução normal da tela.
		var dprDesc = Object.getOwnPropertyDescriptor(window, 'devicePixelRatio') || Object.getOwnPropertyDescriptor(Window.prototype, 'devicePixelRatio');
		var realDpr = function () { return (dprDesc && dprDesc.get ? dprDesc.get.call(window) : 1) || 1; };
		window.jardimEscalaAtual = 1;
		window.jardimEscala = function (k) {
			k = Math.max(0.3, Math.min(1, k));
			if (k === window.jardimEscalaAtual) return;
			window.jardimEscalaAtual = k;
			if (k === 1 && dprDesc) {
				Object.defineProperty(window, 'devicePixelRatio', { configurable: true, get: function () { return realDpr(); } });
			} else {
				Object.defineProperty(window, 'devicePixelRatio', { configurable: true, get: function () { return Math.max(0.45, realDpr() * window.jardimEscalaAtual); } });
			}
			window.dispatchEvent(new Event('resize'));
		};
		// "WebGL lost": a placa de vídeo do celular reiniciou e o jogo perdeu
		// tudo o que estava nela. Em vez do aviso do Godot ("reload the page"),
		// recarrega sozinho e o jogo volta para a fase em que estava.
		var cv = document.getElementById('canvas');
		if (cv) cv.addEventListener('webglcontextlost', function (ev) {
			ev.preventDefault();
			ev.stopImmediatePropagation();
			try { sessionStorage.setItem('jardimVolta', '1'); } catch (e) {}
			var d = document.createElement('div');
			d.textContent = 'A placa de vídeo do celular reiniciou. Voltando para o jogo...';
			d.style.cssText = 'position:fixed;inset:0;display:flex;align-items:center;justify-content:center;text-align:center;padding:24px;background:#0f2914;color:#ffe680;font:bold 22px sans-serif;z-index:99';
			document.body.appendChild(d);
			setTimeout(function () { location.reload(); }, 700);
		}, true);
	} catch (e) {}
})();
"""
t = t.replace("const engine = new Engine(GODOT_CONFIG);", fraco + "const engine = new Engine(GODOT_CONFIG);", 1)
assert "jardimFraco" in t, "não achei onde pôr o teste de celular fraco no index.html"
# (Resolução: sempre a da tela. Um teste limitando o devicePixelRatio a 1,5 no
# celular deixou letras ilegíveis e linhas serrilhadas; foi desfeito.)
open(h, "w").write(t)
print("jardim web pronto")
PY
