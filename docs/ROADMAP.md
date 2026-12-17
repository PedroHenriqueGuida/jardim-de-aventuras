# PedroOS (Godot 4) — Roadmap

| Etapa | Objetivo | Teste de saída | Estado |
|---|---|---|---|
| 0 | Protótipo: desktop, 2 apps, World com tiros | tests/test_world.gd | FEITO |
| 1 | Escala da interface, janelas que cabem na tela, registro de apps | tests/test_step1.gd + usar só com o dedo | FEITO |
| 2 | Janelas: minimizar, maximizar, redimensionar, botões na barra | tests/test_step2.gd + minimizar/maximizar/redimensionar no celular | FEITO |
| 3 | Terceiro app (calculadora) | tests/test_step3.gd (World e Desktop intactos, checados por hash) | FEITO |
| 4 | World 2.0: objetos que atravessam, camadas de colisão | tests/test_step4.gd (política, camadas, asteroides, nave livre) | FEITO |
| 4.1 | Controles de celular: direcional + FOGO, desfazer por janela e geral | tests/test_mobile.gd | FEITO |
| 5 | Undo global: apps + estragos nas janelas (empurrões, queimaduras), na ordem certa | tests/test_step5.gd | FEITO |
| 6 | Sistema: PedroFS + app Arquivos, sessão salva, temas, menu iniciar | tests/test_step6.gd | FEITO |
| 7 | Áudio: sons sintetizados, canal por app, som posicional, app Volume (mixer) | tests/test_step7.gd | FEITO |
| 7.1 | **Player de áudio**: tocar MP3, OGG e WAV do PedroFS (pedido do Pedro) | tests/test_music.gd | FEITO |
| 8 | Rede local: descoberta, ligar bordas com aceite, tiros e asteroides atravessam para outro aparelho | tests/test_net.gd + tests/net_two_a/b.gd (dois processos) | FEITO — testado em 2 aparelhos virtuais com redes isoladas (tests/net_lan.gd); falta só o teste no celular + PC |
| 9 | PedroStore: pacotes .pedroapp (manifesto + .pck), loja curada com sha256, instalação manual pelo Arquivos, permissões, SDK com app de exemplo (Tinta) | tests/test_store.gd (3 fases = reiniciar) | FEITO |
| 7.2 | Tema sonoro com a música do Pedro ("Arrebenta Porta 4"): abertura ao ligar + trechos por evento | tests/test_sound_theme.gd | FEITO (trechos aguardando aprovação do Pedro) |
| 9.1 | Ajustes: renomear arquivos, velocidade da nave, 4 trechos novos do tema sonoro; abertura testada no celular | tests/test_ajustes.gd | FEITO |
| 10.1 | App Imagens (pacote na PedroStore) | tests/test_imagens.gd + test_store_online.gd | FEITO |
| 10.2 | App Planilha (pacote): grade com fórmulas, CSV | tests/test_planilha.gd | FEITO |
| 10.3 | App Documentos (pacote): Markdown formatado, texto de .docx | tests/test_documentos.gd | FEITO |
| 10.4 | App PedroShell (pacote): terminal do PedroOS | tests/test_shell.gd | FEITO |
| 10.5 | App Breakout (pacote): o desktop é a fase, janelas e ícones são os tijolos | tests/test_breakout.gd | FEITO |
| 11 | APK Android: PedroOS instalado como app (docs/APK.md) | tests/test_android.gd + ensaio do pacote exportado | FEITO (testado no celular) |
| 11.1 | Windows: PedroOS.exe (docs/WINDOWS.md) | ensaio do pacote exportado | FEITO (testado no PC) |
| 12 | Jogos clássicos (Paciência, Campo Minado, Slide Puzzle, Quebra-cabeça, Memória) e ícones arrastáveis | tests/test_jogos.gd, tests/test_icons.gd | FEITO |
| 11.2 | Web / iPhone (docs/WEB.md) | Chrome sem tela simulando iPhone | FEITO, no ar em pedrohenriqueguida.github.io/PedroStore (falta testar no iPhone) |
| 13 | Nave: modo Missão (fases, alienígenas, chefões, arrastar em qualquer lugar) e Gerador de Imagens | tests/test_missao.gd, tests/test_gerador.gd | FEITO |
| 14 | Atualização automática (Android, Windows, Linux, 32 bits) | tests/test_update.gd | FEITO |
| 15 | Nave: placar online (Supabase), armas novas, bombas, inventário, zoom por aparelho, tamanho do placar, "Como jogar", desktop escondido | tests/test_placar.gd, test_armas.gd, test_zoom_missao.gd, test_hud_fade.gd, test_falas.gd | FEITO |
| 16 | Jogar junto: dupla pelo Wi-Fi (1.43) e pela internet (Supabase + WebRTC, 1.44–1.46) | tools/testar_sala.sh (vários processos), tests/_rtc_web.gd (Chrome) | FEITO (testado pelo Pedro no Wi-Fi e na internet) |
| 16.1 | Sala de até 8: vidas/armas/pontos de cada um, fantasminha, entrar no meio, zoom e dificuldade pelo grupo (1.49) | tests/test_sala.gd | FEITO |
| 16.2 | Grupos de fases na sala, baixar o que falta (1.50); falas e desktop escondido (1.51); reviver, combo, dar item, marcador, placar da equipe, presentes (1.52) | tests/test_grupos.gd, test_falas.gd, test_equipe.gd | FEITO |
| 17 | Linux (1.53) e versões de 32 bits para computadores sem SSE4.2 (1.54) | executável aberto em tela virtual; tests/test_update.gd | FEITO (falta testar num PC antigo de verdade) |

## Jardim de Aventuras: Grupo 4 (fases 16 a 20)

As duas ideias guardadas (Geada da Manhã e Ventania na Flor Gigante) entraram
no Grupo 4, junto com a história de invasão de insetos alienígenas que o
Pedro pediu (desenhos próprios, no clima de filme de invasão de insetos):

- **Geada da Manhã**: gelo escorregadio no chão. Chefão: Grilo-Toupeira Gigante.
- **Ventania na Flor Gigante**: a flor balança com o vento e empurra.
  Chefão: Besouro-Joia (carapaça de espelho devolve o tiro).
- **Invasão!**: cápsulas caem do céu (guerreiro, cuspidor de plasma, voador).
  Chefão: Besouro-Canhão.
- **Planeta dos Insetos**: faróis (feixe de luz da bunda) e cortadores
  (lâminas de louva-a-deus). Chefão: Cortador-Rei.
- **Toca do Cérebro**: o Cérebro dá ordens (ATAQUE!, CERCO!). Chefão:
  Cérebro-Mestre (guardas, ondas da mente, tromba que suga).

Testes: tests/grupo4_chefoes.gd, tests/grupo4_rede.gd, tests/grupo4_fotos.gd.

Sem ideias guardadas para o próximo grupo por enquanto.
