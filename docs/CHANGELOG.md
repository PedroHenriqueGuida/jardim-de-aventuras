# Changelog de decisões

## 1.65 — Otimizações (fase bônus e afins)
- Doces, peças e tesouros do chefão viram imagem pronta por tipo e saem em lote (MultiMesh, `EnemySprites.pickup_batch/flush_pickups`). Medido na fase bônus com ~180 itens: desenho dos itens ~3x mais rápido.
- Ímã dos itens: naves calculadas uma vez por quadro, não por item.
- Sombra dos inimigos sem o volume 3D (era 13 imagens por inimigo por passada de sombra).
- Objetos de fundo que balançam viram imagem pronta (`MissionParallax._obj_layer`); os com animação interna continuam redesenhados. Grupo 2 1.3, Grupo 3 1.2.
- Modo leve desliga o reflexo dos objetos de fundo.

## 1.64 — Fundos em camadas, inimigos com volume, Devorador novo
- Fundos das fases com objetos poligonais em 2 profundidades (Grupo 1 no núcleo; Grupo 2 = missoes2 1.2; Grupo 3 = missoes3 1.1), balançando/girando devagar e com reflexo branco passando (shader `_shine_layer`, só pinta onde há objeto). Cores fortes mas mais escuras que os inimigos.
- Inimigos com volume (sprite stacking): 12 cópias escuras atrás formam a lateral; giro ±57° e inclinação. Modo leve: 4 cópias. Medido: sem diferença perceptível de tempo de quadro.
- Devorador: investida até a nave (core aceita `max_speed`/`accel` do chefão) e rajada que ignora a gravidade (`nograv`).
- Som dos eventos em trechos .ogg já cortados (tools/cortar_tema.sh): procurar no MP3 travava ~0,1 s (ex.: no fim de jogo).
- Site de teste em /teste/ atualiza os grupos instalados com os desta versão.

## 1.63 — Modo de teste secreto da Nave
- 7 toques no título "NAVE ESPACIAL" em 3 s pedem um código; certo, liga/desliga o modo de teste (todas as fases abertas). O progresso guardado não muda. Só o SHA-256 do código fica no programa.

## 1.62 — Mira do convidado no jogo em grupo
- A mira automática do convidado passa a ser calculada pelo anfitrião, com a posição real dos alienígenas (campo `aa` no comando). Na tela do convidado os alienígenas chegam atrasados pela rede e o tiro errava. A mira manual continua sendo a do convidado.

## 1.61 — Missões: Grupo 3
- Pacote missoes3: fase bônus Ferro-velho Espacial e 5 fases (Cometa, Buraco Negro, Planeta de Amônia, Cinturão de Kuiper, Nave-mãe Suprema).
- Ganchos novos para pacotes de missões: `update_level` (o cenário mexe: gelo, gravidade, chuva ácida, asteroides, lasers), coletável próprio da fase bônus (`pickup_kinds`/`draw_pickup`, `coleta`, `dica`) e `sprite_hint` (girar / olhos seguindo).
- Nave-mãe Suprema: núcleo com escudo enquanto houver canhões e hangares presos ao casco; parallax do casco em camadas.
- Sem o Grupo 2 instalado, os inimigos dele são trocados pelos parecidos do Grupo 1.

## 04/12 — 1.60: quatro power-ups novos

- **Robôs** (D, verde, a partir da 4ª fase):
  - dois robôs na ponta de braços de dois ossos presos nas laterais da nave;
  - cinemática inversa: a mão persegue um ponto ao lado da nave, que fica para trás quando ela anda, e o cotovelo sai da lei dos cossenos;
  - atiram junto.
- **Ajudante guiado** (G, azul, a partir da 3ª fase):
  - robô com visor que segue a nave no lugar que você escolher, arrastando com o dedo ou o mouse;
  - o dedo que arrasta não mexe a nave;
  - encosta na borda e não sai da tela.
- **Escudo refletor** (V, dourado, a partir da 3ª fase):
  - 5 s, liga na hora, sem ocupar a arma;
  - tiro de alienígena que entra na bolha volta na direção contrária, como tiro dourado seu.
- **Canhão** (C, rosa, a partir da 2ª fase):
  - segurar carrega e soltar dispara;
  - 1,2 s = carga cheia: dano 6, atravessa vários, coice;
  - no PC sem tecla, carrega e solta sozinho.
- Todos funcionam no Jogar junto, com o estado de cada nave na foto.
- Testes novos:
  - `test_robos` (12);
  - `test_guiado` (13);
  - `test_refletor` (12);
  - `test_canhao` (13).

## 04/12 — 1.59: inventário mais fácil de tocar

- No celular, os ícones do inventário tinham uns 3 mm e o toque quase sempre virava "pilotar".
- No modo toque, a arma em uso agora tem raio 22 e as guardadas 18 (antes 17 e 13).
- O toque vale para o ícone mais perto do dedo, numa faixa que pega o dedo um pouco abaixo ou ao lado do ícone.
- 2 checagens novas em `test_trocar_arma`.

## 04/12 — 1.58: trocar de arma tocando no inventário

- Toque ou clique numa arma guardada e ela entra na hora; a que estava em uso volta pausada, no mesmo lugar, com o tempo que faltava (`inv_t`, anda junto com o inventário).
- Toque na arma em uso volta ao tiro normal e guarda todas (`hold_normal`); as armas novas também vão para o inventário até escolher uma.
- PC: teclas 1 a 6 e Q. Em grupo, o convidado manda o pedido no comando (`ws`) e o anfitrião troca a arma DELE.
- Visual:
  - a arma em uso é maior, com halo da cor dela e um "pulinho" de 0,3 s, e bip na troca;
  - as guardadas ficam apagadas, e as pausadas mostram um anel fino parado com o tempo que têm;
  - área de toque maior que o ícone.
- Morrer continua perdendo todas as armas (decisão do Pedro: testar assim primeiro).
- `test_trocar_arma.gd` (15) e 3 checagens novas em `test_equipe`.

## 03/12 — 1.57: brilho nos tiros e explosões

- Halos com mistura aditiva (CanvasItemMaterial ADD) num lote MultiMesh só:
  - tiros dos alienígenas e da nave;
  - explosões: clarão laranja que cresce e miolo branco;
  - bombas: clarão grande;
  - chefão explodindo: clarão enorme piscando.
- Ajuste "Brilho nos tiros e explosões" no menu Ajustes da missão (`jogo/brilho`, ligado por padrão). Desliga sozinho no modo leve (quadro acima de 30 ms).
- Medido (renderização por software, 1280×720, custo extra por quadro):
  - tiros (120): +3%;
  - tiros da nave (60): ~0%;
  - explosões (14): +6%;
  - bomba: +13%;
  - clarão do chefão: +7%.
- **Light2D no chefão foi testado e descartado:** +92% por quadro, porque redesenha a cena toda, e quase não aparecia.
- WorldEnvironment também descartado: glow +50 a 70% e quase invisível no Compatibility.
- `test_brilho.gd` (6 checagens).

## 02/12 — 1.56: Nave da Play sem barra e com "Sair"

- Edição Play, depois do primeiro teste no celular:
  - a janela da Nave não tem mais barra de título nem borda (o "x" ficava minúsculo e escondido no canto);
  - "Sair" na tela inicial e o voltar do Android perguntam antes de fechar ("Continuar jogando" / "Sair");
  - sem direcional e sem botão FOGO na tela (pilota arrastando o dedo);
  - a Nave fica dentro da área segura da tela, longe do entalhe da câmera e dos cantos arredondados.
- `test_missao` e `test_missoes2` começam sempre sem o Grupo 2 instalado (antes dependiam de outro teste).

## 02/12 — Nave Espacial para a Google Play (edição Play)

- App separado do PedroOS só com a Nave (preset "Nave Play"):
  - package `io.github.pedrohenriqueguida.nave`, AAB com gradle, target API 36, ícone próprio;
  - gerado por `tools/exportar_play.sh`.
- `PedroEdition.play()` (recurso `nave_play`):
  - a Nave abre em tela cheia, sem desktop, barra, abertura nem menu do fundo; fechar a Nave fecha o app;
  - sem PedroUpdate e sem baixar da PedroStore: os grupos de fases vêm no app e se instalam sozinhos (regras da Play contra autoatualização e código baixado);
  - "Jogar junto" só com falas rápidas, e texto livre recebido também é descartado;
  - nomes de piloto com filtro de palavrões, também no placar online e nas salas.
- Política de privacidade em `/nave/privacidade.html` no site.
- Guia, textos da ficha e convite para os testers em `docs/PLAY_STORE.md`; imagens em `docs/play/`.
- `test_edicao_play.gd` (21 checagens). `test_icons` não depende mais de quais pacotes de missões estão instalados.

## 1.55 — "Como jogar" atualizado e documentação em dia

- Tela "Como jogar": cada item ocupa só a altura do seu texto (título e descrição juntos, ícone no meio), nada passa por cima das imagens; a letra só diminui se não couber; reserva espaço para os botões de baixo (Falar, Sair da missão, Ajustes).
- Texto novo: lista completa de power-ups e inventário; "Presentes" no lugar de "Ícones e janelas" quando o desktop está escondido; vidas até 5; em grupo, duas linhas a mais ("Em grupo" com fantasma/reviver e "Falar").
- Documentação: README (Nave, plataformas, downloads, estrutura), docs/JOGAR_JUNTO.md (novo, guia técnico da sala), docs/LINUX.md (novo), WINDOWS (dll, 32 bits, atualização), PLACAR (pontos em grupo), ROADMAP (etapas 15–17); Documento Mestre v2 com "A Nave Espacial hoje" e as versões de 26/11 a 02/12.

## 1.54 — Versões de 32 bits (computadores antigos)

- O Godot 4.5+ de 64 bits exige processador com SSE4.2 ("CPU with SSE 4.2 instruction set support is required"). A de 32 bits só exige SSE2 (todo x86_64 tem). Exportações novas "Windows 32" e "Linux 32" (modelos x86_32 baixados do .tpz por faixa de bytes) + plugin WebRTC x86_32.
- Release: PedroOS-windows32.zip e PedroOS-linux32.zip; versao.json com "windows32" e "linux32". Página de baixar: dica "Computador antigo?" com os dois links.
- Atualizador: num PedroOS de 32 bits a plataforma é "windows32"/"linux32" (Engine.get_architecture_name() == "x86_32"), então ele atualiza com o zip de 32 bits.

## 1.53 — PedroOS para Linux

- Exportação "Linux" (x86_64, pck embutido) + a .so do plugin WebRTC. Modelos do Godot 4.7.2 para Linux baixados só o pedaço necessário do .tpz (pedidos por faixa de bytes) e instalados em ~/.local/share/godot/export_templates.
- Release ganha o PedroOS-linux.zip (PedroOS.x86_64 + libwebrtc_native...so; o zip guarda a permissão de execução). Robô release.yml da PedroStore inclui o zip do Linux; publicar_versao.sh exporta, zipa, envia, espera 3 arquivos e põe "linux" no versao.json.
- Página de baixar: botão "Baixar para Linux" + dica (descompactar e abrir o PedroOS.x86_64; no terminal ./PedroOS.x86_64).
- Atualizador: plataforma "linux" funciona como a do Windows (baixa o zip, confere sha256, troca o executável e a .so, o antigo vira .old) e dá permissão de execução ao novo.
- Testado: o executável exportado abre (tela virtual): desktop, janela da Nave e placar online.

