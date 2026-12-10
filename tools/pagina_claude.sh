#!/usr/bin/env bash
# Monta a versão para página do Claude (build/art/) a partir de build/jardim_web/:
# o wasm (grande demais) vai comprimido em gzip e, junto com o pck, como texto base64;
# o index.html ganha um "fetch" que desfaz isso. Sem service worker.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf build/art && mkdir -p build/art
cp build/jardim_web/{index.js,index.audio.worklet.js,index.audio.position.worklet.js,index.png,index.icon.png} build/art/
gzip -9 -c build/jardim_web/index.wasm | base64 -w0 > build/art/index.wasm.gz.b64.txt
base64 -w0 build/jardim_web/index.pck > build/art/index.pck.b64.txt
python3 - <<'PY'
import re
s = open("build/jardim_web/index.html").read()
s = re.sub(r"<script>if\('serviceWorker' in navigator\).*?</script>", "", s, count=1, flags=re.S)
s = re.sub(r'<link[^>]*rel="manifest"[^>]*>', '', s)
s = s.replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""')
meta = ('<meta name="claude:search" content="Jardim de Aventuras, um jogo de tiro com insetos feito em Godot. '
        'O jogador escolhe uma libélula, joaninha, abelha ou vaga-lume e voa num jardim enfrentando formigas, '
        'vespas, besouros e a Rainha Formiga. Parecido com jogos de nave estilo arcade, com cenário de flores ao entardecer.">')
s = re.sub(r'(<title>.*?</title>)', lambda m: m.group(1) + meta, s, count=1)
shim = r'''<script>
// Os arquivos grandes vêm como texto base64 (o wasm ainda comprimido em gzip).
(function(){
  const of = window.fetch.bind(window);
  function bytes(name){
    return of(name).then(function(r){ return r.text(); }).then(function(t){
      const bin = atob(t.trim()); const u = new Uint8Array(bin.length);
      for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
      return u;
    });
  }
  window.fetch = function(input, init){
    const url = (typeof input === 'string') ? input : (input && input.url) || '';
    if (/index\.wasm(\?|$)/.test(url)) {
      return bytes('index.wasm.gz.b64.txt').then(function(u){
        const body = new Blob([u]).stream().pipeThrough(new DecompressionStream('gzip'));
        return new Response(body, {status: 200, headers: {'Content-Type': 'application/wasm'}});
      });
    }
    if (/index\.pck(\?|$)/.test(url)) {
      return bytes('index.pck.b64.txt').then(function(u){
        return new Response(u, {status: 200, headers: {'Content-Type': 'application/octet-stream'}});
      });
    }
    return of(input, init);
  };
})();
</script>
'''
i = s.index('<script src="index.js"')
s = s[:i] + shim + s[i:]
open("build/art/index.html", "w").write(s)
print("página do Claude pronta")
PY
