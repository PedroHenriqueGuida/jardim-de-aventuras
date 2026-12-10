# Jogar junto — a sala da Nave Espacial

Até **8 naves** na mesma missão, pelo **Wi-Fi** (mesma rede) ou pela **internet**.
Este documento explica como usar e como funciona por dentro.

## Como usar

1. Abra a **Nave** e toque em **Jogar junto**. A lista mostra:
   - **Perto de você (mesmo Wi-Fi)** — só no app (Android, Windows, Linux); o navegador não enxerga a rede local.
   - **Online (internet)** — quem está com a Nave aberta em qualquer lugar (app ou navegador).
   - **Grupo de fases** — em que grupo a sala começa (Grupo 1, Grupo 2...). Os que faltam aparecem "(baixar)".
2. **Chamar Fulano**: manda um convite. A missão começa quando o primeiro aceita; dá para chamar mais gente com a missão rolando.
3. Quem tem sala aberta aparece como **"Entrar na sala de Fulano (3/8, Grupo 2)"**: pede para entrar e o anfitrião recebe **Aceitar / Recusar** (sem resposta em 20 s, recusa sozinho).
4. Quem não tem o grupo de fases da sala vê **"Baixar e aceitar"**: o grupo vem de dentro do próprio PedroOS (instantâneo, sem internet) ou, se for um grupo novo, da PedroStore.

Na missão em grupo:

| O quê | Como |
|---|---|
| Vidas, armas, escudo, bombas, inventário e pontos | **De cada um.** O item vai para quem pegou; o abate conta para quem acertou. |
| Fantasminha | Sem vidas, a nave fica transparente: voa e atira, mas não acerta, não pega item e não leva golpe. A missão só acaba quando **todos** estão sem vida. |
| Reviver | Uma nave viva **encostada no fantasma por 3 s** traz ele de volta com 1 vida (anel verde mostra quanto falta). Na fase seguinte todos voltam com as vidas cheias. |
| Combo | Inimigo derrubado por 2+ naves: cada uma ganha bônus ("COMBO x2!"). |
| Botão **Falar** | Falas rápidas (Vamos!, Cuidado!, Socorro!, Boa!, Valeu!, Me espera!, Chefão!, Kkkkk), **Escrever...** (no PC: Enter), **Marcar um lugar** (no PC: botão do meio do mouse) e **Dar meu power-up ao mais perto**. |
| Placar | Na tela: "Você X • Equipe Y". No fim de cada fase: **placar da equipe** (pontos, abates, reviveu, combos, destaque ★). No placar online cada um entra com os seus pontos. |
| Tela | Desktop sempre escondido. Zoom Automático: com 2 naves o do aparelho; cada nave a mais abre o campo até 100% com 8. |
| Dificuldade | +25% de inimigos e +15% de vida por nave a mais; chefão +60% por nave a mais. |

## Como funciona por dentro

### Papéis
- **Anfitrião** (quem chamou): roda a missão de verdade — inimigos, tiros, colisões, pontos — e simula as naves dos convidados com os comandos deles.
- **Convidado**: pilota a própria nave na hora (sem atraso), manda posição/mira/tiro/bomba **~30×/s** e recebe uma **"foto" da missão 20×/s**, que desenha com o mesmo código do jogo (`PedroMission` em modo réplica).
- O campo do anfitrião é encaixado na tela do convidado sem distorcer (escala única, centralizado): `PedroCoop.to_guest()` / `to_host()`.

### Arquivos
| Arquivo | Papel |
|---|---|
| `scripts/core/pedro_coop.gd` | A sala: convites, entrar no meio, lista de jogadores, cores, foto por convidado, estatísticas, placar da equipe. |
| `scripts/core/pedro_net.gd` | Transporte Wi-Fi (UDP). Mensagens `coop_*` em JSON; fotos em binário comprimido (DEFLATE). |
| `scripts/core/pedro_online.gd` | Transporte internet: Supabase Realtime (WebSocket/Phoenix) + WebRTC. |
| `scripts/core/pedro_mission.gd` | Kits por nave (`kits`, `as_player`), fantasma, reviver, combo, presentes, réplica (`apply_snapshot`). |
| `scripts/core/pedro_chat.gd` | Balõezinhos e marcador "aqui!". |
| `scripts/core/pedro_groups.gd` | Grupos de fases: listar, achar fase pela id, baixar o que falta. |
| `addons/webrtc_native/` | Plugin oficial WebRTC (no navegador o WebRTC já vem pronto). |