## 1.52 — Equipe: reviver, combo, dar item, marcador, placar; mais power-ups

- Correção: no fim da fase os power-ups que estavam voando eram jogados fora (só os pontos entravam). Agora, quando o chefão cai, os power-ups também voam até a nave, e o que sobrar no _win vai para a nave viva mais perto. Vidas extras (mais de 3) também passam de fase ("vidas" no carry).
- Sem o desktop (escondido ou em grupo) não há ícones/janelas soltando itens, então: inimigo grande solta power-up 1,75× mais, pequeno solta moeda 1,8× mais (às vezes 2); a cada 10 abates cai um power-up de presente; cada onda vencida manda um PRESENTE (power-up, +1 a cada 2 naves a mais, e dinheirinhos) do alto.
- Reviver: nave viva encostada num fantasma (48 px) por 3 s traz ele de volta com 1 vida (2,5 s invencível). Anel tracejado no fantasma que enche em verde; dica embaixo do próprio fantasma. Progresso vai na foto ("rv" e na lista de naves).
- Combo: inimigo derrubado por 2+ naves → cada uma ganha bônus (metade dos pontos; chefão um quarto), "COMBO xN! +B".
- Dar power-up (menu Falar): o primeiro guardado no inventário (senão a arma em uso, senão o escudo) vai para a nave viva mais perto. Convidado → "coop_dar".
- Marcador "aqui!" (menu Falar → "Marcar um lugar" e tocar; no PC, botão do meio do mouse): ondas + setinha + "Nome: aqui!" por 4 s para todos. Convidado → "coop_marca"; evento ["marca", id, x, y] em coordenadas do anfitrião.
- Placar da equipe no fim de cada fase e da missão: pontos, abates, reviveu, combos de cada um, total e destaque (pontos + 150/reviver + 30/combo). Estatísticas em coop.stats (passam de fase); vai na foto como "eq".
- Teste novo: tests/test_equipe.gd.

## 1.51 — Balõezinhos de fala e desktop escondido por padrão

- Desktop escondido na missão agora é o PADRÃO (sozinho também); quem quiser liga em Ajustes → "Esconder o desktop". Os testes que usam ícones/janelas na missão (come-come, mastigador, tiro nas janelas) ligam o desktop explicitamente.
- PedroChat (scripts/core/pedro_chat.gd): na sala, botão "Falar" (embaixo, à esquerda de "Sair da missão") com falas rápidas (Vamos!, Cuidado!, Socorro!, Boa!, Valeu!, Me espera!, Chefão!, Kkkkk) e "Escrever..." (caixinha; Enter manda, Esc fecha). No PC, Enter abre a caixinha; enquanto escreve, o teclado não mexe a nave.
- Balão de quadrinho em cima da nave de quem falou: segue a nave macio (mola amortecida), quebra a linha em frases compridas, não sai do campo, some esmaecendo depois de ~4,5 s (+ um pouco por letra). Desenhado na camada de cima (por cima dos letreiros).
- Rede: convidado → anfitrião "coop_fala"; o anfitrião mostra e repassa na foto (evento ["fala", id, texto]); a foto diz ao convidado quem ele é ("eu") para não duplicar a própria fala. Texto limpo, até 60 letras, no máximo 1 fala a cada 1,2 s por nave.
- Testes: tests/test_falas.gd; tools/testar_sala.sh confere as falas nos dois sentidos (Wi-Fi e internet).

## 1.50 — Escolher o grupo de fases da sala

