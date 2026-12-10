# PedroOS

Sistema operacional simulado em **Godot 4.7**: desktop com janelas, apps, um **World**
global (tiros, asteroides e a nave atravessam as janelas e os apps reagem), som com a
música do Pedro, arquivos, sessão salva, rede local entre aparelhos e a **PedroStore**.

- Loja de apps: [PedroHenriqueGuida/PedroStore](https://github.com/PedroHenriqueGuida/PedroStore)
- Documento Mestre v2 (arquitetura, decisões e continuidade): https://claude.ai/artifact/THaqBDYXd3m7xbetAtUf4X
- Instalar no Android como app (APK) e gerar o APK: [`docs/APK.md`](docs/APK.md)
- Rodar no Windows (.exe): [`docs/WINDOWS.md`](docs/WINDOWS.md) · no Linux: [`docs/LINUX.md`](docs/LINUX.md)
- Nave: jogar em grupo (sala de até 8, Wi-Fi e internet): [`docs/JOGAR_JUNTO.md`](docs/JOGAR_JUNTO.md) · placar online: [`docs/PLACAR.md`](docs/PLACAR.md)
- Nave Espacial na Google Play (app separado, teste fechado): [`docs/PLAY_STORE.md`](docs/PLAY_STORE.md)
- **Jogar no navegador / iPhone:** https://pedrohenriqueguida.github.io/PedroStore/ ([`docs/WEB.md`](docs/WEB.md))
- Roteiro e decisões: [`docs/ROADMAP.md`](docs/ROADMAP.md) e [`docs/CHANGELOG.md`](docs/CHANGELOG.md)
- Origem do projeto (versão TempleOS/HolyC): [`docs/historico/`](docs/historico/)

Desktop simulado com ícones, janelas arrastáveis e um **World** global: os tiros da
nave saem da janela do jogo, atravessam o desktop e atingem outros apps.

![screenshot](docs/screenshot.png)

## O que tem (versão 1.3)
- **Já vem instalado:** Arquivos, Editor de Texto, Calculadora, Música, Volume, Rede,
  PedroStore, Configurações e a **Nave**.
- **Na PedroStore** (instala pelo app PedroStore):
  - Apps: Planilha, Documentos (Markdown e .docx), PedroShell (terminal), Imagens,
    **Gerador de Imagens** (planetas, nebulosas, paisagens, fluidos, mandalas e criaturas
    alienígenas; salva em /Imagens).
  - Jogos: Breakout, Paciência, Campo Minado, Slide Puzzle (8 fases com imagens e mapas),
    Quebra-cabeça e Jogo da Memória.
- **Nave — modo Missão:** fases com 3 ondas de alienígenas e um chefão no fim de cada
  uma, cada fase com seu fundo em parallax. Vidas (3, até 5), pontos, fases liberadas uma
  a uma. Power-ups que ficam guardados num **inventário** e entram um depois do outro
  (triplo, rápido, laser, espalhado, teleguiado, ricochete, raio, relâmpago, ajudantes,
  fragmentação, escudo, vida) e **bombas** (canto de baixo; tecla B ou toque).
  Tela **"Como jogar"** antes da primeira fase. Menu **Ajustes** na missão: zoom
  (Automático = 125% celular, 112% tablet, 100% PC), tamanho do placar (1×/2×/3×) e
  **"Esconder o desktop"** (ligado por padrão: ícones e janelas somem durante a missão;
  sem eles, os alienígenas soltam mais itens e cada onda vencida manda um presente).
  - **Grupos de fases:** o Grupo 1 vem de fábrica; o **Grupo 2** (fase bônus de doces +
    5 fases e 5 chefões) vem como pacote (PedroStore) e é baixado na hora quando falta.
  - **Placar online** dos melhores pilotos na tela da Nave ([`docs/PLACAR.md`](docs/PLACAR.md)).
  - **Jogar junto:** sala de até **8 naves**, pelo **Wi-Fi** ou pela **internet** (direto
    por WebRTC; o Supabase só apresenta as pessoas). Cada um com suas vidas, armas e
    pontos; quem cai vira **fantasminha** e volta se um amigo encostar nele 3 s; entrar no
    meio da missão; escolher o grupo de fases; **falas** em balõezinhos, **marcador**
    "aqui!", **dar power-up**, **combo** e **placar da equipe**
    ([`docs/JOGAR_JUNTO.md`](docs/JOGAR_JUNTO.md)).
- **Configurações** (tema, papel de parede animado ou imagem, escala, som, controles, atualização)
  e **menu do desktop**: botão direito ou dedo parado no fundo.
- **Ícones arrastáveis** (menu PedroOS → Arrumar ícones volta ao padrão).
- Roda em **Android (APK)**, **Windows**, **Linux**, **navegador/iPhone** e no editor do Godot.
  Computadores antigos (sem SSE4.2): versões de **32 bits** para Windows e Linux.
- **Atualiza sozinho:** no Windows e no Linux baixa o zip e troca o programa e o plugin
  WebRTC (.dll/.so); no Android avisa e abre o APK novo para instalar. Baixar (sempre a
  última versão): [página de download](https://pedrohenriqueguida.github.io/PedroStore/baixar/) ·
  [APK](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS.apk) ·
  [Windows](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-windows.zip) ·
  [Linux](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-linux.zip) ·
  32 bits: [Windows](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-windows32.zip),
  [Linux](https://github.com/PedroHenriqueGuida/PedroStore/releases/latest/download/PedroOS-linux32.zip).
  Os instaláveis ficam nos [Releases da PedroStore](https://github.com/PedroHenriqueGuida/PedroStore/releases)
  (criados pelo robô `.github/workflows/release.yml` de lá; ver `tools/publicar_versao.sh`).
  Para publicar versão nova: `tools/publicar_versao.sh`.

![Missão da Nave](docs/missao_ondas.png)

## Como rodar
1. Abra o Godot 4.7 ou mais novo → **Importar** → escolha `project.godot`.
2. Aperte **F5**.
3. Dê duplo clique em **Nave** e em **Editor de Texto**.
4. Clique na janela da nave, mire com o mouse no editor (a mira funciona fora da
   janela) e segure **Espaço**. WASD/setas movem a nave.

### Som
- Tiros, explosões, pedras e bits caindo têm som (gerado pelo próprio código, sem arquivos).
- O som sai do lado da tela onde a coisa aconteceu.
- App **Volume**: volume e mudo para Geral, Sistema e cada app; "testar" toca um bip no canal.

### PedroStore (apps)
- A loja lê o `index.json` do repositório público **PedroStore** no GitHub. Sem internet,
  mostra os apps que vêm com o PedroOS (`loja/`).
- App **PedroStore**: lista os apps da loja, mostra o que cada um pede e instala/atualiza/remove.
  Já vem com a **Tinta** (desenho; tiros deixam manchas).
- Um arquivo **.pedroapp** tocado no app Arquivos abre a loja para instalar.
- Remover/atualizar vale ao reiniciar o PedroOS.
- No app **Arquivos**, **Renomear** muda o nome de arquivos e pastas.
- Para criar apps: `sdk/PedroOS-App-SDK/LEIA-ME.md`.
- Ao exportar o PedroOS, inclua `*.json, *.pedroapp` nos filtros de recursos (Exportar > Recursos).

### Rede (dois aparelhos)
1. Abra o PedroOS em dois aparelhos na **mesma Wi-Fi** (ex.: celular e PC).
2. No app **Rede** de um deles, escolha o outro na lista e toque no lado: **direita >**, por exemplo.
   Se não aparecer ninguém, digite o IP mostrado no outro aparelho e toque **Conectar**.
3. O outro aparelho mostra o pedido: toque **Aceitar**.
4. Pronto: o que sair pela borda ligada (tiros, asteroides) aparece no outro desktop (tiros rosa).
   **Soltar** desfaz a ligação.

### Tema sonoro
- Ao ligar, a **tela de abertura** acompanha a música: contagem 1-2-3-4, o logo entra junto com
  a banda e pulsa em cada batida. Um toque pula; o menu PedroOS desliga.
- A música do Pedro (**Arrebenta Porta 4**) é a identidade sonora: a abertura toca ao ligar,
  e trechos dela tocam ao abrir/fechar janela, em avisos, erros e ao **Desligar** (menu PedroOS).
- Os trechos estão em `sons/tema_sonoro.json` (início, fim e fade em segundos).

### Música
- App **Música**: toca MP3, OGG e WAV da pasta /Música. Já vem com o "Tema do PedroOS".
- **Importar** copia músicas do aparelho/PC para dentro do PedroOS.
- No Arquivos, tocar numa música abre e toca no app Música.
- O volume dela fica no app Volume (linha "Música").

### Menu, arquivos e sessão
- Botão **PedroOS** (barra de tarefas) abre o menu: abrir apps, **Tema** (Noite / Aurora /
  Templo), **Escala**, **Controle na tela** e **Fechar todas as janelas**.
- App **Arquivos**: pastas e textos do PedroOS. Toque numa pasta para entrar, num .txt para
  abrir no Editor. **Apagar** pede um segundo toque para confirmar.
- O PedroOS lembra como você deixou tudo: ao abrir de novo, as janelas voltam iguais.

### Controles no celular
- Com a Nave ativa (dentro da janela) aparece um **direcional** (esquerda) e o botão **FOGO**
  (direita). Dá para andar e atirar ao mesmo tempo. A nave mira para onde anda.
- Com a nave **voando** pelo desktop, o direcional some: **arraste o dedo em qualquer lugar da
  tela** e a nave anda junto (como um trackpad). Na Missão ela mira sozinha no alienígena
  mais perto e atira enquanto o dedo estiver na tela.
- **Controle na tela** no menu PedroOS: auto (só em tela de toque) / sim / não.
- **Seta de desfazer** na barra de título de cada janela: desfaz os estragos daquela janela
  (texto, visor, empurrões da nave, marcas de queimado).
- **Seta de desfazer** na barra de tarefas: desfaz o último estrago em qualquer lugar, na ordem.
- Para escrever, toque no editor: o teclado do Android abre.

### Nave fora da janela (World 2.0)
- **Vel:** (na janela da Nave) alterna Lenta / Normal / Rápida.
- **Voar** (ou E): a nave sai da janela. No celular, arraste o dedo em qualquer lugar e
  segure para atirar. No PC: WASD move, mouse mira, Espaço atira.
- **Missão** (na tela da Nave: **Iniciar missões** ou **Fases**, onde as trancadas aparecem
  com cadeado). A janela da Nave some durante a missão e volta no fim. No celular a nave
  mira e atira sozinha; no PC, WASD move, mouse mira, clique/Espaço atira, **B** solta
  bomba. Vencer ou perder: um toque continua. Esc ou **Sair da missão** sai.
- Ela bate nas janelas e empurra, aperta botões, queima texto. Para voltar, entre de novo
  na janela da nave, toque em **Voltar para a janela** ou aperte Esc.
- **Asteroide** (ou R): cai uma pedra do topo. Tiros quebram pedras grandes em duas.
- A etiqueta na barra de título (NONE / LOCAL / WORLD) alterna com um toque:
  só janelas **WORLD** são atingidas por coisas de outros apps.

### Janelas
- **_** minimiza, **[ ]** maximiza/restaura (ou duplo clique no título), **x** fecha.
- Arraste o cantinho inferior direito para redimensionar.
- Barra de tarefas: toque na janela minimizada para restaurar; na ativa para minimizar.

### Escala
**Escala** no menu PedroOS alterna 100% → 125% → 150% → 200%. Em tela de
toque começa em 150%. Fica salvo para a próxima vez.

### No Android
O jeito fácil é instalar o APK ([`docs/APK.md`](docs/APK.md)). Para abrir o projeto no editor:
1. Instale o **Godot Engine** (editor) pela Play Store ou pelo site godotengine.org.
2. Descompacte o zip numa pasta do celular e, no Godot, use **Importar** → `project.godot`.
3. Aperte ▶ (Play). Toque nos ícones para abrir os apps.
4. Encoste o dedo na janela da Nave e **arraste até o editor**: enquanto o dedo
   estiver na tela, a nave atira na direção dele.

Reações: letras queimam (letra → `*` → `.` → espaço), botões gritam "AI!" e
balançam, janelas tremem, a barra de título fica com marcas e os ícones do desktop
giram. **Ctrl+Z** ou **Desfazer** conserta o texto.

## Estrutura

```
scripts/
├── core/
│   ├── desktop.gd      Desktop + gerenciador de janelas (foco, z-order, escala)
│   ├── world.gd        PedroWorld: projéteis globais, colisão, explosões, voo da nave
│   ├── pedro_mission.gd Modo Missão: ondas, alienígenas, chefões, vidas, HUD, kits por nave
│   ├── pedro_coop.gd   Jogar junto: sala de até 8 (anfitrião/convidados, fotos da missão)
│   ├── pedro_online.gd Internet: Supabase Realtime (saguão, convites) + WebRTC (ou ponte)
│   ├── pedro_chat.gd   Falas em balõezinhos e marcador "aqui!" na sala
│   ├── pedro_groups.gd Grupos de fases (listar, baixar o que falta)
│   ├── pedro_placar.gd Placar online (Supabase REST) + placar local
│   ├── pedro_update.gd Atualização automática (Android, Windows, Linux, 32 bits)
│   ├── enemy_sprites.gd Alienígenas desenhados uma vez em imagens (quadros prontos)
│   ├── pedro_draw.gd   Desenho em lote (atlas de pontos/anéis, triângulos)
│   ├── pedro_web.gd    Versão Web: escolher arquivos do aparelho, recarregar
│   ├── pedro_packages.gd Pacotes .pedroapp: validar, instalar, carregar, remover
│   ├── pedro_net.gd    Rede local: descoberta, ligação de bordas, envio de corpos, canal da sala
│   ├── pedro_audio.gd  Som: canais por app, síntese, som posicional
│   ├── pedro_fs.gd     Sistema de arquivos do PedroOS (user://pedrofs)
│   ├── pedro_theme.gd  Temas de cores
│   ├── app_registry.gd Lista de apps instalados (adicionar app = 1 linha)
│   ├── settings.gd     Configurações salvas (user://pedroos.cfg)
│   └── pedro_input.gd  Entrada virtual (move/fire) do controle na tela
├── gui/
│   ├── pedro_window.gd Janela (título, arrastar, fechar, política Interaction)
│   ├── desktop_icon.gd Ícone (duplo clique abre o app)
│   ├── hit_button.gd   Botão que reage a impactos
│   └── hit_text_edit.gd Texto que queima (com undo)
└── apps/
    ├── files_app.gd       App Arquivos
    ├── volume_app.gd      App Volume (mixer)
    ├── music_app.gd       App Música (MP3/OGG/WAV)
    ├── network_app.gd     App Rede
    ├── store_app.gd       App PedroStore
    ├── calculator_app.gd  App Calculadora
    ├── ship_game.gd       App Nave
    └── text_editor_app.gd App Editor de Texto
loja/                  Catálogo da PedroStore (index.json) + pacotes
sdk/                   PedroOS App SDK (projeto separado para criar apps)
sons/                  Música do tema sonoro + tema_sonoro.json (trechos)
tests/                 Testes automáticos (godot --headless -s res://tests/<arquivo>.gd)
docs/                  ROADMAP, CHANGELOG, APK, WINDOWS, LINUX, WEB, PLACAR, JOGAR_JUNTO, PLAY_STORE e imagens
tools/                 publicar_versao.sh (versão nova), testar_sala.sh (sala com vários processos)
addons/webrtc_native/  Plugin oficial WebRTC do Godot (Android, Windows, Linux; 64 e 32 bits)
tools/                 exportar_web.sh, gerar_fases_slide.py
icone/                 Ícones do app (Android, Windows, Web)
```

## Contrato do World (documento mestre, seção 7)
- O jogo só chama `world.spawn_projectile(janela_origem, posição_global, velocidade)`.
- O World percorre as janelas da mais alta para a mais baixa, acha o Control mais
  profundo sob o ponto que tenha `on_world_hit(ponto_global, direção)` e chama esse método.
- Opcional: `accepts_world_hit(ponto) -> bool` deixa o Node recusar o impacto (o
  texto recusa espaço vazio, então o tiro passa).
- Política por janela: `PedroWorld.Interaction.NONE / LOCAL / WORLD`. A Nave é LOCAL
  (não pode ser atingida), o Editor é WORLD.

## Como criar um app
1. Crie `scripts/apps/meu_app.gd` estendendo um Control, com `static func app_info()`
   e `static func draw_icon(ci, centro)` (veja `ship_game.gd`).
2. Adicione o `preload` dele em `AppRegistry.APPS`.
3. Para reagir ao World, implemente `on_world_hit(ponto, direção)` nos controles.