### Kit de cada nave
O anfitrião guarda o "kit" de cada convidado em `mission.kits[id]`: arma, tempo da arma, escudo, inventário, bombas, vidas, invencibilidade e pontos. As funções de sempre (dar item, levar golpe, soltar bomba, atirar) trabalham com o kit "da vez": `as_player(id, f)` troca os campos por um instante, roda `f` e destroca. Assim o código da missão sozinha serve também para o grupo.

### A foto (anfitrião → convidado)
Parte comum (montada uma vez por foto): campo, fase (**pela id** — `lid` — e o grupo — `gk`), estado, pontos da equipe, inimigos, tiros, itens, lasers, eventos (explosões, números, falas, marcas) e a lista de naves `pl` (`[id, x, y, mira, cor, nome, fantasma, escudo, arma, reviver]`).
Por convidado: `me` (o kit dele, vidas, pontos, quanto falta para reviver), `eu` (como o anfitrião o chama) e `pl` sem a nave dele. No fim da fase vai também `eq` (placar da equipe).

### Mensagens
| Mensagem | De → para | O quê |
|---|---|---|
| `coop_inv` | anfitrião → convidado | convite (com o grupo de fases) |
| `coop_ok` / `coop_no` | convidado → anfitrião | aceitou / recusou |
| `coop_join` / `coop_go` | quem quer entrar → anfitrião / volta | pedir para entrar / deixado entrar |
| `coop_room` | anfitrião → Wi-Fi | "tenho sala aberta (n naves, grupo)" a cada 2 s |
| `coop_in` | convidado → anfitrião | posição, mira, tiro, contadores de bomba e toque |
| `coop_snap` | anfitrião → convidado | a foto (binária) |
| `coop_fala` / `coop_marca` / `coop_dar` | convidado → anfitrião | fala, marcador, dar power-up |
| `coop_end` | qualquer um | saiu / encerrou a sala |

Sem notícias por 4 s = a pessoa saiu (ou a sala acabou para o convidado).

### Internet: Supabase + WebRTC
- **Saguão**: canal `pedroos-nave` do Supabase Realtime. Cada PedroOS com a **Nave aberta** aparece (presença) com o nome do piloto, se tem WebRTC e se tem sala aberta (`sala`, `grupo`). Convites vão por broadcast com destinatário.
- **Canal particular** por dupla anfitrião↔convidado (`pedroos-dupla-A-B`): serve de **sinalização do WebRTC** (oferta, resposta, candidatos ICE; STUN do Google). Cada lado avisa "pronto" ao entrar no canal; quem oferece só oferece depois disso (senão a oferta se perde).
- **Ligou direto** (WebRTC): o jogo não passa pelo Supabase. Dois canais de dados: `ctl` (confiável) e `jogo` (sem garantia, sem ordem — fotos e comandos).
- **Não ligou** (algumas redes de operadora): o próprio canal particular vira **ponte**, mais lenta (fotos ~8/s, comandos ~12/s). No máximo **2 pela ponte por sala**; os outros saem com aviso.
- Testado: app↔app, app↔navegador e navegador↔navegador ligam direto (~0,5 s).

### Custos (Supabase, plano grátis)
Sem cartão: não cobra. Limites: 2 milhões de mensagens/mês, 200 conexões ao mesmo tempo, 100 mensagens/s. Ligação direta gasta só algumas dezenas de mensagens por partida (presença + convite + sinalização). O que gasta é a **ponte** — por isso o limite de 2. A conexão só fica aberta com a Nave aberta (ou jogando em grupo).

### Grupos de fases
Cada pacote de missões (`missoes2` = Grupo 2...) é um grupo. O convidado acha a fase pela **id**, não pelo número (os grupos instalados podem ser diferentes). Se o anfitrião passa para um grupo que ele não tem, baixa sozinho (`PedroGroups.ensure`): primeiro a cópia em `res://loja` (vem dentro do PedroOS), senão a PedroStore pela internet.

## Testes
- `tests/test_sala.gd` — sala de mentira (kits, fantasma, foto por convidado, zoom, desktop, economia da ponte).
- `tests/test_equipe.gd` — reviver, combo, dar item, marcador, placar da equipe, presentes.
- `tests/test_falas.gd` — balõezinhos e desktop escondido por padrão.
- `tests/test_grupos.gd` — grupos de fases, convite com grupo, "baixar o próximo grupo".
- `tools/testar_sala.sh <godot> [wifi|internet] [N]` — 1 anfitrião + até 3 convidados em processos separados; o último entra no meio. `SALA_GRUPO=missoes2` testa convidados sem o grupo. Pela internet usa o Supabase de verdade (`PONTE_TESTE=ws://...` se o Godot não alcança o Supabase direto).
- `tests/_rtc_web.gd` — WebRTC no navegador (exportar o Web com essa cena como principal).