- PedroGroups (scripts/core/pedro_groups.gd): lista os grupos (Grupo 1 de fábrica + um por pacote de missões, instalados ou não), acha a fase pela id e BAIXA o grupo que falta: primeiro a cópia que vem dentro do PedroOS (res://loja, instantâneo, sem internet); se esta versão não conhece o grupo, busca na PedroStore pela internet.
- "Jogar junto": seção "Grupo de fases" (rádio; "(baixar)" nos que faltam). A sala começa na primeira fase do grupo escolhido (lembrado em nave/grupo_sala).
- Convite e aviso de sala levam o grupo. Quem não tem: "Baixar e aceitar". Quem pede para entrar numa sala baixa o grupo dela antes. Na lista: "Entrar na sala de Fulano (3/8, Grupo 2)".
- O convidado acha a fase pela ID ("lid") e não pelo número (os grupos instalados podem ser diferentes); se o anfitrião passa para um grupo que ele não tem, baixa sozinho ("gk"); se não der, sai da sala com o motivo.
- Fim das fases instaladas (sozinho ou anfitrião): "Baixar o Grupo 2 e continuar?" → baixa e segue com o que cada um carregava. Troca de grupo no meio avisa "Fim do Grupo 1! toque para ir ao Grupo 2".
- Testes: tests/test_grupos.gd; SALA_GRUPO=missoes2 tools/testar_sala.sh (convidados sem o grupo baixam e entram na mesma fase). Os testes devolvem a instalação do pacote como acharam.

## 1.49 — Sala de até 8 naves

- "Jogar junto" vira SALA: o anfitrião chama várias pessoas (Wi-Fi ou internet); a missão começa quando o primeiro aceita e os outros entram no meio. Quem tem sala aberta aparece na lista como "Entrar na sala de Fulano (n/8)"; o anfitrião recebe "Deixar entrar? Aceitar/Recusar" (recusa sozinho em 20 s).
- Tudo separado por nave: arma, escudo, inventário, bombas, VIDAS (3, até 5) e PONTOS. `mission.kits[id]` + `as_player(id, f)` (troca os campos por um instante). Item vai para quem pegou; abate e moedas contam para quem fez (`shooter` / `owner` no tiro).
- Sem vidas: FANTASMINHA transparente que voa e atira (tiros transparentes, não acertam), não pega item, não leva golpe, não solta bomba; volta com as vidas cheias na fase seguinte. A missão só acaba quando todos estão sem vida.
- Placar na tela em grupo: "Você X • Equipe Y". No placar online cada um manda os SEUS pontos com o seu nome.
- Foto por convidado: parte comum + "me" (kit/vidas/pontos dele) + "pl" (as outras naves: cor, nome, fantasma, escudo, arma). 8 cores.
- Zoom (Automático): com 2 naves o do aparelho; cada nave a mais abre o campo até 100% com 8 (`group_zoom`).
- Dificuldade: +25% de inimigos e +15% de vida por nave a mais; chefão +60% por nave a mais.
- Desktop escondido na missão (ícones somem e não contam para tiros/comida; janelas minimizadas e voltam no fim): sempre em grupo; sozinho, pela opção "Esconder o desktop" no menu Ajustes da missão.
- Economia do Supabase: conecta só com a Nave aberta; no máximo 2 pela ponte por sala (os outros saem com aviso); sala aberta avisada na presença só quando muda.
- WebRTC: aviso "pronto" no canal particular antes da oferta (quando alguém pedia para entrar, a oferta podia sair antes de ele chegar no canal e a ligação ficava na ponte).
- Testes: tests/test_sala.gd; tools/testar_sala.sh (1 anfitrião + 3 convidados, o último entra no meio; Wi-Fi e internet — 3/3 ligações diretas).

## 1.48 — Tela inicial da Nave cabe em tela pequena

- Bug (celular no navegador, telas menores): a janela da Nave fica mais baixa que a altura mínima da tela inicial e os botões de baixo (Piloto, Fases, Voo livre) ficavam cortados até redimensionar.
- Agora a tela inicial encolhe conforme a altura: "baixa" (< 380) = título menor, sem subtítulo, botões mais baixos, margens menores; "mini" (< 210) = sem o placar. Se ainda assim não couber, rola.
- O texto ao lado do "Jogar junto" fica numa linha só (corta com "…") e diz "no mesmo Wi-Fi ou pela internet".
- Teste novo: tests/test_nave_titulo.gd (zoom 1×–2,6×; no código antigo dava 9 falhas).

## 1.47 — Atualização para levar a .dll do WebRTC

- Sem novidades no jogo. Serve para quem atualizou o Windows da 1.45 para a 1.46 pelo atualizador antigo (que só trocava o .exe): o atualizador novo da 1.46 agora traz o .exe e a .dll do plugin WebRTC juntos.

## 1.46 — Plugin WebRTC no app (Android e Windows)

- Plugin oficial godotengine/webrtc-native 1.2.2 em addons/webrtc_native (só Android arm64, Windows x86_64 e Linux x86_64 dos testes). No navegador continua o WebRTC do próprio navegador.
- Agora app↔app e app↔navegador ligam DIRETO pela internet; a ponte pelo Supabase fica só de reserva (rede que não deixa ligar direto).
- Testado: dois apps nativos (Linux) pela internet → "direto"; app nativo + Chrome → direto em 0,5 s, 120/120 mensagens nos dois sentidos.
- Windows: o zip leva o PedroOS.exe + a .dll do plugin, e o atualizador agora troca as .dll também (a que está em uso vira .old, apagada no início seguinte). Quem atualizar a partir da 1.45 pelo atualizador antigo recebe só o .exe: funciona, mas pela ponte até a próxima atualização (ou baixando o zip de novo).
- Sem a .dll o PedroOS só registra o erro e usa a ponte (conferido).
- Teste: o _coop_host confere que a bomba do parceiro foi USADA (ele pode ter pegado item de bomba no caminho).

## 1.45 — Dupla: cada nave com o seu equipamento

- Vidas e pontos continuam da dupla; **arma, escudo, inventário e bombas são de cada nave**. O item vai para quem pegou; a bomba sai das bombas de quem apertou; o golpe tira o escudo/arma de quem levou.
- Como: o anfitrião guarda o equipamento do parceiro em `mission.partner_kit` e as funções de sempre rodam com ele no lugar por um instante (`as_partner`). A foto manda ao convidado o equipamento DELE (HUD) e, à parte, escudo/arma do anfitrião para desenhar na nave laranja.
- O equipamento de cada um passa para a próxima fase (`carry.parceiro`).
- Correção: depois de a conexão cair (a pessoa saiu da página), o convite seguinte ia pelo canal velho da dupla e não chegava. Agora o canal fecha quando a dupla acaba e todo convite novo vai pelo saguão.
- Teste novo: tests/test_dupla_kit.gd.

## 1.44 — Jogar junto pela internet (fase 2)

- O botão **Jogar junto** mostra uma lista só: "Perto de você (mesmo Wi-Fi)" e "Online (internet)". Quem aparece pelos dois caminhos fica só no Wi-Fi (mais rápido, não gasta cota).
- Saguão online no Supabase Realtime (canal `pedroos-nave`): presença com o nome do piloto; convites por broadcast endereçado.
- Dupla formada: canal próprio `pedroos-dupla-A-B`, que serve de sinalização para o **WebRTC direto** (STUN do Google) e de **ponte** se o direto não ligar (fotos ~8/s, comandos ~12/s).
- No navegador o WebRTC já vem pronto (testado com dois Chrome: liga direto em ~0,5 s, 120/120 mensagens nos dois sentidos). No app (Android/Windows) falta o plugin webrtc-native; até lá o app usa a ponte.
- Teste: `tools/testar_dupla.sh <godot> internet` (Supabase de verdade) e `tests/_rtc_web.gd` (WebRTC no navegador).

## 1.43 — Jogar junto no Wi-Fi (fase 1)

- Botão **Jogar junto** na tela da Nave: lista quem está no mesmo Wi-Fi e manda um convite; do outro lado aparece "Aceitar / Recusar" em qualquer tela.
- Anfitrião manda na partida (inimigos, tiros, pontos); o convidado pilota a própria nave aqui e manda os comandos ~30 vezes por segundo; o anfitrião manda "fotos" compactadas (binário + DEFLATE) 20 vezes por segundo.
- Vidas, pontos, armas e bombas são da dupla. Inimigos miram a nave mais perto; a nave do parceiro aparece laranja com o nome.
- O campo do anfitrião cabe inteiro na tela do convidado (escala uniforme, sem esticar).
- Placar da dupla sai como "Anfitrião+Convidado".
- Só no app (APK/Windows); no navegador ainda não. Fase 2: internet (WebRTC + Supabase).
- Teste com dois processos: tools/testar_dupla.sh.

## 1.42 — Barra do chefão grudada nele e placar com transparência inteligente
- Vida do chefão: barrinha logo abaixo dele (acima, se estiver perto da borda de baixo), da largura dele, acompanhando o movimento; cresce √(hud_scale) até 1,6×. Saiu do topo da tela, onde cobria o chefão. O nome aparece na faixa de entrada.
- Placar de cima (pontos, fase, corações, inventário) e bombinhas em camadas próprias (`_hud_top`, `_hud_bombs`): opacidade 0,9; quando a nave ou um alienígena está embaixo, apagam suave para 0,22 (bombinhas 0,35) e voltam quando saem. As bombinhas continuam tocáveis.
- Faixas centrais: fundo 0,55 → 0,2 de opacidade; letras com contorno escuro.
- Teste novo: tests/test_hud_fade.gd.

## 1.41 — Instaláveis nos Releases da PedroStore
- APK e zip do Windows saem do histórico do site e vão para os Releases da PedroStore (arquivos de Release não contam no limite de 1 GB do repositório). Links fixos da última versão: `releases/latest/download/PedroOS.apk` e `.../PedroOS-windows.zip`; página de download em pedrohenriqueguida.github.io/PedroStore/baixar/.
- Esta sessão não pode criar Releases pela API (403), então um robô (GitHub Actions `.github/workflows/release.yml` na PedroStore) faz isso: `tools/publicar_versao.sh` manda os arquivos num ramo temporário `envio/vX.Y`, o robô cria o Release `vX.Y` e apaga o ramo. O script espera o Release ficar pronto e só então publica o `versao.json` (que aponta para os arquivos do Release; a atualização automática segue o redirecionamento do GitHub).
- Repositórios: PedroOS (privado) = código; PedroStore main = loja de apps + robô; PedroStore Releases = instaláveis; PedroStore gh-pages = versão Web, página de download e versao.json.

## 1.40 — Come-come caçador e chefões mais resistentes
- Mastigador (come-come): com a nave a menos de 260 px corre atrás dela (25% mais rápido) para morder; senão escolhe o alvo mais perto entre janelas **e ícones** (o desenho do ícone) e morde — o ícone reage como a um tiro fraco (`PedroWorld.bite_icon`).
- Chefões: vida ×1,20 e cada chefão seguinte, na ordem das fases, ×1,15 sobre o anterior (1º ×1,20, 2º ×1,38, 3º ×1,59, 4º ×1,83, 5º ×2,10...). `PedroMission.boss_hp`.
- Teste novo: tests/test_come_come.gd.

## 1.39 — Perder um coração zera as armas
- Ao perder uma vida: arma ativa e inventário zerados (volta ao tiro normal). As bombas que o jogador já tem continuam, mas perder vida não dá mais bombas (antes voltava a ter pelo menos 2). Toda fase ainda começa com pelo menos 2 bombas.

## 1.38 — Zoom por aparelho e botão Ajustes na missão
- Perfis de aparelho (`PedroSettings.device_kind`): celular 125%, tablet 112%, computador 100%. No aplicativo decide pelo tamanho físico da tela (< 7 polegadas = celular); no navegador, pelo userAgent (iPad/Tablet/Android sem "Mobile"/Mac com toque = tablet). Vale para o zoom padrão do sistema (quem nunca escolheu) e para o novo "Automático" da missão (padrão).
- Escalas do sistema: 100 / 112 / 125 / 150 / 200%. Zoom na missão: Automático / 100 / 112 / 125 / 150%.
- Botão "Ajustes" ao lado de "Sair da missão": menu com Zoom na missão e Tamanho do placar, aplicados na hora; com o menu aberto a missão fica pausada.
- Instruções com letra 2 pt maior no toque; faixa central (ex.: "Onda 1 de 3") menor (34 → 26).

## 1.37 — Placar grande, instruções no lugar, nave e inimigos 10% maiores
- Defeito das instruções saindo para a esquerda (1.36): os desenhos que giram/esticam usavam draw_set_transform e, ao voltar, apagavam a ampliação do placar. Agora usam `_xf`/`_xf_reset`, que partem de uma transformação de base.
- Placar: "Tamanho do placar" (Pequeno 1× / Médio 2× / Grande 3×; padrão Grande no toque e Médio no PC), multiplicado pela compensação do zoom. Cresce só até caber: a área "encolhida" fica com pelo menos 420×220 (no celular deitado ≈ 3×). Bombinhas até 2×, números de pontos até 1,8×. Inventário passou para a linha dos corações (placar em 2 linhas).
- Instruções com escala própria que sempre cabe, linhas mais espaçadas e painel acima do botão "Sair da missão".
- Zoom na missão padrão 110% (nave e inimigos um pouco maiores); a troca de zoom é imediata (o Godot reajusta a tela na hora).

## 1.36 — Zoom próprio da missão
- Configurações → Controles → "Zoom na missão": Igual ao sistema / 100% (padrão) / 90%. Ao começar a missão a tela passa para esse zoom (sem mudar o zoom salvo do sistema), espera 2 quadros para ajustar e só então a fase começa; ao terminar volta o do sistema. Passar de fase não troca de novo.
- Placar, corações, inventário, bombinhas, números de pontos, faixas e a tela de instruções ficam `hud_scale` vezes maiores (zoom do sistema ÷ zoom da missão; ex.: 125% → 100% = 1,25×) para continuarem fáceis de ler e tocar. Nave e inimigos ficam no zoom da missão (mais espaço).
- `set_ui_scale(f, remember)`; teste novo tests/test_zoom_missao.gd.

## 1.35 — Bomba com outro dedo sem parar o tiro
- Os toques agora são separados por dedo (event.index): só o primeiro dedo que encosta fora do HUD pilota e atira. Um segundo dedo na bombinha não arrasta a nave, e soltá-lo não para o tiro (antes o "soltou" de qualquer dedo desligava o tiro).
- O papel de cada dedo é zerado quando a missão começa/termina e quando o mesmo dedo encosta de novo (evento de soltar perdido não trava a pilotagem).

## 1.34 — Uma bomba por toque
- Causa das duas bombas de uma vez: no celular o Godot repete cada toque como clique de mouse (device = DEVICE_ID_EMULATION). O toque soltava a bomba e saía sem marcar nada; o clique-eco logo atrás soltava a segunda. Agora o clique emulado não usa o HUD.
- Trava extra: no máximo uma bomba a cada 0,5 s (BOMB_GAP).
- Bombinhas mais afastadas (54 → 70 px entre elas; área de toque 28 px).

## 1.33 — Colisão dos ícones pelo desenho
- Antes o tiro batia no retângulo inteiro do ícone (96×92: nome e espaço vazio inclusos). Agora cada app tem uma máscara do desenho (gerada uma vez num SubViewport, 64×64) e o tiro só acerta onde há tinta (folga de 2 px). Considera escala e giro do ícone. Sem placa de vídeo (testes) vale o quadrado de 48 px do desenho.
- `PedroWorld.keep_awake()`: quem gera imagem num SubViewport com o desktop parado acorda o desenho (o modo econômico da 1.32 não desenhava quadros e a imagem nunca saía). Usado por ícones, inimigos e fundo.
- Teste novo: tests/test_icone_colisao.gd.

## 1.32 — Revisão de desempenho: 10× menos chamadas de desenho
Medido com o contador de draw calls do Godot (cena cheia: 36 inimigos, 56 tiros, itens e explosões no Pântano):
**1.727 → 164 chamadas por quadro.** Cada cenário vazio: de 227–1.896 para 102–127.
- Novo `PedroDraw`: uma imagem pequena gerada por código (bolinha | argolinha | quadrado) usada no lugar de draw_circle/draw_arc/draw_rect — tudo sai em lote. E `PedroDraw.Tris`: lote de triângulos (polígonos e linhas grossas numa chamada, via canvas_item_add_triangle_array; linha como faixa contínua, sem sobrepor nas juntas).
- Fundo de parallax: camadas fixas (morros, algas, picos, nuvens, prédios) viram uma imagem cada, recortada na área desenhada; camadas animadas usam bolinhas e o lote de triângulos; Parallax2D `repeat_times` 2 → 1 (5 cópias → 3).
- Tiros e explosões do World e inimigos agrupados por tipo (imagens iguais em sequência) também em lote.
- Modo econômico: o mundo só redesenha quando há algo nele; parado, `OS.low_processor_usage_mode` liga e o desktop não redesenha a tela (0 quadros em 2 s, antes ~120). Controle virtual e janela da nave só redesenham quando se mexem.
- `PedroSettings` guarda o arquivo na memória (relê só se ele mudar); antes cada consulta lia o disco.
- Pacote Missões: Grupo 2 1.1: camadas animadas em lote (com recuo para o desenho antigo em PedroOS mais velho).

## 1.31 — Bombas desde o começo (estilo Aero Fighters)
- As bombas existiam desde a 1.27, mas o jogador começava sem nenhuma e elas só caíam a partir da fase 2, sorteadas entre 13 power-ups — na prática quase ninguém via.
- Agora: toda fase começa com pelo menos 2 bombas (START_BOMBS), perder uma vida devolve pelo menos 2, e a bomba pode cair já na fase 1. As que sobram continuam passando de fase (até 5).

## 1.30 — Som próprio da metralhadora
- O power-up R atira a cada 65 ms, mas o som "tiro" tem intervalo mínimo de 90 ms: parte dos tiros saía mudo e soava lento. Novo som "tiro_rapido" (estalo de 50 ms, intervalo 55 ms, −12 dB) toca em cada tiro da metralhadora.

## 1.29 — Nenhum inimigo desenhado ao vivo; colisão dos tiros mais leve
- Regra (combinada com o Pedro): todo inimigo é imagem pronta. Os 4 que ainda eram desenhados ao vivo agora também são:
  - Olhudo e Olho Supremo: folha com 8 direções de olhar × 8 quadros; o jogo escolhe a direção mais perto da nave.
  - Verme e Verme Colossal: cabeça em folha (8 direções × 8 quadros, girada para onde anda) e gomos como uma imagem de bolinha repetida pelo caminho. 3 vermes + 4 olhudos: 0,56 → 0,16 ms de desenho.
  - Chefões: só o da fase é gerado no começo; qualquer tipo que faltar é gerado na hora em que aparece.
- Colisão dos tiros: um teste de segmento por quadro contra os alienígenas (antes, 1 por subpasso de 6 px) e os subpassos contra janelas/ícones só quando o caminho passa por cima de algum (retângulos guardados uma vez por quadro). 36 inimigos + 56 tiros: 2,53 → 0,90 ms.
- Tiro do jogador na missão 25% mais baixo (−2,5 dB), raio de energia também.

## 1.28 — Explosões mais baixas e janela some também pelo menu de fases
- `PedroAudio.SOUND_GAIN_DB`: ganho fixo por som. Explosões −8 dB; a retrô −17 dB. Intervalo mínimo entre explosões 80 → 120 ms.
- Sons que sumiam no meio das explosões subiram: tiro alienígena (−14 → −6 dB), pegar power-up, dinheirinho, moeda, gema e doces (+5 a +9 dB).
- Ao escolher a fase pelo menu, o clique devolvia o foco (e restaurava) a janela da nave; agora a missão volta a escondê-la no primeiro 1,2 s.

## 1.27 — Armas novas, bombas e arma nova a cada fase
- 6 armas novas (inspiradas em Gradius, Devil Engine, Contra): Espalhado (leque de 5, alcance curto), Ricochete (quica nas bordas e pula de alienígena em alienígena, 3 vezes), Raio de energia (feixe contínuo igual ao do Olho Supremo, 10 danos/s em tudo na linha), Relâmpago (corrente que pula entre até 5), Ajudantes (2 drones girando que atiram junto) e Fragmentação (estoura em 6 estilhaços).
- Bombas (estilo Aero Fighters): ficam no canto de baixo à esquerda (até 5); tocar numa (ou tecla B / clique) explode tudo num raio de 290 px em volta da nave, apaga tiros alienígenas, tira 15 do chefão e dá 1,2 s de proteção. O toque na bomba não vira tiro.
- Liberação por fase (`from` em POWERS): fase 1 triplo/rápido/escudo/vida; 2 laser/bomba/espalhado; 3 teleguiado/ricochete; 4 raio/relâmpago; 5 ajudantes/fragmentação. Na fase em que estreia, a faixa avisa "Arma nova: …!" e a arma cai logo na primeira onda.
- Bombas passam de fase; tela COMO JOGAR ganhou a linha das bombas. MAX_PROJECTILES 48 → 64.

## 1.26 — Janela da nave sai da frente na missão
- Ao começar uma missão a janela da Nave Espacial é minimizada (fica na barra de tarefas); quando a missão acaba (fim de jogo, sair ou terminar tudo) ela volta sozinha, já na tela inicial com o placar.

## 1.25 — Placar online ligado
- Supabase configurado (projeto zuwkewqsezxbasvnmgfu, chave publishable). Testado: ler e inserir funcionam; apagar dá 401; pontos fora do limite dão 400.
- Testes automáticos (headless) nunca falam com o banco real.

## 1.24 — Tela inicial da nave, placar e instruções
- A janela da Nave Espacial abre numa tela inicial: título, painel de vidro com os MELHORES PILOTOS, botão grande "INICIAR MISSÕES" (respira devagar), nome do piloto, Fases e Voo livre. O voo livre antigo continua lá, com botão Menu para voltar. Vidro = StyleBoxFlat transparente + borda fina, sem shader.
- "Iniciar missões" mostra a tela COMO JOGAR (pilotar, alienígenas, power-ups, pontos, ícones/janelas, vidas — com os desenhos reais do jogo) e espera um toque.
- Pontuação por partida: soma as fases vencidas em sequência; vai ao placar no fim de jogo, ao terminar tudo ou ao sair no meio. A faixa de fim de jogo mostra a posição.
- Novo `PedroPlacar`: top 10 local sempre; online via Supabase (Postgres + RLS só ler/inserir, gatilho anti-enxurrada) quando URL e chave anon forem preenchidas. Ver docs/PLACAR.md e docs/placar_supabase.sql.
- Janela da nave maior (560×470).

## 1.23 — Inventário de power-ups
- Pegar um power-up com outro ativo agora guarda no inventário em vez de trocar. Quando o tempo do atual acaba, entra o próximo na ordem em que foram pegos (com um bip). Até 6 guardados; com o inventário cheio, o novo estica o tempo do atual.
- Escudo extra fica de reserva e entra na hora em que o escudo quebra.
- HUD: ícones no canto de cima à direita, embaixo dos corações — o ativo maior com anel do tempo que falta e o nome embaixo; os guardados à esquerda.
- O inventário (com a arma ativa e o escudo) passa para a fase seguinte.

## 1.22 — Dinheirinho, números inteiros e power-ups grandões
- Novo item "nota" (dinheirinho verde, +1): ~80% dos inimigos soltam um ao explodir, para o jogador estar sempre pegando alguma coisa. Limite de itens soltos subiu para 60.
- Os pontos dos itens agora aparecem como número inteiro (+1, +10, +50, +100) que dá um pulinho e sobe sumindo, maior conforme o valor, desenhado por cima de tudo. Antes os dígitos se espalhavam e o "+50" não se lia.
- Power-ups bem maiores (raio 19 → 30, maiores que a nave), pulsando macio e rápido; área de coleta acompanha o tamanho.

## 1.21 — Itens de pontos e explosão retrô mais discreta
- Itens de pontos nas fases normais: moeda (+10), gema alienígena (+50) e chip de computador (+100, com os bipinhos de dígitos). Doces continuam só na fase bônus.
- Saem de inimigos explodindo (pequeno 25% de chance de 1 moeda, grande 2–4 itens, chefão uma chuva de 14), de ícone girando muito (espera de 6 s) e de janela que leva 8 tiros em 3 s (espera de 8 s). Máximo de 40 soltos.
- Ímã maior para itens; quando o chefão cai a chuva toda vem para a nave e o que sobrar entra no placar ao concluir a fase.
- Explosão retrô (onda quadrada) passou a tocar só ~15% das vezes e com volume menor; as outras duas se alternam.

## 1.20 — Inimigos como imagens prontas (desempenho)
- Novo `EnemySprites`: no início da missão cada tipo de inimigo (inclusive dos pacotes) é desenhado uma vez num SubViewport em 12 quadros de animação; durante o jogo cada inimigo vira um único retângulo texturizado. 12 polvos: 1,58 ms → 0,19 ms de desenho (~8× mais leve).
- Rotação (cristal, lasca, doces…) e direção (mastigador, larva) aplicadas por transform; tipos com olhos que seguem a nave continuam desenhados ao vivo.
- Tiros inimigos e partículas de explosão desenhados em lote (MultiMeshInstance2D) — uma chamada para todos.
- HUD da missão passou para um nó próprio por cima de tudo; tentáculos sem antialias.
- Sem biblioteca externa: tudo nativo do Godot.

## 2026-11-26 — PedroOS 1.19: menu de missões por grupos
- Botão Missão: um item por grupo ("Grupo 1  (5 fases)", "Grupo 2  (5 fases)"...) e, passando o dedo/mouse, o submenu com as fases. A fase bônus entra no começo do grupo seguinte.
- Grupos que existem na PedroStore mas não estão instalados aparecem como "Grupo 2  (instalar)", e o item abre a loja no pacote (PedroMission.known_packs() lê o catálogo da loja que vem no PedroOS). Motivo: o Pedro terminou o Grupo 1 na Web e não apareceu o Grupo 2, porque ele é um pacote que precisa ser instalado.
- Ao terminar a última fase instalada, se houver grupo não instalado, a mensagem diz qual instalar.
- Correção: "Instalar terminal" do menu do desktop abria um app inexistente (id "store"; o certo é "loja").

## 2026-11-26 — PedroOS 1.18: explosões com 3 sons e bipinhos de computador
- PedroAudio: além do ronco grave ("explosao"), "explosao_estalo" (estalo seco de ruído + baque senoidal 70→32 Hz + rabo abafado) e "explosao_retro" (ruído sample-and-hold que vai ficando picotado, 8 bits). Tocar "explosao" sorteia uma das três sem repetir a anterior.
- Missão: ao matar, os bipinhos de computador com números caindo (spawn_glyphs + play_text, o mesmo efeito do nome que cai da PedroStore) — chefão sempre (10 dígitos), inimigo grande 45% (5), outros 10% (3). Na explosão final do chefão, estrondos variados com bipinhos no meio.

## 2026-11-25 — PedroOS 1.17: sem travar com muito tiro (tiro triplo)
- Problema: com tiro triplo e muitas explosões o celular travava e só voltava ao parar de atirar.
- Cada janela reage a no máximo um golpe a cada 0,12 s (WINDOW_HIT_GAP); os outros tiros nesse intervalo são absorvidos sem tremer a janela, sem efeito no app e sem explosão. Antes eram dezenas por segundo, cada uma tremendo a janela (relayout do app) e gravando desfazer.
- Limites: 14 explosões, 40 letras caindo, 48 tiros do jogador ao mesmo tempo (passou, some o mais antigo); explosões menores têm 10 partículas (antes 16); explosões de tiro em janela na Missão 40% menores; histórico do desfazer geral limitado a 400.
- Modo leve automático (PedroWorld.light_mode): se a média do quadro passa de 30 ms, liga — 6 partículas por explosão, letras sem contorno, sombra com 1 passada, fundo animado redesenha na metade da taxa; desliga abaixo de 21 ms. O #perf-missao mostra "leve=".

## 2026-11-25 — PedroOS 1.16: power-ups bem visíveis; tirar o dedo para de atirar
- Power-up: raio 12 → 19 px, pulsa, raios girando em volta, a cor passa pelo arco-íris (mistura da cor do poder com um hue que gira), letra maior com contorno e um brilhinho piscando. Raio para pegar 26 → 34.
- Toque na Missão: a mira continua automática, mas só atira com o dedo na tela; tirou o dedo, para (para poder olhar). No PC continua atirando sozinha enquanto houver alvo.

## 2026-11-25 — PedroOS 1.15: power-ups, fase bônus e pacotes de missões (Grupo 2)
- Power-ups (PedroMission.POWERS): Tiro triplo, Tiro rápido, Laser (atravessa), Teleguiado (curva até o alvo), Escudo (segura um golpe), +1 vida (até 5). Caem de inimigos "big" (40%), dos chefões (sempre 1–2) e de um ícone que leva 6 tiros em 3 s, com 25 s no mínimo entre power-ups de ícone. Ímã perto da nave; somem em 10 s (piscam no fim). HUD mostra o power-up e o tempo; escudo é um anel em volta da nave. O World pergunta mission.fire_spec() a cada tiro.
- Pacotes de missões: app da PedroStore com `static func mission_pack()` devolvendo um objeto com pack_info/levels/enemy_types/bosses/themes e update_enemy/update_boss/draw_enemy/on_kill/color_of/build_parallax. PedroMission.levels() junta as fases de fábrica com as dos pacotes; o menu Missão agrupa por "group"; recordes por id da fase.
- Fase bônus (level com "bonus": true): 40 s, doces que não machucam vão aparecendo; cada doce explode em docinhos para pegar; 40 ou mais = prêmio (+1 vida e tiro triplo na próxima fase).
- Pacote "Missões: Grupo 2" 1.0 (loja): bônus "Doces no Espaço" + Vulcões de Plasma, Cidade Neon, Selva de Esporos, Tempestade Elétrica, Núcleo do Vírus (ondas maiores que no Grupo 1); alienígenas espinho, bombinha, faísca, ninho, larva, verme; chefões Verme Colossal, Rei Faísca, Mãe Ninho, Fortaleza Bomba, PedroVírus; 6 cenários Parallax2D.
- tests/test_missoes2.gd.

## 2026-11-25 — PedroOS 1.14: sombra com o contorno dos bichinhos
- Troca a sombra redonda pela silhueta: PedroWorld tem um Node2D "Sombras" filho do fx_layer com show_behind_parent (fica atrás de tudo) e modulate preto semitransparente; ele redesenha a nave, os alienígenas (PedroMission.draw_silhouettes, usando o mesmo _draw_enemy) e os tiros, deslocados para baixo. Tudo vira silhueta escura no formato exato de cada um.
- Maciez: 2 passadas deslocadas (3,6) e (4,9) que somam no meio e somem na borda. No navegador 1 passada só (cada passada repete todo o desenho em GDScript e pesava no tempo do quadro).
- Ajuste continua em Configurações → Controles → sombra (Nenhuma/Leve/Suave/Forte).

## 2026-11-25 — PedroOS 1.13: sombra macia nos elementos do jogo
- PedroShadow (scripts/gui/pedro_shadow.gd): degradê radial preto→transparente feito uma vez numa GradientTexture2D; cada sombra é um draw_texture_rect, deslocada um pouco para baixo/direita. Embaixo da nave, dos alienígenas (polvos um pouco maiores), dos tiros dos alienígenas e dos tiros do jogador. Desenhadas antes de todos os corpos, para nenhuma sombra cobrir outro elemento.
- Força em Configurações → Controles → "Jogos: sombra" (Nenhuma 0, Leve 0,45, Suave 0,75 = padrão, Forte 1), salva em jogo/sombra.

## 2026-11-25 — PedroOS 1.12: parallax bem mais forte
- Pedro achou sutil demais. CAM_RANGE 0,10×0,22 → 0,35×0,65 (vertical maior, porque a tela é mais baixa que larga), PERSPECTIVE 0,22 → 0,35, LEAN 0,00035 → 0,00016 (a câmera agora anda mais rápido).
- Conteúdo além da tela para não abrir buraco: estrelas de -40% a 140% da altura, partículas dão a volta numa faixa de altura+400, chão e céu desenhados até altura+420, cipós descem do alto.

## 2026-11-25 — PedroOS 1.11: câmera macia e perspectiva no fundo
- Câmera virtual do fundo: segue a nave com mola criticamente amortecida ("smooth damp": chega macio, sem passar do ponto); CAM_RANGE (0,10 × 0,22), CAM_STIFFNESS 3,2. As camadas recebem scroll_offset = -câmera × profundidade, também na vertical.
- Perspectiva: camadas de chão (morros, cogumelos, algas, picos) esticam com a câmera no alto (vê mais chão) e achatam embaixo, a partir da base, mais nas da frente (PERSPECTIVE 0,22); ao andar de lado, inclinam um pouco contra o movimento (skew pela velocidade da câmera, LEAN).
- O chão foi desenhado mais para baixo da tela para não abrir buraco ao subir/descer.

## 2026-11-25 — PedroOS 1.10: fundo da Missão com o Parallax2D do Godot
- Pedido do Pedro: usar o sistema nativo. Cada camada que se mexe agora é um Parallax2D (ignore_camera_scroll, porque o desktop não tem Camera2D; autoscroll para andar sozinha; repeat_size = largura da tela para repetir sem emenda; scroll_offset recebe o empurrão da nave × profundidade). Dentro de cada um, um Node2D desenha a camada com primitivas uma vez; as animadas redesenham a cada 2–3 quadros. O céu é um Node2D parado.
- Mesmo visual e mesmo desempenho da 1.9; o código ficou mais curto (o Godot cuida da repetição e da rolagem).

## 2026-11-25 — PedroOS 1.9: Missão mais leve (som picotava no Chrome do celular)
- Medido no Chrome sem tela (#perf-missao): o fundo em parallax era o que mais pesava no script (~7 ms por quadro no navegador), porque tudo era redesenhado a cada quadro.
- MissionParallax reescrito em camadas (nós filhos): as paradas são desenhadas uma vez e só mudam de posição; só bolhas, olhos, discos, águas-vivas, aurora e lascas redesenham, a cada 2 ou 3 quadros. Menos formas grandes transparentes (nuvens, estrelas). Tempo de script na Missão no navegador: ~30 → ~20 ms por quadro.
- Diagnóstico: abrir o site com #perf-missao (ou #perf-missao-2 para a fase 3) mostra FPS, tempo por quadro e latência do som na tela e no console (scripts/core/pedro_perf.gd).

## 2026-11-25 — PedroOS 1.8: som da Missão sem distorção
- Problema (celular): na Missão o som distorcia e "cortava". Causas: dezenas de tiros/impactos/explosões por segundo somando volume demais (estourava) e o rodízio de 24 vozes parando sons no meio (estalos).
- PedroAudio: limitador (AudioEffectHardLimiter, teto -0,8 dB) no Master; o mesmo som no mesmo canal não repete em menos de 50 ms (tiro 90, impacto 70, explosão 80); usa voz livre primeiro e só rouba a mais antiga se todas estiverem tocando. Tiro da nave na Missão 5 dB mais baixo.
- Android: audio/driver/output_latency.android=40 (mais folga contra falhas do buffer quando o jogo pesa).
- Web: audio/driver/output_latency.web=90. Na Web (sem threads) o som é misturado na mesma linha do jogo; quando a Missão pesa no celular, o buffer curto esvaziava e o som picotava.
- tests/test_audio_mix.gd.

## 2026-11-25 — PedroOS 1.7: Configurações, papel de parede e menu do desktop
- App Configurações (scripts/apps/settings_app.gd, id "config", de fábrica): Aparência (papel de parede, tema de cores, escala), Som (volume geral, abertura, atraso do som, mixer), Controles (controle na tela, arrumar ícones), Sistema (versão, aparelho, espaço usado, atualização automática, fechar tudo, desligar). Cada ajuste usa a mesma função do desktop.
- Papel de parede (scripts/gui/pedro_wallpaper.gd): cores do tema (padrão), 5 cenários animados (os fundos da Missão, sem precisar de missão) ou imagem de /Imagens cobrindo a tela; importar do aparelho. Guardado em ui/papel; imagem que sumiu → volta ao tema. Durante a Missão o fundo da fase fica por cima.
- Menu do desktop (botão direito ou dedo parado 0,55 s no fundo): Papel de parede ▸, Configurações, Abrir terminal (ou instalar pela PedroStore), Novo arquivo de texto (/Documentos), Abrir Arquivos, Arrumar ícones, Sobre o PedroOS.
- Menu iniciar mais curto: Configurações + submenu "Ajustes rápidos" com os ajustes de antes.
- tests/test_config.gd.

## 2026-11-25 — PedroOS 1.6: fundo em parallax por fase na Missão
- MissionParallax (scripts/gui/mission_parallax.gd): camada atrás dos ícones que troca o papel de parede durante a missão, com fade. Um cenário por fase: Pântano (lua tóxica, morros, cogumelos que brilham, cipós de gosma, bolhas), Nebulosa (nuvens, olhos gigantes que piscam e seguem a nave), Frota (planeta com anel, estrelas em velocidade, discos ao longe), Abismo (raios de luz, algas-tentáculo, águas-vivas, bolhas), Cristal (aurora, picos de cristal em 3 profundidades, lascas, neve).
- Camadas andam sozinhas e se deslocam com a nave (fundo devagar, frente mais rápido). Tudo em primitivas, sem imagens. Criaturas do fundo ficam apagadas para não parecerem inimigos.
- Fases além da 5ª repetem os cenários (MissionParallax.theme_for).

## 2026-11-25 — PedroOS 1.5: janelas seguem o dedo
- Arrastar janela e a alça de redimensionar usam a posição absoluta do dedo (onde pegou o título fica sempre sob o dedo), não event.relative: no navegador o relative vinha em outra escala e a janela "fugia" do dedo. Mesma ideia no arrasto da nave voando (diferença entre posições).
- tests/test_drag_janela.gd (100% e 150%, com relative errado de propósito).
- Primeira versão publicada pela atualização automática (a 1.4 instalada deve achar a 1.5).

## 2026-11-25 — Atualização automática (PedroOS 1.4)
- PedroUpdate (scripts/core/pedro_update.gd) lê https://pedrohenriqueguida.github.io/PedroStore/versao.json 6 s depois de ligar e a cada 6 h.
- Windows: versão nova → baixa o .zip sozinho, confere o sha256, renomeia o PedroOS.exe em uso para .old, grava o novo e pergunta "Reiniciar agora?". O .old é apagado no início seguinte. Pasta sem permissão de escrita → aviso de erro.
- Android: o sistema não deixa app se instalar sozinho → aviso "Baixar e instalar" abre o APK no navegador; o Android confirma e instala por cima (dados ficam).
- Menu PedroOS: "Atualização automática: sim/não" e "Procurar atualização (versão X)". Web já se atualiza sozinha; no editor não roda.
- Publicar versão nova: subir PedroUpdate.VERSION/CODE + export_presets.cfg (tests/test_update.gd confere) e rodar tools/publicar_versao.sh (APK, zip do Windows e Web no gh-pages, pasta baixar/, versao.json com sha256).
- A 1.3 não tem o atualizador: instalar a 1.4 à mão uma vez.

## 2026-11-25 — Nave: modo Missão + Gerador de Imagens (PedroOS 1.3)
- Nave ganha o botão "Missão": 5 fases (Pântano de Gosma, Nebulosa dos Olhos, Frota dos Discos, Abismo dos Polvos, Trono de Cristal), 3 ondas cada e um chefão no fim (Rainha Gosma, Olho Supremo com raio, Nave-Mãe, Kraken Cósmico, Imperador Cristal). Chefão fica furioso abaixo de 50% de vida.
- 6 alienígenas que andam pelo desktop: gosma, olhudo (atira mirado), disquinho (rasante), polvo (leque de 3), cristal (parte em 3 lascas) e mastigador (vai até a janela mais perto e morde a borda; a janela reage pelo World). Tiros alienígenas também acertam as janelas (menos a da nave).
- 3 vidas com invulnerabilidade, pontos, recorde por fase, fases liberadas uma a uma (PedroSettings nave/missao_liberada). Toque continua depois de vencer/perder.
- Controle no toque: arrastar o dedo em QUALQUER lugar da tela pilota a nave (relativo, como trackpad, ganho 1.35); na missão a nave mira e atira sozinha no alienígena mais perto. O controle na tela some durante o voo por toque. No PC: WASD, mouse mira, tiro automático na missão.
- Código: scripts/core/pedro_mission.gd (PedroMission); World ganhou start_mission, play_area, touch_mode, drag_ship, bite_window.
- Gerador de Imagens 1.0 (pacote, categoria Criatividade): Planeta, Nebulosa, Paisagem, Fluido, Mandala e Criatura alienígenas, 6 paletas, imagem 400×300 gerada linha por linha; Salvar grava em /Imagens (o Quebra-cabeça usa); tiro faz uma mutação em redemoinho; desfazer volta.

## 2026-11-25 — Slide Puzzle 1.1: fases com imagens
- 8 fases que vão liberando: 1 Praia (3×3), 2 Lugar gelado (3×3), 3 Mapa: Portugal (4×4), 4 Fundo do mar (4×4), 5 Mapa: Brasil (4×4), 6 Espaço sideral (5×5), 7 Alienígenas (5×5), 8 Mapa: O mundo (6×6). Recorde por fase; progresso em user://app_deslizar.cfg. Modo Livre (só números, 3×3 a 5×5) continua.
- Imagens 720×720 em WebP dentro do pacote (fases/), desenhos originais gerados por tools/gerar_fases_slide.py (PIL); os mapas usam os contornos do Natural Earth (domínio público), com capitais/cidades, grade e rosa dos ventos.
- Peças mostram o pedaço da imagem e um número no canto (botão Nº esconde); "Ver" mostra a imagem inteira; resolvida, a imagem se completa e um toque vai para a próxima fase.

## 2026-11-25 — Joguinhos e ícones arrastáveis (PedroOS 1.2)
- 5 jogos novos como pacotes da PedroStore (categoria "Jogos"), todos desenhados por código, com desfazer, sessão e reação ao World:
  - Paciência (Klondike, 1 carta): arrastar cartas/montes, toque manda para o melhor lugar; tiro numa carta que pode subir manda ela para a pilha de naipe.
  - Campo Minado (9×9/10, 16×16/40, 30×16/99): primeira casa sempre segura, bandeira por toque longo / botão direito / modo Bandeira, número com bandeiras certas abre vizinhos; tiro abre a casa (mina explode no desktop); desfazer volta até depois da mina.
  - Slide Puzzle (3×3, 4×4, 5×5): toque desliza a linha até o vazio, cores formam degradê quando resolvido, recorde por tamanho; tiro empurra a peça.
  - Quebra-cabeça (9 a 36 peças com encaixes de verdade, Catmull-Rom): desenho do PedroOS gerado por código ou imagens de /Imagens; encaixa sozinha perto do lugar; tiro arranca a peça.
  - Jogo da Memória (16, 24, 36 cartas, figuras desenhadas): tiro espia a carta por 1 s.
- Breakout passa para a categoria Jogos. PedroStore agrupa a lista por categoria ("Apps" e as outras); campo "categoria" no app.json/catálogo; StoreApp.select_app(id).
- Ícones do desktop arrastáveis: soltar vai para a casa mais perto, em cima de outro troca os dois; casa (coluna, linha) salva em PedroSettings ui/icones; menu "Arrumar ícones" volta ao automático. No toque o ícone abre ao soltar (não ao encostar) e não abre se arrastou; no PC continua o duplo clique.
- APK 1.2 (versionCode 3, mesma chave), Windows 1.2 e Web atualizados.

## 2026-11-24 — Web: atualizações chegam sozinhas
- O service worker do Godot entrega o site do cache primeiro e só troca de versão quando todas as abas fecham: o Chrome continuava mostrando a versão antiga. Script no <head> (html/head_include): achou versão nova esperando, manda "update" (skipWaiting + recarregar). Testado no Chrome sem tela trocando a versão no servidor: atualiza com uma recarga.
- tools/exportar_web.sh: exporta e ajusta o service worker para baixar sempre conferindo com o servidor (cache: reload na instalação, no-cache no .wasm/.pck), por causa dos 10 minutos de cache do GitHub Pages.

## 2026-11-24 — Web: som e abertura
- Sem som no navegador: no Godot Web sem threads o padrão é tocar como "sample" (o navegador toca direto), que não acompanha os canais criados em tempo de execução (Sistema, App:...): saía silêncio. Projeto agora usa audio/general/default_playback_type.web=0 (stream, o mixer do Godot, igual às outras plataformas). Medido no Chrome sem tela: sample = silêncio, stream = som durante toda a abertura.
- A abertura sumia na hora: o relógio somava AudioServer.get_time_since_last_mix(), que antes do toque (som travado) acumulava segundos; ao destravar, pulava para o fim. Agora limitado a 0,1 s.

## 2026-11-24 — Web: a abertura não some mais
- No navegador (celular) o toque em "Toque para ligar" chegava de novo como clique emulado e caía na abertura recém-criada, que entendia como "pular": só aparecia um flash. A abertura agora ignora toques nos primeiros 0,5 s (BootScreen.SKIP_GUARD). Teste no test_boot.

## 2026-11-24 — Versão Web (navegador / iPhone)
- Preset "Web" sem threads + PWA (ícones web_144/180/512, tela cheia, deitado). Testado em Chrome sem tela simulando iPhone: liga, abertura, desktop, loja online, instala app, mantém depois de recarregar.
- PedroWeb (scripts/core/pedro_web.gd): seletor de arquivos do navegador por JavaScriptBridge (<input type=file> -> bytes) e recarregar a página. Desktop.import_from_device usado pela Música e pelo Imagens 1.2; PedroFS.import_bytes (import_external passa a usar ele).
- TapToStart: "Toque para ligar" antes da música (exigência do navegador) e "Desligado. Toque para ligar de novo" no lugar de fechar.
- Rede desligada no navegador, com aviso no app. Aviso "Gire o celular" com a tela em pé. Escala padrão no navegador proporcional à altura da tela.
- PedroStore: pacote baixado em memória e gravado pelo app; sem gzip do Godot (na Web o sha256 não batia).

## 2026-11-24 — PedroOS 1.1 para Windows
- Preset "Windows" (x86_64, .pck embutido: um .exe só de 112 MB), ícone .ico (16 a 256 px) para a janela e a barra de tarefas (config/windows_native_icon). Sem rcedit, o arquivo .exe fica com o ícone do Godot.
- Ensaio: o pacote exportado para Windows roda no Linux sem erros. docs/WINDOWS.md com como rodar (SmartScreen, Firewall na Rede).

## 2026-11-24 — APK 1.1: abertura no tempo do som do celular
- No celular a música da abertura saía ~1,5 s depois da animação. A abertura seguia a posição da música, mas não descontava o atraso até o som sair do alto-falante (maior no Android, ainda mais com fone Bluetooth), e se a música demorava a começar a animação andava sozinha na frente.
- BootScreen: relógio = posição da música + tempo desde a última mixagem − (latência informada pelo aparelho + ajuste manual). Antes de a música começar, espera (até 3 s); depois de acabar, segue no mesmo passo.
- Menu: "Atraso do som (abertura)" (0 a 2 s, salvo nas configurações) e "Ver abertura agora" para acertar no olho.
- APK version/code 2, "1.1", mesma chave: instala por cima mantendo os dados.

## 2026-11-24 — PedroOS 1.0 como APK do Android
- export_presets.cfg (preset "Android"): sem Gradle, só arm64-v8a, tela cheia, paisagem, permissões de internet e rede, pacote io.github.pedrohenriqueguida.pedroos, versão 1 / "1.0". tests/, docs/, sdk/ e icone/ ficam fora; loja/ (catálogo offline) e sons/ vão junto. Compressão ETC2/ASTC ligada (exigida pelo Android).
- Ícone do app (icone/): janela do PedroOS com a nave, tiro e asteroide; versão clássica 192 e adaptativa 432 (frente + fundo).
- Assinatura com chave própria (fora do repositório; passada por variáveis de ambiente). Guardar a chave é o que permite atualizar por cima sem perder os dados.
- Importar no Android usa o seletor do sistema (sem permissão de armazenamento). PedroFS.device_name entende endereços content://, PedroFS.sniff_ext descobre o tipo pelo conteúdo (png, jpg, gif, webp, svg, wav, ogg, mp3) e import_external aceita a lista de extensões do app. Música e Imagens (1.1) usam isso.
- Ensaio: o pacote exportado roda no Linux sem erros (só a falta de placa de som do servidor). tests/test_android.gd cobre nomes, tipos e importação.

## 2026-11-24 — Ícones nunca um em cima do outro
- Com muitos apps instalados e zoom grande (ainda mais com o controle na tela ocupando os cantos), faltavam casas na grade e os ícones extras eram postos em cima de casas já ocupadas.
- layout_icons agora tenta tamanhos menores (100%, 88%, 76%, 66%, 57%, 50%) até todos caberem lado a lado; se nem no menor couber, os que sobram vão para as casas embaixo do controle antes de sobrepor. O ícone encolhe em volta do centro (DesktopIcon.base_scale) e o balanço do tiro volta ao tamanho dele.
- tests/test_icons.gd: 14 ícones com zoom de 100% a 300%, sem sobreposição e dentro da área.

## 2026-11-24 — Breakout 1.1 (ajustes do teste no celular)
- Arrastar numa janela pequena deixava a raquete rápida demais: o ganho do arrasto agora acompanha a largura da área (janela pequena ≈ 1 para 1, janela larga até 2,2×).
- A bolinha saía rápida demais ("como um míssil"): a velocidade agora é proporcional à altura da tela (metade da altura por segundo, entre 240 e 480 px/s), sai com 55% e chega na cheia em 5 s. Cada fase +12%.
- Faixa livre acima da raquete (110 px ou 18% da altura, linha tracejada discreta): ali a bolinha atravessa janelas e ícones, para dar tempo de reagir. O que fica inteiro dentro da faixa não é tijolo; uma janela arrastada para dentro dela sai da contagem. Se a bolinha sai da faixa por dentro de uma janela, atravessa até sair (não rebate para baixo).
- O controle na tela aparece quando o jogo começa e os ícones se reorganizam: a contagem de tijolos acompanha (com folga de 24 px, porque o ícone balança quando é atingido).

## 2026-11-23 — App Breakout 1.0 (pacote na PedroStore)
- Pacote sdk/PedroOS-App-SDK/apps/breakout, publicado em loja/ e no GitHub PedroStore.
- A fase é o desktop inteiro: bolinha e raquete desenhadas por cima de tudo (desktop.fx_layer); a raquete fica acima da barra de tarefas. Tijolos = janelas abertas (3 batidas, bolinhas de vida acima de cada janela; quebrada = minimizada) e ícones (1 batida; quebrado = some). A janela do próprio jogo não é tijolo.
- Cada batida numa janela solta um tiro de verdade no ponto do impacto: o app atingido reage como a um tiro (partículas da calculadora, texto queimado...) e o desfazer da janela vale.
- Quebrou tudo: próxima fase, tudo volta e a bolinha fica 15% mais rápida. 3 vidas; recorde gravado. No fim do jogo, em "Parar" ou fechando o app, janelas e ícones quebrados voltam.
- Controles: arrastar na janela do jogo funciona como trackpad; A/D ou setas; controle na tela (o direcional move, FOGO lança); tocar ou Espaço lança. O ângulo do rebote depende de onde a bolinha bate na raquete.

## 2026-11-23 — App PedroShell 1.0 (pacote na PedroStore)
- Pacote sdk/PedroOS-App-SDK/apps/shell, publicado em loja/ e no GitHub PedroStore.
- Terminal desenhado à mão (fonte monoespaçada, rolagem com o dedo, 300 linhas). Botões ↑ ↓ Tab para o celular; no teclado, setas e Tab.
- Comandos em português com os nomes clássicos como apelido: ajuda, ls, cd (.. e ~), pwd, ver/cat, criarpasta/mkdir, toque/touch, eco/echo com > e >>, renomear/mv (renomeia e move), apagar/rm, lixeira, esvaziar sim, abrir, apps, executar/run, calc (ou =), data, som, atirar [graus] [n], asteroide [n], historico, limpar/clear, sair/exit. Aspas para nomes com espaço; Tab completa comandos e arquivos.
- apagar nunca apaga de vez: move para /Lixeira; desfazer traz de volta (também desfaz renomear/mover). Pastas do sistema são protegidas. "esvaziar sim" apaga de verdade.
- World: o tiro corrompe os caracteres da linha atingida (░▒▓█) e eles caem; desfazer conserta. "atirar" dispara do próprio terminal; "asteroide" solta pedras no desktop.
- Sessão guarda pasta atual, histórico e as últimas 150 linhas da tela.
- PedroWindow: botões do título e alça se reposicionam sempre que o tamanho muda (antes só via set_window_size).

## 2026-11-23 — App Documentos 1.0 (pacote na PedroStore)
- Pacote sdk/PedroOS-App-SDK/apps/documentos, publicado em loja/ e no GitHub PedroStore. Abre .md, .markdown e .docx (com ele instalado, .md sai do Editor; removendo, volta).
- Markdown formatado num RichTextLabel: títulos (6 tamanhos), negrito, itálico, riscado, código e bloco de código, listas com recuo e numeradas, citação, linha, tabela e links (link para outro .md abre no PedroOS; http abre no navegador). Colchetes do texto não viram tags.
- .docx: lê word/document.xml (ZIPReader + XMLParser) e converte para Markdown: títulos (Heading/Título), negrito/itálico, listas, tabelas. Só leitura: "Editar" cria uma cópia .md ao lado; o .docx fica intacto.
- Novo / Abrir (Arquivos na pasta do documento) / Editar-Ver / Salvar. Primeira vez grava /Documentos/Bem-vindo.md. Arrastar com o dedo rola a página.
- World: lendo, o tiro queima um furo no papel (borda chamuscada, acompanha a rolagem) e a palavra atingida cai em letras; editando, o tiro arranca a palavra do texto. Desfazer conserta os dois. Sessão guarda arquivo, modo, rolagem, furos e texto não salvo.

## 2026-11-23 — App Planilha 1.0 (pacote na PedroStore)
- Pacote sdk/PedroOS-App-SDK/apps/planilha, publicado em loja/ e no GitHub PedroStore.
- Grade A–Z × 200 linhas desenhada à mão (rápida no celular): tocar seleciona, arrastar rola, roda do mouse rola. Barra de fórmula: Enter grava e desce; OK grava.
- Fórmulas no jeito do Excel em português: + - * / ^, comparações (= <> < > <= >=), decimal com vírgula, ";" separa argumentos, intervalos A1:B5. Funções SOMA, MÉDIA, MÍN, MÁX, CONT, SE (também sem acento e em minúsculas). Erros #ERRO, #DIV/0, #CICLO, #NOME, #VALOR, #REF.
- O avaliador do Godot (Expression) não aceita "x if c else y" nem "%": o SE é resolvido pelo próprio app; números intermediários ficam guardados à parte para não quebrar o SE com parênteses.
- Abre e salva CSV separado por ";" (como o Excel em português), guardando as fórmulas; também lê CSV com vírgula. Novo / Abrir (vai ao Arquivos em /Documentos) / Salvar. Primeira vez mostra um exemplo de compras.
- .csv abre na Planilha quando ela está instalada: AppRegistry.app_for_extension agora prefere apps instalados aos embutidos; removendo, volta ao Editor.
- World: tiro numa célula embaralha as letras dela e o valor que aparecia cai em letras (canal App:planilha); desfazer conserta. Sessão guarda arquivo, células, seleção e rolagem.

## 2026-11-23 — App Imagens 1.0 (pacote na PedroStore)
- Primeiro app feito depois da loja, como pacote (não embutido): sdk/PedroOS-App-SDK/apps/imagens, publicado em loja/ e no GitHub PedroStore.
- Grade de miniaturas de /Imagens, visualizador com zoom (+/-, roda do mouse, pinça), arrastar, toque duplo (ajustar/tamanho real), girar, anterior/próxima. Abre PNG, JPG, WebP, BMP e SVG (também pelo app Arquivos). Importar do aparelho. Primeira vez grava "Exemplo PedroOS.png".
- World: o tiro trinca o vidro no ponto onde entra na imagem (acompanha zoom e giro); desfazer conserta; som de pedra no canal App:imagens.
- API para apps de pacote: desktop.fs (o PedroFS) — pacotes não podem citar classes do PedroOS pelo nome sem quebrar no SDK.
- SDK: janela de teste com um FakeDesktop (desktop.fs funciona); LEIA-ME com a API de arquivos.

## 2026-11-23 — Ajustes pedidos pelo Pedro
- Tela de abertura: testada no celular pelo Pedro, funcionando.
- Renomear no app Arquivos: botão Renomear abre uma caixa com o nome atual (nome sem a extensão já selecionado), OK/Cancelar. PedroFS.rename recusa nome vazio, com "/", "." ou "..", caracteres inválidos e nome repetido. Apps com o arquivo aberto (Editor, Música) seguem o nome novo, inclusive quando a pasta é renomeada.
- Velocidade da nave: botão "Vel:" na janela da Nave alterna Lenta (0,65×) / Normal / Rápida (1,45×), salva; vale dentro da janela e voando (aceleração e limite).
- Tema sonoro com 4 trechos novos: minimizar 1:52,74–1:53,49 (energia caindo; também ao desmaximizar), maximizar 2:12,55–2:13,30 (subida até uma batida; também ao restaurar da barra), instalar 0:59,20–0:59,90 (batida brilhante; app instalado na loja), conectar 0:30,41–0:31,00 (golpe do refrão; ligação de rede confirmada).

## 2026-11-23 — Tela de abertura (boot)
- BootScreen por cima de tudo ao ligar, sincronizada com a abertura da Arrebenta Porta 4: o relógio vem da posição real da música (PedroAudio.event_position); sem som, usa os mesmos tempos num relógio interno.
- Tempos em sons/tema_sonoro.json ("abertura"): contagem 0,05/0,43/0,82/1,22 s; entrada da banda 1,61 s; batida 0,401 s (~150 bpm), medidos na música.
- Contagem = 4 pontos acendendo; entrada = clarão + logo entrando grande; depois o logo pulsa e solta anéis e faíscas a cada batida, a barra enche e uma navezinha cruza a tela; some com fade no fim do trecho.
- Um toque/tecla pula (a música continua). Menu PedroOS: "Abertura ao ligar: sim/não".

## 2026-11-23 — Teste de rede com dois aparelhos virtuais
- Dois PedroOS em redes isoladas (namespaces de rede do Linux), IPs 10.9.0.1 e 10.9.0.2, dados separados, ligados por um cabo virtual. Sem digitar IP.
- Resultado: os dois se acharam sozinhos pelo broadcast; A pediu para B ficar à direita; B aceitou; os 3 tiros de A chegaram em B; os 2 asteroides de B voltaram para A.
- Script: tests/net_lan.gd (rodar um processo com "-- A" e outro com "-- B", cada um na sua rede).
- O que esse teste não cobre: particularidades do Android e do roteador (alguns roteadores isolam aparelhos; alguns Androids não recebem broadcast). Para isso existe o "Conectar por IP" no app Rede.
- Loja: a PedroStore usa o catálogo online (GitHub PedroHenriqueGuida/PedroStore) e cai para a lista local sem internet.

## 2026-11-22 — Etapa 9 (PedroStore) — decisão do Pedro: pacote .pck + loja curada
- Formato .pedroapp = ZIP com app.json (manifesto: id, nome, versao, autor, descricao, godot, principal, permissoes) + app.pck (arquivos em res://apps/<id>/). O manifesto é lido antes de carregar qualquer código.
- PedroPackages: valida (id, não colide com app do sistema, versão do Godot igual, script principal dentro da pasta do app, permissões conhecidas), confere sha256 (loja), instala em user://apps/<id>/, carrega o .pck com o sistema rodando e registra o app (ícone, menu, canal de som).
- AppRegistry virou dinâmico: apps do sistema + instalados. Desktop.refresh_apps() atualiza ícones, menu, canais e fecha janelas de apps removidos.
- Remover/atualizar: o app some na hora; os arquivos são apagados (ou a versão nova vale) ao reiniciar — o Godot não descarrega pacotes.
- Permissões: "world", "som", "arquivos", "rede". Sem "world", a janela fica em NONE e a etiqueta trava. As permissões são declaração + regra; scripts não são isolados pelo Godot, por isso a loja é curada.
- PedroStore: lê um index.json (padrão: res://loja/index.json, que vem com a Tinta; pode apontar para um endereço http, ex.: GitHub raw). Mostra descrição e permissões; Instalar / Atualizar / Remover. Abre .pedroapp tocado no Arquivos com aviso "só instale de quem você confia".
- World: o próprio conteúdo do app também pode receber o impacto (antes só os controles filhos).
- SDK (sdk/PedroOS-App-SDK, fora do projeto via .gdignore): projeto modelo, app de exemplo Tinta, janela de teste (F5, botão direito = tiro), empacotador pelo editor (EditorScript) e pela linha de comando, LEIA-ME com o contrato e a API.

## 2026-11-22 — Etapa 8 (rede)
- PedroNet: UDP na rede local (portas 47800-47803). Descoberta por broadcast "hello" a cada 2 s; conexão manual por IP quando o broadcast é bloqueado.
- Ligação de bordas: um PedroOS pede para ficar de um lado (esquerda/direita/cima/baixo); o outro ACEITA ou RECUSA no app Rede (abre sozinho com o som de aviso). Um vizinho por lado. Ligações não são salvas: a cada vez é preciso aceitar de novo.
- O que sai por uma borda ligada (tiros, asteroides) reaparece na borda oposta do outro desktop, na mesma altura relativa e velocidade. Tiros vindos de fora são rosa; a borda ligada brilha com o nome do vizinho.
- Segurança: só objetos de quem está ligado; tipos permitidos (bullet, rock); valores validados e limitados (velocidade, tamanho); mensagens de até 1 KB; no máximo 40 objetos/s por vizinho; JSON inválido e estranhos são ignorados. Objetos recebidos são corpos do World e respeitam NONE/LOCAL/WORLD.
- App Rede: mostra nome e IP deste PedroOS, lista quem foi encontrado (online/offline, ligado), botões de lado e Soltar, campo de IP.
- O ESP32 do documento mestre não é mais necessário: o Godot já fala UDP/TCP/HTTP/WebSocket.
- Ícones do desktop: agora a grade pula as casas sob o direcional E o FOGO e usa o resto da altura (antes reservava a faixa toda).
- Janela reencaixa o conteúdo quando o mínimo dele muda (evitava conteúdo maior que a janela).

## 2026-11-22 — Etapa 7.2 (tema sonoro com a música do Pedro)
- Música "Arrebenta Porta 4" (do Pedro, 2:24, ~152 bpm) em res://sons/. Trechos escolhidos por análise de volume, batidas e mudanças de parte:
  ligar 0:00-0:07.35 (contagem + introdução) | abrir_janela 0:46.37-0:46.85 | fechar_janela 0:51.00-0:51.85 | aviso 0:26.50-0:27.05 | erro 1:45.40-1:46.60 | desligar 2:19.17-2:22.60.
- Trechos ficam em res://sons/tema_sonoro.json (inicio, fim, fade em segundos): dá para ajustar sem mexer no código. Mapa visual em docs/tema_sonoro_trechos.png.
- PedroAudio.play_event(evento): toca o trecho da música no canal Sistema com fade no fim; sem trecho, usa o som sintetizado de reserva.
- Eventos ligados: ligar (início), abrir/fechar janela, aviso (salvar texto, importar músicas), erro (conta impossível, arquivo que não abre, tipo de arquivo sem app), desligar (novo item "Desligar" no menu: toca, escurece a tela, salva e fecha).
- Restaurar a sessão e "Fechar todas" não fazem barulho repetido.

## 2026-11-22 — Planejado: tema sonoro com a música do Pedro
- Registrado no roadmap como etapa 7.2. A abertura da música toca ao ligar o sistema; outros trechos viram sons de eventos.
- Ideia de implementação: um mapa de trechos (evento, arquivo, início, fim, fade) lido pelo PedroAudio; sem o mapa, ficam os sons sintetizados atuais.

## 2026-11-22 — Etapa 7.1 (player de áudio, pedido do Pedro)
- App Música: toca MP3, OGG e WAV de /Música. Anterior / Tocar-Pausar / Próxima, barra para avançar, tempo, lista de músicas, passa sozinho para a próxima.
- Importar: escolhe arquivos do aparelho/PC e copia para /Música (PedroFS.import_external é a única porta de entrada de arquivos externos).
- Na primeira vez grava o "Tema do PedroOS" (~7 s, composto por código) para já ter o que tocar.
- Toca no canal App:musica (controlado pelo app Volume), com analisador de espectro no canal; visualizador de barras. Tiro no visualizador = "scratch" (desafina e volta).
- Abrir arquivos pelo tipo: app_info ganhou "opens" (extensões). Arquivos abre .txt no Editor e .mp3/.ogg/.wav na Música automaticamente.
- Sessão lembra a música e a posição (volta pausada).

## 2026-11-22 — Correção: ícones embaixo do direcional (relatado pelo Pedro)
- A partir de 125% o direcional ficava por cima dos últimos ícones e bloqueava o toque.
- Agora, com o controle na tela habilitado (modo sim, ou auto em tela de toque), os ícones só usam a área acima do direcional e abrem novas colunas quando falta altura. Reorganiza ao mudar escala, tamanho da tela ou modo do controle.
- Teste: ícones livres do direcional e dentro da tela em 100/125/150/200% (test_mobile.gd).

## 2026-11-22 — Etapa 7 (áudio)
- PedroAudio: subsistema de som. Apps chamam PedroAudio.play(nome, posição, canal); ninguém fala com o AudioServer direto.
- Sons gerados por síntese no código (sem arquivos de áudio): tiro, explosão, pedra, bip, clique, impacto, voar.
- Canais (buses): Master ("Geral"), Sistema e um por app (App:<id>). Volume 0-100 e mudo salvos.
- Som posicional: AudioStreamPlayer2D na posição do evento no desktop (esquerda/direita).
- Regras: tiro e decolagem tocam no canal da Nave; explosão toca no canal do app ATINGIDO; asteroides e ícones no Sistema; bits caindo viram melodia (1 agudo, 0 grave) no canal do app que soltou.
- App Volume (mixer): uma linha por canal com barra, mudo e "testar". Tiro numa barra "canta" o volume dela em binário.
- Roadmap: player de áudio (MP3/OGG/WAV) registrado como etapa 7.1, pedido do Pedro.

## 2026-11-22 — Etapa 6 (sistema)
- PedroFS: sistema de arquivos virtual. Caminhos "/Documentos/x.txt" guardados em user://pedrofs/; recusa "..". Apps não tocam no disco direto. A nota antiga (user://nota.txt) é migrada para /Documentos/nota.txt.
- App Arquivos: navegar, subir, nova pasta, novo texto, apagar (com confirmação em 2 toques). Toque em pasta entra; toque em .txt abre no Editor. Tiro num item solta o nome do arquivo em letras amarelas.
- Editor: Novo / Abrir (abre o Arquivos na pasta do arquivo) / Salvar (no PedroFS) / Refazer. Título da janela e da barra mostram o arquivo.
- Sessão: salva sozinha a cada 1,5 s quando algo muda e ao sair/ir para segundo plano (user://session.json). Reabre janelas na mesma ordem, posição, tamanho, maximizada/minimizada, política e estado de cada app (pedro_save_state / pedro_load_state).
- Temas: Noite, Aurora e Templo (homenagem ao TempleOS). PedroTheme centraliza as cores.
- Menu iniciar no botão "PedroOS": abrir apps, Tema, Escala, Controle na tela, Fechar todas. Escala e Controle saíram da barra de tarefas.
- Ícones do desktop se organizam em colunas quando não cabem na altura.

## 2026-11-22 — Etapa 5 (desfazer completo)
- Histórico único no Desktop: itens {janela, tipo}. Tipo "app" (mudança dentro do app) ou "frame" (estrago na própria janela).
- PedroWindow guarda uma foto (posição, nº de marcas) antes de cada estrago: empurrão da nave (nudge) e queimadura na barra de título. undo_damage() volta a foto.
- Toda janela tem a seta de desfazer (inclusive a Nave). A seta da janela desfaz só os estragos daquela janela; a seta da barra desfaz o último em qualquer lugar.
- HitTextEdit emite "burned" na hora da queimadura (text_changed do Godot chega no fim do frame e bagunçava a ordem).

## 2026-11-22 — Controles para celular (pedido do Pedro)
- Controle na tela (VirtualPad): direcional à esquerda (como WASD) e botão FOGO à direita (como Espaço), com multitoque. Aparece quando a Nave está ativa ou voando. Modo na barra: auto (só em tela de toque) / sim / não.
- PedroInput: entrada virtual compartilhada (move, fire) que a Nave e o voo somam ao teclado. Com o direcional, a nave mira para onde anda.
- Desfazer por janela: ícone de seta na barra de título dos apps que implementam pedro_undo() (Editor, Calculadora).
- Desfazer geral: ícone de seta na barra de tarefas desfaz o último estrago em qualquer app, respeitando a ordem entre apps. Apps avisam mudanças pelo sinal pedro_changed.
- Contrato de app ganhou: pedro_undo(), pedro_can_undo(), signal pedro_changed, wants_pad() — todos opcionais.
- Digitar: o teclado do Android abre ao tocar no editor (TextEdit do Godot); digitar várias letras seguidas vira um passo só no desfazer.

## 2026-11-22 — Etapa 4 (World 2.0)
- Nave livre: botão "Voar" (ou E) tira a nave da janela; ela voa pelo desktop, bate nas janelas WORLD (empurra a janela, aperta botões, queima texto) e volta para casa ao entrar na própria janela (ou botão "Voltar", ou Esc).
- Asteroides: botão "Asteroide" (ou R) solta pedras do topo; atingem apps WORLD; tiros quebram as grandes em duas; pedra que acerta a nave a derruba (volta para casa).
- Política aplicada a todos os corpos: NONE e LOCAL não são atingidas por corpos de outros apps; toque na etiqueta da janela alterna NONE/LOCAL/WORLD (cores: vermelho/amarelo/verde).
- Camadas de colisão: LAYER_BULLET, LAYER_ROCK, LAYER_SHIP; janelas e ícones têm world_mask.
- World ganhou hit_test() (consulta) separado de _apply_hit() (efeito); PedroWindow ganhou nudge() para ser empurrada sem brigar com o tremor.

## 2026-11-22 — Etapa 3.1 (pedido do Pedro)
- Tecla da calculadora atingida não mostra mais "AI!": solta o próprio valor em binário (7 -> 111; símbolos pelo ASCII, + -> 101011), que cai em partículas pelo desktop.
- World ganhou o serviço spawn_glyphs(): texto em partículas com gravidade e giro, desenhado na camada global (pode cair por cima de outras janelas). Qualquer app pode usar.

## 2026-11-22 — Etapa 3
- Novo app Calculadora (scripts/apps/calculator_app.gd), adicionado com 1 linha no AppRegistry.
- World e Desktop não foram alterados (verificado por hash antes/depois): o contrato on_world_hit se confirmou.
- Reações: tecla atingida é "apertada" pelo tiro (CalcKey estende HitButton); visor atingido mostra ERRO.
- Contas pelo Expression do Godot, com inteiros convertidos para float (7/2 = 3.5); divisão por zero = ERRO.

## 2026-11-22 — Etapa 2
- Janelas ganham minimizar (_), maximizar/restaurar ([ ] ou duplo clique no título) e alça de redimensionar no canto.
- Barra de tarefas com um botão por janela: minimizada -> restaura; ativa -> minimiza; outra -> foca.
- Janelas minimizadas saem do World (o tiro passa direto).
- Arrastar uma janela maximizada a restaura.
- Projeto marcado para Godot 4.7 (versão do Pedro); testes rodam no 4.7.2.
- Roadmap: PedroStore registrada como etapa 9.

## 2026-11-22 — Etapa 1
- Escala da interface (100/125/150/200%) na barra de tarefas; salva em user://pedroos.cfg. Padrão 150% em tela de toque.
- Janelas encolhem para caber na tela e voltam ao tamanho preferido quando há espaço.
- Registro de apps (scripts/core/app_registry.gd). Contrato: app_info(), draw_icon(), pedro_init() e on_window_focused() opcionais.
- Motivo: no celular os elementos ficavam pequenos demais para o dedo.

## 2026-11-22 — Etapa 0
- Plataforma muda de TempleOS/HolyC para Godot 4 (desktop simulado em tela cheia).
- World coordena projéteis em coordenadas globais; Nodes reagem via on_world_hit(); accepts_world_hit() opcional.
- Política Interaction: NONE / LOCAL / WORLD por janela.
