# PedroOS no Linux

## Rodar
1. Baixe o zip na [página de download](https://pedrohenriqueguida.github.io/PedroStore/baixar/)
   ([64 bits](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-linux.zip) ·
   [32 bits](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-linux32.zip)).
2. Descompacte numa pasta. Vêm dois arquivos: o programa (`PedroOS.x86_64` ou `PedroOS.x86_32`)
   e a biblioteca do plugin WebRTC (`libwebrtc_native...so`) — deixe os dois juntos.
3. Abra o programa com dois cliques; se não abrir, no terminal: `./PedroOS.x86_64`
   (se disser "permissão negada": `chmod +x PedroOS.x86_64`).

Os dados ficam em `~/.local/share/godot/app_userdata/PedroOS`.

**Computador antigo:** se aparecer *"CPU with SSE 4.2 instruction set support is required"*,
use a versão de **32 bits** (o Godot 4.5+ de 64 bits exige SSE4.2; a de 32 bits só SSE2).
O PedroOS precisa de placa de vídeo com OpenGL 3.3; se não houver, a versão do navegador costuma funcionar.

## Atualização
Igual ao Windows: o PedroOS baixa o zip da versão nova, confere o sha256, troca o programa e a
`.so` (os antigos viram `.old` e são apagados no início seguinte), dá permissão de execução ao
novo e pergunta se reinicia. A versão de 32 bits atualiza sempre com o zip de 32 bits
(chave `linux32` no `versao.json`).

## Gerar de novo
Presets "Linux" (x86_64) e "Linux 32" (x86_32) em `export_presets.cfg`, `.pck` embutido.
Precisa dos modelos do Godot 4.7.2 para Linux em `~/.local/share/godot/export_templates/4.7.2.stable/`
(`linux_release.x86_64`, `linux_release.x86_32`...).

```
godot --headless --path . --export-release "Linux" build/linux/PedroOS.x86_64
godot --headless --path . --export-release "Linux 32" build/linux32/PedroOS.x86_32
```

`tools/publicar_versao.sh` já faz isso, zipa (o zip guarda a permissão de execução) e publica.
