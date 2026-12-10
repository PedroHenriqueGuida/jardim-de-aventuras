# PedroOS no Windows

## Rodar
1. Baixe o zip na [página de download](https://pedrohenriqueguida.github.io/PedroStore/baixar/)
   ([64 bits](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-windows.zip) ·
   [32 bits](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-windows32.zip))
   e extraia numa pasta qualquer (ex.: Área de Trabalho).
2. Dê dois cliques em `PedroOS.exe`. Ao lado dele vem a `libwebrtc_native...dll` (plugin WebRTC,
   para jogar em grupo pela internet ligando direto): deixe os dois na mesma pasta.
3. Na primeira vez o Windows pode mostrar **"O Windows protegeu o computador"**
   (o .exe não tem assinatura de empresa): clique em **Mais informações** > **Executar assim mesmo**.
4. Ao usar a **Rede**, o Firewall pergunta se libera o PedroOS: marque **Redes privadas** e permita.

Os dados ficam em `%APPDATA%\Godot\app_userdata\PedroOS` (arquivos, apps da loja, sessão).

**Computador antigo:** se aparecer *"CPU with SSE 4.2 instruction set support is required"*,
use a versão de **32 bits** (o Godot 4.5+ de 64 bits exige SSE4.2; a de 32 bits só SSE2).

## Atualização
Automática: o PedroOS baixa o zip da versão nova, confere o sha256 e troca o `PedroOS.exe` e a
`.dll` (os antigos viram `.old`, apagados no início seguinte) e pergunta se reinicia. Desligável
no menu PedroOS ("Atualização automática"). A de 32 bits atualiza com o zip de 32 bits
(chave `windows32` no `versao.json`).

## No PC
- Teclado e mouse: WASD/setas movem a nave e Espaço atira; desfazer pelos botões de
  desfazer (na barra de tarefas e em cada janela); a roda do mouse rola as listas.
- O controle na tela fica desligado no PC (menu iniciar > "Controle na tela" para ligar).

## Gerar de novo
Presets "Windows" (x86_64) e "Windows 32" (x86_32) em `export_presets.cfg`: .pck embutido no
.exe, ícone `icone/icone.ico`. `tools/publicar_versao.sh` gera, zipa e publica tudo.

```
godot --headless --path . --export-release "Windows" build/windows/PedroOS.exe
godot --headless --path . --export-release "Windows 32" build/windows32/PedroOS.exe
```

O ícone do **arquivo** .exe só muda com o rcedit (no Windows, ou wine no Linux) e
`application/modify_resources=true`; sem ele o arquivo mostra o ícone do Godot, mas a
janela e a barra de tarefas usam o ícone do PedroOS.
