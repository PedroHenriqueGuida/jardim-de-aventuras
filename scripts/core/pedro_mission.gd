class_name PedroMission
extends RefCounted
## MISSÃO da Nave: fases com ondas de alienígenas que andam pelo desktop e um
## chefão no fim de cada fase. Quem manda é o World: ele chama update() a cada
## quadro enquanto a nave voa, pergunta hit_enemy() para os tiros do jogador e
## desenha com draw(). Os inimigos atiram, mordem janelas e esbarram em tudo
## pelo próprio World (hit_test/_apply_hit), então os apps reagem como sempre.

const LIVES := 3
const INVULN := 1.6
const SHIP_R := 11.0

## Cada onda: [tipo, quantidade, tipo, quantidade, ...]
const LEVELS := [
	{"id": "0", "theme": "pantano", "group": "Grupo 1", "name": "Canteiro de Flores", "color": Color(0.45, 1.0, 0.4), "boss": "rainha",
		"waves": [["gosma", 5], ["gosma", 4, "olhudo", 2], ["gosma", 3, "mastigador", 2, "olhudo", 2]]},
	{"id": "1", "theme": "horta", "group": "Grupo 1", "name": "Horta", "color": Color(0.55, 0.9, 0.3), "boss": "lagarta_gigante",
		"hazard": "regador",
		"waves": [["lagarta", 3, "minhoca", 2, "gosma", 2, "minhoca_terra", 2], ["lagarta", 3, "lesminha", 2, "olhudo", 2, "minhoca", 2, "minhoca_terra", 2],
			["lagarta", 3, "lesminha", 3, "mastigador", 2, "olhudo", 2, "minhoca", 3, "minhoca_terra", 3]]},
	{"id": "2", "theme": "lago", "group": "Grupo 1", "name": "Laguinho", "color": Color(0.45, 0.85, 1.0), "boss": "sapo_guloso",
		"waves": [["mosquito", 4, "caramujo", 2, "minhoca", 2], ["mosquito", 4, "sapo", 1, "caramujo", 2, "lagarta", 2, "minhoca", 2],
			["mosquito", 5, "sapo", 2, "caramujo", 3, "olhudo", 2, "minhoca", 3]]},
	{"id": "3", "theme": "arvore", "group": "Grupo 1", "name": "Árvore Velha", "color": Color(1.0, 0.7, 0.3), "boss": "aranha_tecela",
		"hazard": "teia",
		"waves": [["aranha", 3, "centopeia", 2, "gosma", 3, "minhoca", 2], ["aranha", 3, "mastigador", 2, "centopeia", 2, "mosquito", 2, "minhoca", 2],
			["aranha", 4, "mastigador", 3, "centopeia", 3, "olhudo", 2, "minhoca", 3]]},
	{"id": "4", "theme": "ninho", "group": "Grupo 1", "name": "Ninho no Alto", "color": Color(0.55, 0.8, 1.0), "boss": "gaviao",
		"hazard": "vento",
		"waves": [["passarinho", 3, "tatuzinho", 2, "olhudo", 2, "minhoca", 2], ["passarinho", 3, "tatuzinho", 3, "mosquito", 3, "aranha", 2, "minhoca", 2],
			["passarinho", 4, "tatuzinho", 3, "mastigador", 2, "olhudo", 3, "sapo", 1, "minhoca", 3]]},
	# Grupo 2
	{"id": "5", "theme": "noite", "group": "Grupo 2", "name": "Noite no Jardim", "color": Color(0.65, 0.72, 1.0), "boss": "morcego",
		"hazard": "escuro",
		"waves": [["mariposa", 3, "grilo", 3, "gosma", 2, "minhoca", 2], ["mariposa", 4, "grilo", 3, "olhudo", 2, "mosquito", 2, "minhoca", 2],
			["mariposa", 5, "grilo", 4, "mastigador", 2, "olhudo", 2, "minhoca", 3]]},
	{"id": "6", "theme": "chuva", "group": "Grupo 2", "name": "Dia de Chuva", "color": Color(0.6, 0.8, 0.95), "boss": "lesmao",
		"hazard": "raio",
		"waves": [["mede_palmo", 3, "caramujo", 2, "mosquito", 3, "minhoca", 2], ["mede_palmo", 3, "lesminha", 2, "olhudo", 2, "mosquito", 3, "minhoca", 2],
			["mede_palmo", 4, "caramujo", 2, "lesminha", 2, "mastigador", 2, "olhudo", 2, "minhoca", 3]]},
	{"id": "7", "theme": "colmeia", "group": "Grupo 2", "name": "Colmeia e Vespeiro", "color": Color(1.0, 0.8, 0.25), "boss": "vespa_rainha",
		"hazard": "mel",
		"waves": [["vespinha", 3, "rola_mel", 3, "gosma", 2, "minhoca", 2], ["vespinha", 6, "rola_mel", 3, "olhudo", 2, "minhoca", 2],
			["vespinha", 6, "rola_mel", 4, "olhudo", 3, "mastigador", 2, "minhoca", 3]]},
	{"id": "8", "theme": "formigueiro", "group": "Grupo 2", "name": "Formigueiro por Dentro", "color": Color(0.95, 0.6, 0.35), "boss": "besouro_rino",
		"hazard": "desmorona",
		"waves": [["formiga_soldado", 2, "gosma", 4, "formiga_alada", 3, "larvinha", 2], ["formiga_soldado", 3, "gosma", 3, "formiga_alada", 4, "mastigador", 2, "larvinha", 2],
			["formiga_soldado", 4, "gosma", 3, "formiga_alada", 5, "mastigador", 2, "larvinha", 3]]},
	{"id": "9", "theme": "tunel", "group": "Grupo 2", "name": "Labirinto Subterrâneo", "color": Color(0.8, 0.65, 0.5), "boss": "toupeira",
		"hazard": "paredes",
		"waves": [["larvinha", 3, "morceguinho", 3, "minhoca_terra", 2, "gosma", 2], ["larvinha", 3, "morceguinho", 4, "mariposa", 2, "minhoca_terra", 2, "formiga_soldado", 2],
			["larvinha", 4, "morceguinho", 4, "mariposa", 3, "minhoca_terra", 3, "formiga_soldado", 2, "mastigador", 2]]},
	# Grupo 3
	{"id": "10", "theme": "cozinha", "group": "Grupo 3", "name": "Cozinha da Casa", "color": Color(1.0, 0.85, 0.55), "boss": "baratao",
		"hazard": "chinelo",
		"waves": [["barata", 3, "mosca_fruta", 5, "formiga_acucar", 4], ["barata", 4, "mosca_fruta", 6, "formiga_acucar", 4, "mosquito", 2],
			["barata", 5, "mosca_fruta", 7, "formiga_acucar", 5, "olhudo", 2]]},
	{"id": "11", "theme": "lago_noite", "group": "Grupo 3", "name": "Lago à Noite", "color": Color(0.55, 0.75, 1.0), "boss": "barata_dagua",
		"hazard": "peixe",
		"waves": [["pernilongo", 4, "patinador", 3, "libelula_noite", 2], ["pernilongo", 5, "patinador", 3, "libelula_noite", 3, "mariposa", 2],
			["pernilongo", 6, "patinador", 4, "libelula_noite", 3, "mariposa", 2, "caramujo", 2]]},
	{"id": "12", "theme": "outono", "group": "Grupo 3", "name": "Outono e Folhas", "color": Color(1.0, 0.6, 0.25), "boss": "louva_deus",
		"hazard": "folhas",
		"waves": [["bicho_folha", 3, "percevejo", 3, "taturana", 2], ["bicho_folha", 4, "percevejo", 4, "taturana", 3, "centopeia", 2],
			["bicho_folha", 4, "percevejo", 5, "taturana", 3, "centopeia", 2, "mede_palmo", 2]]},
	{"id": "13", "theme": "teia", "group": "Grupo 3", "name": "Teia Gigante", "color": Color(0.85, 0.88, 1.0), "boss": "aranha_rainha",
		"hazard": "fios",
		"waves": [["aranhinha", 3, "opiliao", 3, "mosca_presa", 3], ["aranhinha", 4, "opiliao", 3, "mosca_presa", 3, "mariposa", 2],
			["aranhinha", 5, "opiliao", 4, "mosca_presa", 3, "mariposa", 2, "centopeia", 2]]},
	{"id": "14", "theme": "piquenique", "group": "Grupo 3", "name": "Piquenique no Parque", "color": Color(1.0, 0.45, 0.45), "boss": "general_formigao",
		"hazard": "marcha",
		"waves": [["mosca_varejeira", 3, "borboleta", 3, "formigao", 2], ["mosca_varejeira", 4, "borboleta", 3, "formigao", 3, "vespinha", 3],
			["mosca_varejeira", 4, "borboleta", 4, "formigao", 3, "vespinha", 3, "formiga_soldado", 2]]},
	# Grupo 4
	{"id": "15", "theme": "geada", "group": "Grupo 4", "name": "Geada da Manhã", "color": Color(0.75, 0.9, 1.0), "boss": "grilo_toupeira",
		"hazard": "gelo",
		"waves": [["pulga_neve", 4, "mariposa_inverno", 3, "besouro_gelo", 1], ["pulga_neve", 4, "mariposa_inverno", 4, "besouro_gelo", 2, "tatuzinho", 2],
			["pulga_neve", 5, "mariposa_inverno", 4, "besouro_gelo", 2, "mariposa", 2, "grilo", 2],
			["pulga_neve", 6, "mariposa_inverno", 5, "besouro_gelo", 3, "tatuzinho", 2, "grilo", 2]]},
	{"id": "16", "theme": "flor_gigante", "group": "Grupo 4", "name": "Ventania na Flor Gigante", "color": Color(1.0, 0.6, 0.8), "boss": "besouro_joia",
		"hazard": "balanco",
		"waves": [["tripes", 6, "vespa_joia", 2, "besouro_polen", 2], ["tripes", 6, "vespa_joia", 3, "besouro_polen", 3, "borboleta", 2],
			["tripes", 7, "vespa_joia", 3, "besouro_polen", 3, "vespinha", 3],
			["tripes", 8, "vespa_joia", 4, "besouro_polen", 4, "borboleta", 2, "vespinha", 2]]},
	{"id": "17", "theme": "invasao", "group": "Grupo 4", "name": "Invasão!", "color": Color(1.0, 0.45, 0.3), "boss": "alien_tanque",
		"hazard": "meteoro",
		"waves": [["alien_guerreiro", 3, "alien_voador", 2, "alien_plasma", 1], ["alien_guerreiro", 4, "alien_voador", 3, "alien_plasma", 2],
			["alien_guerreiro", 5, "alien_voador", 3, "alien_plasma", 3],
			["alien_guerreiro", 6, "alien_voador", 4, "alien_plasma", 3]]},
	{"id": "18", "theme": "planeta", "group": "Grupo 4", "name": "Planeta dos Insetos", "color": Color(0.7, 0.5, 1.0), "boss": "cortador_rei",
		"hazard": "feixe",
		"waves": [["alien_farol", 2, "alien_cortador", 2, "alien_guerreiro", 3], ["alien_farol", 3, "alien_cortador", 2, "alien_guerreiro", 3, "alien_voador", 2],
			["alien_farol", 3, "alien_cortador", 3, "alien_guerreiro", 4, "alien_plasma", 2],
			["alien_farol", 4, "alien_cortador", 3, "alien_guerreiro", 4, "alien_voador", 3]]},
	{"id": "19", "theme": "toca_cerebro", "group": "Grupo 4", "name": "Toca do Cérebro", "color": Color(1.0, 0.55, 0.75), "boss": "cerebro",
		"hazard": "ordens",
		"waves": [["alien_guerreiro", 4, "ovo_alien", 3, "alien_farol", 1, "alien_guarda", 1], ["alien_guerreiro", 4, "ovo_alien", 3, "alien_cortador", 2, "alien_farol", 2],
			["alien_guerreiro", 5, "ovo_alien", 3, "alien_cortador", 2, "alien_farol", 2, "alien_plasma", 2],
			["alien_guerreiro", 6, "ovo_alien", 4, "alien_cortador", 3, "alien_farol", 2, "alien_guarda", 2]]},
]

const TYPES := {
	"gosma": {"hp": 2, "r": 20.0, "speed": 70.0, "score": 10, "shoot": 0.0},
	"olhudo": {"hp": 3, "r": 21.0, "speed": 55.0, "score": 20, "shoot": 2.4},
	"disquinho": {"hp": 2, "r": 15.0, "speed": 170.0, "score": 15, "shoot": 1.7},
	"polvo": {"hp": 5, "r": 20.0, "speed": 60.0, "score": 30, "shoot": 3.0, "big": true},
	"cristal": {"hp": 3, "r": 16.0, "speed": 95.0, "score": 25, "shoot": 0.0},
	"lasca": {"hp": 1, "r": 9.0, "speed": 160.0, "score": 5, "shoot": 0.0},
	"mastigador": {"hp": 4, "r": 21.0, "speed": 115.0, "score": 25, "shoot": 0.0, "big": true},
}

const BOSSES := {
	"rainha": {"name": "Rainha Formiga", "hp": 45, "r": 56.0, "score": 500},
	"olho": {"name": "Olho Supremo", "hp": 55, "r": 44.0, "score": 600},
	"nave_mae": {"name": "Nave-Mãe", "hp": 65, "r": 54.0, "score": 700},
	"kraken": {"name": "Kraken Cósmico", "hp": 75, "r": 50.0, "score": 800},
	"imperador": {"name": "Imperador Cristal", "hp": 90, "r": 48.0, "score": 1000},
}

const MAX_ENEMIES := 14

## Jardim de Aventuras: bichos que não voam (formiga, besouro) andam só no chão,
## a parte de baixo da tela. Lá em cima do chão é "longe": ficam menores; lá
## embaixo é "perto": ficam maiores (um pouco de perspectiva).
const GROUND := ["gosma", "mastigador", "lagarta", "lesminha", "minhoca", "minhoca_terra", "caramujo", "sapo", "centopeia", "tatuzinho", "grilo", "mede_palmo", "rola_mel", "formiga_soldado", "larvinha",
	"barata", "formiga_acucar", "ooteca", "patinador", "bicho_folha", "taturana", "opiliao", "formiguinha", "formigao",
	"pulga_neve", "besouro_gelo", "alien_guerreiro", "alien_plasma", "ovo_alien"]

## PROFUNDIDADE (eixo Z) dos bichos que voam: e.z de -1 (longe, atrás do plano
## do jogador) a +1 (perto, na frente da tela). Só no plano (|z| < Z_HIT) eles
## levam tiro, encostam em você e atiram. Longe: menores e mais escuros, atrás
## dos tiros. Perto: maiores e meio transparentes, por cima de tudo.
const Z_HIT := 0.3
const Z_SCALE := 0.5   ## tamanho = 1 + z * Z_SCALE (para longe)
const Z_SCALE_NEAR := 0.85   ## para perto cresce mais (rasante bem grande)


static func z_scale(z: float) -> float:
	return 1.0 + z * (Z_SCALE_NEAR if z > 0.0 else Z_SCALE)
const GROUND_TOP := 0.45       ## o chão começa nesta altura da área (0 = topo, 1 = base): do meio para baixo
const LOW_TYPES := ["gosma"]   ## quem pode ser "rasteiro" (formigas; depois minhocas)
const LOW_SHARE := 0.4         ## parte deles que fica sempre na base da tela
const LOW_BAND := 0.6         ## rasteiros andam do fim do chão até 60% dele para baixo
const GROUND_FAR := 0.8        ## tamanho no fundo do chão
const GROUND_NEAR := 1.35      ## tamanho na frente

## POWER-UPS: caem de inimigos grandes ("big"), dos chefões e de um ícone que
## leva muitos tiros seguidos (girando sem parar), com tempo mínimo entre eles.
## `from` = a partir de qual fase (índice em levels()) o power-up começa a cair:
## a cada fase do Grupo 1 chega arma nova (e ela cai logo no começo da fase).
const POWERS := {
	"triplo": {"name": "Tiro triplo", "color": Color(0.45, 1.0, 0.5), "dur": 12.0, "letter": "3", "weight": 25, "from": 0},
	"rapido": {"name": "Tiro rápido", "color": Color(0.45, 0.8, 1.0), "dur": 12.0, "letter": "R", "weight": 22, "from": 0},
	"escudo": {"name": "Escudo", "color": Color(0.65, 0.75, 1.0), "dur": 0.0, "letter": "E", "weight": 12, "from": 0},
	"vida": {"name": "+1 vida", "color": Color(1.0, 0.35, 0.55), "dur": 0.0, "letter": "+", "weight": 5, "from": 0},
	"laser": {"name": "Laser", "color": Color(1.0, 0.35, 0.55), "dur": 10.0, "letter": "L", "weight": 18, "from": 1},
	"bomba": {"name": "Bomba", "color": Color(1.0, 0.45, 0.2), "dur": 0.0, "letter": "B", "weight": 14, "from": 0},
	"espalhado": {"name": "Espalhado", "color": Color(0.75, 1.0, 0.35), "dur": 12.0, "letter": "W", "weight": 16, "from": 1},
	"teleguiado": {"name": "Teleguiado", "color": Color(1.0, 0.85, 0.3), "dur": 12.0, "letter": "T", "weight": 18, "from": 2},
	"ricochete": {"name": "Ricochete", "color": Color(0.35, 1.0, 0.85), "dur": 12.0, "letter": "Q", "weight": 16, "from": 2},
	"feixe": {"name": "Raio de energia", "color": Color(0.6, 0.55, 1.0), "dur": 8.0, "letter": "F", "weight": 13, "from": 3},
	"relampago": {"name": "Relâmpago", "color": Color(0.8, 0.92, 1.0), "dur": 10.0, "letter": "Z", "weight": 14, "from": 3},
	"ajudantes": {"name": "Ajudantes", "color": Color(1.0, 0.65, 0.3), "dur": 15.0, "letter": "A", "weight": 14, "from": 4},
	"fragmentacao": {"name": "Fragmentação", "color": Color(1.0, 0.5, 0.25), "dur": 12.0, "letter": "X", "weight": 14, "from": 4},
	"robos": {"name": "Robôs", "color": Color(0.24, 0.86, 0.52), "dur": 15.0, "letter": "D", "weight": 14, "from": 3},
	"canhao": {"name": "Canhão", "color": Color(1.0, 0.5, 0.85), "dur": 15.0, "letter": "C", "weight": 13, "from": 1},
	"refletor": {"name": "Escudo refletor", "color": Color(1.0, 0.9, 0.4), "dur": 5.0, "letter": "V", "weight": 12, "from": 2},
	"guiado": {"name": "Ajudante guiado", "color": Color(0.45, 0.72, 1.0), "dur": 15.0, "letter": "G", "weight": 13, "from": 2},
}
const MAX_BOMBS := 5
const BOMB_GAP := 0.5        ## intervalo mínimo entre duas bombas (s)
const BOMB_SPACING := 70.0   ## distância entre as bombinhas no canto
const START_BOMBS := 2   ## toda fase começa com pelo menos 2 (perder vida não devolve)
const BOMB_RADIUS := 290.0
const BEAM_TICK := 0.1          ## raio de energia: 10 danos por segundo em quem estiver na linha
const BEAM_LEN := 1400.0
const BIG_DROP := 0.4             ## chance de um inimigo grande soltar power-up
const ICON_DROP_HITS := 6         ## tiros no mesmo ícone (ele girando sem parar)...
const ICON_DROP_WINDOW := 3.0     ## ...dentro deste tempo (s)
const ICON_DROP_COOLDOWN := 25.0  ## e no mínimo este tempo entre power-ups de ícone
const PICKUP_LIFE := 10.0
## Itens de pontos das fases normais (na fase bônus quem cai são os doces).
const LOOT := {
	"nota": {"value": 1, "color": Color(0.45, 0.92, 0.5)},
	"moeda": {"value": 10, "color": Color(1.0, 0.82, 0.25)},
	"gema": {"value": 50, "color": Color(0.35, 1.0, 0.55)},
	"chip": {"value": 100, "color": Color(0.3, 0.85, 1.0)},
}
const LOOT_LIFE := 7.0
const MAX_LOOT := 60              ## itens soltos ao mesmo tempo, no máximo
const SMALL_LOOT := 0.25          ## chance de um inimigo pequeno soltar 1 moeda
const NOTE_DROP := 0.8            ## chance de qualquer inimigo soltar um dinheirinho (+1)
## Sem o desktop (escondido, ou em grupo) não tem ícone nem janela para dar
## power-up e dinheiro: os inimigos soltam mais, a cada STREAK_DROP abates cai
## um power-up para quem fez o último, e cada onda vencida manda um presente.
const NO_DESK_DROP := 1.75        ## × chance de inimigo grande soltar power-up
const NO_DESK_LOOT := 1.8         ## × chance de inimigo pequeno soltar moeda
const STREAK_DROP := 10           ## abates (da equipe) por power-up extra
const MAX_POPUPS := 24            ## números de pontos subindo ao mesmo tempo
const ICON_LOOT_COOLDOWN := 6.0   ## ícone girando muito: itens no máximo a cada 6 s
## AJUDA contra chefão resistente (e para quem perdeu a arma):
## - o chefão solta uma arma forte a cada 25% da vida que perde (e bomba em 50% e 25%);
## - muito tempo só com o tiro simples: o próximo bicho morto solta uma arma forte.
const STRONG_POWERS := ["ajudantes", "feixe", "robos", "guiado", "relampago", "canhao", "teleguiado", "laser"]
const HELP_AFTER := 18.0          ## s só com o tiro simples nas ondas
const HELP_AFTER_BOSS := 9.0      ## ... e no chefão
const WINDOW_LOOT_HITS := 8       ## tiros na mesma janela...
const WINDOW_LOOT_WINDOW := 3.0   ## ...dentro deste tempo soltam itens
const WINDOW_LOOT_COOLDOWN := 8.0
const MAX_LIVES := 5

## Pacotes de missões (apps da PedroStore com `static func mission_pack()`):
## trazem fases, inimigos, chefões e cenários novos.
static var _packs: Array = []
static var _packs_key := ""

var world            ## PedroWorld
var game             ## ShipGame (a janela de onde a nave saiu)
var level := 0
var wave := 0
## intro, wave, pause, boss, boss_dying, won, over
var state := "intro"
var lives := LIVES
var score := 0
var invuln := 0.0
var enemies: Array = []
var shots: Array = []     # tiros dos alienígenas
var lasers: Array = []    # raios do Olho Supremo
var pickups: Array = []   # power-ups e doces soltos {kind, pos, vel, t, life, value}
var weapon := ""          # power-up de tiro ativo ("" = normal)
var _plain_t := 0.0       # há quanto tempo está só com o tiro simples (AJUDA)
var weapon_t := 0.0
var shield := false
## Inventário: power-ups guardados que entram quando o atual acaba
## (armas na ordem em que foram pegas; escudos reservas viram escudo quando ele quebra).
var inventory: Array = []
## Tempo que falta de cada arma guardada (0 = cheia). Anda junto com o inventário:
## a arma que o jogador troca volta pausada e continua de onde parou.
var inv_t: Array = []
## O jogador tocou na arma ativa: fica no tiro normal e guarda todas (as novas
## que pegar também vão para o inventário) até escolher uma.
var hold_normal := false
var _sel_ms := -10000      ## quando a arma foi escolhida (animação do "pulinho", só visual)
var bombs := 0             ## bombinhas guardadas (toque nelas no canto de baixo)
var bomb_fx: Array = []    ## ondas de bomba explodindo
var _last_bomb := -99.0
## Placar maior quando a missão usa um zoom menor que o do sistema (ex.: sistema
## 125%, missão 100% → placar 1,25×). Nave e inimigos ficam no zoom da missão.
var hud_scale := 1.0
## Jogo em dupla: anfitrião simula também a nave do parceiro (coop.partner);
## convidado roda em modo réplica (só desenha a "foto" que chega).
var replica := false


## Grupo (sala de até 8): cada nave tem tudo seu — arma, escudo, inventário,
## bombas, vidas, invencibilidade e pontos. O anfitrião guarda o "kit" de cada
## convidado aqui; as funções de sempre trabalham com o kit "da vez" trocando
## os campos por um instante (as_player). Sem vidas = fantasminha: voa e
## atira, mas não acerta, não pega item e não leva golpe, até a fase seguinte.
const KIT_KEYS := ["weapon", "weapon_t", "shield", "inventory", "inv_t", "hold_normal", "helper_off", "reflect_t", "bombs", "_last_bomb", "lives", "invuln", "my_score"]
var kits := {}            ## id do convidado -> kit
var my_score := 0         ## em grupo: os MEUS pontos (score = os da equipe na fase)
var shooter := ""         ## quem disparou o tiro sendo testado ("" = eu)
var _swapped := ""        ## kit de quem está nos campos agora ("" = o meu)


func new_kit() -> Dictionary:
	return {"weapon": "", "weapon_t": 0.0, "shield": false, "inventory": [], "inv_t": [], "hold_normal": false, "helper_off": GUIDED_START, "reflect_t": 0.0, "bombs": START_BOMBS,
		"_last_bomb": -99.0, "lives": LIVES, "invuln": INVULN, "my_score": 0}


func add_player(id: String) -> void:
	if not kits.has(id):
		kits[id] = new_kit()


func remove_player(id: String) -> void:
	if _swapped == id:
		return
	kits.erase(id)


func _swap_kit(id: String) -> void:
	add_player(id)
	var kit: Dictionary = kits[id]
	for k in KIT_KEYS:
		var mine = get(k)
		set(k, kit[k])
		kit[k] = mine


## Roda `f` com o kit do jogador `id` no lugar do meu.
func as_player(id: String, f: Callable):
	if id == "" or id == _swapped:
		return f.call()
	var back := _swapped
	if back != "":
		_swap_kit(back)   # (não acontece no jogo; por segurança, desfaz antes)
	_swap_kit(id)
	_swapped = id
	var r = f.call()
	_swap_kit(id)
	_swapped = ""
	if back != "":
		_swap_kit(back)
		_swapped = back
	return r


## Em grupo? (anfitrião ou convidado numa sala)
func group_mode() -> bool:
	return world != null and world.coop != null and world.coop.active()


## Quantas naves na sala (1 = sozinho).
func group_n() -> int:
	return world.coop.player_count() if group_mode() else 1


## Vidas de alguém, olhando o kit certo (vale com ou sem troca no meio).
func _lives_of(id: String) -> int:
	if id == _swapped:
		return lives
	if id == "":
		return int(kits[_swapped].lives)
	return int(kits.get(id, {}).get("lives", 0))


## Naves vivas (não fantasmas) do grupo inteiro, eu incluído.
func alive_count() -> int:
	var n := 1 if _lives_of("") > 0 else 0
	if world and world.coop and world.coop.is_host():
		for id in world.coop.players:
			if _lives_of(id) > 0:
				n += 1
	return n


## Anfitrião: [[id, posição]] das naves dos convidados que estão vivas.
func partner_ships() -> Array:
	var out: Array = []
	var co = world.coop if world else null
	if co == null or not co.is_host():
		return out
	for id in co.players:
		var pos: Vector2 = co.players[id].pos
		if pos != Vector2.INF and _lives_of(id) > 0:
			out.append([id, pos])
	return out


## Quem está na posição `p` ("" = eu / ninguém).
func _player_at(p: Vector2) -> String:
	for ps in partner_ships():
		if p.distance_squared_to(ps[1]) < 1.0:
			return ps[0]
	return ""


## O que passa para a próxima fase do equipamento "da vez".
func _kit_carry() -> Dictionary:
	var inv: Array = inventory.duplicate()
	if weapon != "":
		inv.push_front(weapon)
	if shield:
		inv.append("escudo")
	return {"inventario": inv, "bombas": bombs, "meus": my_score, "vidas": lives}


func _apply_kit_carry(c: Dictionary) -> void:
	if c.get("arma", "") != "":
		_give(c.arma)
		weapon_t = 18.0
	for k in c.get("inventario", []):   # o inventário passa de uma fase para outra
		_give(str(k))
	bombs = mini(maxi(int(c.get("bombas", 0)), START_BOMBS), MAX_BOMBS)
	if c.has("vidas"):   # vidas extras passam de fase (quem tem menos volta para 3)
		lives = clampi(maxi(lives, int(c.vidas)), 1, MAX_LIVES)


## A nave viva mais perto de `p` (a minha ou a de um convidado). Se todas são
## fantasmas, devolve a minha (aí a missão já acabou).
func _near_ship(p: Vector2, ship: Vector2) -> Vector2:
	var best := ship
	var bd := p.distance_squared_to(ship) if lives > 0 or not group_mode() else INF
	for ps in partner_ships():
		var d: float = p.distance_squared_to(ps[1])
		if d < bd:
			bd = d
			best = ps[1]
	return best


## Servidor da sala ("Só servidor"): este aparelho não tem inseto. Fica como
## um fantasma que não conta para nada: os bichos não miram nele, não pega
## item, não é revivido e a fase acaba quando todos os jogadores perderem.
var spectator := false

## Eu sou fantasma agora? (grupo, sem vidas)
func is_ghost() -> bool:
	return group_mode() and lives <= 0
var bolts: Array = []      ## relâmpagos desenhados por um instante
var beam_seen := -99.0     ## último quadro em que o raio de energia estava ligado
var _beam_frame_n := -99   ## número do quadro em que o raio foi ligado por último
var beam_from := Vector2.ZERO
var beam_dir := Vector2.UP
var _beam_tick := 0.0
var _beam_win := 0.0
const MAX_INVENTORY := 6
var sweets := 0           # doces pegos (fase bônus)
var loot_got := 0         # itens de pontos pegos na fase
var popups: Array = []    # números "+50" que sobem inteiros ao pegar um item
var _last_icon_loot := -99.0
var _win_hits := {}       # janela -> [tiros seguidos, último tempo]
var _last_window_loot := -99.0
var carry := {}           # prêmio que passa para a próxima fase
var run_total := 0        # pontos das fases já vencidas nesta partida (vai pro placar)
var reported := false     # a partida já foi enviada ao placar
var all: Array = []       # todas as fases (as de fábrica + dos pacotes)
var cur: Dictionary = {}  # a fase atual
var types := {}           # inimigos (de fábrica + dos pacotes)
var bosses := {}
var type_pack := {}       # tipo -> pacote que sabe desenhar/mover
var _icon_hits := {}
var _last_icon_drop := -999.0
var _bonus_spawn := 0.0
var boss: Dictionary = {}
var hazard: Dictionary = {}   ## perigo do cenário (regador, sapo...): estado, ver GardenBugs
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var timer := 0.0
var time := 0.0
var end_t := 0.0          # quando ganhou/perdeu (o toque só vale um tempinho depois)
var rng := RandomNumberGenerator.new()


# ================================================================ ciclo

func start(p_world, p_game, p_level: int, seed := -1, p_carry := {}) -> void:
	world = p_world
	game = p_game
	all = levels()
	level = clampi(p_level, 0, all.size() - 1)
	cur = all[level]
	types = TYPES.duplicate()
	types.merge(GardenBugs.TYPES)   # bichos das fases novas do jardim
	types.merge(GardenBugs3.TYPES)  # ... e do Grupo 3
	types.merge(GardenBugs4.TYPES)  # ... e do Grupo 4
	bosses = BOSSES.duplicate()
	bosses.merge(GardenBugs.BOSSES)
	bosses.merge(GardenBugs3.BOSSES)
	bosses.merge(GardenBugs4.BOSSES)
	_scale_sizes()
	hazard = {}
	type_pack.clear()
	for pk in packs():
		for t in pk.enemy_types():
			types[t] = pk.enemy_types()[t]
			type_pack[t] = pk
		for b in pk.bosses():
			bosses[b] = pk.bosses()[b]
			type_pack[b] = pk
		if pk.has_method("pickup_kinds"):   # coletáveis que o pacote desenha ("@peca")
			for k in pk.pickup_kinds():
				type_pack["@" + str(k)] = pk
	if seed >= 0:
		rng.seed = seed
	else:
		rng.randomize()
	wave = 0
	lives = LIVES
	spectator = p_world != null and p_world.coop != null and p_world.coop.is_host() and p_world.coop.server_only
	score = 0
	invuln = 0.0
	enemies.clear()
	shots.clear()
	lasers.clear()
	pickups.clear()
	weapon = ""
	weapon_t = 0.0
	shield = false
	inventory.clear()
	inv_t.clear()
	hold_normal = false
	bombs = 0
	_streak = 0
	revive.clear()
	for id in kits:   # fase nova: todo mundo volta com as vidas cheias
		var nk := new_kit()
		nk.my_score = kits[id].my_score
		kits[id] = nk
	bomb_fx.clear()
	bolts.clear()
	beam_seen = -99.0
	_beam_frame_n = -99
	sweets = 0
	loot_got = 0
	popups.clear()
	_last_icon_loot = -99.0
	_last_window_loot = -99.0
	_win_hits.clear()
	_icon_hits.clear()
	boss = {}
	state = "intro"
	timer = 2.0
	carry = {}
	run_total = int(p_carry.get("total", 0))
	reported = false
	if p_carry.get("vida_extra", 0) > 0:
		lives = mini(lives + int(p_carry.vida_extra), MAX_LIVES)
	_apply_kit_carry(p_carry)
	my_score = int(p_carry.get("meus", 0))
	var others: Dictionary = p_carry.get("jogadores", {})
	for id in others:   # grupo: o equipamento e os pontos de cada um passam
		var pc: Dictionary = others[id]
		if p_carry.get("arma", "") != "":
			pc["arma"] = p_carry.arma   # prêmio do bônus: para todas as naves
		add_player(id)
		kits[id].my_score = int(pc.get("meus", 0))
		if p_carry.get("vida_extra", 0) > 0:
			kits[id].lives = mini(LIVES + int(p_carry.vida_extra), MAX_LIVES)
		as_player(id, _apply_kit_carry.bind(pc))
	if world.get("coop") and world.coop.is_host():   # sala: todos que estão nela
		for id in world.coop.players:
			add_player(id)
	_banner(cur.get("titulo", "Fase %d" % (level + 1)), cur.name, 2.2)
	if world.get("sprites"):
		world.sprites.bake_all(self)
	if world.has_method("warmup"):   # prepara tudo antes de jogar (sem picotar)
		world.warmup(self)
	_bus_play("voar", Vector2.INF, 0.6)


## Tamanho dos bichos no jardim (o raio de cada tipo vezes isto): perto do
## inseto do jogador eles ficavam pequenos demais, e os rasteiros sumiam na grama.
const ENEMY_SCALE := 1.3
const BOSS_SCALE := 1.15
## Quem é bem maior que um inseto (por cima do ENEMY_SCALE).
const SIZE_EXTRA := {"passarinho": 1.3, "gaviao": 1.2, "sapo": 1.1, "sapo_guloso": 1.05}


func _scale_sizes() -> void:
	for t in types:
		var d: Dictionary = types[t].duplicate()
		d.r = float(d.r) * ENEMY_SCALE * float(SIZE_EXTRA.get(t, 1.0))
		types[t] = d
	for b in bosses:
		var d: Dictionary = bosses[b].duplicate()
		d.r = float(d.r) * BOSS_SCALE * float(SIZE_EXTRA.get(b, 1.0))
		bosses[b] = d


static func unlocked() -> int:
	if test_mode():
		return levels().size()   # modo de teste secreto: todas as fases abertas
	return clampi(int(PedroSettings.get_value("nave", "missao_liberada", 1)), 1, levels().size())


## Modo de teste secreto (do Pedro): abre todas as fases sem mexer no progresso
## guardado. Liga tocando 7 vezes no título da Nave e digitando o código; o
## código não fica no programa, só o resumo SHA-256 dele.
const TEST_CODE_SHA := "4ef075dc180193597174b5d86cfc8f8a95aa17539a475372e3685d5b043e6698"


## Segundo código secreto (mesma janelinha): mostra o final do jogo. Também
## só fica guardado o resumo SHA-256 (sem espaços e em minúsculas).
const ENDING_CODE_SHA := "c88e32aa0b00bb44341be5c5bb02b546a980f5a7ee63ce6be7f97600f7af1b8a"


static func is_ending_code(code: String) -> bool:
	return code.strip_edges().to_lower().replace(" ", "").sha256_text() == ENDING_CODE_SHA


static func test_mode() -> bool:
	return bool(PedroSettings.get_value("nave", "modo_teste", false))


## Confere o código; certo, liga/desliga o modo de teste. Devolve se acertou.
static func toggle_test_mode(code: String) -> bool:
	if code.strip_edges().to_lower().sha256_text() != TEST_CODE_SHA:
		return false
	PedroSettings.set_value("nave", "modo_teste", not test_mode())
	return true


## Recorde de uma fase (pela id da fase; as de fábrica são "0".."4").
static func record(i: int) -> int:
	var all_lv := levels()
	var id: String = all_lv[i].get("id", str(i)) if i < all_lv.size() else str(i)
	return int(PedroSettings.get_value("nave", "recorde_%s" % id, 0))


## Dica de desenho de um tipo de pacote: {"rotate": "spin"/"dir", "looks": bool}.
func sprite_hint(type: String) -> Dictionary:
	if type_pack.has(type) and type_pack[type].has_method("sprite_hint"):
		return type_pack[type].sprite_hint(type)
	return {}


## Pacotes de missões instalados (cada um uma vez), na ordem que pedem.
static func packs() -> Array:
	return []   # Jardim de Aventuras: os grupos de fases da Nave (espaço) não entram
	var found := []
	var key := ""
	for app in AppRegistry.all():
		if app is Script and app.get_script_method_list().any(func(m): return m.name == "mission_pack"):
			found.append(app)
			key += str(app.get_instance_id()) + ","
	if key != _packs_key:
		_packs_key = key
		_packs = []
		for app in found:
			_packs.append(app.mission_pack())
		_packs.sort_custom(func(a, b): return int(a.pack_info().get("ordem", 10)) < int(b.pack_info().get("ordem", 10)))
	return _packs


## Pacotes de missões que existem na PedroStore (catálogo da loja que vem no
## PedroOS): [{id, nome, group, instalado}]. Serve para o menu mostrar também
## os grupos que ainda não foram instalados.
static func known_packs() -> Array:
	return []   # Jardim: sem os pacotes de missões da Nave
	var out := []
	var f := FileAccess.open("res://loja/index.json", FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text()) if f else null
	if typeof(data) == TYPE_DICTIONARY:
		for a in data.get("apps", []):
			var id: String = a.get("id", "")
			if id.begins_with("missoes"):
				if PedroEdition.play() and not FileAccess.file_exists("res://loja/" + str(a.get("pacote", ""))):
					continue   # a Play só conhece os grupos que vieram no app
				var nome: String = a.get("nome", id)
				out.append({"id": id, "nome": nome, "group": nome.replace("Missões: ", ""),
					"instalado": AppRegistry.find(id) != null})
	return out


## Todas as fases: as 5 de fábrica e depois as dos pacotes.
static func levels() -> Array:
	var out: Array = LEVELS.duplicate()
	for pk in packs():
		for lv in pk.levels():
			var d: Dictionary = lv.duplicate()
			d.pack = pk
			out.append(d)
	return out


func ship_alive() -> bool:
	return state != "over"


## Pontos da partida inteira: fases já vencidas + a atual.
func run_points() -> int:
	return run_total + score


## Manda a partida para o placar (uma vez só). Devolve a posição no placar local.
func report() -> int:
	if reported or (replica and not group_mode()):
		return 0
	reported = true
	var pts := my_score if group_mode() else run_points()
	if game != null and is_instance_valid(game) and game.has_method("report_run"):
		return game.report_run(pts, str(cur.get("name", "")))
	return 0


## Tela de instruções antes da primeira fase (espera um toque).
func show_help() -> void:
	state = "help"
	end_t = time
	banner_t = 0.0


## Toque depois de vencer/perder (ou na tela de instruções): continua.
func wants_tap() -> bool:
	return not loading and state in ["won", "over", "help"] and time - end_t > (0.4 if state == "help" else 0.8)


func on_tap() -> void:
	if replica:
		world.coop.request_tap()   # quem decide é o anfitrião
		return
	if state == "help":
		state = "intro"
		timer = 2.0
		_banner(cur.get("titulo", "Fase %d" % (level + 1)), cur.name, 2.2)
		_bus_play("voar", Vector2.INF, 0.6)
	elif state == "over":   # de novo (tela de espera antes: preparar a fase trava um pouco)
		state = "loading"
		world.after_cover(start.bind(world, game, level))
	elif state == "won":
		if cur.get("boss", "") == "cerebro" and not _ending_done and world.has_method("show_ending"):
			_ending_done = true   # venceu o Cérebro-Mestre: o final do jogo, depois segue
			world.show_ending(int(carry.get("total", score)), on_tap)
			return
		if level + 1 < all.size():
			state = "loading"
			world.after_cover(start.bind(world, game, level + 1, -1, carry))
		elif not PedroGroups.missing().is_empty():
			world.offer_next_group()   # "baixar o Grupo 2 e continuar?"
		else:
			world.dock_ship()


## O próximo grupo foi baixado: segue para a primeira fase dele (com o que
## cada um carregava).
func continue_after_download() -> void:
	all = levels()
	if level + 1 < all.size():
		start(world, game, level + 1, -1, carry)
	else:
		world.dock_ship()


## Preparando as imagens da fase (World.warmup): o jogo espera parado.
var loading := false


func update(delta: float, ship_pos: Vector2) -> void:
	if spectator:
		lives = 0
	if loading:
		return
	if replica:
		_update_replica(delta)
		return
	time += delta
	banner_t -= delta
	invuln -= delta
	if state in ["wave", "boss"]:
		_plain_t = _plain_t + delta if weapon == "" else 0.0
	var area: Rect2 = world.play_area()
	match state:
		"intro":
			timer -= delta
			if timer <= 0.0:
				if cur.get("bonus", false):
					state = "bonus"
					timer = float(cur.get("duration", 40.0))
					_banner("Fase bônus!", str(cur.get("dica", "Acerte os doces e pegue o que cair")), 2.0)
				else:
					_spawn_wave(0)
		"bonus":
			timer -= delta
			_bonus_spawn -= delta
			if _bonus_spawn <= 0.0 and enemies.size() < MAX_ENEMIES and timer > 2.0:
				_bonus_spawn = float(cur.get("rate", 0.7))
				var list: Array = cur.get("spawn", [])
				if not list.is_empty():
					spawn_enemy(list[rng.randi() % list.size()], _edge_point(), 0.0)
			if timer <= 0.0:
				enemies.clear()
				_win()
		"wave":
			if enemies.is_empty():
				state = "pause"
				timer = 1.4
				if no_desktop():
					_wave_gift()
				if wave + 1 < cur.waves.size():
					_banner("Onda %d concluída" % (wave + 1), "", 1.2)
				else:
					_banner("Atenção!", "Um chefão está chegando...", 1.6)
		"pause":
			timer -= delta
			if timer <= 0.0:
				if wave + 1 < cur.waves.size():
					_spawn_wave(wave + 1)
				else:
					_spawn_boss()
		"boss":
			if boss.is_empty() or boss.hp <= 0:
				state = "boss_dying"
				timer = 2.4
		"boss_dying":
			timer -= delta
			if rng.randf() < delta * 14.0:
				var bp: Vector2 = ship_pos if boss.is_empty() else boss.pos + Vector2(rng.randf_range(-50, 50), rng.randf_range(-40, 40))
				world.spawn_explosion(bp, rng.randf_range(1.0, 2.2))
				_bus_play("explosao", bp, rng.randf_range(0.6, 1.1), -3.0)
				if rng.randf() < 0.25:   # bipinhos no meio dos estrondos
					PedroAudio.play_text("1010"[rng.randi() % 4] + "01"[rng.randi() % 2] + "10"[rng.randi() % 2], bp, _bus())
			if timer <= 0.0:
				_win()

	_update_few(delta)
	# o pacote da fase pode mexer no cenário (gelo caindo, gravidade, chuva...)
	if cur.has("pack") and cur.pack.has_method("update_level") and state in ["intro", "wave", "pause", "boss", "bonus"]:
		cur.pack.update_level(self, delta, area, ship_pos)
	if cur.has("hazard"):
		GardenBugs.update_level(self, delta, area, ship_pos)
	for i in range(enemies.size() - 1, -1, -1):
		if i < enemies.size():
			_update_enemy(enemies[i], delta, area, _near_ship(enemies[i].pos, ship_pos))
	_update_shots(delta, area, ship_pos)
	_update_lasers(delta, ship_pos)
	_update_beam(delta)
	for b in bomb_fx:
		b.t += delta
	bomb_fx = bomb_fx.filter(func(b): return b.t < 0.7)
	for b in bolts:
		b.t += delta
	bolts = bolts.filter(func(b): return b.t < 0.24)
	_update_pickups(delta, area, ship_pos)
	_update_revive(delta, ship_pos)
	_update_popups(delta)
	_update_hud_fade(delta, ship_pos)
	_tick_weapon(delta)
	for id in kits.keys():
		as_player(id, _tick_kit.bind(delta))
	if ship_alive():
		var ships: Array = partner_ships()
		if lives > 0:
			ships.push_front(["", ship_pos])
		for sp in ships:
			for e in enemies:
				if e.t > 0.6 and in_plane(e) and not e.get("hide", false) and not types.get(e.type, {}).get("harmless", false) and e.pos.distance_to(sp[1]) < e.r + SHIP_R:
					damage_player(sp[1])
					break


## Kit de um convidado: arma acabando e invencibilidade (a minha é no update).
func _tick_kit(delta: float) -> void:
	invuln -= delta
	_tick_weapon(delta)


func _tick_weapon(delta: float) -> void:
	reflect_t = maxf(0.0, reflect_t - delta)
	if weapon != "":
		weapon_t -= delta
		if weapon_t <= 0.0:
			weapon = ""
			_next_weapon()


func _win() -> void:
	state = "won"
	end_t = time
	shots.clear()
	lasers.clear()
	# o que sobrou voando no fim da fase não se perde: pontos entram no placar e
	# power-ups vão para a nave viva mais perto (antes eram jogados fora)
	var sp: Vector2 = world.ship_state.get("pos", Vector2.ZERO) if world else Vector2.ZERO
	for p in pickups:
		var whose := ""
		var who := _near_ship(p.pos, sp)
		if who != sp:
			whose = _player_at(who)
		if p.kind in LOOT:
			score += int(p.value)
			_credit(whose, int(p.value))
			loot_got += 1
		elif p.kind in POWERS and _lives_of(whose) > 0:
			as_player(whose, _give.bind(p.kind))
			world.spawn_glyphs(who, POWERS[p.kind].name, POWERS[p.kind].color, 18)
	pickups.clear()
	if level + 2 > unlocked():
		PedroSettings.set_value("nave", "missao_liberada", mini(level + 2, all.size()))
	if score > record(level):
		PedroSettings.set_value("nave", "recorde_%s" % cur.get("id", str(level)), score)
	var kc := _kit_carry()
	var inv: Array = kc.inventario
	carry = {"inventario": inv, "total": run_total + score, "bombas": bombs, "vidas": lives}
	carry["meus"] = my_score
	if not kits.is_empty():   # grupo: o equipamento e os pontos de cada um passam
		var js := {}
		for id in kits:
			js[id] = as_player(id, _kit_carry)
		carry["jogadores"] = js
	if cur.get("bonus", false):
		var need := int(cur.get("premio", 40))
		var got := sweets >= need
		if got:
			carry.merge({"vida_extra": 1, "arma": "triplo"}, true)
		var nome: String = str(cur.get("coleta", "doces"))   # o que se junta na fase bônus
		_banner("%d %s!" % [sweets, nome], ("Prêmio: +1 vida e tiro triplo  •  " if got else "Faltaram %d %s para o prêmio  •  " % [need - sweets, nome]) + "toque para continuar", 999.0)
	elif level + 1 < all.size():
		var g_now := PedroGroups.of_level(cur)
		var g_next := PedroGroups.of_level(all[level + 1])
		if g_next != g_now and g_next != PedroGroups.BASE:
			_banner("Fim do %s!" % str(PedroGroups.find(g_now).get("nome", "grupo")),
				"Pontos: %d  •  toque para ir ao %s" % [score, str(PedroGroups.find(g_next).get("nome", "próximo grupo"))], 999.0)
		else:
			_banner("Fase concluída!", "Pontos: %d  •  toque para a próxima fase" % score, 999.0)
	else:
		var more := PedroGroups.missing()
		if more.is_empty():
			report()
			_banner("Você salvou o PedroOS!", "Pontos: %d  •  toque para voltar" % score, 999.0)
		else:
			# acabaram as fases instaladas: pergunta se quer baixar o próximo grupo
			_banner("Fim das fases que você tem!", "Pontos: %d  •  toque para baixar o %s e continuar" % [score, more[0].nome], 999.0)
	PedroAudio.play_event("instalar")


# ================================================================ jogador

## Um tiro do jogador passou por `pt`. Devolve true se acertou alguém.
## `proj` = o tiro (o laser atravessa: lembra quem já acertou).
## Tem bicho (mesmo escondido na terra) perto deste ponto?
func enemy_near(pt: Vector2, dist: float) -> bool:
	for e in enemies:
		if e.t > 0.3 and pt.distance_to(e.pos) < dist + float(e.r):
			return true
	return false


func hit_enemy(pt: Vector2, dir: Vector2, proj := {}) -> bool:
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		if e.t < 0.3 or pt.distance_to(e.pos) > e.r or not in_plane(e):
			continue
		if not can_hit(e, float(proj.get("y0", INF))):
			continue   # longe demais na altura (rasteiro ou lá no alto): o tiro passa
		if proj.has("hits") and (proj.hits as Array).has(hash(e.seed)):
			continue   # laser/ricochete/estilhaço: não acerta o mesmo de novo
		if proj.get("pierce", false):
			proj.get_or_add("hits", []).append(hash(e.seed))
		proj["last_seed"] = hash(e.seed)
		_damage_enemy(i, dir, 1, pt)
		return true
	return false


## Versão rápida para tiros: testa o caminho inteiro do quadro (de `a` até `b`)
## de uma vez, em vez de ponto a ponto. Acerta o primeiro alienígena no caminho
## e devolve o ponto do acerto (Vector2.INF = nada).
func hit_enemy_seg(a: Vector2, b: Vector2, dir: Vector2, proj := {}) -> Vector2:
	var ab := b - a
	var len2 := ab.length_squared()
	var mid := (a + b) * 0.5
	var half := sqrt(len2) * 0.5
	var hits: Array = proj.get("hits", [])
	var best := -1
	var best_t := 2.0
	for i in enemies.size():
		var e: Dictionary = enemies[i]
		var ep: Vector2 = e.pos
		var r: float = e.r
		r += float(proj.get("rad", 0.0))   # bola do Canhão: acerta com o corpo todo
		if ep.distance_squared_to(mid) > (r + half) * (r + half) or e.t < 0.3 or not in_plane(e):
			continue
		if not can_hit(e, float(proj.get("y0", INF))):
			continue   # longe demais na altura (rasteiro ou lá no alto): o tiro passa
		var t := 0.0 if len2 < 0.0001 else clampf((ep - a).dot(ab) / len2, 0.0, 1.0)
		if ep.distance_squared_to(a + ab * t) > r * r:
			continue
		if not hits.is_empty() and hits.has(hash(e.seed)):
			continue
		if t < best_t:
			best_t = t
			best = i
	if best < 0:
		return Vector2.INF
	var e: Dictionary = enemies[best]
	if proj.get("pierce", false):
		proj.get_or_add("hits", []).append(hash(e.seed))
	proj["last_seed"] = hash(e.seed)
	var at := a + ab * best_t
	_damage_enemy(best, dir, int(proj.get("dmg", 1)), at)
	return at


## Tira `amount` de vida do alienígena `i` (mata se zerar).
func _damage_enemy(i: int, dir: Vector2, amount: int, pt: Vector2, vol := -6.0) -> void:
	var e: Dictionary = enemies[i]
	if e.get("mirror", false):   # Besouro-Joia fechado: carapaça de espelho, o tiro volta
		_shoot(pt, -dir.normalized() * 300.0, Color(0.7, 1.0, 0.95), 6.0)
		_bus_play("bip", pt, 1.6, -8.0)
		return
	if e.get("armor", false):   # Cérebro com guardas: escudo da mente
		e.flash = 0.04
		_bus_play("bip", pt, 0.6, -10.0)
		if rng.randf() < 0.08:
			popup(e.pos + Vector2(0, -float(e.r) - 16.0), "Acerte os guardas!", Color(0.9, 0.7, 1.0), 22)
		return
	e.hp -= amount
	e.flash = 0.12
	if group_mode():
		e.get_or_add("by", {})[_actor()] = true   # combo: quem já acertou este
	e.vel += dir * (40.0 if e.boss else 90.0)
	if e.hp <= 0:
		_kill(i)
	else:
		_bus_play("impacto", pt, 1.4 if not e.boss else 0.8, vol)


## Alienígena mais perto, pulando o de `skip` (hash do seed). Para o ricochete.
func nearest_other(from: Vector2, skip: int, reach := 520.0) -> Vector2:
	var best := Vector2.INF
	var bd := reach * reach
	for e in enemies:
		if e.t < 0.4 or hash(e.seed) == skip or (types.get(e.type, {}).get("harmless", false) and state != "bonus"):
			continue
		var d: float = from.distance_squared_to(e.pos)
		if d < bd:
			bd = d
			best = e.pos
	return best


func damage_player(ship_pos: Vector2) -> void:
	if not ship_alive():
		return
	var id := _player_at(ship_pos)   # grupo: foi a nave de um convidado (kit dele)
	as_player(id, _damage_kit.bind(ship_pos, id))


func _damage_kit(ship_pos: Vector2, who := "") -> void:
	if invuln > 0.0 or lives <= 0:
		return
	if shield:   # o escudo segura um golpe
		shield = false
		var spare := inventory.find("escudo")
		if spare >= 0:   # escudo reserva entra na hora
			_inv_take(spare)
			shield = true
		invuln = 1.0
		world.spawn_explosion(ship_pos, 0.8)
		_bus_play("impacto", ship_pos, 0.6)
		return
	lives -= 1
	invuln = INVULN
	# perdeu um coração: perde as armas (volta ao tiro normal) e o inventário.
	# As bombas que tinha continuam, mas não ganha bombas novas por isso.
	weapon = ""
	weapon_t = 0.0
	inventory.clear()
	inv_t.clear()
	hold_normal = false
	world.spawn_explosion(ship_pos, 1.6)
	_bus_play("explosao", ship_pos, 0.7)
	# morreu no chefão (e ainda tem vida): já cai uma arma forte na frente
	if lives > 0 and state == "boss" and not boss.is_empty():
		var ar: Rect2 = world.play_area().grow(-70.0)
		var at := Vector2(clampf(ship_pos.x + 150.0, ar.position.x, ar.end.x), clampf(ship_pos.y, ar.position.y, ar.end.y))
		drop_strong(at)
		popup(at + Vector2(0, -30), "AJUDA!", Color(1.0, 0.9, 0.35), 28)
		_plain_t = 0.0
	if lives <= 0 and group_mode() and alive_count() > 0:
		# grupo: vira fantasminha até a fase seguinte (os outros continuam)
		world.spawn_explosion(ship_pos, 2.2)
		var nm: String = PedroPlacar.pilot_name() if who == "" else world.coop.player_name(who)
		popup(ship_pos, "%s virou fantasma" % nm, Color(0.8, 0.85, 1.0), 20)
		return
	if lives <= 0:
		state = "over"
		end_t = time
		shots.clear()
		lasers.clear()
		world.spawn_explosion(ship_pos, 3.0)
		var pos := report()
		_banner("Fim de jogo", ("%dº lugar no placar!  •  " % pos if pos > 0 else "") + "Total: %d  •  toque para tentar de novo" % run_points(), 999.0)
		PedroAudio.play_event("erro")


## Alvo mais perto (para a mira automática no toque). INF se não houver.
func nearest_target(from: Vector2) -> Vector2:
	var best := Vector2.INF
	var bd := INF
	for e in enemies:
		if e.t < 0.4:
			continue
		if not can_hit(e, from.y):
			continue   # rasteiro ou lá no alto: fora do alcance de quem está aqui
		if types.get(e.type, {}).get("harmless", false) and state != "bonus":
			continue
		var d: float = from.distance_squared_to(e.pos)
		if d < bd:
			bd = d
			best = e.pos
	return best


func enemy_count() -> int:
	return enemies.size()


# ================================================================ power-ups e coisas para pegar

## Como a nave atira agora (o World pergunta a cada tiro).
func fire_spec() -> Dictionary:
	match weapon:
		"triplo":
			return {"cool": 0.16, "spread": [-0.2, 0.0, 0.2]}
		"rapido":
			return {"cool": 0.065, "spread": [0.0]}
		"laser":
			return {"cool": 0.12, "spread": [0.0], "pierce": true, "speed": 1.4}
		"teleguiado":
			return {"cool": 0.15, "spread": [-0.35, 0.35], "homing": true}
		"espalhado":   # leque de 5, alcance curto
			return {"cool": 0.24, "spread": [-0.5, -0.25, 0.0, 0.25, 0.5], "life": 0.55}
		"ricochete":   # quica nas bordas e pula de um alienígena para outro
			return {"cool": 0.17, "spread": [-0.07, 0.07], "bounce": 3}
		"feixe":       # raio contínuo, igual ao do Olho Supremo
			return {"cool": 0.0, "beam": true}
		"relampago":   # corrente elétrica que pula entre vários
			return {"cool": 0.3, "bolt": true}
		"ajudantes":   # dois drones girando em volta que atiram junto
			return {"cool": 0.14, "spread": [0.0], "drones": true}
		"fragmentacao":   # estoura em estilhaços ao acertar
			return {"cool": 0.2, "spread": [0.0], "frag": true}
		"robos":       # dois robôs presos em braços articulados que atiram junto
			return {"cool": 0.14, "spread": [0.0], "robots": true}
		"canhao":      # segure para carregar, solte para disparar (quanto mais, mais forte)
			return {"cool": 0.0, "charge": true}
		"guiado":      # um robô que segue a nave onde você o colocar (arraste com o dedo)
			return {"cool": 0.14, "spread": [0.0], "guided": true}
	return {"cool": 0.14, "spread": [0.0]}


## Este power-up já pode cair nesta fase?
func available(kind: String) -> bool:
	return int(POWERS[kind].get("from", 0)) <= level


## Armas que estreiam nesta fase.
func new_powers() -> Array:
	return POWERS.keys().filter(func(k): return int(POWERS[k].get("from", 0)) == level and level > 0)


## Posição dos dois drones dos Ajudantes.
func drone_positions(ship_pos: Vector2) -> Array:
	return [ship_pos + Vector2.from_angle(time * 3.2) * 44.0, ship_pos + Vector2.from_angle(time * 3.2 + PI) * 44.0]


# ------------------------------------------------ Robôs (braços com cinemática inversa)

const ROBOT_L1 := 30.0       ## "braço" (ombro -> cotovelo)
const ROBOT_L2 := 30.0       ## "antebraço" (cotovelo -> robô)
const ROBOT_SIDE := 58.0     ## onde o robô quer ficar: ao lado da nave...
const ROBOT_BACK := 8.0      ## ...um pouco para trás
const ROBOT_TRAIL := 0.11    ## quanto ele fica para trás quando a nave anda (s)
const ROBOT_FOLLOW := 8.0    ## rapidez com que a mão alcança o alvo (1/s)
## Estado dos braços de cada nave: chave ("" = a minha, ou o id do jogador)
## -> {"t", "pos", "vel", "hands": [Vector2, Vector2]}.
var _arms := {}


## Os dois robôs da nave `key`: [{"hand", "elbow", "shoulder"}, ...].
## Cada robô é a "mão" de um braço de dois ossos preso na lateral da nave.
## A mão persegue um ponto ao lado da nave (que fica para trás quando ela
## anda), e a cinemática inversa dobra o cotovelo para alcançar: mexendo a
## nave, os robôs balançam e mudam de lugar, e dá para "mirar" com eles.
func robot_arms(key: String, ship_pos: Vector2, aim: Vector2) -> Array:
	var f := aim.normalized() if aim.length() > 0.01 else Vector2.UP
	var rt := Vector2(-f.y, f.x)
	var st: Dictionary = _arms.get(key, {})
	var reach := ROBOT_L1 + ROBOT_L2
	if st.is_empty() or ship_pos.distance_to(st.pos) > 400.0:
		st = {"t": time, "pos": ship_pos, "vel": Vector2.ZERO,
			"hands": [ship_pos - rt * ROBOT_SIDE - f * ROBOT_BACK, ship_pos + rt * ROBOT_SIDE - f * ROBOT_BACK]}
		_arms[key] = st
	var dt := clampf(time - float(st.t), 0.0, 0.1)
	if dt > 0.0:
		var v: Vector2 = (ship_pos - st.pos) / dt
		st.vel = (st.vel as Vector2).lerp(v.limit_length(900.0), 1.0 - exp(-dt * 10.0))
		st.pos = ship_pos
		st.t = time
	var out: Array = []
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var shoulder := ship_pos + rt * side * 12.0
		var target := ship_pos + rt * side * ROBOT_SIDE - f * ROBOT_BACK - (st.vel as Vector2) * ROBOT_TRAIL
		var hand: Vector2 = st.hands[i]
		if dt > 0.0:
			hand = hand.lerp(target, 1.0 - exp(-dt * ROBOT_FOLLOW))
		# o braço não estica além do alcance nem dobra até encostar na nave
		var d := hand - shoulder
		var dl := d.length()
		if dl > reach * 0.98:
			hand = shoulder + d / dl * reach * 0.98
		elif dl < 16.0:
			hand = shoulder + (d / dl if dl > 0.01 else rt * side) * 16.0
		st.hands[i] = hand
		out.append({"hand": hand, "elbow": _ik_elbow(shoulder, hand, side, f), "shoulder": shoulder})
	return out


## Cotovelo de um braço de dois ossos (lei dos cossenos). O cotovelo dobra
## para fora e para trás, como um braço de verdade.
static func _ik_elbow(shoulder: Vector2, hand: Vector2, side: float, f: Vector2) -> Vector2:
	var d := hand - shoulder
	var dl := clampf(d.length(), 1.0, ROBOT_L1 + ROBOT_L2 - 0.01)
	var cos_a := clampf((ROBOT_L1 * ROBOT_L1 + dl * dl - ROBOT_L2 * ROBOT_L2) / (2.0 * ROBOT_L1 * dl), -1.0, 1.0)
	var a := acos(cos_a)
	var dir := d.normalized()
	var e1 := shoulder + dir.rotated(a) * ROBOT_L1
	var e2 := shoulder + dir.rotated(-a) * ROBOT_L1
	var back := -f   # das duas soluções, a que fica mais para trás da nave
	return e1 if (e1 - shoulder).dot(back) >= (e2 - shoulder).dot(back) else e2


## Só as posições dos robôs (de onde saem os tiros).
func robot_positions(key: String, ship_pos: Vector2, aim: Vector2) -> Array:
	return robot_arms(key, ship_pos, aim).map(func(a): return a.hand)


## Imagem pronta do robô (quadradinho com cara de robô), feita uma vez.
static var _robot_tex: Texture2D
static func robot_texture() -> Texture2D:
	if _robot_tex == null:
		_robot_tex = _bake_robot(Color(0.24, 0.86, 0.52), Color(0.08, 0.35, 0.2), false)
	return _robot_tex


## Desenha (uma vez) a imagem do robô: cabeça quadrada, antenas, olhos e boca.
## `visor`: no lugar dos dois olhos, um visor só (o ajudante guiado).
static func _bake_robot(green: Color, dark: Color, visor: bool) -> Texture2D:
	var n := 40
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# antenas
	for k in 2:
		var x := 13 if k == 0 else 26
		img.fill_rect(Rect2i(x, 3, 2, 7), dark)
		img.fill_rect(Rect2i(x - 1, 1, 4, 3), green.lightened(0.3))
	# cabeça quadrada de cantos arredondados, com contorno
	img.fill_rect(Rect2i(6, 9, 28, 26), dark)
	img.fill_rect(Rect2i(8, 8, 24, 28), dark)
	img.fill_rect(Rect2i(8, 11, 24, 22), green)
	img.fill_rect(Rect2i(10, 10, 20, 24), green)
	img.fill_rect(Rect2i(10, 11, 20, 3), green.lightened(0.25))   # brilho em cima
	if visor:   # um visor comprido com uma "pupila" que brilha
		img.fill_rect(Rect2i(11, 16, 18, 7), Color(0.05, 0.08, 0.15))
		img.fill_rect(Rect2i(18, 17, 5, 5), Color(1.0, 0.9, 0.4))
		img.fill_rect(Rect2i(19, 18, 2, 2), Color(1, 1, 1))
	else:       # olhos (branco com pupila)
		for k in 2:
			var x := 12 if k == 0 else 21
			img.fill_rect(Rect2i(x, 16, 7, 7), Color(1, 1, 1))
			img.fill_rect(Rect2i(x + 2, 18, 4, 4), Color(0.05, 0.08, 0.15))
			img.set_pixel(x + 2, 18, Color(1, 1, 1))
	img.fill_rect(Rect2i(15, 27, 10, 2), dark)   # boquinha
	return ImageTexture.create_from_image(img)


## Desenha braços e robôs de uma nave (posições já no espaço do desenho).
static func draw_robots(ci: CanvasItem, arms: Array, offset: Vector2, aim: Vector2, alpha := 1.0) -> void:
	var tex := robot_texture()
	var metal := Color(0.62, 0.68, 0.78, alpha)
	for a in arms:
		var s: Vector2 = a.shoulder - offset
		var e: Vector2 = a.elbow - offset
		var h: Vector2 = a.hand - offset
		ci.draw_line(s, e, Color(0.1, 0.12, 0.18, 0.8 * alpha), 6.0)
		ci.draw_line(e, h, Color(0.1, 0.12, 0.18, 0.8 * alpha), 6.0)
		ci.draw_line(s, e, metal, 3.0)
		ci.draw_line(e, h, metal, 3.0)
		PedroDraw.dot(ci, s, 3.5, metal)
		PedroDraw.dot(ci, e, 4.0, Color(0.85, 0.9, 1.0, alpha))   # cotovelo
		var sz := Vector2(30, 30)
		ci.draw_set_transform(h, aim.angle() + PI / 2.0, Vector2.ONE)
		ci.draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false, Color(1, 1, 1, alpha))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------ Ajudante guiado (arraste com o dedo)

const GUIDED_START := Vector2(-80.0, 20.0)   ## onde ele começa (em relação à nave)
const GUIDED_FOLLOW := 10.0                  ## rapidez com que alcança o lugar (1/s)
const GUIDED_GRAB := 40.0                    ## raio para pegar com o dedo/mouse
## Onde o ajudante fica em relação à nave (cada um tem o seu: vai no kit).
var helper_off := GUIDED_START
## Posição atual de cada ajudante: chave ("" = o meu) -> {"pos", "t"}.
var _guided := {}
var guided_dragging := false


## Onde está o ajudante guiado da nave `key`. Ele persegue (suave) o ponto
## nave + deslocamento e nunca sai da tela: na borda ele só encosta.
func guided_pos(key: String, ship_pos: Vector2, off: Vector2) -> Vector2:
	var area: Rect2 = world.play_area().grow(-18.0) if world != null else Rect2(-1e6, -1e6, 2e6, 2e6)
	var target := (ship_pos + off).clamp(area.position, area.end)
	var st: Dictionary = _guided.get(key, {})
	if st.is_empty() or st.pos.distance_to(target) > 600.0:
		st = {"pos": target, "t": time}
		_guided[key] = st
	var dt := clampf(time - float(st.t), 0.0, 0.1)
	if dt > 0.0:
		st.pos = (st.pos as Vector2).lerp(target, 1.0 - exp(-dt * GUIDED_FOLLOW))
		st.t = time
	st.pos = (st.pos as Vector2).clamp(area.position, area.end)
	return st.pos


## O meu ajudante (na minha tela).
func my_guided_pos() -> Vector2:
	return guided_pos("", world.ship_state.pos, helper_off)


## Dedo ou mouse encostou em `pt`: pegou o meu ajudante?
func try_grab_guided(pt: Vector2) -> bool:
	if weapon != "guiado" or not ship_alive() or world == null:
		return false
	if pt.distance_to(my_guided_pos()) > GUIDED_GRAB:
		return false
	guided_dragging = true
	return true


## Arrastando o ajudante: ele vai para baixo do dedo e passa a seguir a nave
## dali. Fora da tela ele para na borda.
func drag_guided(pt: Vector2) -> void:
	if weapon != "guiado" or world == null:
		guided_dragging = false
		return
	var ship: Vector2 = world.ship_state.pos
	var area: Rect2 = world.play_area().grow(-18.0)
	var p := pt.clamp(area.position, area.end)
	helper_off = p - ship
	var st: Dictionary = _guided.get("", {})
	if not st.is_empty():
		st.pos = p   # acompanha o dedo na hora
		st.t = time
	if replica and world.coop:
		world.coop.set_helper_off(world.coop.to_host(ship + helper_off) - world.coop.to_host(ship))


func release_guided() -> void:
	guided_dragging = false


## Desenha o ajudante guiado: o robô azul, um fio pontilhado até a nave e,
## no meu, um anel que mostra que dá para arrastar.
static func draw_guided(ci: CanvasItem, pos: Vector2, ship: Vector2, offset: Vector2, aim: Vector2, mine: bool, held: bool, t: float, alpha := 1.0) -> void:
	var c := pos - offset
	var s := ship - offset
	var d := c - s
	var n := int(d.length() / 10.0)
	for i in range(1, n):   # fio pontilhado: está "ligado" à nave
		PedroDraw.dot(ci, s + d * (float(i) / n), 1.6, Color(0.55, 0.8, 1.0, 0.35 * alpha))
	if mine:
		var r := 22.0 + (3.0 if held else sin(t * 4.0) * 1.5)
		ci.draw_arc(c, r, t * 1.5, t * 1.5 + TAU * 0.8, 24, Color(0.6, 0.85, 1.0, (0.9 if held else 0.5) * alpha), 2.0)
	var sz := Vector2(32, 32)
	ci.draw_set_transform(c, aim.angle() + PI / 2.0, Vector2.ONE)
	ci.draw_texture_rect(robot_texture_blue(), Rect2(-sz / 2.0, sz), false, Color(1, 1, 1, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static var _robot_blue: Texture2D
static func robot_texture_blue() -> Texture2D:
	if _robot_blue == null:
		_robot_blue = _bake_robot(Color(0.45, 0.72, 1.0), Color(0.1, 0.2, 0.45), true)
	return _robot_blue


# ------------------------------------------------ Escudo refletor

const REFLECT_T := 5.0     ## dura 5 s
const REFLECT_R := 34.0    ## raio da bolha que devolve os tiros
var reflect_t := 0.0       ## tempo que falta do escudo refletor (vai no kit)


## A nave em `p` está com o refletor ligado?
func _reflect_at(p: Vector2) -> bool:
	var id := _player_at(p)
	if id == "" or id == _swapped:
		return reflect_t > 0.0
	return float(kits.get(id, {}).get("reflect_t", 0.0)) > 0.0


## Devolve o tiro do alienígena na direção contrária, como tiro da nave (os
## pontos vão para quem refletiu).
func _reflect_shot(s: Dictionary, ship_pos: Vector2) -> void:
	var v: Vector2 = s.vel
	var dir: Vector2 = -v.normalized() if v.length() > 1.0 else (s.pos - ship_pos).normalized()
	var start: Vector2 = ship_pos + (s.pos - ship_pos).normalized() * (REFLECT_R + 4.0)
	var pr: Dictionary = world.spawn_projectile(game.window, start, dir * PedroWorld.BULLET_SPEED * 0.9)
	pr.owner = _player_at(ship_pos)
	pr["reflected"] = true
	_bus_play("bip", start, 1.9, -6.0)
	_stat(pr.owner, "refletidos")


## Canhão carregando: anel rosa que enche, brilho que cresce e, cheio, pisca.
static func draw_charge(ci: CanvasItem, c: Vector2, k: float, aim: Vector2, t: float, alpha := 1.0) -> void:
	if k <= 0.0:
		return
	k = clampf(k, 0.0, 1.0)
	var col := Color(1.0, 0.5, 0.85)
	var full := k >= 1.0
	var tip := c + aim.normalized() * 22.0
	PedroDraw.dot(ci, tip, 4.0 + 14.0 * k + (sin(t * 30.0) * 2.0 if full else 0.0), Color(col, (0.25 + 0.35 * k) * alpha))
	PedroDraw.dot(ci, tip, 2.0 + 6.0 * k, Color(1.0, 0.9, 0.97, 0.9 * alpha))
	ci.draw_arc(c, 30.0, 0.0, TAU, 40, Color(col, 0.2 * alpha), 3.0)
	ci.draw_arc(c, 30.0, -PI / 2.0, -PI / 2.0 + TAU * k, 40, Color(col.lightened(0.3 if full and int(t * 12.0) % 2 == 0 else 0.0), alpha), 4.0)


## Bolha dourada do refletor (pisca no último segundo e meio).
static func draw_reflector(ci: CanvasItem, c: Vector2, left: float, t: float, alpha := 1.0) -> void:
	if left <= 0.0:
		return
	if left < 1.5 and int(t * 10.0) % 2 == 0:
		alpha *= 0.35   # acabando: pisca
	var r := REFLECT_R + sin(t * 9.0) * 1.5
	PedroDraw.dot(ci, c, r, Color(1.0, 0.9, 0.4, 0.10 * alpha))
	var pts := PackedVector2Array()   # hexágono girando (cara de "espelho")
	for k in 7:
		pts.append(c + Vector2.from_angle(t * 1.2 + TAU * k / 6.0) * r)
	ci.draw_polyline(pts, Color(1.0, 0.92, 0.5, 0.9 * alpha), 2.5)
	ci.draw_arc(c, r + 5.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(left / REFLECT_T, 0.0, 1.0), 32, Color(1.0, 0.85, 0.3, 0.6 * alpha), 2.0)


## O mundo chama a cada quadro em que o Raio de energia está atirando.
func beam_frame(from: Vector2, dir: Vector2) -> void:
	beam_seen = time
	_beam_frame_n = Engine.get_process_frames()
	beam_from = from
	beam_dir = dir


## O raio está ligado? Conta em QUADROS (ligado neste quadro ou no anterior),
## não em tempo: com o jogo lento (chuva, celular fraco: menos de ~17 quadros
## por segundo) os 0,06 s passavam entre um quadro e outro e o raio sumia da
## tela mas continuava queimando os bichos.
func beam_on() -> bool:
	if weapon != "feixe" or not ship_alive():
		return false
	if replica:   # convidado: vem pela rede, devagar
		return time - beam_seen < 0.25
	return Engine.get_process_frames() - _beam_frame_n <= 1


func _update_beam(delta: float) -> void:
	if not beam_on():
		return
	_beam_tick -= delta
	if _beam_tick <= 0.0:
		_beam_tick = BEAM_TICK
		var b := beam_from + beam_dir * BEAM_LEN
		for i in range(enemies.size() - 1, -1, -1):
			if i >= enemies.size():
				continue
			var e: Dictionary = enemies[i]
			if e.t >= 0.3 and in_plane(e) and can_hit(e, beam_from.y) and _seg_dist(e.pos, beam_from, b) < e.r + 10.0:
				_damage_enemy(i, beam_dir, 1, e.pos, -12.0)
	_beam_win -= delta
	if _beam_win <= 0.0:   # queima janelas e ícones no caminho (menos vezes)
		_beam_win = 0.3
		for k in range(1, 12):
			var p: Vector2 = beam_from + beam_dir * k * 110.0
			var res: Dictionary = world.hit_test(p, game.window, PedroWorld.LAYER_BULLET)
			if res.kind in ["target", "frame", "icon"]:
				world._apply_hit(res, p, beam_dir, 0.5, "impacto")
				break


## Relâmpago: acerta o alienígena mais perto e pula para até mais 4.
func fire_bolt(from: Vector2, aim: Vector2) -> void:
	var pts: Array = [from]
	var used := {}
	var first := -1
	var at := from
	var reach := 460.0
	for n in 5:
		var best := -1
		var bd := reach
		for i in enemies.size():
			var e: Dictionary = enemies[i]
			if e.t < 0.4 or used.has(i) or not in_plane(e) or (types.get(e.type, {}).get("harmless", false) and state != "bonus"):
				continue
			if not can_hit(e, from.y):
				continue
			var d: float = at.distance_to(e.pos)
			if d < bd:
				bd = d
				best = i
		if best < 0:
			break
		used[best] = true
		if first < 0:
			first = best
		at = enemies[best].pos
		pts.append(at)
		reach = 230.0
	if pts.size() == 1:
		pts.append(from + aim * 200.0)   # ninguém perto: faísca pra frente
	bolts.append({"pts": _jagged(pts), "t": 0.0})
	# dano depois de achar todos (os índices mudam quando alguém morre)
	var hit_list: Array = used.keys()
	hit_list.sort()
	hit_list.reverse()
	for i in hit_list:
		if i < enemies.size():
			_damage_enemy(i, aim, 2 if i == first else 1, enemies[i].pos, -8.0)
	_bus_play("impacto", from, 2.2, -8.0)


func _jagged(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for k in range(1, pts.size()):
		var a: Vector2 = pts[k - 1]
		var b: Vector2 = pts[k]
		var nrm := (b - a).orthogonal().normalized()
		for j in range(1, 6):
			out.append(a.lerp(b, j / 6.0) + nrm * rng.randf_range(-12.0, 12.0))
		out.append(b)
	return out


## Bomba: onda que explode tudo em volta da nave.
func use_bomb(center := Vector2.INF) -> bool:
	if bombs <= 0 or not ship_alive() or not state in ["wave", "pause", "boss", "bonus", "intro"]:
		return false
	if group_mode() and lives <= 0:
		return false   # fantasma não solta bomba
	if replica:   # convidado: pede ao anfitrião (a bomba sai da nave do convidado)
		if time - _last_bomb < BOMB_GAP:
			return false
		_last_bomb = time
		bombs -= 1
		world.coop.request_bomb()
		return true
	if time - _last_bomb < BOMB_GAP:
		return false   # trava de segurança: duas bombas no mesmo toque nunca
	_last_bomb = time
	var c: Vector2 = center if center != Vector2.INF else world.ship_state.get("pos", Vector2.ZERO)
	bombs -= 1
	invuln = maxf(invuln, 1.2)
	bomb_fx.append({"pos": c, "t": 0.0})
	for i in range(enemies.size() - 1, -1, -1):
		if i >= enemies.size():
			continue
		var e: Dictionary = enemies[i]
		if e.pos.distance_to(c) < BOMB_RADIUS + e.r:
			_damage_enemy(i, (e.pos - c).normalized(), 15 if e.boss else 8, e.pos, -20.0)
	for i in range(shots.size() - 1, -1, -1):   # apaga os tiros alienígenas perto
		if shots[i].pos.distance_to(c) < BOMB_RADIUS + 40.0:
			shots.remove_at(i)
	for k in 8:   # sacode janelas e ícones em volta
		var p := c + Vector2.from_angle(TAU * k / 8.0) * BOMB_RADIUS * 0.55
		var res: Dictionary = world.hit_test(p, game.window, PedroWorld.LAYER_BULLET)
		if res.kind in ["target", "frame", "icon"]:
			world._apply_hit(res, p, (p - c).normalized(), 0.8, "impacto")
	for k in 5:
		world.spawn_explosion(c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40.0, BOMB_RADIUS * 0.7), 1.4)
	_bus_play("explosao", c, 0.6, 2.0)
	_bus_play("explosao", c, 0.45, 0.0)
	world.spawn_glyphs(c, "BOOM", Color(1.0, 0.6, 0.25), 28, _bus())
	return true


## Centro dos ícones de bomba no canto de baixo à esquerda (coordenadas globais).
func bomb_slots() -> Array:
	var area: Rect2 = world.hud_area()
	var kb := hud_scales(world.play_area().size).y
	var out: Array = []
	for k in bombs:
		out.append(Vector2(area.position.x + (38.0 + k * BOMB_SPACING) * kb, area.end.y - 40.0 * kb))
	return out


## Toque no HUD (bombinhas). Devolve true se usou o toque.
func try_hud_tap(pt: Vector2) -> bool:
	if try_inventory_tap(pt):
		return true
	for c in bomb_slots():
		if pt.distance_to(c) < 28.0 * hud_scales(world.play_area().size).y:
			return use_bomb()
	return false


var _streak := 0
var _ending_done := false   # o final do jogo já passou nesta vitória
## Reviver: uma nave viva encostada num fantasma por REVIVE_T s traz ele de
## volta com 1 vida. revive: id ABSOLUTO do fantasma ("" = anfitrião) -> s.
const REVIVE_R := 48.0
const REVIVE_T := 3.0
var revive := {}
var my_revive := 0.0      ## convidado: quanto falta para eu voltar (0..1), vem na foto


## Todas as naves do grupo: [[id absoluto, posição]] (anfitrião = "").
func _all_ships(ship_pos: Vector2) -> Array:
	var out: Array = [] if spectator else [["", ship_pos]]
	var co = world.coop if world else null
	if co and co.is_host():
		for id in co.players:
			if co.players[id].pos != Vector2.INF:
				out.append([id, co.players[id].pos])
	return out


## Dá um power-up de `from` (id ABSOLUTO) para a nave viva mais perto dele:
## o primeiro guardado no inventário; sem nada guardado, a arma que está
## usando; sem arma, o escudo. Devolve o nome do item ("" = nada para dar).
func give_nearest(from: String) -> String:
	if not group_mode() or replica or _lives_of(from) <= 0:
		return ""
	var ships := _all_ships(world.ship_state.get("pos", Vector2.ZERO))
	var me_pos := Vector2.INF
	for sh in ships:
		if sh[0] == from:
			me_pos = sh[1]
	if me_pos == Vector2.INF:
		return ""
	var to := ""
	var bd := INF
	var found := false
	for sh in ships:
		if sh[0] != from and _lives_of(sh[0]) > 0 and (sh[1] as Vector2).distance_to(me_pos) < bd:
			bd = (sh[1] as Vector2).distance_to(me_pos)
			to = sh[0]
			found = true
	if not found:
		return ""
	var kind: String = as_player(from, func() -> String:
		if not inventory.is_empty():
			return str(_inv_take(0)[0])
		if weapon != "":
			var k := weapon
			weapon = ""
			_next_weapon()
			return k
		if shield:
			shield = false
			return "escudo"
		return "")
	if kind == "" or not POWERS.has(kind):
		return ""
	as_player(to, _give.bind(kind))
	var nm_to: String = PedroPlacar.pilot_name() if to == "" else world.coop.player_name(to)
	var nm_from: String = PedroPlacar.pilot_name() if from == "" else world.coop.player_name(from)
	for sh in ships:
		if sh[0] == to:
			popup(sh[1] + Vector2(0, -34), "%s → %s: %s" % [nm_from, nm_to, POWERS[kind].name], POWERS[kind].color, 18)
			world.spawn_glyphs(sh[1], POWERS[kind].letter, POWERS[kind].color, 24)
	return kind


func _update_revive(delta: float, ship_pos: Vector2) -> void:
	if not group_mode() or replica or not state in ["wave", "pause", "boss", "bonus", "intro"]:
		revive.clear()
		return
	var ships := _all_ships(ship_pos)
	for g in ships:
		if _lives_of(g[0]) > 0:
			revive.erase(g[0])
			continue
		var helper := ""
		var near := false
		for o in ships:
			if o[0] != g[0] and _lives_of(o[0]) > 0 and (o[1] as Vector2).distance_to(g[1]) < REVIVE_R:
				near = true
				helper = o[0]
				break
		var t := float(revive.get(g[0], 0.0))
		t = t + delta if near else maxf(0.0, t - delta * 2.0)
		if t >= REVIVE_T:
			revive.erase(g[0])
			as_player(g[0], func():
				lives = 1
				invuln = 2.5)
			_stat(helper, "reviveu")
			var nm: String = PedroPlacar.pilot_name() if g[0] == "" else world.coop.player_name(g[0])
			popup(g[1] + Vector2(0, -30), "%s voltou!" % nm, Color(0.6, 1.0, 0.7), 22)
			world.spawn_glyphs(g[1], "+1", Color(1.0, 0.45, 0.55), 26)
		elif t > 0.0:
			revive[g[0]] = t
		else:
			revive.erase(g[0])


## Sem ícones e janelas na tela (desktop escondido ou jogando em grupo).
func no_desktop() -> bool:
	return group_mode() or (world != null and world.get("desktop") != null and not world.desktop.icons_layer.visible)


## Onda vencida sem o desktop: um presente — power-up (+1 a cada 2 naves a
## mais) e uns dinheirinhos caindo do alto, no meio do campo.
func _wave_gift() -> void:
	if replica:
		return
	var area: Rect2 = world.play_area()
	var n := 1 + (group_n() - 1) / 2
	for k in n:
		var x := area.position.x + area.size.x * (k + 1) / float(n + 1)
		drop_power(Vector2(x, area.position.y + 60.0))
	drop_loot(Vector2(area.get_center().x, area.position.y + 70.0), 4 + group_n(), 0.2)
	world.spawn_glyphs(Vector2(area.get_center().x, area.position.y + 80.0), "PRESENTE!", Color(1.0, 0.85, 0.35), 26)


## Solta uma das armas fortes (ajudantes, raio, robôs...), das que já existem nesta fase.
func drop_strong(pos: Vector2) -> void:
	var ok: Array = STRONG_POWERS.filter(func(k): return available(k))
	drop_power(pos, ok[rng.randi() % ok.size()] if not ok.is_empty() else "")


## Solta um power-up (sorteado pelo peso, se `kind` vier vazio).
func drop_power(pos: Vector2, kind := "") -> void:
	if kind == "":
		var total := 0
		for k in POWERS:
			if (k == "vida" and lives >= MAX_LIVES) or not available(k):
				continue
			total += int(POWERS[k].weight)
		var roll := rng.randi_range(0, total - 1)
		for k in POWERS:
			if (k == "vida" and lives >= MAX_LIVES) or not available(k):
				continue
			roll -= int(POWERS[k].weight)
			if roll < 0:
				kind = k
				break
	spawn_pickup(kind, pos)


func spawn_pickup(kind: String, pos: Vector2, value := 0, vel := Vector2.ZERO) -> Dictionary:
	var p := {"kind": kind, "pos": pos, "vel": vel if vel != Vector2.ZERO else Vector2.from_angle(rng.randf() * TAU) * 40.0,
		"t": 0.0, "life": PICKUP_LIFE if kind in POWERS else (LOOT_LIFE if kind in LOOT else 8.0), "value": value, "seed": rng.randf() * TAU}
	pickups.append(p)
	return p


## Um tiro acertou um ícone. Muitos tiros seguidos no mesmo ícone (ele girando
## sem parar) soltam um power-up, mas no máximo um a cada ICON_DROP_COOLDOWN s.
func on_icon_hit(icon: Node, pt: Vector2) -> bool:
	if not state in ["wave", "pause", "boss", "bonus"]:
		return false
	var id := icon.get_instance_id()
	var h: Array = _icon_hits.get(id, [0, -99.0])
	if time - float(h[1]) > ICON_DROP_WINDOW:
		h[0] = 0
	h[0] = int(h[0]) + 1
	h[1] = time
	_icon_hits[id] = h
	if int(h[0]) >= ICON_DROP_HITS and time - _last_icon_loot >= ICON_LOOT_COOLDOWN and time - _last_icon_drop < ICON_DROP_COOLDOWN:
		_last_icon_loot = time
		_icon_hits[id] = [0, -99.0]
		drop_loot(icon.get_global_rect().get_center() if icon is Control else pt, 3 + rng.randi_range(0, 2))
		return true
	if int(h[0]) >= ICON_DROP_HITS and time - _last_icon_drop >= ICON_DROP_COOLDOWN:
		_last_icon_drop = time
		_icon_hits[id] = [0, -99.0]
		var c: Vector2 = icon.get_global_rect().get_center() if icon is Control else pt
		drop_power(c)
		world.spawn_glyphs(c, "!", Color(1.0, 0.9, 0.3), 26)
		return true
	return false


## Jardim: tiro numa flor. Algumas flores seguidas (FLOWER_HITS tiros na mesma
## flor em pouco tempo) soltam itens; de vez em quando, um power-up.
const FLOWER_HITS := 4
const FLOWER_LOOT_COOLDOWN := 5.0
const FLOWER_POWER_COOLDOWN := 20.0
var _flower_hits := {}
var _last_flower_loot := -99.0
var _last_flower_power := -99.0

func on_flower_hit(i: int, pt: Vector2) -> bool:
	if not state in ["wave", "pause", "boss", "bonus"]:
		return false
	var h: Array = _flower_hits.get(i, [0, -99.0])
	if time - float(h[1]) > 3.0:
		h[0] = 0
	h[0] = int(h[0]) + 1
	h[1] = time
	_flower_hits[i] = h
	if int(h[0]) < FLOWER_HITS:
		return false
	_flower_hits[i] = [0, -99.0]
	if time - _last_flower_power >= FLOWER_POWER_COOLDOWN:
		_last_flower_power = time
		drop_power(pt)
		world.spawn_glyphs(pt, "!", Color(1.0, 0.9, 0.3), 26)
		return true
	if time - _last_flower_loot >= FLOWER_LOOT_COOLDOWN:
		_last_flower_loot = time
		drop_loot(pt, 2 + rng.randi_range(0, 2))
		return true
	return false


## Um tiro acertou uma janela (já filtrado pelo WINDOW_HIT_GAP do mundo).
## Janela apanhando demais solta itens de pontos, com tempo de espera.
func on_window_hit(win: Node, pt: Vector2) -> bool:
	if not state in ["wave", "pause", "boss"]:
		return false
	var id := win.get_instance_id()
	var h: Array = _win_hits.get(id, [0, -99.0])
	if time - float(h[1]) > WINDOW_LOOT_WINDOW:
		h[0] = 0
	h[0] = int(h[0]) + 1
	h[1] = time
	_win_hits[id] = h
	if int(h[0]) >= WINDOW_LOOT_HITS and time - _last_window_loot >= WINDOW_LOOT_COOLDOWN:
		_last_window_loot = time
		_win_hits[id] = [0, -99.0]
		drop_loot(pt, 3 + rng.randi_range(0, 2))
		return true
	return false


## Solta `n` itens de pontos espalhando. `rich` aumenta a chance de gema/chip.
func drop_loot(pos: Vector2, n: int, rich := 0.0, only := "") -> void:
	if cur.get("bonus", false):
		return   # na fase bônus só caem doces
	var have := 0
	for p in pickups:
		if p.kind in LOOT:
			have += 1
	for k in mini(n, MAX_LOOT - have):
		var roll := rng.randf()
		var kind := only if only != "" else ("chip" if roll < 0.04 + rich * 0.25 else ("gema" if roll < 0.2 + rich * 0.4 else "moeda"))
		var vel := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(90.0, 220.0)
		spawn_pickup(kind, pos, int(LOOT[kind].value), vel)


const POPUP_SIZE := {"nota": 20, "moeda": 26, "gema": 34, "chip": 38}

## Número de pontos que aparece inteiro, cresce num pulinho e sobe sumindo.
func popup(pos: Vector2, text: String, color: Color, size := 26) -> void:
	if world and world.coop and world.coop.is_host():
		world.coop.event(["pop", pos.x, pos.y, text, color.to_rgba32(), size])
	if popups.size() >= MAX_POPUPS:
		popups.pop_front()
	popups.append({"text": text, "pos": pos, "t": 0.0, "color": color, "size": size})


func _update_popups(delta: float) -> void:
	for i in range(popups.size() - 1, -1, -1):
		var q: Dictionary = popups[i]
		q.t += delta
		q.pos.y -= (70.0 - q.t * 40.0) * delta
		if q.t > POPUP_LIFE:
			popups.remove_at(i)


const POPUP_LIFE := 1.0

func _draw_popups(ci: CanvasItem, origin: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	for q in popups:
		var t: float = q.t
		var pop := 1.0 + 0.45 * maxf(0.0, 1.0 - t / 0.15)   # pulinho ao aparecer
		var fs := int(float(q.size) * pop)
		var a := clampf((POPUP_LIFE - t) / 0.35, 0.0, 1.0)
		var w := font.get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at: Vector2 = (q.pos - origin) / k + Vector2(-w / 2.0, fs * 0.35)
		ci.draw_string_outline(font, at, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(4, fs / 6), Color(0, 0, 0, 0.85 * a))
		ci.draw_string(font, at, q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(q.color.lightened(0.25), a))


func _give(kind: String) -> void:
	match kind:
		"escudo":
			if not shield:
				shield = true
			elif inventory.size() < MAX_INVENTORY:
				_inv_add(kind)
		"vida":
			lives = mini(lives + 1, MAX_LIVES)
		"bomba":
			bombs = mini(bombs + 1, MAX_BOMBS)
		"refletor":   # liga na hora, não ocupa a arma nem o inventário
			reflect_t = REFLECT_T
		_:
			if weapon == "" and not hold_normal:
				weapon = kind
				weapon_t = float(POWERS[kind].dur)
			elif inventory.size() < MAX_INVENTORY:
				_inv_add(kind)   # guarda: entra quando o atual acabar (ou quando o jogador escolher)
			elif weapon != "":
				weapon_t += float(POWERS[kind].dur) * 0.5   # inventário cheio: estica o atual


## A arma atual acabou: entra a próxima do inventário (escudos ficam de reserva).
func _next_weapon() -> void:
	for i in inventory.size():
		var k: String = inventory[i]
		if k != "escudo":
			var t: float = _inv_take(i)[1]
			weapon = k
			weapon_t = t if t > 0.0 else float(POWERS[k].dur)
			_bus_play("bip", Vector2.INF, 1.2, -6.0)
			return


# ------------------------------------------------ inventário (com tempo guardado)

func _inv_sync() -> void:
	inv_t.resize(inventory.size())
	for i in inv_t.size():
		if inv_t[i] == null:
			inv_t[i] = 0.0


func _inv_add(kind: String, t := 0.0, at := -1) -> void:
	_inv_sync()
	if at < 0 or at > inventory.size():
		at = inventory.size()
	inventory.insert(at, kind)
	inv_t.insert(at, t)


## Tira o item i do inventário: [tipo, tempo que faltava (0 = cheio)].
func _inv_take(i: int) -> Array:
	_inv_sync()
	var out := [inventory[i], float(inv_t[i])]
	inventory.remove_at(i)
	inv_t.remove_at(i)
	return out


## O jogador escolheu a arma: slot = posição no inventário, ou -1 = tiro normal
## (guarda a atual pausada). A arma que sai volta para o lugar da escolhida,
## com o tempo que faltava. Escudo não se escolhe (entra sozinho).
func select_weapon(slot: int) -> bool:
	if group_mode() and lives <= 0:
		return false   # fantasma não troca
	if replica:   # convidado: pede ao anfitrião; a foto seguinte traz o resultado
		world.coop.request_weapon(slot)
		_sel_ms = Time.get_ticks_msec()
		_bus_play("bip", Vector2.INF, 1.6, -8.0)
		return true
	if slot < 0:
		if weapon == "":
			return false
		_inv_add(weapon, weapon_t, 0)
		weapon = ""
		weapon_t = 0.0
		hold_normal = true
	else:
		if slot >= inventory.size() or str(inventory[slot]) == "escudo":
			return false
		var got := _inv_take(slot)
		if weapon != "":
			_inv_add(weapon, weapon_t, slot)   # a de antes fica pausada no lugar da escolhida
		weapon = str(got[0])
		weapon_t = float(got[1]) if float(got[1]) > 0.0 else float(POWERS[weapon].dur)
		hold_normal = false
	if _swapped == "":   # só a minha arma faz o "pulinho" e o som na minha tela
		_sel_ms = Time.get_ticks_msec()
		_bus_play("bip", Vector2.INF, 1.6, -8.0)
	return true


func _update_pickups(delta: float, area: Rect2, ship: Vector2) -> void:
	# as naves (e quem pode pegar) uma vez por quadro, não uma vez por item:
	# na fase bônus são 100+ itens na tela
	var partners := partner_ships()
	var me_ok: bool = lives > 0 or not group_mode()
	var alive := ship_alive()
	var me_can: bool = alive and _lives_of("") > 0
	var pk_area := Rect2(area.position + Vector2(12, 12), area.size - Vector2(24, 24))
	var dying := state == "boss_dying"
	for i in range(pickups.size() - 1, -1, -1):
		var p: Dictionary = pickups[i]
		p.t += delta
		var who := ship
		var whose := ""
		var bd: float = p.pos.distance_squared_to(ship) if me_ok else INF
		for ps in partners:
			var dd: float = p.pos.distance_squared_to(ps[1])
			if dd < bd:
				bd = dd
				who = ps[1]
				whose = ps[0]
		var d: Vector2 = who - p.pos   # ímã de qualquer uma das naves
		var is_loot: bool = LOOT.has(p.kind)
		var pull := 150.0 if is_loot else 110.0
		if dying and (is_loot or POWERS.has(p.kind)) and p.t > 0.5:
			pull = 99999.0   # chefão caiu: a chuva de itens (e os power-ups) vem toda para a nave
		var can: bool = me_can if whose == "" else (alive and _lives_of(whose) > 0)   # fantasma não puxa item
		if can and d.length() < pull:   # ímã: perto da nave, vem sozinho
			p.vel = p.vel.lerp(d.normalized() * 320.0, minf(1.0, delta * 6.0))
		else:
			p.vel *= pow(0.4, delta)
		p.pos += p.vel * delta
		p.pos = p.pos.clamp(pk_area.position, pk_area.end)
		if can and d.length() < (POWER_R + 18.0 if p.kind in POWERS else 26.0):
			pickups.remove_at(i)
			if p.kind in POWERS:
				as_player(whose, _give.bind(p.kind))   # o item é de quem pegou
				world.spawn_glyphs(p.pos, POWERS[p.kind].name, POWERS[p.kind].color, 18)
				_bus_play("bip", p.pos, 0.8, 2.0)
				_bus_play("voar", p.pos, 1.8, -4.0)
			elif p.kind in LOOT:
				loot_got += 1
				score += int(p.value)
				_credit(whose, int(p.value))
				var lc: Color = LOOT[p.kind].color
				popup(p.pos, "+%d" % p.value, lc, int(POPUP_SIZE[p.kind]))
				match p.kind:
					"nota":
						_bus_play("bip", p.pos, 2.6 + 0.04 * (loot_got % 6), -5.0)
					"moeda":
						_bus_play("bip", p.pos, 2.0 + 0.03 * (loot_got % 8), -2.0)
					"gema":
						_bus_play("bip", p.pos, 1.5, 1.0)
						_bus_play("voar", p.pos, 2.2, -6.0)
					_:   # chip: os bipinhos de computador com dígitos caindo
						world.spawn_glyphs(p.pos, "0110", lc, 18, _bus())
			else:
				sweets += 1
				score += int(p.value)
				_credit(whose, int(p.value))
				_bus_play("bip", p.pos, 1.4 + 0.02 * (sweets % 20), -3.0)
			continue
		if p.t > p.life:
			pickups.remove_at(i)


func _draw_pickups(ci: CanvasItem, origin: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var sprites: EnemySprites = world.sprites if world and world.sprites and world.sprites.batch_pickups else null
	var batch := {}   # doces e coletáveis de pacote: imagem pronta, um lote por tipo
	for p in pickups:
		var c: Vector2 = p.pos - origin + Vector2(0, sin(time * 3.0 + p.seed) * 3.0)
		if p.life - p.t < 2.0 and int(p.t * 10.0) % 2 == 0:
			continue   # piscando: vai sumir
		if sprites and sprites.pickup_batch(batch, p, c, self):
			continue
		if p.kind in POWERS:
			_draw_power(ci, c, p, font)
		elif p.kind in LOOT:
			_draw_loot(ci, c, p)
		elif p.kind != "doce" and type_pack.has("@" + str(p.kind)):
			type_pack["@" + str(p.kind)].draw_pickup(ci, c, p, self)   # coletável de um pacote
		else:
			_draw_sweet(ci, c, p)
	if sprites:
		sprites.flush_pickups(ci, batch)


## Power-up: bola grande que pulsa, com raios girando e a cor passando pelo
## arco-íris (como nos jogos), e a letra do poder no meio.
const POWER_R := 30.0   ## um pouco maior que a nave

func _draw_power(ci: CanvasItem, c: Vector2, p: Dictionary, font: Font) -> void:
	var base: Color = POWERS[p.kind].color
	var hue := Color.from_hsv(fposmod(time * 0.9 + p.seed, 1.0), 0.75, 1.0)
	var col := base.lerp(hue, 0.55)
	var pulse := 1.0 + 0.16 * sin(time * 7.0 + p.seed)   # cresce e diminui macio e rápido
	var r := POWER_R * pulse
	# raios girando
	for k in 8:
		var a := time * 2.5 + k * TAU / 8.0
		var d := Vector2.from_angle(a)
		ci.draw_colored_polygon(PackedVector2Array([c + d.rotated(0.12) * r * 1.05, c + d * r * (1.5 + 0.15 * sin(time * 6.0 + k)), c + d.rotated(-0.12) * r * 1.05]), Color(col, 0.45))
	PedroDraw.dot(ci, c, r * 1.35, Color(col, 0.16))
	PedroDraw.dot(ci, c, r * 1.15, Color(col, 0.28))
	PedroDraw.dot(ci, c, r, Color(0.04, 0.03, 0.1, 0.95))
	ci.draw_arc(c, r, 0.0, TAU, 40, col, 5.0)
	ci.draw_arc(c, r * 0.8, time * 4.0, time * 4.0 + PI, 16, Color(1, 1, 1, 0.6), 2.0)
	var l: String = POWERS[p.kind].letter
	var fs := int(r * 1.2)
	var w := font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string_outline(font, c + Vector2(-w / 2.0, fs * 0.36), l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color.BLACK)
	ci.draw_string(font, c + Vector2(-w / 2.0, fs * 0.36), l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE.lerp(col, 0.35))
	# brilhinho piscando
	if int(time * 6.0 + p.seed * 3.0) % 3 == 0:
		var sp := c + Vector2(r * 0.6, -r * 0.7)
		ci.draw_line(sp - Vector2(8, 0), sp + Vector2(8, 0), Color.WHITE, 2.5)
		ci.draw_line(sp - Vector2(0, 8), sp + Vector2(0, 8), Color.WHITE, 2.5)


## Tela de instruções: um painel de vidro com o que é cada coisa.
## Cada item ocupa só a altura do seu texto (título + descrição bem juntos),
## com o ícone no meio dele: nada passa por cima de nada. Se não couber, a
## letra diminui até caber.
func _draw_help(ci: CanvasItem, font: Font, area: Rect2) -> void:
	ci.draw_rect(area, Color(0.0, 0.0, 0.04, 0.62))
	var touch: bool = world.touch_mode() if world.has_method("touch_mode") else DisplayServer.is_touchscreen_available()
	var lines := help_lines(touch)
	var pw := minf(640.0, area.size.x - 24.0)
	var tx_off := 76.0                       # onde começa o texto (à direita do ícone)
	var text_w := pw - tx_off - 16.0
	var fs := (13 if pw < 480.0 else 15) + (2 if touch else 0)   # no toque, letra maior
	var heights: Array = []
	var ph := 0.0
	while true:
		heights.clear()
		var total := 0.0
		for l in lines:
			var dh := font.get_multiline_string_size(l[2], HORIZONTAL_ALIGNMENT_LEFT, text_w, fs - 1).y
			var h := maxf(fs + 3.0 + dh, 34.0) + 8.0   # título + descrição + respiro
			heights.append(h)
			total += h
		ph = 88.0 + total
		if ph <= area.size.y - 86.0 or fs <= 10:
			break
		fs -= 1
	# um pouco acima do centro: embaixo ficam os botões (Sair da missão, Ajustes, Falar)
	var py := clampf(area.get_center().y - ph / 2.0 - 30.0, area.position.y + 6.0, maxf(area.position.y + 6.0, area.end.y - ph - 76.0))
	var panel := Rect2(area.get_center().x - pw / 2.0, py, pw, ph)
	var base := StyleBoxFlat.new()   # vidro escuro: o que está atrás aparece só de leve
	base.bg_color = Color(0.03, 0.05, 0.14, 0.82)
	base.set_corner_radius_all(16)
	ci.draw_style_box(base, panel)
	_glass(ci, panel)
	_text(ci, font, Vector2(panel.get_center().x, panel.position.y + 34.0), "COMO JOGAR", 24, Color(0.75, 0.95, 1.0))
	var y := panel.position.y + 54.0
	var asc := font.get_ascent(fs + 1)
	for i in lines.size():
		var h: float = heights[i]
		_help_icon(ci, lines[i][0], Vector2(panel.position.x + 40.0, y + (h - 8.0) / 2.0))
		var tx := panel.position.x + tx_off
		_text_left(ci, font, Vector2(tx, y + asc), lines[i][1], fs + 1, Color(1.0, 0.9, 0.5))
		ci.draw_multiline_string(font, Vector2(tx, y + fs + 3.0 + font.get_ascent(fs - 1)), lines[i][2],
			HORIZONTAL_ALIGNMENT_LEFT, text_w, fs - 1, -1, Color(1, 1, 1, 0.85))
		y += h
	var blink := 0.75 + 0.25 * sin(time * 4.0)
	var go_txt := ("Toque para começar" if touch else "Clique para começar") if not loading else "Preparando o jardim..."
	_text(ci, font, Vector2(panel.get_center().x, panel.end.y - 14.0), go_txt, 17, Color(0.6, 1.0, 0.7, blink) if not loading else Color(1.0, 0.9, 0.6, 0.9))


## O texto da tela "Como jogar" (em grupo, mais duas linhas sobre a sala).
func help_lines(touch: bool) -> Array:
	var lines := [
		["nave", "Voar", "Arraste o dedo em qualquer lugar da tela. Seu inseto mira e atira sozinho." if touch else "WASD ou setas movem, o mouse mira, clique ou Espaço atira."],
		["inimigo", "Bichos do jardim", "Formigas, vespas, lagartas e outros bichos chegam em ondas. No fim de cada fase vem um chefão. Os rasteiros, lá embaixo, só são acertados de perto."],
		["power", "Power-ups", "Triplo, rápido, laser, espalhado, teleguiado, ricochete, raio, relâmpago, ajudantes, robôs (balançam presos em braços: mexa o inseto para mirar com eles), ajudante guiado (arraste ele com o dedo para onde quiser), canhão (segure para carregar, solte para disparar), escudo refletor (5 s devolvendo os tiros), fragmentação, escudo e vida. Os que você pega ficam guardados no canto de cima. Toque numa arma para trocar (a outra fica pausada); toque na que está em uso para voltar ao tiro normal." if touch else "Os que você pega ficam guardados no canto de cima. Clique numa arma ou tecle 1 a 6 para trocar (a outra fica pausada); Q volta ao tiro normal."],
		["itens", "Pontos", "Pegue as moedas, as gemas e os outros prêmios que caem."],
		["bomba", "Bombas", "Ficam no canto de baixo. Toque nelas para explodir tudo em volta." if touch else "Ficam no canto de baixo. Tecla B ou clique nelas para explodir tudo em volta."],
		["vida", "Vidas", "Você começa com 3 (até 5). Encostar num bicho ou num tiro tira uma."],
	]
	if no_desktop():
		lines.insert(4, ["icone", "Presentes", "Cada onda vencida manda um presente, e a cada 10 bichos derrubados cai um power-up."])
	else:
		lines.insert(4, ["icone", "Ícones e janelas", "Atire neles! Girando ou apanhando muito, soltam prêmios."])
	if group_mode():
		lines.append(["nave2", "Em grupo", "Cada um tem suas vidas, armas e pontos. Sem vidas, vira fantasma: encoste num amigo por 3 segundos para ele te trazer de volta."])
		lines.append(["fala", "Falar", ("No botão Falar: falas rápidas, marcar um lugar e dar seu power-up ao amigo mais perto." if PedroEdition.play()
			else "No botão Falar: falas rápidas, escrever, marcar um lugar e dar seu power-up ao amigo mais perto.")])
	return lines


## Vidro: fundo claro bem transparente, borda fina e um brilho em cima. Só retângulos.
func _glass(ci: CanvasItem, r: Rect2) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.55, 0.75, 1.0, 0.13)
	sb.border_color = Color(0.8, 0.92, 1.0, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(16)
	ci.draw_style_box(sb, r)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(1, 1, 1, 0.07)
	shine.set_corner_radius_all(16)
	ci.draw_style_box(shine, Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4.0, 40.0)))


func _help_icon(ci: CanvasItem, kind: String, c: Vector2) -> void:
	match kind:
		"nave":   # o inseto escolhido
			InsectArt.draw(ci, InsectArt.current(), c, Vector2.UP, time, 0.9)
		"inimigo":
			var e := {"type": "olhudo", "t": 1.0, "r": 18.0, "seed": 0.3, "flash": 0.0, "pos": c, "vel": Vector2.ZERO,
				"boss": false, "hp": 1, "maxhp": 1, "spin": 0.0, "cool": 0.0, "goal": c, "goal_t": 0.0, "trail": [], "bite": 0.0, "win": null}
			if types.has("olhudo"):   # a vespa (ela mesma posiciona o desenho em c)
				e.r = 15.0
				_draw_enemy_shape(ci, e, c + Vector2(4, 2), c + Vector2(0, 100))
			else:
				PedroDraw.dot(ci, c, 14.0, Color(0.6, 1.0, 0.4))
		"power":
			_xf(ci, c, 0.0, Vector2(0.55, 0.55))
			_draw_power(ci, Vector2.ZERO, {"kind": "triplo", "seed": 0.0}, ThemeDB.fallback_font)
			_xf_reset(ci)
		"itens":
			_draw_loot(ci, c + Vector2(-12, -8), {"kind": "nota", "seed": 0.2})
			_draw_loot(ci, c + Vector2(10, -8), {"kind": "moeda", "seed": 0.0})
			_draw_loot(ci, c + Vector2(-10, 12), {"kind": "gema", "seed": 0.0})
			_xf(ci, c + Vector2(12, 12), 0.0, Vector2(0.7, 0.7))
			_draw_loot(ci, Vector2.ZERO, {"kind": "chip", "seed": 0.0})
			_xf_reset(ci)
		"bomba":
			PedroDraw.dot(ci, c + Vector2(0, 3), 12.0, Color(0.15, 0.15, 0.2))
			ci.draw_arc(c + Vector2(0, 3), 12.0, 0.0, TAU, 24, Color(1.0, 0.55, 0.25), 1.5)
			ci.draw_line(c + Vector2(0, -9), c + Vector2(6, -15), Color(0.8, 0.7, 0.5), 2.0)
			PedroDraw.dot(ci, c + Vector2(7, -16), 3.0, Color(1.0, 0.85, 0.3))
		"icone":
			var a := sin(time * 3.0) * 0.6
			_xf(ci, c, a)
			ci.draw_rect(Rect2(-14, -14, 28, 28), Color(0.2, 0.3, 0.6))
			ci.draw_rect(Rect2(-14, -14, 28, 28), Color(0.7, 0.85, 1.0), false, 2.0)
			_xf_reset(ci)
		"nave2":
			for k in 2:
				var o := c + Vector2(-9 + 18 * k, 2 - 4 * k)
				var col2 := Color(0.6, 0.9, 1.0) if k == 0 else Color(1.0, 0.65, 0.3)
				ci.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -12), o + Vector2(9, 10), o + Vector2(0, 5), o + Vector2(-9, 10)]), col2)
		"fala":
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 1, 1, 0.92)
			sb.set_corner_radius_all(7)
			ci.draw_style_box(sb, Rect2(c + Vector2(-16, -13), Vector2(32, 20)))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 6), c + Vector2(4, 6), c + Vector2(-8, 15)]), Color(1, 1, 1, 0.92))
			for k in 3:
				PedroDraw.dot(ci, c + Vector2(-8 + 8 * k, -3), 2.5, Color(0.15, 0.18, 0.28))
		_:
			var col := Color(1.0, 0.3, 0.5)
			PedroDraw.dot(ci, c + Vector2(-6, -4), 8.0, col)
			PedroDraw.dot(ci, c + Vector2(6, -4), 8.0, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -1), c + Vector2(13, -1), c + Vector2(0, 14)]), col)


## Lugares do inventário no espaço do HUD (já dividido pela escala), da
## direita para a esquerda: [centro, raio, id, tipo, ativo]. id: "arma" (a
## ativa), "escudo" (o que está ligado) ou a posição no inventário.
func _inv_layout(right: Vector2) -> Array:
	var items: Array = []
	if weapon != "":
		items.append(["arma", weapon, true])
	if shield:
		items.append(["escudo", "escudo", true])
	for i in inventory.size():
		items.append([i, str(inventory[i]), false])
	var out: Array = []
	var x := right.x
	var big := _touch_ui()   # no toque os ícones são maiores (dá para acertar com o dedo)
	for it in items:
		var r := (22.0 if it[2] else 18.0) if big else (17.0 if it[2] else 13.0)
		out.append([Vector2(x - r, right.y), r, it[0], it[1], it[2]])
		x -= r * 2.0 + 8.0
	return out


## Onde fica o inventário (lado direito, na linha dos corações), no espaço do HUD.
func _inv_right(area_local: Rect2) -> Vector2:
	var hearts := maxi(LIVES, lives)
	return Vector2(area_local.end.x - 26.0 - hearts * 30.0 - 4.0, area_local.position.y + 8.0 + 42.0)


## Toque/clique no inventário (ponto global): troca de arma. Devolve true se
## o toque caiu num ícone (aí ele não pilota a nave).
func try_inventory_tap(pt: Vector2) -> bool:
	if world == null or not state in ["wave", "pause", "boss", "bonus", "intro", "boss_dying"]:
		return false
	var area: Rect2 = world.hud_area()
	var k := hud_scales(world.play_area().size).x
	var origin: Vector2 = world.fx_layer.get_global_rect().position
	var al := Rect2((area.position - origin) / k, area.size / k)
	var p := (pt - origin) / k
	# o ícone mais perto do dedo, numa faixa generosa: o dedo cobre o ícone e
	# costuma cair um pouco abaixo dele
	var best: Array = []
	var best_d := INF
	for s in _inv_layout(_inv_right(al)):
		var c: Vector2 = s[0]
		var r: float = s[1]
		var dx := absf(p.x - c.x)
		var dy := p.y - c.y
		if dx < r + 6.0 and dy > -(r + 14.0) and dy < r + 26.0:
			var dd := p.distance_to(c)
			if dd < best_d:
				best_d = dd
				best = s
	if best.is_empty():
		return false
	if best[2] is int:
		select_weapon(best[2])
	elif str(best[2]) == "arma":
		select_weapon(-1)
	return true   # escudo: só não deixa o toque mexer a nave


func _touch_ui() -> bool:
	return world != null and world.has_method("touch_mode") and world.touch_mode()


## Tecla 1..6: a arma guardada nessa posição (só armas, na ordem do inventário).
func select_weapon_key(n: int) -> bool:
	var count := 0
	for i in inventory.size():
		if str(inventory[i]) != "escudo":
			count += 1
			if count == n:
				return select_weapon(i)
	return false


## Inventário no canto de cima à direita, embaixo dos corações: a arma ativa
## (maior, com brilho e o anel do tempo que falta) e, à esquerda dela, as
## guardadas, apagadas e com o anel parado do tempo que ainda têm. Toque numa
## para trocar; toque na ativa para voltar ao tiro normal e guardar todas.
func _draw_inventory(ci: CanvasItem, font: Font, right: Vector2) -> void:
	var lay := _inv_layout(right)
	if lay.is_empty():
		return
	_inv_sync()
	for s in lay:
		var kind: String = s[3]
		var active: bool = s[4]
		var col: Color = POWERS[kind].color
		var r: float = s[1]
		var c: Vector2 = s[0]
		var a := 1.0 if active else 0.55
		if str(s[2]) == "arma":
			var pop := maxf(0.0, 1.0 - float(Time.get_ticks_msec() - _sel_ms) / 300.0)
			r *= 1.0 + 0.35 * pop   # "pulinho" ao escolher
			PedroDraw.dot(ci, c, r + 9.0, Color(col, 0.18))   # brilho da escolhida
			PedroDraw.dot(ci, c, r + 5.0, Color(col, 0.22))
		PedroDraw.dot(ci, c, r + 3.0, Color(0, 0, 0, 0.55 * a))
		PedroDraw.dot(ci, c, r, Color(0.06, 0.05, 0.12, 0.95 * a))
		if str(s[2]) == "arma":
			var left := clampf(weapon_t / float(POWERS[kind].dur), 0.0, 1.0)
			ci.draw_arc(c, r, 0.0, TAU, 32, Color(col, 0.25), 3.5)
			ci.draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * left, 32, col, 3.5)
		elif s[2] is int and kind != "escudo" and float(inv_t[s[2]]) > 0.0:
			var left := clampf(float(inv_t[s[2]]) / float(POWERS[kind].dur), 0.0, 1.0)   # pausada
			ci.draw_arc(c, r, 0.0, TAU, 32, Color(col, 0.2), 2.0)
			ci.draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * left, 32, Color(col, 0.6), 2.0)
		else:
			ci.draw_arc(c, r, 0.0, TAU, 32, Color(col, 1.0 if active else 0.6), 2.5)
		var l: String = POWERS[kind].letter
		var fs := int(r * 1.15)
		var w := font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_string(font, c + Vector2(-w / 2.0, fs * 0.36), l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE.lerp(col, 0.3) * Color(1, 1, 1, a))
	if weapon != "":   # nome da arma ativa embaixo
		var nm: String = POWERS[weapon].name
		var nw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		_text_left(ci, font, Vector2(right.x - nw, right.y + 32.0), nm, 12, POWERS[weapon].color)


## Moeda girando (achata no eixo x), gema alienígena e chip de computador.
func _draw_loot(ci: CanvasItem, c: Vector2, p: Dictionary) -> void:
	var col: Color = LOOT[p.kind].color
	match p.kind:
		"nota":   # dinheirinho: notinha verde balançando
			var ang: float = sin(time * 6.0 + p.seed * 5.0) * 0.5 + p.seed
			_xf(ci, c, ang, Vector2(1.0, 0.55 + 0.45 * absf(sin(time * 4.0 + p.seed))))
			PedroDraw.box(ci, Rect2(-9, -5, 18, 10), col.darkened(0.45))
			PedroDraw.box(ci, Rect2(-8, -4, 16, 8), col)
			PedroDraw.dot(ci, Vector2.ZERO, 2.6, col.darkened(0.35))
			_xf_reset(ci)
		"moeda":
			var sx := absf(cos(time * 5.0 + p.seed)) * 0.85 + 0.15
			_xf(ci, c, 0.0, Vector2(sx, 1.0))
			PedroDraw.dot(ci, Vector2.ZERO, 9.0, col.darkened(0.35))
			PedroDraw.dot(ci, Vector2.ZERO, 7.5, col)
			PedroDraw.box(ci, Rect2(-1.5, -4.5, 3.0, 9.0), col.darkened(0.3))
			PedroDraw.dot(ci, Vector2(-3, -3), 2.0, Color(1, 1, 1, 0.75))
			_xf_reset(ci)
		"gema":
			var r := 10.0 + sin(time * 8.0 + p.seed) * 1.2
			var pts := PackedVector2Array([c + Vector2(0, -r * 1.2), c + Vector2(r, -r * 0.2), c + Vector2(0, r * 1.2), c + Vector2(-r, -r * 0.2)])
			PedroDraw.dot(ci, c, r * 1.6, Color(col, 0.18))
			ci.draw_colored_polygon(pts, col.darkened(0.2))
			ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], c, pts[3]]), col.lightened(0.25))
			PedroDraw.dot(ci, c + Vector2(-2, -4), 2.0, Color.WHITE)
		_:
			var h := 9.0
			PedroDraw.dot(ci, c, 18.0, Color(col, 0.12 + 0.08 * sin(time * 10.0 + p.seed)))
			for k in 3:
				var o := -5.0 + k * 5.0
				for sd in [-1.0, 1.0]:
					ci.draw_line(c + Vector2(sd * h, o), c + Vector2(sd * (h + 4.0), o), Color(1.0, 0.8, 0.3), 2.0)
					ci.draw_line(c + Vector2(o, sd * h), c + Vector2(o, sd * (h + 4.0)), Color(1.0, 0.8, 0.3), 2.0)
			ci.draw_rect(Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), Color(0.08, 0.25, 0.15))
			ci.draw_rect(Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), col, false, 1.5)
			ci.draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), col.lightened(0.2))


## O desenho parado de cada item de tesouro (vira imagem pronta; o balanço da
## notinha, o giro da moeda e o pulo da gema são feitos mexendo na imagem).
func draw_loot_icon(ci: CanvasItem, c: Vector2, kind: String) -> void:
	var col: Color = LOOT[kind].color
	match kind:
		"nota":
			PedroDraw.box(ci, Rect2(c + Vector2(-9, -5), Vector2(18, 10)), col.darkened(0.45))
			PedroDraw.box(ci, Rect2(c + Vector2(-8, -4), Vector2(16, 8)), col)
			PedroDraw.dot(ci, c, 2.6, col.darkened(0.35))
		"moeda":
			PedroDraw.dot(ci, c, 9.0, col.darkened(0.35))
			PedroDraw.dot(ci, c, 7.5, col)
			PedroDraw.box(ci, Rect2(c + Vector2(-1.5, -4.5), Vector2(3.0, 9.0)), col.darkened(0.3))
			PedroDraw.dot(ci, c + Vector2(-3, -3), 2.0, Color(1, 1, 1, 0.75))
		"gema":
			var r := 10.0
			var pts := PackedVector2Array([c + Vector2(0, -r * 1.2), c + Vector2(r, -r * 0.2), c + Vector2(0, r * 1.2), c + Vector2(-r, -r * 0.2)])
			PedroDraw.dot(ci, c, r * 1.6, Color(col, 0.18))
			ci.draw_colored_polygon(pts, col.darkened(0.2))
			ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], c, pts[3]]), col.lightened(0.25))
			PedroDraw.dot(ci, c + Vector2(-2, -4), 2.0, Color.WHITE)
		_:
			var h := 9.0
			PedroDraw.dot(ci, c, 18.0, Color(col, 0.14))
			for k in 3:
				var o := -5.0 + k * 5.0
				for sd in [-1.0, 1.0]:
					ci.draw_line(c + Vector2(sd * h, o), c + Vector2(sd * (h + 4.0), o), Color(1.0, 0.8, 0.3), 2.0)
					ci.draw_line(c + Vector2(o, sd * h), c + Vector2(o, sd * (h + 4.0)), Color(1.0, 0.8, 0.3), 2.0)
			ci.draw_rect(Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), Color(0.08, 0.25, 0.15))
			ci.draw_rect(Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), col, false, 1.5)
			ci.draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), col.lightened(0.2))


## Como a imagem pronta do tesouro se mexe agora: [giro, escala].
func loot_motion(p: Dictionary) -> Array:
	match p.kind:
		"nota":
			return [sin(time * 6.0 + p.seed * 5.0) * 0.5 + p.seed, Vector2(1.0, 0.55 + 0.45 * absf(sin(time * 4.0 + p.seed)))]
		"moeda":
			return [0.0, Vector2(absf(cos(time * 5.0 + p.seed)) * 0.85 + 0.15, 1.0)]
		"gema":
			var k := (10.0 + sin(time * 8.0 + p.seed) * 1.2) / 10.0
			return [0.0, Vector2(k, k)]
	return [0.0, Vector2.ONE]


## Docinho que cai dos doces da fase bônus (bala embrulhada, colorida).
func _draw_sweet(ci: CanvasItem, c: Vector2, p: Dictionary) -> void:
	var cols := [Color(1.0, 0.4, 0.6), Color(0.5, 0.9, 1.0), Color(1.0, 0.85, 0.3), Color(0.6, 1.0, 0.5), Color(0.8, 0.55, 1.0)]
	var col: Color = cols[int(p.seed * 10.0) % cols.size()]
	var a: float = p.t * 3.0 + p.seed
	var d := Vector2.from_angle(a)
	var n := d.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([c + d * 6, c + d * 11 + n * 4, c + d * 11 - n * 4]), col.lightened(0.3))
	ci.draw_colored_polygon(PackedVector2Array([c - d * 6, c - d * 11 + n * 4, c - d * 11 - n * 4]), col.lightened(0.3))
	PedroDraw.dot(ci, c, 6.0, col)
	PedroDraw.dot(ci, c + Vector2(-2, -2), 2.0, Color(1, 1, 1, 0.7))


# ================================================================ ondas

func _spawn_wave(i: int) -> void:
	wave = i
	state = "wave"
	var list: Array = cur.waves[i]
	var fresh := new_powers() if i == 0 else []
	if fresh.is_empty():
		_banner("Onda %d de %d" % [i + 1, cur.waves.size()], "", 1.0)
	else:   # arma nova estreando: avisa e solta ela logo no começo
		var names := ", ".join(fresh.map(func(k): return POWERS[k].name))
		_banner("Onda %d de %d" % [i + 1, cur.waves.size()], "Arma nova: " + names + "!", 2.5)
		var top: Rect2 = world.play_area()
		for k in fresh.size():
			spawn_pickup(fresh[k], Vector2(top.get_center().x + (k - (fresh.size() - 1) / 2.0) * 120.0, top.position.y + top.size.y * 0.3), 0, Vector2(0, 30))
	var k := 0
	var more := 1.0 + 0.25 * (group_n() - 1)   # grupo: +25% de inimigos por nave a mais
	while k < list.size():
		for n in roundi(int(list[k + 1]) * more):
			spawn_enemy(list[k], _edge_point(), n * 0.25)
		k += 2


## Chefões mais resistentes: +20% em todos e cada chefão seguinte (na ordem
## das fases) +15% sobre o anterior: 1º ×1,20, 2º ×1,38, 3º ×1,59...
const BOSS_HP_BASE := 1.2
const BOSS_HP_STEP := 1.15


func boss_hp(base_hp: int) -> int:
	var before := 0
	var lv := levels()
	for i in mini(level, lv.size()):
		if str(lv[i].get("boss", "")) != "":
			before += 1
	return ceili(base_hp * BOSS_HP_BASE * pow(BOSS_HP_STEP, before))


func _spawn_boss() -> void:
	var id: String = cur.boss
	var info: Dictionary = bosses[id]
	var area: Rect2 = world.play_area()
	var hp := ceili(boss_hp(info.hp) * (1.0 + 0.6 * (group_n() - 1)))   # grupo: chefão aguenta mais
	boss = {
		"type": id, "boss": true, "pos": Vector2(area.get_center().x, area.position.y + info.r + 30.0),
		"vel": Vector2.ZERO, "hp": hp, "maxhp": hp, "r": info.r, "t": 0.0,
		"cool": 2.0, "cool2": 4.0, "flash": 0.0, "phase": 1, "goal": area.get_center(),
		"seed": rng.randf() * 10.0, "spin": 0.0, "trail": [],
	}
	enemies.append(boss)
	state = "boss"
	_banner("CHEFÃO", info.name, 2.0)
	_bus_play("explosao", boss.pos, 0.45)


func spawn_enemy(type: String, pos: Vector2, delay := 0.0) -> Dictionary:
	var info: Dictionary = types[type]
	var hp := ceili(int(info.hp) * (1.0 + 0.15 * (group_n() - 1)))   # grupo: +15% de vida por nave a mais
	var e := {
		"type": type, "boss": false, "pos": pos, "hp": hp, "maxhp": hp, "r": info.r,
		"vel": Vector2.from_angle(rng.randf() * TAU) * info.speed, "t": -delay,
		"cool": rng.randf_range(1.0, 2.5), "flash": 0.0, "seed": rng.randf() * 10.0,
		"goal": pos, "goal_t": 0.0, "win": null, "bite": 0.0, "spin": rng.randf() * TAU, "trail": [],
	}
	if type in GROUND and world:
		e.r0 = info.r
		var a: Rect2 = world.play_area()
		var top := a.position.y + a.size.y * GROUND_TOP
		# nasce num lugar qualquer do chão, do fundo (lá perto do horizonte) até a frente
		e.pos.y = rng.randf_range(top + 12.0, a.end.y - e.r0 * 1.5)
		if (type in LOW_TYPES and rng.randf() < LOW_SHARE) or rng.randf() < float(GardenBugs.LOW.get(type, GardenBugs3.LOW.get(type, GardenBugs4.LOW.get(type, 0.0)))):
			# rasteira: fica sempre lá embaixo, encostada na grama da frente
			# (o jogador tem que descer até a base da tela para pegar)
			e.low = true
			e.pos.y = rng.randf_range(_low_top(a), a.end.y - e.r0 * 0.5)
			if type == "minhoca_terra":
				e.under = true
			if type == "minhoca":   # minhoca: bem na base, no último pedacinho do chão
				e.pos.y = a.end.y - e.r0 * rng.randf_range(1.8, 2.4)
		if type in ["minhoca", "larvinha"]:   # ficam paradas: longe das flores/cogumelos (não "se escondem" atrás)
			var bg = world.desktop.mission_bg if world.desktop else null
			for k in 8:
				if bg == null or bg.flower_hit(e.pos - Vector2(60, 0), e.pos + Vector2(60, 0)) < 0:
					break
				e.pos.x = rng.randf_range(a.position.x + 40.0, a.end.x - 40.0)
		e.gpos = e.pos   # nasce num ponto do chão (sem câmera)
		_ground(e, a)
	enemies.append(e)
	return e


## Um ponto perto de uma borda da área útil (eles "chegam" por um portal).
func _edge_point() -> Vector2:
	var a: Rect2 = world.play_area().grow(-30.0)
	match rng.randi() % 4:
		0:
			return Vector2(rng.randf_range(a.position.x, a.end.x), a.position.y)
		1:
			return Vector2(rng.randf_range(a.position.x, a.end.x), a.end.y)
		2:
			return Vector2(a.position.x, rng.randf_range(a.position.y, a.end.y))
		_:
			return Vector2(a.end.x, rng.randf_range(a.position.y, a.end.y))


## Grupo: pontos para quem fez (`id` "" = quem está nos campos agora).
func _credit(id: String, pts: int) -> void:
	if not group_mode():
		return
	_add_score_of(id if id != "" else _swapped, pts)


## Pontos para o jogador `id` (ABSOLUTO: "" = o anfitrião), com ou sem troca.
func _add_score_of(id: String, pts: int) -> void:
	if id == _swapped:
		my_score += pts
	elif id == "":
		kits[_swapped].my_score += pts   # o meu está guardado no kit trocado
	elif kits.has(id):
		kits[id].my_score += pts


## Quem está agindo agora (ABSOLUTO: "" = o anfitrião): o dono do tiro sendo
## testado, ou de quem é o kit trocado (bomba, raio...).
func _actor() -> String:
	return shooter if shooter != "" else _swapped


func _stat(id: String, key: String) -> void:
	if group_mode() and world.coop.is_host():
		world.coop.stat(id, key)


func _kill(i: int) -> void:
	var e: Dictionary = enemies[i]
	enemies.remove_at(i)
	GardenBugs3.on_kill(self, e)   # percevejo solta fedor...
	if not replica and InsectAlbum.mark(str(e.type)):   # bicho novo no Álbum dos Insetos
		popup(e.pos + Vector2(0, -float(e.r) - 34.0), "Novo no álbum!", Color(0.6, 1.0, 0.6), 22)
	var pts: int = bosses[e.type].score if e.boss else types[e.type].score
	score += pts
	_credit(shooter, pts)
	if group_mode():
		_stat(_actor(), "abates")
		var by: Dictionary = e.get("by", {})
		if by.size() >= 2:   # COMBO: derrubado por 2+ naves juntas, bônus para cada uma
			var bonus := maxi(5, (pts / 4) if e.boss else (pts / 2))
			for id in by:
				_add_score_of(id, bonus)
				score += bonus
				_stat(id, "combos")
			popup(e.pos + Vector2(0, -20), "COMBO x%d! +%d" % [by.size(), bonus], Color(1.0, 0.85, 0.3), 22)
	world.spawn_explosion(e.pos, e.r / 14.0)
	if world.has_method("fx_death"):   # Jardim: pedacinhos e poeira (partículas do Godot)
		world.fx_death(e.pos, _color_of(e.type), e.has("r0"), e.boss or types.get(e.type, {}).get("big", false))
	world.spawn_glyphs(e.pos, "+%d" % pts, _color_of(e.type), 18 if not e.boss else 30)
	_bus_play("explosao", e.pos, 1.5 if not e.boss else 0.5)
	# de vez em quando, no meio dos estrondos, os bipinhos de computador com
	# números caindo (o mesmo efeito do nome que cai da PedroStore): chefão
	# sempre, inimigo grande às vezes, os outros raramente
	var bits := 0
	if e.boss:
		bits = 10
	elif types.get(e.type, {}).get("big", false):
		bits = 5 if rng.randf() < 0.45 else 0
	elif rng.randf() < 0.1:
		bits = 3
	if bits > 0:
		var txt := ""
		for k in bits:
			txt += "1" if rng.randf() < 0.5 else "0"
		world.spawn_glyphs(e.pos + Vector2(0, -e.r), txt, Color(0.55, 1.0, 0.6), 20 if not e.boss else 26, _bus())
	if e.type == "cristal":
		for n in 3:
			var s := spawn_enemy("lasca", e.pos, 0.0)
			s.t = 0.4
			s.vel = Vector2.from_angle(TAU * n / 3.0 + rng.randf()) * types.lasca.speed
	if type_pack.has(e.type) and type_pack[e.type].has_method("on_kill"):
		type_pack[e.type].on_kill(self, e)
	# AJUDA: muito tempo só com o tiro simples, este bicho solta uma arma forte
	if not e.boss and not types.get(e.type, {}).get("harmless", false) and _plain_t >= (HELP_AFTER_BOSS if state == "boss" else HELP_AFTER):
		_plain_t = 0.0
		drop_strong(e.pos)
		popup(e.pos + Vector2(0, -30), "AJUDA!", Color(1.0, 0.9, 0.35), 28)
	# power-ups: chefão sempre solta; inimigo grande às vezes
	if e.boss:
		drop_power(e.pos + Vector2(-20, 0))
		drop_power(e.pos + Vector2(20, 0), "vida" if lives < LIVES else "")
	elif types.get(e.type, {}).get("big", false) and rng.randf() < BIG_DROP * (NO_DESK_DROP if no_desktop() else 1.0):
		drop_power(e.pos)
	elif no_desktop() and not types.get(e.type, {}).get("harmless", false):
		_streak += 1
		if _streak >= STREAK_DROP:   # sequência de abates: power-up de presente
			_streak = 0
			drop_power(e.pos)
			world.spawn_glyphs(e.pos, "!", Color(1.0, 0.9, 0.3), 26)
	# itens de pontos: chefão faz chuva, grande solta vários, pequeno às vezes 1
	if e.boss:
		drop_loot(e.pos, 14, 0.5)
	elif types.get(e.type, {}).get("big", false):
		drop_loot(e.pos, rng.randi_range(2, 4), 0.15)
	elif not types.get(e.type, {}).get("harmless", false) and rng.randf() < SMALL_LOOT * (NO_DESK_LOOT if no_desktop() else 1.0):
		drop_loot(e.pos, 1 + (1 if no_desktop() and rng.randf() < 0.3 else 0))
	if not e.boss and not types.get(e.type, {}).get("harmless", false) and rng.randf() < NOTE_DROP:
		drop_loot(e.pos, 1, 0.0, "nota")   # quase todo inimigo solta um dinheirinho
	if e.boss:
		boss.hp = 0


# ================================================================ comportamento

func _update_enemy(e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> void:
	if e.has("gpos"):   # bicho de chão: anda junto com o chão do cenário (câmera)
		e.pos = _bg_ground_to_screen(e.gpos)
	e.t += delta
	e.flash -= delta
	if e.t < 0.0:
		return   # ainda não chegou (portal abrindo)
	if e.boss:
		_update_boss(e, delta, area, ship)
	else:
		var info: Dictionary = types[e.type]
		var sp: float = info.speed
		var to_ship: Vector2 = ship - e.pos
		match e.type:
			"gosma":
				e.vel = e.vel.rotated(sin(time * 1.3 + e.seed) * delta * 1.5)
				e.vel = e.vel.normalized() * sp * (0.6 + 0.6 * absf(sin(time * 3.0 + e.seed)))
			"olhudo":
				_wasp_depth(e, delta)
				e.goal_t -= delta
				if e.goal_t <= 0.0:
					e.goal = Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
					e.goal_t = 3.0
				e.vel = e.vel.lerp((e.goal - e.pos).limit_length(sp), delta * 1.5)
			"disquinho":
				if absf(e.vel.x) < sp * 0.6:
					e.vel.x = sp * (1.0 if e.vel.x >= 0.0 else -1.0)
				e.vel.y = cos(time * 2.5 + e.seed) * 90.0
			"polvo":
				e.vel = e.vel.lerp(to_ship.limit_length(sp) + Vector2(0, sin(time * 2.0 + e.seed) * 40.0), delta)
			"cristal", "lasca":
				e.spin += delta * 3.0
				e.vel = e.vel.normalized() * sp
			"mastigador":
				_update_biter(e, delta, ship)
			"lagarta", "lesminha", "minhoca", "minhoca_terra", "mosquito", "caramujo", "sapo", "aranha", "centopeia", "passarinho", "tatuzinho", "grilo", "mariposa", "mede_palmo", "rola_mel", "vespinha", "formiga_soldado", "formiga_alada", "larvinha", "morceguinho":
				GardenBugs.update(self, e, delta, area, ship)
			_:
				if GardenBugs3.update(self, e, delta, area, ship):
					pass
				elif type_pack.has(e.type):
					type_pack[e.type].update_enemy(self, e, delta, area, ship)
		if hazard.has("order"):   # Toca do Cérebro: ordens do Cérebro para todos
			GardenBugs4.order_tweak(self, e, delta, ship)
		e.pos += e.vel * delta
		if e.has("r0"):
			_ground(e, area)   # bicho de chão: bate nas bordas do CHÃO (não da tela)
		else:
			_bounce(e, area)
		# tiros
		if info.shoot > 0.0 and ship_alive() and e.t > 1.0 and in_plane(e):
			e.cool -= delta
			if e.cool <= 0.0:
				e.cool = info.shoot * rng.randf_range(0.8, 1.25)
				match e.type:
					"olhudo":
						_shoot(e.pos, to_ship.normalized() * 210.0, Color(1.0, 0.35, 0.5))
					"disquinho":
						_shoot(e.pos, (Vector2.DOWN * 2.0 + to_ship.normalized()).normalized() * 240.0, Color(0.4, 1.0, 1.0))
					"aranha":   # bolinha de teia
						_shoot(e.pos, (to_ship.normalized() + Vector2.DOWN).normalized() * 170.0, Color(0.95, 0.95, 1.0), 6.0)
					"mosquito":   # picadinha rápida
						_shoot(e.pos, to_ship.normalized() * 260.0, Color(1.0, 0.5, 0.45), 4.0)
					"polvo":
						for a in [-0.3, 0.0, 0.3]:
							_shoot(e.pos, to_ship.normalized().rotated(a) * 180.0, Color(1.0, 0.45, 0.85), 6.0)


## Vespa: no plano balança devagar para dentro e para fora; a cada 9-16 s dá um
## rasante pela frente da tela ou some um pouco para trás, e volta.
func _wasp_depth(e: Dictionary, delta: float) -> void:
	e.zt = float(e.get("zt", rng.randf_range(6.0, 12.0))) - delta
	var zst := str(e.get("zst", ""))
	if zst == "" and e.zt <= 0.0:
		e.zst = "fora"
		e.zgo = 0.85 if rng.randf() < 0.6 else -0.75
		e.zt = 1.6
	elif zst == "fora" and e.zt <= 0.0:
		e.zst = ""
		e.zt = rng.randf_range(9.0, 16.0)
	if str(e.get("zst", "")) == "fora":
		_z_to(e, float(e.zgo), 4.0, delta)
	else:
		_z_to(e, 0.1 * sin(time * 1.1 + e.seed), 3.0, delta)


const BITER_CHASE := 260.0   ## nave mais perto que isto: o come-come vai atrás dela


## O mastigador (come-come): com a nave perto, corre atrás dela para morder;
## senão vai até a janela ou o ícone mais perto e morde.
func _update_biter(e: Dictionary, delta: float, ship: Vector2) -> void:
	var sp: float = types.mastigador.speed
	if ship_alive() and e.pos.distance_to(ship) < BITER_CHASE:
		e.win = null   # larga o que estava mordendo
		e.vel = e.vel.lerp((ship - e.pos).limit_length(sp * 1.25), delta * 3.0)
		return
	var w = e.win
	if w == null or not is_instance_valid(w) or not w.is_visible_in_tree():
		w = null
		var bd := INF
		for cand in world.desktop.get_windows_topmost_first():
			if cand == game.window or not cand.is_visible_in_tree():
				continue
			var d: float = _closest_on_rect(cand.get_global_rect(), e.pos).distance_to(e.pos)
			if d < bd:
				bd = d
				w = cand
		for icon in world.desktop.get_icons():   # ícones também servem de comida
			if not icon.is_visible_in_tree() or icon.interaction != PedroWorld.Interaction.WORLD:
				continue
			var d: float = _biter_target(icon, e.pos).distance_to(e.pos)
			if d < bd:
				bd = d
				w = icon
		e.win = w
	if w == null:
		e.vel = e.vel.lerp((ship - e.pos).limit_length(sp), delta * 2.0)
		return
	var target := _biter_target(w, e.pos)
	var to: Vector2 = target - e.pos
	var reach := 22.0 if w is DesktopIcon else 8.0
	if to.length() > reach:
		e.vel = e.vel.lerp(to.limit_length(sp), delta * 3.0)
		return
	e.vel = Vector2.ZERO
	e.bite -= delta
	if e.bite <= 0.0:
		e.bite = 0.8
		if w is DesktopIcon:
			world.bite_icon(w, target, (target - e.pos).normalized())
		else:
			var into: Vector2 = (w.get_global_rect().get_center() - e.pos).normalized()
			world.bite_window(w, e.pos + into * 6.0, into)


## Onde o come-come morde: borda da janela mais perto, ou o desenho do ícone.
func _biter_target(w, from: Vector2) -> Vector2:
	if w is DesktopIcon:
		return w.get_global_transform() * DesktopIcon.ART_CENTER
	return _closest_on_rect(w.get_global_rect(), from)


func _update_boss(e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> void:
	# a cada 25% de vida perdida o chefão solta uma arma forte (e bomba no meio e no fim)
	var mark: float = float(e.get("drop_mark", 0.75))
	if mark > 0.0 and float(e.hp) <= float(e.maxhp) * mark:
		e.drop_mark = mark - 0.25
		drop_strong(e.pos + Vector2(-30, e.r * 0.6))
		if mark <= 0.5:
			drop_power(e.pos + Vector2(30, e.r * 0.6), "bomba")
		popup(e.pos + Vector2(0, -float(e.r) - 20.0), "Pegue a arma!", Color(1.0, 0.9, 0.35), 26)
	if e.hp * 2 < e.maxhp and e.phase == 1:
		e.phase = 2
		_banner(bosses[e.type].name, "está furioso!", 1.2)
		_bus_play("explosao", e.pos, 0.4)
	var rate := 1.0 if e.phase == 1 else 1.6
	var to_ship: Vector2 = (ship - e.pos).normalized()
	e.cool -= delta * rate
	e.cool2 -= delta * rate
	e.spin += delta * (0.6 if e.phase == 1 else 1.2)
	var top := Vector2(area.get_center().x, area.position.y + e.r + 30.0)
	match e.type:
		"rainha":
			e.goal = top + Vector2(sin(time * 0.5) * area.size.x * 0.32, sin(time * 0.9) * 50.0 + 40.0)
			_queen_depth(e, delta, area, ship)
			if not in_plane(e):   # longe ou passando na frente: não atira nem chama formigas
				e.cool = maxf(e.cool, 0.6)
				e.cool2 = maxf(e.cool2, 1.0)
			if e.cool <= 0.0:
				e.cool = 2.4
				for n in 12:
					_shoot(e.pos, Vector2.from_angle(TAU * n / 12.0 + e.spin) * 170.0, Color(0.5, 1.0, 0.3), 7.0)
			if e.cool2 <= 0.0:
				e.cool2 = 5.0
				for n in 2:
					if enemies.size() < MAX_ENEMIES:
						spawn_enemy("gosma", e.pos + Vector2(-30 + 60 * n, 20), 0.0).t = 0.2
		"olho":
			e.goal_t = e.get("goal_t", 0.0) - delta
			if e.goal_t <= 0.0:
				e.goal = Vector2(rng.randf_range(area.position.x + 80, area.end.x - 80), rng.randf_range(area.position.y + 70, area.get_center().y))
				e.goal_t = 2.5
			if e.cool <= 0.0:
				e.cool = 3.6
				lasers.append({"from": e.pos, "dir": to_ship, "t": 0.0, "warn": 0.9, "dur": 0.55, "hit_windows": false, "owner": e})
				if e.phase == 2:
					lasers.append({"from": e.pos, "dir": to_ship.rotated(0.45), "t": 0.0, "warn": 0.9, "dur": 0.55, "hit_windows": false, "owner": e})
			if e.cool2 <= 0.0:
				e.cool2 = 1.6
				for a in [-0.2, 0.0, 0.2]:
					_shoot(e.pos, to_ship.rotated(a) * 230.0, Color(1.0, 0.3, 0.4))
		"nave_mae":
			e.goal = top + Vector2(sin(time * 0.4) * area.size.x * 0.36, 10.0)
			if e.cool <= 0.0:
				e.cool = 1.8
				for a in range(-2, 3):
					_shoot(e.pos + Vector2(0, 20), Vector2.DOWN.rotated(a * 0.22) * 200.0, Color(0.4, 1.0, 1.0))
			if e.cool2 <= 0.0:
				e.cool2 = 4.5
				if enemies.size() < MAX_ENEMIES:
					spawn_enemy("disquinho", e.pos + Vector2(0, 30), 0.0).t = 0.2
		"kraken":
			e.goal_t = e.get("goal_t", 0.0) - delta
			if e.goal_t <= 0.0:
				e.goal = Vector2(rng.randf_range(area.position.x + 80, area.end.x - 80), rng.randf_range(area.position.y + 80, area.end.y - 80))
				e.goal_t = 3.0
			if e.cool <= 0.0:
				e.cool = 2.0
				for n in 8:
					_shoot(e.pos, Vector2.from_angle(TAU * n / 8.0 + e.spin) * 160.0, Color(1.0, 0.45, 0.85), 6.0)
			if e.cool2 <= 0.0:
				e.cool2 = 2.6
				_shoot(e.pos, to_ship * 280.0, Color(1.0, 0.8, 0.95), 9.0)
		"imperador":
			e.goal_t = e.get("goal_t", 0.0) - delta
			if e.goal_t <= 0.0:
				# some e reaparece em outro lugar
				world.spawn_explosion(e.pos, 1.2)
				e.pos = Vector2(rng.randf_range(area.position.x + 80, area.end.x - 80), rng.randf_range(area.position.y + 70, area.get_center().y))
				e.goal = e.pos
				e.goal_t = 4.5
				e.flash = 0.2
			if e.cool <= 0.0:
				e.cool = 0.5
				_shoot(Vector2(rng.randf_range(area.position.x, area.end.x), area.position.y + 4), Vector2(rng.randf_range(-30, 30), 230.0), Color(0.6, 0.9, 1.0), 6.0)
			if e.cool2 <= 0.0:
				e.cool2 = 2.2
				for a in [-0.35, -0.12, 0.12, 0.35]:
					_shoot(e.pos, to_ship.rotated(a) * 220.0, Color(0.75, 0.6, 1.0))
				if e.phase == 2 and enemies.size() < MAX_ENEMIES:
					spawn_enemy("cristal", e.pos, 0.0).t = 0.2
		"lagarta_gigante", "sapo_guloso", "aranha_tecela", "gaviao", "morcego", "lesmao", "vespa_rainha", "besouro_rino", "toupeira":
			GardenBugs.update_boss(self, e, delta, area, ship, rate, to_ship)
		"baratao", "barata_dagua", "louva_deus", "aranha_rainha", "general_formigao":
			GardenBugs3.update_boss(self, e, delta, area, ship, rate, to_ship)
		"grilo_toupeira", "besouro_joia", "alien_tanque", "cortador_rei", "cerebro":
			GardenBugs4.update_boss(self, e, delta, area, ship, rate, to_ship)
		_:
			if type_pack.has(e.type):
				type_pack[e.type].update_boss(self, e, delta, area, ship, rate, to_ship)
	e.vel = e.vel.lerp((e.goal - e.pos) * 1.6, delta * float(e.get("accel", 2.0))).limit_length(float(e.get("max_speed", 220.0)))   # pacotes podem dar uma investida
	if e.type == "sapo_guloso" and GardenBugs.tongue_out(self, e):
		e.vel = Vector2.ZERO   # língua de fora: fica parado até ela sumir
	e.pos += e.vel * delta
	e.pos = e.pos.clamp(area.position + Vector2(e.r, e.r) * 0.6, area.end - Vector2(e.r, e.r) * 0.6)


## Rainha Formiga e a profundidade:
## - parada (no plano): vai e volta para dentro e para fora bem de leve;
## - "longe": levanta voo para trás (encolhe e escurece; os tiros passam por cima);
## - "rasante": volta pela FRENTE, enorme, cruzando a tela por cima de você;
## - "volta": desce de novo para o plano e recomeça a atacar.
func _queen_depth(e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> void:
	var st := str(e.get("zst", "plano"))
	e.zt = float(e.get("zt", 7.0)) - delta
	match st:
		"plano":
			_z_to(e, 0.12 * sin(time * 0.9), 2.5, delta)
			e.max_speed = 220.0
			if e.zt <= 0.0:
				e.zst = "longe"
				e.zt = 2.8
				e.zx = rng.randf_range(area.position.x + 120, area.end.x - 120)
		"longe":
			_z_to(e, -0.9, 2.2, delta)
			e.goal = Vector2(float(e.zx), area.position.y + area.size.y * 0.25)
			if e.zt <= 0.0:
				e.zst = "rasante"
				e.zt = 2.6
				# cruza a tela inteira de um lado ao outro, descendo até a altura do jogador
				var left: bool = e.pos.x > area.get_center().x
				e.zx = area.position.x - 40.0 if left else area.end.x + 40.0
				e.zy = clampf(ship.y, area.position.y + area.size.y * 0.4, area.end.y - 60.0)
		"rasante":
			_z_to(e, 1.0, 3.5, delta)
			e.max_speed = 560.0
			e.goal = Vector2(float(e.zx), float(e.zy))
			if e.zt <= 0.0:
				e.zst = "volta"
				e.zt = 1.6
		"volta":
			_z_to(e, 0.0, 3.0, delta)
			e.max_speed = 260.0
			if e.zt <= 0.0:
				e.zst = "plano"
				e.zt = rng.randf_range(8.0, 11.0) if e.phase == 1 else rng.randf_range(5.5, 7.5)


## Mantém o bicho de chão na faixa de baixo e ajusta o tamanho pela "distância".
## Rasteiros só levam tiro (e só entram na mira automática) de quem está lá
## embaixo também: quem atira tem que descer até a parte de baixo da tela.
const LOW_REACH := 0.74   ## fração da altura da área: daqui para baixo alcança

func low_reach_y() -> float:
	var a: Rect2 = world.play_area() if world else Rect2(0, 0, 1, 1)
	return a.position.y + a.size.y * LOW_REACH


func can_hit_low(shooter_y: float) -> bool:
	return shooter_y >= low_reach_y()


## E o contrário: quem voa lá no alto só leva tiro de quem está pelo menos no
## meio da tela (acima do chão). Lá embaixo na grama não alcança o topo.
const HIGH_ZONE := 0.33    ## bicho acima disto (fração da altura) conta como "no alto"
const HIGH_REACH := 0.58   ## quem atira tem que estar acima disto para alcançar

## Quem está em `shooter_y` alcança o bicho `e`? (rasteiro / no alto / no meio)
## Vento (Ninho no Alto): empurrão de lado durante a rajada (px/s).
func wind_push() -> Vector2:
	return GardenBugs.wind_push(self) if str(cur.get("hazard", "")) == "vento" else Vector2.ZERO


## Labirinto: o inseto não atravessa as paredes de terra.
func block_walls(prev: Vector2, now: Vector2) -> Vector2:
	if not hazard.has("walls"):
		return now
	return GardenBugs.block_walls(self, prev, now)


## Teia (Árvore Velha): dentro dela o inseto anda devagar.
func goo_color(pos: Vector2) -> Color:
	return GardenBugs.goo_color(self, pos) if hazard.has("webs") or hazard.has("slime") or hazard.has("strands") else Color(0, 0, 0, 0)


func move_factor(pos: Vector2) -> float:
	return GardenBugs.move_factor(self, pos) if hazard.has("webs") or hazard.has("slime") or hazard.has("strands") else 1.0


## Rodapé: a faixa lá embaixo, atrás da grama da frente (na Horta, a terra das
## minhocas). Escondido ali, o inseto só alcança quem também está no rodapé
## ou bem encostado nele; senão, era só ficar lá embaixo atirando em todos.
const FOOT_NEAR := 40.0   ## px acima do rodapé que ainda contam como "encostado"


var _fy_frame := -1
var _fy := 0.0

func foot_y() -> float:   # guardado por quadro (can_hit pergunta para cada bicho)
	var f := Engine.get_process_frames()
	if f == _fy_frame:
		return _fy
	_fy_frame = f
	_fy = _foot_y_now()
	return _fy


func _foot_y_now() -> float:
	var bg = _bg()
	if bg and bg.ground_active():
		return bg.front_base_y() - 10.0
	var a: Rect2 = world.play_area() if world else Rect2(0, 0, 1, 1)
	return a.end.y - a.size.y * 0.13


func can_hit(e: Dictionary, shooter_y: float) -> bool:
	if e.get("hide", false):
		return false   # minhoca escondida na terra
	if shooter_y != INF:
		var fy := foot_y()
		if shooter_y > fy:
			return float(e.pos.y) >= fy - FOOT_NEAR
	if e.get("low", false):
		return can_hit_low(shooter_y)
	if e.has("gpos") or shooter_y == INF:
		return true
	var a: Rect2 = world.play_area() if world else Rect2(0, 0, 1, 1)
	if float(e.pos.y) < a.position.y + a.size.y * HIGH_ZONE:
		return shooter_y <= a.position.y + a.size.y * HIGH_REACH
	return true


## Onde começa a faixa das rasteiras: o último quarto do chão.
func _low_top(area: Rect2) -> float:
	var top := area.position.y + area.size.y * GROUND_TOP
	return top + (area.end.y - top) * LOW_BAND


## Tudo no ponto do chão (gpos, sem câmera); a posição na tela sai dele.
func _ground(e: Dictionary, area: Rect2) -> void:
	var g: Vector2 = _bg_screen_to_ground(e.pos, e.get("gpos", e.pos))
	var top := area.position.y + area.size.y * GROUND_TOP
	var lo := Vector2(area.position.x + e.r0, _low_top(area) if e.get("low", false) else top)
	var hi := area.end - Vector2(e.r0, e.r0 * 0.9)   # não afunda demais na grama da frente
	if g.y < lo.y and e.vel.y < 0.0 or g.y > hi.y and e.vel.y > 0.0:
		e.vel.y = -e.vel.y
	var marching: bool = e.get("march", false)   # coluna da marcha: entra e sai pelos lados da tela
	if not marching and (g.x < lo.x and e.vel.x < 0.0 or g.x > hi.x and e.vel.x > 0.0):
		e.vel.x = -e.vel.x
	g = Vector2(g.x, clampf(g.y, lo.y, hi.y)) if marching else g.clamp(lo, hi)
	e.gpos = g
	e.pos = _bg_ground_to_screen(g)
	if e.get("under", false) and _bg() and _bg().ground_active():
		# minhoca debaixo da terra: anda na faixa marrom embaixo da grama da
		# frente (só aparece quando o jogador desce até lá embaixo)
		e.pos.y = _bg().front_base_y() + float(e.r0) * 0.9 + 4.0
	var k := clampf((g.y - top) / maxf(1.0, area.end.y - top), 0.0, 1.0)
	e.r = float(e.r0) * lerpf(GROUND_FAR, GROUND_NEAR, k)


func _bg() -> MissionParallax:
	if world and world.desktop and world.desktop.get("mission_bg"):
		return world.desktop.mission_bg
	return null


func _bg_ground_to_screen(g: Vector2) -> Vector2:
	var bg := _bg()
	return bg.ground_to_screen(g) if bg else g


func _bg_screen_to_ground(s: Vector2, near_g: Vector2) -> Vector2:
	var bg := _bg()
	return bg.screen_to_ground(s, near_g) if bg else s


func _bounce(e: Dictionary, area: Rect2) -> void:
	var a := area.grow(-e.r)
	if e.pos.x < a.position.x and e.vel.x < 0.0 or e.pos.x > a.end.x and e.vel.x > 0.0:
		e.vel.x = -e.vel.x
	if e.pos.y < a.position.y and e.vel.y < 0.0 or e.pos.y > a.end.y and e.vel.y > 0.0:
		e.vel.y = -e.vel.y
	e.pos = e.pos.clamp(a.position, a.end)


static func _closest_on_rect(r: Rect2, p: Vector2) -> Vector2:
	var c := p.clamp(r.position, r.end)
	if r.has_point(p):   # dentro: vai para a borda mais perto
		var d := [p.x - r.position.x, r.end.x - p.x, p.y - r.position.y, r.end.y - p.y]
		var m: int = d.find(d.min())
		match m:
			0: c.x = r.position.x
			1: c.x = r.end.x
			2: c.y = r.position.y
			_: c.y = r.end.y
	return c


# ================================================================ tiros e raios

func _shoot(pos: Vector2, vel: Vector2, color: Color, r := 5.0) -> void:
	if shots.size() > 160:
		return
	shots.append({"pos": pos, "vel": vel, "r": r, "life": 6.0, "color": color})
	if rng.randf() < 0.35:
		_bus_play("tiro", pos, 0.6, -6.0)


func _update_shots(delta: float, area: Rect2, ship: Vector2) -> void:
	var bounds := area.grow(30.0)
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s.life -= delta
		if s.has("g"):   # bola em arco (plasma dos alienígenas): pode subir acima da tela
			s.vel.y += float(s.g) * delta
		s.pos += s.vel * delta
		var gone: bool = s.life <= 0.0 or not (bounds.has_point(s.pos) or (s.has("g") and bounds.grow_side(SIDE_TOP, 500.0).has_point(s.pos)))
		if not gone and ship_alive():
			var hit_at := _near_ship(s.pos, ship)
			var dist: float = s.pos.distance_to(hit_at)
			if dist < REFLECT_R + s.r and _reflect_at(hit_at):
				_reflect_shot(s, hit_at)   # escudo refletor: o tiro volta
				gone = true
			elif dist < SHIP_R + s.r:
				damage_player(hit_at)
				gone = true
		if not gone:
			# os tiros dos alienígenas também acertam as janelas (exceto a da nave)
			var res: Dictionary = world.hit_test(s.pos, game.window, PedroWorld.LAYER_BULLET)
			if res.kind in ["target", "frame", "icon"]:
				world._apply_hit(res, s.pos, s.vel.normalized(), 0.5, "impacto")
				gone = true
		if gone:
			shots.remove_at(i)


func _update_lasers(delta: float, ship: Vector2) -> void:
	for i in range(lasers.size() - 1, -1, -1):
		var l: Dictionary = lasers[i]
		l.t += delta
		if l.t < l.warn:
			# o raio acompanha o olho enquanto mira
			if is_instance_valid(game) and enemies.has(l.owner):
				l.from = l.owner.pos
			continue
		if not l.hit_windows:
			l.hit_windows = true
			_bus_play("voar", l.from, 0.5, -2.0)
			# queima o que estiver no caminho
			for k in range(1, 9):
				var p: Vector2 = l.from + l.dir * k * 110.0
				var res: Dictionary = world.hit_test(p, game.window, PedroWorld.LAYER_BULLET)
				if res.kind in ["target", "frame", "icon"]:
					world._apply_hit(res, p, l.dir, 0.7, "impacto")
		if ship_alive():
			var ships: Array = partner_ships()
			if lives > 0:
				ships.push_front(["", ship])
			for sp in ships:
				var reach := 1.0
				if l.get("tongue", false):   # a língua só pega até onde já esticou
					reach = sin(clampf((l.t - l.warn) / l.dur, 0.0, 1.0) * PI)
				if _seg_dist(sp[1], l.from, l.from + l.dir * float(l.get("len", 2000.0)) * reach) < SHIP_R + 8.0:
					damage_player(sp[1])
		if l.t > l.warn + l.dur:
			lasers.remove_at(i)


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


# ================================================================ utilidades

func _banner(title: String, sub: String, dur: float) -> void:
	banner = title
	banner_sub = sub
	banner_t = dur


func _bus() -> String:
	if is_instance_valid(game) and game.window:
		return PedroAudio.app_bus(game.window.app_id)
	return PedroAudio.SYSTEM_BUS


func _bus_play(name: String, pos: Vector2, pitch := 1.0, db := 0.0) -> void:
	PedroAudio.play(name, pos, _bus(), pitch, db)


static func _color_of(type: String) -> Color:
	match type:
		"gosma", "rainha":
			return Color(1.0, 0.45, 0.3)
		"olhudo":
			return Color(1.0, 0.85, 0.25)
		"olho":
			return Color(0.8, 0.45, 1.0)
		"disquinho", "nave_mae":
			return Color(0.45, 0.95, 1.0)
		"polvo", "kraken":
			return Color(1.0, 0.45, 0.8)
		"cristal", "lasca", "imperador":
			return Color(0.6, 0.9, 1.0)
		"mastigador":
			return Color(0.35, 0.9, 0.65)
	var gc = GardenBugs.color_of(type)
	if gc != null:
		return gc
	for pk in _packs:
		if pk.has_method("color_of"):
			var c = pk.color_of(type)
			if c != null:
				return c
	return Color.WHITE


# ================================================================ desenho

func draw(ci: CanvasItem, origin: Vector2, ship: Vector2) -> void:
	if not hazard.is_empty():
		GardenBugs.draw_level(self, ci, origin)   # regador e o aviso
	for l in lasers:
		var a: Vector2 = l.from - origin
		var b: Vector2 = a + l.dir * float(l.get("len", 2000.0))
		if l.get("bolt", false):   # raio da chuva: risquinho piscando, depois o raio em zigue-zague
			_draw_bolt(ci, l, a, b)
			continue
		if l.get("tongue", false):   # língua de sapo: aviso fininho, depois estica e volta
			if l.t < l.warn:
				var bl := 0.25 + 0.25 * sin(l.t * 30.0)
				ci.draw_line(a, b, Color(1.0, 0.45, 0.6, bl), 2.0)
			else:
				var k2: float = (l.t - l.warn) / l.dur
				var reach: float = sin(clampf(k2, 0.0, 1.0) * PI)
				var tip: Vector2 = a.lerp(b, reach)
				ci.draw_line(a, tip, Color(0.85, 0.3, 0.42), 9.0)
				ci.draw_line(a, tip, Color(1.0, 0.55, 0.65), 4.0)
				PedroDraw.dot(ci, tip, 8.0, Color(0.95, 0.4, 0.55))
			continue
		if l.get("light", false):   # feixe de luz do farol (Grupo 4): aviso fininho, depois luz larga
			if l.t < l.warn:
				var bl2 := 0.3 + 0.35 * sin(l.t * 30.0)
				ci.draw_line(a, b, Color(1.0, 1.0, 0.6, bl2), 2.0)
				PedroDraw.dot(ci, a, 6.0 + 6.0 * (l.t / l.warn), Color(1.0, 1.0, 0.7, 0.8))
			else:
				var k3: float = 1.0 - (l.t - l.warn) / l.dur
				ci.draw_line(a, b, Color(0.9, 1.0, 0.5, 0.35 * k3), 30.0)
				ci.draw_line(a, b, Color(1.0, 1.0, 0.75, 0.7 * k3), 14.0)
				ci.draw_line(a, b, Color(1.0, 1.0, 1.0, k3), 5.0)
			continue
		if l.t < l.warn:
			var blink := 0.35 + 0.35 * sin(l.t * 30.0)
			ci.draw_line(a, b, Color(1.0, 0.2, 0.3, blink), 2.0)
		else:
			var k: float = 1.0 - (l.t - l.warn) / l.dur
			ci.draw_line(a, b, Color(1.0, 0.25, 0.35, 0.5 * k), 22.0)
			ci.draw_line(a, b, Color(1.0, 0.85, 0.9, k), 7.0)

	for e in _by_type():
		if zlayer(e) == 0:   # os de longe e de perto são desenhados em draw_depth
			_draw_enemy(ci, e, e.pos - origin, ship - origin)
	_draw_boss_bar(ci, origin)
	_draw_weapons(ci, origin, ship)

	# os tiros dos alienígenas vão num lote só (MultiMesh do World)
	_draw_pickups(ci, origin)
	if shield and ship_alive():
		var sc: Vector2 = ship - origin
		ci.draw_arc(sc, 24.0 + sin(time * 6.0) * 1.5, 0.0, TAU, 32, Color(0.65, 0.8, 1.0, 0.75), 2.5)
		ci.draw_arc(sc, 28.0, 0.0, TAU, 32, Color(0.65, 0.8, 1.0, 0.25), 4.0)
	var fl := float(hazard.get("flash", 0.0))
	if fl > 0.0:   # clarão do raio
		var vr: Rect2 = ci.get_viewport_rect()
		ci.draw_rect(Rect2(vr.position - world.fx_layer.get_global_rect().position, vr.size), Color(0.9, 0.95, 1.0, fl * 1.2))


func _draw_bolt(ci: CanvasItem, l: Dictionary, a: Vector2, b: Vector2) -> void:
	if l.t < l.warn:   # aviso: linha fininha piscando e um brilho onde vai cair
		var bl := 0.2 + 0.3 * absf(sin(l.t * 18.0))
		ci.draw_line(a, b, Color(1.0, 1.0, 0.7, bl * 0.35), 7.0)   # um pouco mais grossa (com halo) para dar para ver
		ci.draw_line(a, b, Color(1.0, 1.0, 0.75, bl * 0.8), 3.5)
		PedroDraw.dot(ci, b - Vector2(0, 10), 18.0 + 10.0 * l.t, Color(1.0, 1.0, 0.7, bl * 0.4))
		return
	var k: float = 1.0 - (l.t - l.warn) / l.dur
	var pts := PackedVector2Array()
	var n := 12
	var sd: float = float(l.get("seed", 0.0))
	for i in n + 1:
		var f := float(i) / n
		var off := 0.0 if i == 0 or i == n else sin(sd + i * 2.7) * 22.0 + sin(sd * 1.3 + i * 5.1) * 10.0
		pts.append(a.lerp(b, f) + Vector2(off, 0))
	ci.draw_polyline(pts, Color(0.75, 0.85, 1.0, 0.45 * k), 16.0)
	ci.draw_polyline(pts, Color(1.0, 1.0, 1.0, k), 5.0)
	PedroDraw.dot(ci, b, 30.0 * k, Color(1.0, 1.0, 0.85, 0.6 * k))


## Raio de energia, relâmpagos, drones e ondas de bomba.
func _draw_weapons(ci: CanvasItem, origin: Vector2, ship: Vector2) -> void:
	if beam_on():
		var a := beam_from - origin
		var b := a + beam_dir * BEAM_LEN
		var w := 1.0 + 0.25 * sin(time * 40.0)
		var col: Color = POWERS.feixe.color
		ci.draw_line(a, b, Color(col, 0.28), 26.0 * w)
		ci.draw_line(a, b, Color(col.lightened(0.3), 0.7), 12.0 * w)
		ci.draw_line(a, b, Color(1, 1, 1, 0.95), 4.0)
		PedroDraw.dot(ci, a, 12.0 * w, Color(col.lightened(0.4), 0.8))
	for bl in bolts:
		var pts: PackedVector2Array = bl.pts.duplicate()
		for k in pts.size():
			pts[k] -= origin
		var k2: float = 1.0 - bl.t / 0.24
		ci.draw_polyline(pts, Color(0.5, 0.7, 1.0, 0.5 * k2), 7.0)
		ci.draw_polyline(pts, Color(1, 1, 1, k2), 2.5)
	if weapon == "robos" and ship_alive():
		draw_robots(ci, robot_arms("", ship, world.ship_state.aim), origin, world.ship_state.aim)
	if weapon == "guiado" and ship_alive():
		draw_guided(ci, my_guided_pos(), ship, origin, world.ship_state.aim, true, guided_dragging, time)
	if reflect_t > 0.0 and ship_alive() and not is_ghost():
		draw_reflector(ci, ship - origin, reflect_t, time)
	if weapon == "canhao" and ship_alive() and not is_ghost():
		draw_charge(ci, ship - origin, float(world.ship_state.get("charge", 0.0)) / PedroWorld.CHARGE_FULL, world.ship_state.aim, time)
		# segurando para carregar: avisa que é para soltar
		if world.ship_state.get("held", false) and float(world.ship_state.get("charge", 0.0)) > 0.0:
			var full: bool = float(world.ship_state.charge) >= PedroWorld.CHARGE_FULL
			var blink := 1.0 if not full or int(time * 6.0) % 2 == 0 else 0.7
			var up: bool = ship.y - 80.0 > world.play_area().position.y   # perto do topo: escreve embaixo
			var tw := ThemeDB.fallback_font.get_string_size("Solte para atirar!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x / 2.0 + 8.0
			var ar: Rect2 = world.play_area()
			var tx := clampf(ship.x, ar.position.x + tw, ar.end.x - tw)
			_text_outlined(ci, ThemeDB.fallback_font, Vector2(tx, ship.y + (-58.0 if up else 62.0)) - origin, "Solte para atirar!", 24, Color(1.0, 0.85, 0.95, blink))
	if weapon == "ajudantes" and ship_alive():
		for dp in drone_positions(ship):
			var c: Vector2 = dp - origin
			PedroDraw.dot(ci, c, 16.0, Color(1.0, 0.6, 0.25, 0.22))
			PedroDraw.dot(ci, c, 10.0, Color(1.0, 0.65, 0.3))
			ci.draw_arc(c, 10.0, 0.0, TAU, 20, Color(1.0, 0.9, 0.6), 2.0)
			PedroDraw.dot(ci, c + Vector2(-3, -3), 3.0, Color(1, 1, 0.85))
	for bf in bomb_fx:
		var c: Vector2 = bf.pos - origin
		var t: float = bf.t / 0.7
		var r: float = BOMB_RADIUS * minf(1.0, bf.t / 0.35)
		if bf.t < 0.12:
			PedroDraw.dot(ci, c, r + 20.0, Color(1, 0.95, 0.8, 0.5 * (1.0 - bf.t / 0.12)))
		PedroDraw.dot(ci, c, r, Color(1.0, 0.5, 0.2, 0.18 * (1.0 - t)))
		ci.draw_arc(c, r, 0.0, TAU, 48, Color(1.0, 0.8, 0.4, 1.0 - t), 10.0 * (1.0 - t) + 2.0)


## Bombinhas no canto de baixo à esquerda: toque para usar (no PC também tecla B).
func _draw_bombs(ci: CanvasItem, origin: Vector2, kb: float) -> void:
	var slots := bomb_slots()
	for k in slots.size():
		var c: Vector2 = (slots[k] - origin) / kb
		var pulse := 1.0 + 0.06 * sin(time * 5.0 + k)
		PedroDraw.dot(ci, c, 26.0, Color(0, 0, 0, 0.45))
		ci.draw_arc(c, 26.0, 0.0, TAU, 32, Color(1.0, 0.55, 0.25, 0.8), 2.0)
		PedroDraw.dot(ci, c + Vector2(0, 3), 13.0 * pulse, Color(0.12, 0.12, 0.16))
		PedroDraw.dot(ci, c + Vector2(-4, -1), 4.0, Color(1, 1, 1, 0.35))
		ci.draw_rect(Rect2(c + Vector2(-4, -14), Vector2(8, 5)), Color(0.4, 0.4, 0.45))
		ci.draw_line(c + Vector2(0, -14), c + Vector2(6, -20), Color(0.8, 0.7, 0.5), 2.0)
		var sp := 3.0 + 1.5 * sin(time * 20.0 + k * 2.0)
		PedroDraw.dot(ci, c + Vector2(7, -21), sp, Color(1.0, 0.85, 0.3))
	if slots.size() > 0 and not world.touch_mode():
		_text_left(ci, ThemeDB.fallback_font, (slots[0] - origin) / kb + Vector2(-20, -34), "B = bomba", 11, Color(1, 1, 1, 0.55))


## Placar, faixas e barra do chefão (num nó por cima de tudo, até dos tiros).
## Transformação "de base" do placar (a ampliação). Desenhos que giram ou
## esticam algo usam _xf/_xf_reset, que partem dela — draw_set_transform direto
## apagaria a ampliação (era o defeito das instruções saindo para a esquerda).
var _base_xf := Transform2D.IDENTITY


func _xf(ci: CanvasItem, pos: Vector2, rot := 0.0, scl := Vector2.ONE) -> void:
	ci.draw_set_transform_matrix(_base_xf * Transform2D(rot, scl, 0.0, pos))


func _xf_reset(ci: CanvasItem) -> void:
	ci.draw_set_transform_matrix(_base_xf)


func _begin_scale(ci: CanvasItem, k: float) -> void:
	_base_xf = Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(_base_xf)


func _end_scale(ci: CanvasItem) -> void:
	_base_xf = Transform2D.IDENTITY
	ci.draw_set_transform_matrix(_base_xf)


## Escalas do placar para uma área de jogo deste tamanho:
## x = placar de cima e faixas (até onde cabe: a área "encolhida" fica com pelo
## menos 420×220), y = bombinhas (até 2×), z = números de pontos (até 1,8×).
func hud_scales(area_size: Vector2) -> Vector3:
	var fit := maxf(1.0, minf(area_size.x / 420.0, area_size.y / 220.0))
	var k := clampf(hud_scale, 1.0, fit)
	return Vector3(k, minf(k, 2.0), minf(k, 1.8))


## Sobrou 1 ou 2 bichos na onda e já faz um tempo: no escuro (ou escondidos
## atrás das coisas) parece que a onda acabou. Avisa e põe setinhas em volta
## do inseto apontando para cada um que falta.
const FEW_LEFT := 2
const FEW_DELAY := 5.0
var _few_t := 0.0
var _few_told := false

func _update_few(delta: float) -> void:
	if state == "wave" and enemies.size() > 0 and enemies.size() <= FEW_LEFT:
		_few_t += delta
		if _few_t > FEW_DELAY and not _few_told and not replica:
			_few_told = true
			var n := enemies.size()
			_banner("Falta 1 bichinho!" if n == 1 else "Faltam %d bichinhos!" % n, "Siga a setinha", 1.6)
	else:
		_few_t = 0.0
		_few_told = false


func _draw_few_arrows(ci: CanvasItem, origin: Vector2) -> void:
	if _few_t <= FEW_DELAY or world == null or not ship_alive():
		return
	var me: Vector2 = world.ship_state.pos - origin
	var tex := GardenFX.tex("arrow")
	var pulse := 0.5 + 0.5 * sin(time * 6.0)
	var fade := clampf((_few_t - FEW_DELAY) * 2.0, 0.0, 1.0)
	for e in enemies:
		var to: Vector2 = e.pos - origin - me
		var d := to.length()
		if d < 110.0:
			continue   # já está do ladinho
		var dir := to / d
		var p := me + dir * (74.0 + 10.0 * pulse)
		ci.draw_set_transform(p, dir.angle(), Vector2.ONE)
		ci.draw_texture_rect(tex, Rect2(-24, -24, 48, 48), false, Color(1.0, 0.85, 0.25, (0.75 + 0.25 * pulse) * fade))
		# e um anel piscando em cima do bicho (no escuro também aparece)
		ci.draw_set_transform(e.pos - origin, 0.0, Vector2.ONE)
		var rr := float(e.r) * (1.4 + 0.25 * pulse)
		ci.draw_texture_rect(GardenFX.tex("flare_ring"), Rect2(-rr, -rr, rr * 2.0, rr * 2.0), false, Color(1.0, 0.85, 0.3, 0.6 * fade))
	ci.draw_set_transform(Vector2.ZERO)


## Labirinto (escuro): a parede some no breu; uma beirada brilhando fraquinha
## e uns cogumelinhos luminosos nela (por cima da escuridão).
func _draw_wall_glow(ci: CanvasItem, origin: Vector2) -> void:
	var ws: Array = hazard.get("walls", [])
	if ws.is_empty():
		return
	var disc := GardenFX.tex("flare_disc")
	for w in ws:
		var k := GardenBugs.wall_k(w)
		var warn: bool = float(w.t) < 0.8   # tremendo antes de fechar: pisca
		var a := (0.42 + 0.15 * sin(time * 3.0 + float(w.x) * 0.01)) * clampf(k * 2.0, 0.0, 1.0)
		if warn:
			a = 0.3 * absf(sin(time * 14.0))
		for r in GardenBugs.wall_rects(self, w):
			var rr: Rect2 = r
			rr.position -= origin
			ci.draw_rect(rr, Color(0.55, 0.95, 0.85, a), false, 3.0)
			# cogumelinhos brilhando ao longo da parede
			var n := maxi(1, int(rr.size.y / 70.0))
			for i in n:
				var py := rr.position.y + (i + 0.5) * rr.size.y / n
				var px := rr.position.x + (rr.size.x if i % 2 == 0 else 0.0)
				var rad := 9.0 + 3.0 * sin(time * 2.0 + i)
				ci.draw_texture_rect(disc, Rect2(Vector2(px, py) - Vector2(rad, rad), Vector2(rad, rad) * 2.0), false, Color(0.6, 1.0, 0.8, a * 1.6))
		if warn:   # onde vai fechar: a linha no chão
			var x := float(w.x) - origin.x
			var area: Rect2 = world.play_area()
			ci.draw_line(Vector2(x, area.position.y - origin.y), Vector2(x, area.end.y - origin.y), Color(0.6, 1.0, 0.85, a * 0.6), 2.0)


func draw_hud(ci: CanvasItem, origin: Vector2) -> void:
	_draw_few_arrows(ci, origin)
	_draw_wall_glow(ci, origin)
	# cada parte é desenhada num espaço "encolhido" e ampliada de volta: fica
	# maior e sempre presa aos cantos da tela
	var area: Rect2 = world.play_area()
	var ks := hud_scales(area.size)
	_begin_scale(ci, ks.z)
	_draw_popups(ci, origin, ks.z)
	_begin_scale(ci, ks.x)
	_draw_banner(ci, origin, ks.x)
	if state == "help":   # instruções: escala própria, sempre cabendo na tela
		var kh := clampf(hud_scale, 1.0, maxf(1.0, minf(area.size.x / 660.0, area.size.y / 620.0)))
		_begin_scale(ci, kh)
		var av := Rect2((area.position - origin) / kh, area.size / kh)
		_draw_help(ci, ThemeDB.fallback_font, av)
	_end_scale(ci)


## Os alienígenas agrupados por tipo: cada tipo tem a sua imagem, e imagens
## iguais desenhadas em sequência viram uma chamada só para a placa de vídeo.
## Calculado uma vez por quadro (fx e sombra usam a mesma lista).
var _sorted: Array = []
var _sorted_frame := -1

## Bichos que voam e têm desenho de costas e de frente (além do de perfil).
const VIEW_TYPES := ["rainha", "olhudo"]


## Velocidade da profundidade (por segundo), medida no desenho (funciona igual
## para quem hospeda e para quem é convidado). Suavizada.
func _z_speed(e: Dictionary) -> float:
	var now := Time.get_ticks_msec() / 1000.0
	var z := float(e.get("z", 0.0))
	var dt := now - float(e.get("zlt", now))
	if dt > 0.004:
		var raw := (z - float(e.get("zl", z))) / dt
		e.zv = lerpf(float(e.get("zv", 0.0)), raw, clampf(dt * 8.0, 0.0, 1.0))
		e.zl = z
		e.zlt = now
	elif not e.has("zlt"):
		e.zl = z
		e.zlt = now
	return float(e.get("zv", 0.0))


## Perfil e (de costas / de frente) misturados: um some enquanto o outro aparece.
func _sprite_views(sp, ci: CanvasItem, e: Dictionary, c: Vector2, ship: Vector2, flash: Color, volume: bool, vk: float, vname: String) -> bool:
	var ok := true
	if vk < 0.99:
		var m := flash
		m.a *= 1.0 - vk
		ok = sp.draw(ci, self, e, c, ship, m, volume)
	if vk > 0.01 and vname != "":
		e.view = vname
		var m2 := flash
		m2.a *= vk
		var ok2: bool = sp.draw(ci, self, e, c, ship, m2, volume and vk > 0.99)
		e.erase("view")
		ok = ok and ok2 if vk < 0.99 else ok2
	return ok


## Para onde vai um tiro que sai de `from` com velocidade `vel`: o bicho mais
## alinhado com o tiro (até ~20°), preferindo os mais perto. Devolve
## [tamanho do bicho pela profundidade, distância] ou [] se não mira ninguém.
func depth_target(from: Vector2, vel: Vector2) -> Array:
	if vel.length() < 1.0:
		return []
	var dir := vel.normalized()
	var best := INF
	var out: Array = []
	for e in enemies:
		if e.t < 0.3:
			continue
		var d: Vector2 = e.pos - from
		var dist := d.length()
		if dist < 1.0:
			continue
		var ang := absf(dir.angle_to(d))
		if ang > 0.35:
			continue
		var score := ang + dist / 2500.0
		if score < best:
			best = score
			var sc: float = float(e.r) / float(e.get("r0", e.r)) * z_scale(float(e.get("z", 0.0)))
			out = [sc, dist]
	return out


static func zlayer(e: Dictionary) -> int:
	var z := float(e.get("z", 0.0))
	return -1 if z <= -Z_HIT else (1 if z >= Z_HIT else 0)


static func in_plane(e: Dictionary) -> bool:
	return absf(float(e.get("z", 0.0))) < Z_HIT


## Desenha só os bichos de uma camada de profundidade (-1 longe, 1 perto). O
## mundo chama a de longe antes dos tiros e a de perto depois do jogador.
func draw_depth(ci: CanvasItem, origin: Vector2, ship: Vector2, layer: int) -> void:
	for e in _by_type():
		if zlayer(e) == layer:
			_draw_enemy(ci, e, e.pos - origin, ship - origin)


## Vai levando e.z até `target` (macio). rate: quanto maior, mais rápido.
func _z_to(e: Dictionary, target: float, rate: float, delta: float) -> void:
	e.z = lerpf(float(e.get("z", 0.0)), target, 1.0 - exp(-delta * rate))


func _by_type() -> Array:
	var f := Engine.get_frames_drawn()
	if f != _sorted_frame or _sorted.size() != enemies.size():
		_sorted_frame = f
		_sorted = enemies.duplicate()
		_sorted.sort_custom(func(a, b): return a.type < b.type)
	return _sorted


## Desenha os alienígenas e os tiros deles como silhueta (para a sombra).
func draw_silhouettes(ci: CanvasItem, origin: Vector2, ship: Vector2) -> void:
	for e in _by_type():
		if e.t >= 0.6:
			_draw_enemy(ci, e, e.pos - origin, ship - origin, false)   # sombra: preta, sem o volume
	for s in shots:
		PedroDraw.dot(ci, s.pos - origin, s.r + 1.5, Color.WHITE)


## Bichos do chão perto da base da tela aparecem também POR CIMA da grama da
## frente, meio transparentes (o mundo chama depois de draw_front): eles não
## somem no mato, mas continua parecendo que estão dentro dele.
func draw_through_grass(ci: CanvasItem, origin: Vector2, ship: Vector2) -> void:
	var limit: float = world.play_area().end.y - 150.0
	for e in _by_type():
		if e.has("r0") and e.t >= 0.3 and (e.get("low", false) or e.pos.y > limit):
			_draw_enemy(ci, e, e.pos - origin, ship - origin, false, 1.0 if e.get("under", false) else 0.5)


func _draw_enemy(ci: CanvasItem, e: Dictionary, c: Vector2, ship: Vector2, volume := true, alpha := 1.0) -> void:
	var t: float = e.t
	if t < 0.0:
		return
	# portal de chegada
	if t < 0.6:
		var k := t / 0.6
		var pc := _color_of(e.type)
		ci.draw_arc(c, e.r * (0.4 + 1.4 * k), 0.0, TAU, 28, Color(pc, 1.0 - k), 3.0)
		ci.draw_arc(c, e.r * (1.6 - k), time * 4.0, time * 4.0 + PI * 1.3, 18, Color(1, 1, 1, 1.0 - k), 2.0)
		if t < 0.3:
			return
	if float(e.get("hop", 0.0)) > 0.0:   # grilo no meio do pulo
		c.y -= float(e.hop)
	# imagem pronta (EnemySprites); sem ela, desenha do jeito antigo
	var hit: float = clampf(e.flash / 0.12, 0.0, 1.0)
	var sp = world.sprites if world and world.get("sprites") else null
	var flash := Color(1.0 + 2.0 * hit, 1.0 + 2.0 * hit, 1.0 + 2.0 * hit, alpha)
	if e.has("fade"):   # camuflado / mergulhado (Grupo 3): quase some
		flash.a *= clampf(float(e.fade), 0.0, 1.0)
		if flash.a < 0.03:
			return
	if float(e.get("dig", 0.0)) > 0.0:   # toupeira cavando: some na terra; por baixo, só o montinho andando
		var dg: float = e.dig
		ci.draw_set_transform(c + Vector2(0, e.r * 0.7), 0.0, Vector2(1.0, 0.45))
		ci.draw_circle(Vector2.ZERO, e.r * (0.5 + 0.4 * dg), Color(0.38, 0.26, 0.15, 0.9 * dg))
		ci.draw_set_transform(Vector2.ZERO)
		flash.a *= 1.0 - dg
		if flash.a < 0.03:
			return
	if e.type in GardenBugs.THREAD or e.type in GardenBugs3.THREAD:   # fio de teia até lá em cima
		var top_y: float = c.y - (e.pos.y - world.play_area().position.y) - 10.0
		ci.draw_line(Vector2(c.x, top_y), c + Vector2(0, -e.r * 0.3), Color(0.95, 0.95, 1.0, 0.55), 1.5)
	if e.has("pop"):   # minhoca: sai da terra e volta (escondida: só o montinho)
		var pop: float = e.pop
		var mound := c + Vector2(0, e.r * 0.85)
		PedroDraw.dot(ci, mound, e.r * 0.55, Color(0.3, 0.2, 0.1, 0.85))
		if pop < 0.03:
			return
		flash.a *= pop
		c.y += (1.0 - pop) * e.r * 1.4
	var z := float(e.get("z", 0.0))
	e["zs"] = z_scale(z)
	if z < 0.0:   # longe: mais escuro e um pouco azulado (ar entre nós)
		var dk := lerpf(1.0, 0.5, clampf(-z, 0.0, 1.0))
		flash = flash * Color(dk, dk, dk * 1.15)
	elif z > 0.0:   # perto: mais claro (pega mais luz) e, passando na frente, um pouco transparente
		var nk := clampf(z, 0.0, 1.0)
		var lt := lerpf(1.0, 1.45, nk)
		flash = flash * Color(lt, lt, lt * 0.95)
		if z > Z_HIT:
			flash.a = lerpf(1.0, 0.82, clampf((z - Z_HIT) / (1.0 - Z_HIT), 0.0, 1.0))
	if z > Z_HIT:
		volume = false   # sem as cópias escuras do "volume" (deixavam ela escura e borrada)
	if absf(z) >= Z_HIT and volume:   # fora do plano: contorno tracejado (agora não dá para acertar)
		var rr: float = e.r * float(e.zs) + 8.0
		for k in 12:
			var a0 := TAU * k / 12.0 + time
			ci.draw_arc(c, rr, a0, a0 + TAU / 26.0, 4, Color(1, 1, 1, 0.45), 2.0)
	# indo para longe: um pouco de costas; vindo para perto: um pouco de frente
	var vk := 0.0
	var vname := ""
	if e.type in VIEW_TYPES:
		var zv := _z_speed(e)
		vk = smoothstep(0.12, 0.55, absf(zv))
		vname = e.type + ("_costas" if zv < 0.0 else "_frente")
	elif e.type in GROUND:
		# no chão: subindo (indo para o fundo) = de costas; descendo (vindo) = de frente
		var v: Vector2 = e.vel
		var want := smoothstep(0.45, 0.85, absf(v.y) / maxf(1.0, v.length())) if v.length() > 5.0 else 0.0
		var now := Time.get_ticks_msec() / 1000.0
		var dt := clampf(now - float(e.get("vkt", now)), 0.0, 0.1)
		e.vkt = now
		e.vks = lerpf(float(e.get("vks", want)), want, clampf(dt * 6.0, 0.0, 1.0))   # troca macia
		if absf(v.y) > 3.0:
			e.vdir = -1.0 if v.y < 0.0 else 1.0
		vk = float(e.vks)
		vname = e.type + ("_costas" if float(e.get("vdir", 1.0)) < 0.0 else "_frente")
	if e.get("roll", false):   # tatuzinho enrolado: a imagem da bolinha, girando
		vk = 0.0
		vname = ""
		e.view = e.type + "_bola"
	var drawn: bool = sp != null and _sprite_views(sp, ci, e, c, ship, flash, volume, vk, vname)
	e.erase("view")
	if not drawn:
		_draw_enemy_shape(ci, e, c, ship)
	if e.boss:
		ci.draw_arc(c, e.r * float(e.get("zs", 1.0)) + 8.0 + 3.0 * sin(time * 5.0), 0.0, TAU, 40, Color(_color_of(e.type), 0.35 * flash.a), 3.0)


## O desenho de cada alienígena (usado ao vivo e para gerar as imagens prontas).
func _draw_enemy_shape(ci: CanvasItem, e: Dictionary, c: Vector2, ship: Vector2) -> void:
	var hit: float = clampf(e.flash / 0.12, 0.0, 1.0)
	var look: Vector2 = (ship - c).normalized() if ship.distance_to(c) > 1.0 else Vector2.DOWN
	var r: float = e.r
	match e.type:
		# Jardim de Aventuras, fase 1: formiga, Rainha Formiga, vespa e besouro
		"gosma":
			_draw_ant(ci, c, r, 0.0, hit, e.seed, false)
		"rainha":
			_draw_ant(ci, c, r, PI / 2.0, hit, e.seed, true)
		"olhudo":
			_draw_wasp(ci, c, r, e, hit, look)
		"gosma_costas":
			_draw_ant_view(ci, c, r, e, hit, false)
		"gosma_frente":
			_draw_ant_view(ci, c, r, e, hit, true)
		"mastigador_costas":
			_draw_beetle_view(ci, c, r, e, hit, false)
		"mastigador_frente":
			_draw_beetle_view(ci, c, r, e, hit, true)
		"olhudo_costas":
			_draw_wasp_view(ci, c, r, e, hit, false)
		"olhudo_frente":
			_draw_wasp_view(ci, c, r, e, hit, true)
		"rainha_costas":
			_draw_queen_view(ci, c, r, e, hit, false)
		"rainha_frente":
			_draw_queen_view(ci, c, r, e, hit, true)
		"mastigador":
			_draw_beetle(ci, c, r, e, hit)
		"rainha_gosma_antiga":
			_draw_blob(ci, c, r, Color(0.3, 0.8, 0.2).lerp(Color.WHITE, hit), e.seed, 3, look)
			# coroa
			var crown := PackedVector2Array()
			var base_y := c.y - r * 0.85
			for n in 7:
				var x := c.x - r * 0.6 + r * 1.2 * n / 6.0
				crown.append(Vector2(x, base_y - (r * 0.45 if n % 2 == 0 else r * 0.15)))
			crown.append(Vector2(c.x + r * 0.6, base_y + 6))
			crown.append(Vector2(c.x - r * 0.6, base_y + 6))
			ci.draw_colored_polygon(crown, Color(1.0, 0.85, 0.2))
			for n in 4:
				PedroDraw.dot(ci, Vector2(c.x - r * 0.6 + r * 1.2 * n * 2 / 6.0, base_y - r * 0.45), 4.0, Color(1.0, 0.3, 0.6))
		"olho":
			_draw_eye_alien(ci, c, r, e, hit, look)
		"disquinho", "nave_mae":
			_draw_saucer(ci, c, r, e, hit)
		"polvo", "kraken":
			_draw_octo(ci, c, r, e, hit, look)
		"cristal", "lasca", "imperador":
			_draw_crystal(ci, c, r, e, hit)
		_:
			if GardenBugs.draw(self, ci, e, c, hit):
				return
			if type_pack.has(e.type):
				type_pack[e.type].draw_enemy(ci, e, c, ship, self)


# ---------------------------------------------------------------- bichos do jardim, de perfil
# Todos desenhados DE LADO, olhando para +X, costas para cima. A imagem pronta
# é espelhada para o lado em que o bicho anda (ou para o jogador): EnemySprites
# modo "side". Pernas do lado de lá mais escuras, para dar profundidade.

static func _ell(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot := 0.0, n := 18) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	ci.draw_colored_polygon(pts, col)


## Pernas andando: 3 do lado de lá (escuras) ou de cá. hips: x de cada quadril.
func _walk_legs(ci: CanvasItem, hips: Array, hip_y: float, foot_y: float, r: float, walk: float, col: Color, width: float, far: bool) -> void:
	for i in hips.size():
		var ph := walk + i * 2.1 + (PI if far else 0.0)
		var sw := sin(ph) * r * 0.16
		var lift := maxf(0.0, cos(ph)) * r * 0.1
		var hip := Vector2(hips[i], hip_y)
		var out := r * (0.22 - i * 0.22)   # da frente para a frente, de trás para trás
		var knee := Vector2(hip.x + out * 0.6 + sw * 0.4, hip_y - r * 0.18)
		var foot := Vector2(hip.x + out + sw, foot_y - lift)
		ci.draw_polyline(PackedVector2Array([hip, knee, foot]), col, width)


## Formiga (queen = Rainha Formiga: asas, coroa e barrigão).
func _draw_ant(ci: CanvasItem, c: Vector2, r: float, _rot: float, hit: float, seed: float, queen: bool) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE)
	var body := (Color(0.62, 0.16, 0.1) if queen else Color(0.78, 0.2, 0.12)).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.55)
	var walk := time * (6.0 if queen else 14.0) + seed
	var lw := maxf(1.6, r * 0.07)
	var hips := [r * 0.18, r * 0.06, -r * 0.06]
	var wing_t := 0.5 + 0.5 * sin(time * 5.0)
	if queen:   # asa de lá
		_ell(ci, Vector2(-r * 0.35, -r * 0.42) , r * 0.6, r * 0.16, Color(0.8, 0.85, 0.95, 0.3), -0.35 - wing_t * 0.25)
	_walk_legs(ci, hips, -r * 0.02, r * 0.5, r, walk, dark.darkened(0.3), lw, true)
	# barriga levantada atrás, cintura, tórax, cabeça
	var abd := Vector2(-r * (0.62 if queen else 0.56), -r * 0.12)
	_ell(ci, abd, r * (0.55 if queen else 0.42), r * (0.38 if queen else 0.3), body, -0.25)
	if queen:
		for kk in 3:
			ci.draw_arc(abd + Vector2(r * 0.25 - kk * r * 0.22, 0), r * 0.36, -1.0, 1.0, 10, dark, 2.0)
	PedroDraw.dot(ci, abd + Vector2(-r * 0.1, -r * 0.14), r * 0.1, Color(1, 1, 1, 0.3))
	PedroDraw.dot(ci, Vector2(-r * 0.14, -r * 0.08), r * 0.09, body)
	_ell(ci, Vector2(r * 0.08, -r * 0.1), r * 0.26, r * 0.16, body, 0.15)
	var head := Vector2(r * 0.55, -r * 0.2)
	PedroDraw.dot(ci, head, r * 0.24, body)
	PedroDraw.dot(ci, head + Vector2(r * 0.07, -r * 0.06), r * 0.075, Color(0.05, 0.02, 0.02))
	PedroDraw.dot(ci, head + Vector2(r * 0.09, -r * 0.08), r * 0.025, Color(1, 1, 1, 0.8))
	var bite := 0.06 * sin(time * 6.0 + seed) * r
	ci.draw_line(head + Vector2(r * 0.18, r * 0.1), head + Vector2(r * 0.38, r * 0.16 + bite), dark, lw)
	var aw := sin(time * 4.0 + seed) * 0.15
	var elbow := head + Vector2(r * 0.12, -r * 0.5).rotated(aw)
	ci.draw_polyline(PackedVector2Array([head + Vector2(r * 0.05, -r * 0.2), elbow, elbow + Vector2(r * 0.35, r * 0.1).rotated(aw)]), dark, maxf(1.2, r * 0.05))
	_walk_legs(ci, hips, -r * 0.02, r * 0.5, r, walk, dark, lw, false)
	if queen:
		# asa de cá
		_ell(ci, Vector2(-r * 0.3, -r * 0.5), r * 0.62, r * 0.17, Color(0.9, 0.95, 1.0, 0.4), -0.3 - wing_t * 0.3)
		# coroa de perfil em cima da cabeça
		var cb := head + Vector2(-r * 0.2, -r * 0.2)
		var crown := PackedVector2Array([cb])
		for n in 5:
			crown.append(cb + Vector2(r * 0.1 * n, -r * (0.28 if n % 2 == 0 else 0.12)))
		crown.append(cb + Vector2(r * 0.4, 0))
		ci.draw_colored_polygon(crown, Color(1.0, 0.85, 0.2))
		for n in 3:
			PedroDraw.dot(ci, cb + Vector2(r * 0.2 * n, -r * 0.28), r * 0.04, Color(1.0, 0.3, 0.6))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Vespa de perfil: barriga listrada caída para trás com ferrão, asas zumbindo.
func _draw_wasp(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float, _look: Vector2) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE)
	r *= 1.3   # vespa é fininha: desenha maior para aparecer
	var yellow := Color(1.0, 0.82, 0.12).lerp(Color.WHITE, hit)
	var black := Color(0.08, 0.06, 0.04)
	var w := 0.5 + 0.5 * sin(time * 48.0 + 0.7 + e.seed)   # bate rápido: 24 quadros, troca a cada quadro
	var root := Vector2(0, -r * 0.16)
	# asa de lá
	var a2 := -PI * 0.9 + (1.0 - w) * 1.2
	_ell(ci, root + Vector2.from_angle(a2) * r * 0.32, r * 0.35, r * 0.1, Color(0.75, 0.82, 0.95, 0.35), a2)
	# pernas penduradas
	for i in 3:
		var hip := Vector2(r * (0.08 - i * 0.08), r * 0.1)
		var sw := sin(time * 3.0 + i + e.seed) * r * 0.04
		ci.draw_polyline(PackedVector2Array([hip, hip + Vector2(-r * 0.05 + sw, r * 0.2), hip + Vector2(-r * 0.12 + sw, r * 0.36)]), black, maxf(1.2, r * 0.04))
	# barriga em gomos, caindo para trás
	var dir := Vector2.from_angle(PI - 0.35)
	for i in 5:
		var p := Vector2(-r * 0.12, r * 0.04) + dir * r * (0.16 + i * 0.15)
		_ell(ci, p, r * (0.13 - i * 0.012), r * (0.22 - i * 0.03), black if i % 2 else yellow, -0.35)
	var tip := Vector2(-r * 0.12, r * 0.04) + dir * r * 0.88
	ci.draw_colored_polygon(PackedVector2Array([tip + dir.orthogonal() * r * 0.05, tip - dir.orthogonal() * r * 0.05, tip + dir * r * 0.2]), black)
	# tórax e cabeça
	_ell(ci, Vector2(r * 0.02, -r * 0.02), r * 0.2, r * 0.18, black)
	PedroDraw.dot(ci, Vector2(r * 0.02, -r * 0.1), r * 0.07, yellow)
	var head := Vector2(r * 0.36, 0)
	PedroDraw.dot(ci, head, r * 0.18, yellow)
	_ell(ci, head + Vector2(r * 0.03, -r * 0.04), r * 0.09, r * 0.13, black)   # olhão
	PedroDraw.dot(ci, head + Vector2(r * 0.05, -r * 0.09), r * 0.03, Color(1, 1, 1, 0.8))
	ci.draw_polyline(PackedVector2Array([head + Vector2(r * 0.05, -r * 0.15), head + Vector2(r * 0.18, -r * 0.42), head + Vector2(r * 0.32, -r * 0.38)]), black, maxf(1.2, r * 0.04))
	# asa de cá
	var a1 := -PI * 0.98 + w * 1.25
	_ell(ci, root + Vector2.from_angle(a1) * r * 0.34, r * 0.37, r * 0.11, Color(0.88, 0.94, 1.0, 0.5), a1)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Rainha Formiga vista DE COSTAS (indo para longe: barrigão perto de nós,
## cabeça lá no fundo) ou DE FRENTE (vindo: cara grande, coroa, pinças).
func _draw_queen_view(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float, front: bool) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE)
	var body := Color(0.62, 0.16, 0.1).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.55)
	var w := 0.5 + 0.5 * sin(time * 5.0 + e.seed)
	var lw := maxf(1.8, r * 0.06)
	# asas abertas para os dois lados, batendo
	for s in [-1.0, 1.0]:
		for kk in 2:
			var a: float = -PI / 2.0 + s * (0.75 + kk * 0.5 + w * 0.35)
			_ell(ci, Vector2(0, -r * 0.1) + Vector2.from_angle(a) * r * (0.55 - kk * 0.08), r * (0.55 - kk * 0.12), r * 0.15,
				Color(0.85, 0.9, 1.0, 0.35), a)
	# pernas abertas, penduradas (de frente: as da frente esticadas para nós)
	for s in [-1.0, 1.0]:
		for i in 3:
			var hip := Vector2(s * r * 0.12, r * (0.0 + i * 0.08))
			var sw := sin(time * 4.0 + i * 2.0 + s) * r * 0.04
			var knee := hip + Vector2(s * r * (0.35 + i * 0.05), -r * 0.12 + sw)
			var foot := knee + Vector2(s * r * 0.12, r * (0.38 + (0.12 if front and i == 0 else 0.0)))
			ci.draw_polyline(PackedVector2Array([hip, knee, foot]), dark, lw)
	if front:
		# barriga lá atrás (aparece um pedaço por cima da cabeça), tórax, cara grande
		_ell(ci, Vector2(0, -r * 0.42), r * 0.42, r * 0.3, body.darkened(0.25))
		_ell(ci, Vector2(0, -r * 0.12), r * 0.3, r * 0.22, body.darkened(0.1))
		var head := Vector2(0, r * 0.12)
		PedroDraw.dot(ci, head, r * 0.36, body)
		for s in [-1.0, 1.0]:
			_ell(ci, head + Vector2(s * r * 0.17, -r * 0.06), r * 0.1, r * 0.13, Color(0.05, 0.02, 0.02))   # olhos
			PedroDraw.dot(ci, head + Vector2(s * r * 0.14, -r * 0.1), r * 0.035, Color(1, 1, 1, 0.85))
			var bite := 0.15 + 0.15 * absf(sin(time * 6.0 + e.seed))
			ci.draw_polyline(PackedVector2Array([head + Vector2(s * r * 0.12, r * 0.25), head + Vector2(s * r * (0.22 - bite * 0.3), r * 0.45),
				head + Vector2(s * r * 0.02, r * 0.5)]), dark, maxf(2.0, r * 0.07))   # pinças
			var aw := sin(time * 4.0 + s) * 0.1
			ci.draw_polyline(PackedVector2Array([head + Vector2(s * r * 0.1, -r * 0.25), head + Vector2(s * r * 0.3, -r * 0.6).rotated(aw),
				head + Vector2(s * r * 0.55, -r * 0.5).rotated(aw)]), dark, maxf(1.4, r * 0.05))   # antenas
		# coroa de frente
		var cb := head + Vector2(0, -r * 0.32)
		var crown := PackedVector2Array([cb + Vector2(-r * 0.24, 0)])
		for n in 5:
			crown.append(cb + Vector2(-r * 0.24 + r * 0.12 * n, -r * (0.26 if n % 2 == 0 else 0.1)))
		crown.append(cb + Vector2(r * 0.24, 0))
		ci.draw_colored_polygon(crown, Color(1.0, 0.85, 0.2))
		for n in 3:
			PedroDraw.dot(ci, cb + Vector2(-r * 0.24 + r * 0.24 * n, -r * 0.26), r * 0.04, Color(1.0, 0.3, 0.6))
	else:
		# cabeça lá no fundo (pequena, em cima), tórax, barrigão listrado perto de nós
		var head := Vector2(0, -r * 0.42)
		PedroDraw.dot(ci, head, r * 0.18, body.darkened(0.2))
		var cb := head + Vector2(0, -r * 0.14)
		ci.draw_colored_polygon(PackedVector2Array([cb + Vector2(-r * 0.14, 0), cb + Vector2(-r * 0.14, -r * 0.14), cb + Vector2(-r * 0.05, -r * 0.06),
			cb + Vector2(0, -r * 0.16), cb + Vector2(r * 0.05, -r * 0.06), cb + Vector2(r * 0.14, -r * 0.14), cb + Vector2(r * 0.14, 0)]), Color(0.85, 0.7, 0.15))
		for s in [-1.0, 1.0]:
			ci.draw_line(head + Vector2(s * r * 0.08, -r * 0.1), head + Vector2(s * r * 0.3, -r * 0.35), dark, maxf(1.4, r * 0.05))
		_ell(ci, Vector2(0, -r * 0.18), r * 0.26, r * 0.18, body.darkened(0.1))
		var abd := Vector2(0, r * 0.2)
		PedroDraw.dot(ci, abd, r * 0.48, body)
		for kk in 3:
			ci.draw_arc(abd, r * (0.16 + kk * 0.12), PI * 0.15, PI * 0.85, 12, dark, 2.0)
		PedroDraw.dot(ci, abd + Vector2(-r * 0.15, -r * 0.18), r * 0.1, Color(1, 1, 1, 0.3))
		PedroDraw.dot(ci, abd + Vector2(0, r * 0.42), r * 0.06, dark)   # pontinha
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Vespa DE COSTAS (barriga listrada com o ferrão apontando para nós) ou
## DE FRENTE (cara amarela, olhões, antenas).
func _draw_wasp_view(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float, front: bool) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE)
	r *= 1.3
	var yellow := Color(1.0, 0.82, 0.12).lerp(Color.WHITE, hit)
	var black := Color(0.08, 0.06, 0.04)
	var w := 0.5 + 0.5 * sin(time * 48.0 + 0.7 + e.seed)   # bate rápido: 24 quadros, troca a cada quadro
	for s in [-1.0, 1.0]:   # asas para os lados, zumbindo
		var a: float = -PI / 2.0 + s * (0.9 + w * 0.5)
		_ell(ci, Vector2(0, -r * 0.08) + Vector2.from_angle(a) * r * 0.35, r * 0.37, r * 0.11, Color(0.85, 0.92, 1.0, 0.45), a)
	for s in [-1.0, 1.0]:   # pernas penduradas
		for i in 2:
			var hip := Vector2(s * r * 0.08, r * (0.05 + i * 0.06))
			ci.draw_polyline(PackedVector2Array([hip, hip + Vector2(s * r * 0.18, r * 0.12), hip + Vector2(s * r * 0.22, r * 0.32)]), black, maxf(1.2, r * 0.04))
	if front:
		PedroDraw.dot(ci, Vector2(0, -r * 0.2), r * 0.18, black)   # tórax atrás
		var head := Vector2(0, r * 0.02)
		PedroDraw.dot(ci, head, r * 0.24, yellow)
		for s in [-1.0, 1.0]:
			_ell(ci, head + Vector2(s * r * 0.13, -r * 0.04), r * 0.09, r * 0.14, black)
			PedroDraw.dot(ci, head + Vector2(s * r * 0.11, -r * 0.1), r * 0.03, Color(1, 1, 1, 0.8))
			ci.draw_polyline(PackedVector2Array([head + Vector2(s * r * 0.06, -r * 0.2), head + Vector2(s * r * 0.18, -r * 0.48), head + Vector2(s * r * 0.32, -r * 0.44)]), black, maxf(1.2, r * 0.04))
			ci.draw_line(head + Vector2(s * r * 0.05, r * 0.16), head + Vector2(s * r * 0.01, r * 0.27), black, maxf(1.5, r * 0.05))   # mandíbulas
	else:
		PedroDraw.dot(ci, Vector2(0, -r * 0.3), r * 0.13, yellow.darkened(0.2))   # cabeça lá no fundo
		PedroDraw.dot(ci, Vector2(0, -r * 0.12), r * 0.17, black)
		var abd := Vector2(0, r * 0.15)
		PedroDraw.dot(ci, abd, r * 0.3, yellow)
		for kk in 3:
			ci.draw_arc(abd, r * (0.08 + kk * 0.09), 0.0, TAU, 16, black, r * 0.045)
		PedroDraw.dot(ci, abd, r * 0.05, black)   # ferrão apontando para nós
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Pernas vistas de frente/de costas: 3 de cada lado, abertas, andando
## alternado (o par do meio no contratempo).
func _spread_legs(ci: CanvasItem, r: float, y0: float, walk: float, col: Color, width: float, reach := 0.5) -> void:
	for s in [-1.0, 1.0]:
		for i in 3:
			var ph: float = walk + i * PI + (PI * 0.5 if s > 0.0 else 0.0)
			var lift := maxf(0.0, sin(ph)) * r * 0.12
			var hip := Vector2(s * r * 0.14, y0 + (i - 1) * r * 0.12)
			var knee := hip + Vector2(s * r * reach * 0.6, -r * 0.14 - lift + (i - 1) * r * 0.05)
			var foot := Vector2(hip.x + s * r * reach, r * 0.5 - lift * 0.5 + (i - 1) * r * 0.06)
			ci.draw_polyline(PackedVector2Array([hip, knee, foot]), col, width)


## Formiga DE COSTAS (indo para o fundo do chão: barriga perto, cabeça lá
## atrás) ou DE FRENTE (vindo: cara, mandíbulas e antenas para nós).
func _draw_ant_view(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float, front: bool) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE)
	var body := Color(0.78, 0.2, 0.12).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.55)
	var walk: float = time * 14.0 + e.seed
	var lw := maxf(1.6, r * 0.07)
	var bob := absf(sin(walk)) * r * 0.03
	_spread_legs(ci, r, r * 0.02, walk, dark, lw, 0.48)
	if front:
		_ell(ci, Vector2(0, -r * 0.34 - bob), r * 0.3, r * 0.22, body.darkened(0.25))   # barriga lá atrás
		PedroDraw.dot(ci, Vector2(0, -r * 0.08 - bob), r * 0.18, body.darkened(0.1))       # tórax
		var head := Vector2(0, r * 0.16 - bob)
		PedroDraw.dot(ci, head, r * 0.3, body)
		for s in [-1.0, 1.0]:
			PedroDraw.dot(ci, head + Vector2(s * r * 0.15, -r * 0.05), r * 0.08, Color(0.05, 0.02, 0.02))
			PedroDraw.dot(ci, head + Vector2(s * r * 0.13, -r * 0.08), r * 0.025, Color(1, 1, 1, 0.8))
			var bite := 0.08 * sin(time * 6.0 + e.seed)
			ci.draw_line(head + Vector2(s * r * 0.1, r * 0.22), head + Vector2(s * r * (0.02 + bite), r * 0.38), dark, lw)
			var aw := sin(time * 4.0 + e.seed + s) * 0.12
			ci.draw_polyline(PackedVector2Array([head + Vector2(s * r * 0.08, -r * 0.22), head + Vector2(s * r * 0.22, -r * 0.55).rotated(aw),
				head + Vector2(s * r * 0.45, -r * 0.48).rotated(aw)]), dark, maxf(1.2, r * 0.05))
	else:
		var head := Vector2(0, -r * 0.4 - bob)
		PedroDraw.dot(ci, head, r * 0.16, body.darkened(0.2))   # cabeça lá no fundo
		for s in [-1.0, 1.0]:
			ci.draw_line(head + Vector2(s * r * 0.05, -r * 0.1), head + Vector2(s * r * 0.25, -r * 0.32), dark, maxf(1.2, r * 0.05))
		PedroDraw.dot(ci, Vector2(0, -r * 0.18 - bob), r * 0.16, body.darkened(0.1))
		var abd := Vector2(0, r * 0.18 - bob)
		_ell(ci, abd, r * 0.36, r * 0.33, body)
		PedroDraw.dot(ci, abd + Vector2(-r * 0.12, -r * 0.12), r * 0.09, Color(1, 1, 1, 0.3))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Besouro DE COSTAS (carapaça inteira com a risca do meio) ou DE FRENTE
## (cabeça e pinças abrindo para nós, carapaça em cima atrás).
func _draw_beetle_view(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float, front: bool) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE)
	var shell := Color(0.12, 0.5, 0.38).lerp(Color.WHITE, hit)
	var dark := Color(0.05, 0.12, 0.1)
	var walk: float = time * 12.0 + e.seed
	_spread_legs(ci, r, r * 0.1, walk, dark, maxf(2.0, r * 0.09), 0.62)
	if front:
		_ell(ci, Vector2(0, -r * 0.12), r * 0.62, r * 0.42, shell)   # carapaça atrás, em cima
		_ell(ci, Vector2(-r * 0.2, -r * 0.3), r * 0.22, r * 0.07, Color(0.6, 1.0, 0.95, 0.45), -0.2)
		var head := Vector2(0, r * 0.22)
		PedroDraw.dot(ci, head, r * 0.26, dark)
		for s in [-1.0, 1.0]:
			PedroDraw.dot(ci, head + Vector2(s * r * 0.13, -r * 0.06), r * 0.06, Color(1.0, 0.9, 0.3))
			var open := 0.15 + 0.4 * absf(sin(time * 7.0 + e.seed))
			var base := head + Vector2(s * r * 0.12, r * 0.18)
			var tip := base + Vector2(s * r * (0.12 + open * 0.3), r * 0.28)
			ci.draw_polyline(PackedVector2Array([base, tip, tip + Vector2(-s * r * 0.16, r * 0.04)]), dark, maxf(2.5, r * 0.11))
	else:
		PedroDraw.dot(ci, Vector2(0, -r * 0.5), r * 0.16, dark)   # cabeça lá no fundo
		var pts := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			pts.append(Vector2(cos(a) * r * 0.58, r * 0.05 + sin(a) * r * 0.55))
		ci.draw_colored_polygon(pts, shell)
		pts.append(pts[0])
		ci.draw_polyline(pts, shell.darkened(0.5), 2.0)
		ci.draw_line(Vector2(0, -r * 0.5), Vector2(0, r * 0.6), shell.darkened(0.55), 2.0)   # risca entre as duas metades
		_ell(ci, Vector2(-r * 0.25, -r * 0.15), r * 0.1, r * 0.28, Color(0.6, 1.0, 0.95, 0.45), 0.15)
		_ell(ci, Vector2(r * 0.28, r * 0.2), r * 0.06, r * 0.15, Color(0.7, 0.6, 1.0, 0.35), -0.1)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Besouro de perfil: carapaça em domo brilhante e pinças abrindo e fechando.
func _draw_beetle(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE)
	var shell := Color(0.12, 0.5, 0.38).lerp(Color.WHITE, hit)
	var dark := Color(0.05, 0.12, 0.1)
	var walk: float = time * 12.0 + e.seed
	var lw := maxf(2.0, r * 0.09)
	var hips := [r * 0.3, 0.0, -r * 0.3]
	_walk_legs(ci, hips, r * 0.2, r * 0.58, r, walk, Color(0.02, 0.05, 0.04), lw, true)
	_ell(ci, Vector2(0, r * 0.2), r * 0.72, r * 0.2, dark)   # barriga
	# pinças (abrem para cima e para baixo)
	var open := 0.12 + 0.4 * absf(sin(time * 7.0 + e.seed))
	for s in [-1.0, 1.0]:
		var base := Vector2(r * 0.88, r * 0.08)
		var tip := base + Vector2.from_angle(s * open) * r * 0.45
		var hook := tip + Vector2.from_angle(s * (open - 1.7)) * r * 0.18
		ci.draw_polyline(PackedVector2Array([base, tip, hook]), dark if s > 0.0 else Color(0.02, 0.05, 0.04), maxf(2.5, r * 0.12))
	PedroDraw.dot(ci, Vector2(r * 0.72, r * 0.08), r * 0.22, dark)   # cabeça
	PedroDraw.dot(ci, Vector2(r * 0.8, -r * 0.02), r * 0.06, Color(1.0, 0.9, 0.3))
	# carapaça em domo
	var dome := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		dome.append(Vector2(-r * 0.05 + cos(a) * r * 0.78, r * 0.18 + sin(a) * r * 0.66))
	ci.draw_colored_polygon(dome, shell)
	ci.draw_polyline(dome, shell.darkened(0.5), 2.0)
	ci.draw_line(dome[0], dome[dome.size() - 1], shell.darkened(0.5), 2.0)
	_ell(ci, Vector2(-r * 0.2, -r * 0.25), r * 0.3, r * 0.09, Color(0.6, 1.0, 0.95, 0.45), -0.35)   # reflexo
	_ell(ci, Vector2(r * 0.25, -r * 0.05), r * 0.12, r * 0.05, Color(0.7, 0.6, 1.0, 0.35), 0.5)
	_walk_legs(ci, hips, r * 0.2, r * 0.6, r, walk, dark, lw, false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_blob(ci: CanvasItem, c: Vector2, r: float, col: Color, seed: float, eyes: int, look: Vector2) -> void:
	var pts := PackedVector2Array()
	for n in 16:
		var a := TAU * n / 16.0
		var w := 1.0 + 0.12 * sin(time * 4.0 + n * 1.7 + seed) + (0.15 if a > 0.3 and a < PI - 0.3 else 0.0) * 0.5
		pts.append(c + Vector2(cos(a) * 1.1, sin(a) * 0.9) * r * w)
	ci.draw_colored_polygon(pts, Color(col, 0.92))
	pts.append(pts[0])
	ci.draw_polyline(pts, col.darkened(0.45), 2.0)
	PedroDraw.dot(ci, c + Vector2(-r * 0.4, -r * 0.35), r * 0.18, Color(1, 1, 1, 0.35))   # brilho
	# gotas caindo
	var drip := fmod(time * 0.8 + seed, 1.0)
	PedroDraw.dot(ci, c + Vector2(r * 0.3, r * (0.85 + drip * 0.6)), 3.0 * (1.0 - drip), Color(col, 1.0 - drip))
	for n in eyes:
		var ex := (n - (eyes - 1) / 2.0) * r * 0.55
		var ep := c + Vector2(ex, -r * 0.15 - (r * 0.25 if eyes == 3 and n == 1 else 0.0))
		ci.draw_line(ep + Vector2(0, r * 0.25), ep, col.darkened(0.3), 3.0)   # anteninha
		PedroDraw.dot(ci, ep, r * 0.2, Color.WHITE)
		PedroDraw.dot(ci, ep + look * r * 0.08, r * 0.1, Color(0.05, 0.05, 0.1))


func _draw_eye_alien(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float, look: Vector2) -> void:
	var body := Color(0.55, 0.25, 0.8).lerp(Color.WHITE, hit)
	var spikes := 10 if e.boss else 6
	for n in spikes:
		var a: float = TAU * n / spikes + e.spin
		var tip := c + Vector2.from_angle(a) * r * (1.35 + 0.1 * sin(time * 5.0 + n))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a - 0.22) * r * 0.9, tip, c + Vector2.from_angle(a + 0.22) * r * 0.9]), body.darkened(0.25))
	PedroDraw.dot(ci, c, r, body)
	PedroDraw.dot(ci, c, r * 0.72, Color(0.95, 0.95, 0.85))
	if e.boss:   # veias
		for n in 6:
			var a := TAU * n / 6.0 + 0.3
			ci.draw_line(c + Vector2.from_angle(a) * r * 0.7, c + Vector2.from_angle(a + 0.25) * r * 0.42, Color(0.9, 0.2, 0.25, 0.8), 2.0)
	var blink := fmod(time + e.seed, 3.7) < 0.12
	if blink:
		ci.draw_line(c - Vector2(r * 0.7, 0), c + Vector2(r * 0.7, 0), Color(0.1, 0.05, 0.1), 3.0)
		return
	var iris := c + look * r * 0.28
	PedroDraw.dot(ci, iris, r * 0.36, Color(0.95, 0.2, 0.3) if e.boss else Color(0.2, 0.9, 0.4))
	PedroDraw.dot(ci, iris, r * 0.16, Color(0.03, 0.02, 0.05))
	PedroDraw.dot(ci, iris + Vector2(-r * 0.1, -r * 0.12), r * 0.07, Color.WHITE)


func _draw_saucer(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float) -> void:
	var bob := sin(time * 3.0 + e.seed) * 2.0
	c.y += bob
	var hull := Color(0.45, 0.55, 0.65).lerp(Color.WHITE, hit)
	# raio trator
	if e.boss:
		var beam := PackedVector2Array([c + Vector2(-r * 0.3, r * 0.25), c + Vector2(r * 0.3, r * 0.25), c + Vector2(r * 0.6, r * 1.6), c + Vector2(-r * 0.6, r * 1.6)])
		ci.draw_colored_polygon(beam, Color(0.4, 1.0, 0.8, 0.12 + 0.06 * sin(time * 6.0)))
	# cúpula
	var dome := PackedVector2Array()
	for n in 13:
		var a := PI + PI * n / 12.0
		dome.append(c + Vector2(cos(a) * r * 0.5, sin(a) * r * 0.6 - r * 0.1))
	ci.draw_colored_polygon(dome, Color(0.5, 1.0, 0.95, 0.55))
	# alienzinho dentro
	PedroDraw.dot(ci, c + Vector2(0, -r * 0.35), r * 0.2, Color(0.4, 0.95, 0.3))
	PedroDraw.dot(ci, c + Vector2(-r * 0.08, -r * 0.38), r * 0.06, Color.BLACK)
	PedroDraw.dot(ci, c + Vector2(r * 0.08, -r * 0.38), r * 0.06, Color.BLACK)
	# casco
	var disc := PackedVector2Array()
	for n in 24:
		var a := TAU * n / 24.0
		disc.append(c + Vector2(cos(a) * r * 1.15, sin(a) * r * 0.32))
	ci.draw_colored_polygon(disc, hull)
	disc.append(disc[0])
	ci.draw_polyline(disc, hull.darkened(0.5), 2.0)
	var lights := 8 if e.boss else 5
	for n in lights:
		var a := TAU * n / lights + time * 2.0
		if sin(a) < 0.0:
			continue
		var on := int(time * 6.0 + n) % 2 == 0
		PedroDraw.dot(ci, c + Vector2(cos(a) * r * 0.95, sin(a) * r * 0.18), r * 0.08, Color(1.0, 0.9, 0.3) if on else Color(1.0, 0.3, 0.4))


func _draw_octo(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float, look: Vector2) -> void:
	var col := Color(0.85, 0.3, 0.7).lerp(Color.WHITE, hit)
	var legs := 8 if e.boss else 6
	for n in legs:
		var pts := PackedVector2Array()
		var base_a := PI * 0.15 + PI * 0.7 * n / (legs - 1)
		var p := c + Vector2.from_angle(base_a) * r * 0.7
		for k in 7:
			pts.append(p)
			var wave := sin(time * 4.0 + n * 0.9 + k * 0.7 + e.seed) * 0.5
			p += Vector2.from_angle(base_a + wave) * r * 0.22
		ci.draw_polyline(pts, col.darkened(0.15), maxf(2.0, r * 0.16))
		PedroDraw.dot(ci, pts[pts.size() - 1], r * 0.06, col.lightened(0.3))
	var head := PackedVector2Array()
	for n in 18:
		var a := TAU * n / 18.0
		head.append(c + Vector2(cos(a) * r, sin(a) * r * (1.15 if sin(a) < 0.0 else 0.7)) + Vector2(0, -r * 0.15))
	ci.draw_colored_polygon(head, col)
	for k in 3:   # pintas
		PedroDraw.dot(ci, c + Vector2(-r * 0.4 + r * 0.4 * k, -r * 0.75), r * 0.09, col.lightened(0.35))
	for sx in [-1.0, 1.0]:
		var ep := c + Vector2(sx * r * 0.38, -r * 0.1)
		PedroDraw.dot(ci, ep, r * 0.2, Color(1.0, 0.95, 0.4))
		ci.draw_rect(Rect2(ep + look * r * 0.06 - Vector2(r * 0.12, r * 0.04), Vector2(r * 0.24, r * 0.08)), Color(0.05, 0.02, 0.05))
	if e.boss:   # brilho cósmico
		ci.draw_arc(c, r * 1.3, time, time + PI, 24, Color(1.0, 0.6, 0.9, 0.4), 2.0)


func _draw_crystal(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float) -> void:
	var col := (Color(0.65, 0.5, 1.0) if e.boss else Color(0.45, 0.9, 1.0)).lerp(Color.WHITE, hit)
	var a0: float = e.spin
	var pts := PackedVector2Array()
	var n_pts := 6 if e.type != "lasca" else 3
	for n in n_pts:
		var a := a0 + TAU * n / n_pts
		pts.append(c + Vector2.from_angle(a) * r * (1.2 if n % 2 == 0 else 0.8))
	ci.draw_colored_polygon(pts, Color(col, 0.75))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(1, 1, 1, 0.9), 2.0)
	for n in n_pts:
		ci.draw_line(c, pts[n], Color(1, 1, 1, 0.35), 1.0)
	PedroDraw.dot(ci, c, r * 0.28, Color(1.0, 1.0, 1.0, 0.5 + 0.4 * sin(time * 6.0 + e.seed)))
	if e.boss:
		# coroa de lascas girando em volta e um olho no meio
		for n in 6:
			var p := c + Vector2.from_angle(-time * 1.5 + TAU * n / 6.0) * r * 1.7
			var sh := PackedVector2Array([p + Vector2(0, -8), p + Vector2(6, 0), p + Vector2(0, 8), p + Vector2(-6, 0)])
			ci.draw_colored_polygon(sh, Color(0.8, 0.7, 1.0, 0.85))
		PedroDraw.dot(ci, c, r * 0.3, Color(0.15, 0.0, 0.25))
		PedroDraw.dot(ci, c, r * 0.14, Color(1.0, 0.3, 0.9))


func _draw_biter(ci: CanvasItem, c: Vector2, r: float, e: Dictionary, hit: float, look: Vector2) -> void:
	var col := Color(1.0, 0.55, 0.15).lerp(Color.WHITE, hit)
	var dir: Vector2 = e.vel.normalized() if e.vel.length() > 5.0 else look
	if e.vel.length() <= 5.0 and e.win != null and is_instance_valid(e.win):
		dir = (e.win.get_global_rect().get_center() - e.pos).normalized()
	var open := 0.15 + 0.5 * absf(sin(time * (9.0 if e.vel.length() <= 5.0 else 5.0) + e.seed))
	var a0 := dir.angle()
	var body := PackedVector2Array([c])
	for n in 21:
		var a := a0 + open + (TAU - 2.0 * open) * n / 20.0
		body.append(c + Vector2.from_angle(a) * r)
	ci.draw_colored_polygon(body, col)
	# dentes
	for side in [-1.0, 1.0]:
		var edge_a: float = a0 + side * open
		for k in 3:
			var p0 := c + Vector2.from_angle(edge_a) * r * (0.35 + 0.22 * k)
			var p1 := c + Vector2.from_angle(edge_a) * r * (0.5 + 0.22 * k)
			var into := Vector2.from_angle(edge_a - side * PI / 2.0) * 5.0
			ci.draw_colored_polygon(PackedVector2Array([p0, p1, (p0 + p1) / 2.0 + into]), Color.WHITE)
	# olho de cima
	var ep := c + Vector2.from_angle(a0 - PI * 0.55) * r * 0.55
	PedroDraw.dot(ci, ep, r * 0.24, Color(0.2, 1.0, 0.4))
	PedroDraw.dot(ci, ep + look * r * 0.07, r * 0.11, Color.BLACK)
	ci.draw_line(c + Vector2.from_angle(a0 + PI) * r * 0.9, c + Vector2.from_angle(a0 + PI) * r * 1.35 + Vector2(0, -4), col.darkened(0.3), 3.0)


## Placar de cima (pontos, fase, corações, inventário): camada própria do mundo,
## que fica quase transparente quando a nave ou um inimigo passa por baixo.
func _draw_loading(ci: CanvasItem) -> void:
	# Tela própria de carregamento: cobre tudo enquanto o jardim fica pronto
	# (o cenário continua sendo montado por baixo). Só retângulos e texto.
	var font := ThemeDB.fallback_font
	var vr: Rect2 = ci.get_viewport_rect()
	var off: Vector2 = world.fx_layer.get_global_rect().position
	var r := Rect2(vr.position - off, vr.size)
	ci.draw_rect(r, Color(0.10, 0.22, 0.14))
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.72), Vector2(r.size.x, r.size.y * 0.28)), Color(0.13, 0.30, 0.16))
	var c := r.get_center()
	var hk := clampf(r.size.y / 720.0, 0.8, 2.0)
	var t1 := "Carregando o jardim" + ".".repeat(1 + int(Time.get_ticks_msec() / 350) % 3)
	var fs := int(34 * hk)
	var w := font.get_string_size("Carregando o jardim...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(c.x - w / 2.0, c.y - 30.0 * hk)
	ci.draw_string_outline(font, p, t1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(6 * hk), Color(0, 0, 0, 0.6))
	ci.draw_string(font, p, t1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.7))
	var sub: String = str(cur.get("titulo", "Fase %d" % (level + 1))) + "  •  " + str(cur.name)
	var fs2 := int(20 * hk)
	var w2 := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
	ci.draw_string(font, Vector2(c.x - w2 / 2.0, c.y + 10.0 * hk), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(0.8, 1.0, 0.8, 0.9))
	var bw := minf(r.size.x * 0.5, 520.0 * hk)
	var bar := Rect2(c.x - bw / 2.0, c.y + 40.0 * hk, bw, 14.0 * hk)
	var k := clampf(float(world.get("warm_progress")), 0.0, 1.0)
	ci.draw_rect(bar, Color(0, 0, 0, 0.35))
	ci.draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), Color(0.55, 0.9, 0.35))
	ci.draw_rect(bar, Color(1, 1, 1, 0.5), false, 2.0)


## "Assinatura" do placar de cima: o mundo só redesenha esse nó quando ela muda
## (pontos, vidas, onda, armas...). Parado, o placar não custa nada por quadro.
func hud_top_key() -> Array:
	if loading:
		return [Time.get_ticks_msec()]   # tela de carregar anima: sempre
	var pop := Time.get_ticks_msec() - _sel_ms < 320
	return [score, my_score, run_total, lives, wave, state, cur.name, ceili(maxf(timer, 0.0)), sweets,
		weapon, int(weapon_t * 8.0), inventory.duplicate(), _inv_key(), shield, Time.get_ticks_msec() if pop else 0,
		world.hud_area(), hud_scale]


func _inv_key() -> Array:
	var out: Array = []
	for v in inv_t:
		out.append(int(float(v) * 8.0))
	return out


func draw_hud_top(ci: CanvasItem, origin: Vector2) -> void:
	if loading:
		_draw_loading(ci)
		return
	var k := hud_scales(world.play_area().size).x
	_begin_scale(ci, k)
	_draw_hud(ci, origin, k)
	_end_scale(ci)


## Bombinhas: camada própria (também apaga quando algo passa por baixo).
func draw_hud_bombs(ci: CanvasItem, origin: Vector2) -> void:
	if spectator:
		return
	var kb := hud_scales(world.play_area().size).y
	_begin_scale(ci, kb)
	_draw_bombs(ci, origin, kb)
	_end_scale(ci)


## Transparência inteligente: quase opaco normalmente; apaga quando a nave ou
## um alienígena está embaixo (volta suave quando saem).
var hud_top_alpha := 0.9
var hud_bombs_alpha := 0.9
const HUD_ALPHA := 0.9
const HUD_ALPHA_COVERED := 0.22


func hud_top_rects() -> Array:
	var area: Rect2 = world.hud_area()
	var k := hud_scales(world.play_area().size).x
	var hearts := maxi(LIVES, lives)
	var slots := inventory.size() + (1 if weapon != "" else 0) + (1 if shield else 0)
	var right_w := (40.0 + hearts * 30.0 + slots * 40.0 + 40.0) * k
	return [Rect2(area.end.x - right_w, area.position.y, right_w, 66.0 * k),
		Rect2(area.get_center().x - 190.0 * k, area.position.y, 380.0 * k, 32.0 * k)]


func hud_bombs_rect() -> Rect2:
	var area: Rect2 = world.hud_area()
	var kb := hud_scales(world.play_area().size).y
	return Rect2(area.position.x, area.end.y - 80.0 * kb, (38.0 + maxi(bombs, 1) * BOMB_SPACING) * kb, 80.0 * kb)


func _covered(rects: Array, ship: Vector2) -> bool:
	for r in rects:
		var rr: Rect2 = r
		if ship_alive() and rr.grow(14.0).has_point(ship):
			return true
		for e in enemies:
			if e.t > 0.3 and rr.grow(e.r).has_point(e.pos):
				return true
	return false


func _update_hud_fade(delta: float, ship: Vector2) -> void:
	var k := clampf(delta * 8.0, 0.0, 1.0)
	if world.hud_outside():   # tela em pé: o placar está nas faixas, nunca tampa nada
		hud_top_alpha = lerpf(hud_top_alpha, HUD_ALPHA, k)
		hud_bombs_alpha = lerpf(hud_bombs_alpha, HUD_ALPHA, k)
		return
	hud_top_alpha = lerpf(hud_top_alpha, HUD_ALPHA_COVERED if _covered(hud_top_rects(), ship) else HUD_ALPHA, k)
	hud_bombs_alpha = lerpf(hud_bombs_alpha, 0.35 if _covered([hud_bombs_rect()], ship) else HUD_ALPHA, k)


func _draw_hud(ci: CanvasItem, origin: Vector2, hk: float) -> void:
	var font := ThemeDB.fallback_font
	var area: Rect2 = world.hud_area()
	area.position -= origin
	area = Rect2(area.position / hk, area.size / hk)
	var lc: Color = cur.color
	var top := area.position.y + 8.0
	# vidas (corações), à direita, embaixo dos pontos (fora dos ícones)
	var hearts := 0 if spectator else maxi(LIVES, lives)   # servidor: sem corações
	for n in hearts:
		var hc := Vector2(area.end.x - 26.0 - (hearts - 1 - n) * 30.0, top + 42.0)
		var col := Color(1.0, 0.3, 0.5) if n < lives else Color(1, 1, 1, 0.18)
		PedroDraw.dot(ci, hc + Vector2(-5, -3), 6.5, col)
		PedroDraw.dot(ci, hc + Vector2(5, -3), 6.5, col)
		ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-11, -1), hc + Vector2(11, -1), hc + Vector2(0, 11)]), col)
	# fase, onda e pontos
	var stage := "CHEFÃO" if state in ["boss", "boss_dying"] else ("%s %d  •  %d s" % [str(cur.get("coleta", "doces")).capitalize(), sweets, ceili(maxf(timer, 0.0))] if cur.get("bonus", false) else "Onda %d/%d" % [wave + 1, cur.waves.size()])
	var info := "%s  •  %s" % [cur.name, stage]
	_text(ci, font, Vector2(area.get_center().x, top + 18.0), info, 15, lc)
	var sc := "Pontos %d" % score
	if group_mode():
		sc = ("Equipe %d" % (run_total + score)) if spectator else "Você %d  •  Equipe %d" % [my_score, run_total + score]
	var w := font.get_string_size(sc, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	_text_left(ci, font, Vector2(area.end.x - w - 14.0, top + 18.0), sc, 15, Color(1, 1, 1, 0.9))
	# inventário na mesma linha dos corações, à esquerda deles (placar compacto)
	_draw_inventory(ci, font, _inv_right(area))


## Faixa central ("Onda 1 de 3", "Arma nova"...): fundo bem transparente e
## letras fortes com contorno escuro (legíveis em qualquer fundo).
func _draw_banner(ci: CanvasItem, origin: Vector2, hk: float) -> void:
	if banner_t <= 0.0 or banner == "" or loading:
		return
	var font := ThemeDB.fallback_font
	var area: Rect2 = world.play_area()
	area.position -= origin
	area = Rect2(area.position / hk, area.size / hk)
	var lc: Color = cur.color
	var a := clampf(banner_t / 0.4, 0.0, 1.0)
	var cy := area.get_center().y - 30.0
	PedroDraw.box(ci, Rect2(area.position.x, cy - 40.0, area.size.x, 60.0 if banner_sub.is_empty() else 84.0), Color(0, 0.04, 0.02, 0.2 * a))
	_text_outlined(ci, font, Vector2(area.get_center().x, cy), banner, 26, Color(lc, a))
	if banner_sub != "":
		_text_outlined(ci, font, Vector2(area.get_center().x, cy + 28.0), banner_sub, 15, Color(1, 1, 1, 0.95 * a))


func _text_outlined(ci: CanvasItem, font: Font, center: Vector2, s: String, size: int, col: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := center + Vector2(-w / 2.0, size * 0.35)
	ci.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 5), Color(0, 0, 0, 0.8 * col.a))
	ci.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## Barrinha de vida grudada no chefão (embaixo dele; em cima se estiver
## perto da borda de baixo). Cresce um pouco com o placar, menos que ele.
func _draw_boss_bar(ci: CanvasItem, origin: Vector2) -> void:
	if boss.is_empty() or not state in ["boss", "boss_dying"] or not enemies.has(boss):
		return
	var area: Rect2 = world.play_area()
	var bk := clampf(sqrt(hud_scale), 1.0, 1.6)
	var r: float = boss.r
	var bw := maxf(r * 2.2, 80.0)
	var bh := 6.0 * bk
	var y: float = boss.pos.y + r + 10.0 * bk
	if y + bh > area.end.y - 8.0:
		y = boss.pos.y - r - 10.0 * bk - bh
	var br := Rect2(boss.pos.x - bw / 2.0 - origin.x, y - origin.y, bw, bh)
	var k := clampf(float(boss.hp) / boss.maxhp, 0.0, 1.0)
	PedroDraw.box(ci, br.grow(1.5), Color(1, 1, 1, 0.35))
	PedroDraw.box(ci, br, Color(0, 0, 0, 0.65))
	PedroDraw.box(ci, Rect2(br.position, Vector2(bw * k, bh)), _color_of(boss.type).lerp(Color(1, 0.2, 0.2), 1.0 - k))


func _text(ci: CanvasItem, font: Font, center: Vector2, s: String, size: int, col: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text_left(ci, font, Vector2(center.x - w / 2.0, center.y), s, size, col)


func _text_left(ci: CanvasItem, font: Font, at: Vector2, s: String, size: int, col: Color) -> void:
	ci.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, col.a * 0.85))
	ci.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


# ================================================================ réplica (convidado)

## Convidado: aplica a "foto" que o anfitrião mandou (coordenadas convertidas
## para a tela deste aparelho). Inimigos deslizam até a posição nova.
func apply_snapshot(sn: Dictionary, co) -> void:
	var fa: Array = sn.get("fa", [])
	if fa.size() == 4:
		co.host_area = Rect2(fa[0], fa[1], fa[2], fa[3])
	var k: float = co.scale()
	state = str(sn.get("st", state))
	score = int(sn.get("sc", score))
	run_total = int(sn.get("rt", run_total))
	var me: Dictionary = sn.get("me", {})
	lives = int(me.get("li", lives))
	invuln = float(me.get("iv", 0.0))
	weapon = str(me.get("w", ""))
	weapon_t = float(me.get("wt", 0.0))
	inventory = Array(me.get("in", []))
	inv_t = Array(me.get("it", []))
	_inv_sync()
	shield = bool(me.get("sh", false))
	reflect_t = float(me.get("rf", 0.0))
	bombs = int(me.get("bo", bombs))
	my_score = int(me.get("ms", my_score))
	my_revive = float(me.get("rv", 0.0))
	if state == "over" and not reported:
		report()   # grupo: cada um manda os seus pontos para o placar
	banner = str(sn.get("bn", ""))
	banner_sub = str(sn.get("bs", ""))
	banner_t = float(sn.get("bt", 0.0))
	wave = int(sn.get("wa", wave))
	timer = float(sn.get("tm", timer))
	# alienígenas (13 números cada)
	var names: PackedStringArray = sn.get("en", PackedStringArray())
	var ef: PackedFloat32Array = sn.get("e", PackedFloat32Array())
	var n := names.size()
	if ef.size() != n * 13:
		return
	while enemies.size() > n:
		enemies.pop_back()
	var trails: Dictionary = sn.get("tr", {})
	for i in n:
		var b := i * 13
		var target: Vector2 = co.to_guest(Vector2(ef[b], ef[b + 1]))
		var e: Dictionary
		if i < enemies.size() and enemies[i].type == names[i]:
			e = enemies[i]
		else:
			e = {"type": names[i], "pos": target, "goal": target, "goal_t": 0.0, "cool": 99.0, "bite": 0.0,
				"phase": 1, "win": null, "boss": false, "trail": []}
			if i < enemies.size():
				enemies[i] = e
			else:
				enemies.append(e)
		e.target = target
		e.r = ef[b + 2] * k
		e.flash = ef[b + 3]
		e.spin = ef[b + 4]
		e.vel = Vector2(ef[b + 5], ef[b + 6]) * k
		e.seed = ef[b + 7]
		e.t = ef[b + 8]
		e.hp = int(ef[b + 9])
		e.maxhp = int(ef[b + 10])
		e.z = ef[b + 11]
		if ef[b + 12] > 0.0:
			e.r0 = ef[b + 12] * k   # bicho de chão: a imagem é do tamanho base
		e.boss = false
		var tr: Array = []
		if trails.has(i):
			var tf: PackedFloat32Array = trails[i]
			for j in range(0, tf.size() - 1, 2):
				tr.append(co.to_guest(Vector2(tf[j], tf[j + 1])))
		e.trail = tr
	# jardim: minhoca saindo da terra, tatuzinho enrolado, debaixo da terra, rasteiro, lado
	var e2: PackedFloat32Array = sn.get("e2", PackedFloat32Array())
	if e2.size() == n * 3:
		for i in n:
			var e: Dictionary = enemies[i]
			var pop := e2[i * 3]
			if pop >= 0.0:
				e.pop = pop
				e.hide = pop < 0.5
			else:
				e.erase("pop")
				e.erase("hide")
			var fl := int(e2[i * 3 + 1])
			e.roll = (fl & 1) != 0
			e.under = (fl & 2) != 0
			e.low = (fl & 4) != 0
			e.face = e2[i * 3 + 2]
			if e.under:   # debaixo da terra: na faixa de terra DESTA tela
				e.target = Vector2(e.target.x, _under_y(e))
				e.pos.y = e.target.y
	var bi := int(sn.get("bi", -1))
	boss = enemies[bi] if bi >= 0 and bi < enemies.size() else {}
	if not boss.is_empty():
		boss.boss = true
	# tiros dos alienígenas
	shots.clear()
	var sf: PackedFloat32Array = sn.get("s", PackedFloat32Array())
	var sc: PackedInt32Array = sn.get("sc2", PackedInt32Array())
	for i in range(0, sf.size() - 4, 5):
		shots.append({"pos": co.to_guest(Vector2(sf[i], sf[i + 1])), "vel": Vector2(sf[i + 2], sf[i + 3]) * k,
			"r": sf[i + 4] * k, "life": 1.0, "color": Color.hex(sc[i / 5] & 0xFFFFFFFF) if i / 5 < sc.size() else Color.RED})
	# itens
	pickups.clear()
	var kn: PackedStringArray = sn.get("kn", PackedStringArray())
	var kf: PackedFloat32Array = sn.get("k", PackedFloat32Array())
	for i in kn.size():
		var b := i * 6
		if b + 5 >= kf.size():
			break
		pickups.append({"kind": kn[i], "pos": co.to_guest(Vector2(kf[b], kf[b + 1])), "vel": Vector2.ZERO,
			"t": kf[b + 2], "life": kf[b + 3], "value": int(kf[b + 4]), "seed": kf[b + 5]})
	# lasers do chefão
	lasers.clear()
	var lz: PackedFloat32Array = sn.get("lz", PackedFloat32Array())
	var lz2: PackedFloat32Array = sn.get("lz2", PackedFloat32Array())
	for i in range(0, lz.size() - 6, 7):
		var l := {"from": co.to_guest(Vector2(lz[i], lz[i + 1])), "dir": Vector2(lz[i + 2], lz[i + 3]),
			"t": lz[i + 4], "warn": lz[i + 5], "dur": lz[i + 6], "hit_windows": false, "owner": null}
		var j := i / 7 * 2
		if j + 1 < lz2.size() and lz2[j] > 2.5:   # feixe de luz do farol
			l.light = true
			l.len = lz2[j + 1] * k
		elif j + 1 < lz2.size() and lz2[j] > 1.5:   # raio da chuva
			l.bolt = true
			l.len = lz2[j + 1] * k
			l.seed = float(i)
		elif j + 1 < lz2.size() and lz2[j] > 0.5:   # língua de sapo (estica e volta)
			l.tongue = true
			l.len = lz2[j + 1] * k
		lasers.append(l)
	# perigo da fase (regador, teias, vento): igual ao do anfitrião
	var hza: Array = sn.get("hz", [])
	if hza.size() >= 5:
		hazard.st = str(hza[0])
		hazard.t = float(hza[1])
		hazard.dir = float(hza[2])
		hazard.x = co.to_guest(Vector2(float(hza[3]), 0.0)).x
		hazard.time = float(hza[4])
		hazard.flash = float(hza[5]) if hza.size() > 5 else 0.0
		var webs: Array = []
		var wb: PackedFloat32Array = sn.get("wb", PackedFloat32Array())
		for i in range(0, wb.size() - 4, 5):
			webs.append({"pos": co.to_guest(Vector2(wb[i], wb[i + 1])), "t": wb[i + 2], "life": wb[i + 3], "rot": wb[i + 4]})
		hazard.webs = webs
		var slime: Array = []
		var slf: PackedFloat32Array = sn.get("sl", PackedFloat32Array())
		for i in range(0, slf.size() - 4, 5):
			slime.append({"pos": co.to_guest(Vector2(slf[i], slf[i + 1])), "t": slf[i + 2], "life": slf[i + 3], "k": "fedor" if slf[i + 4] > 1.5 else ("mel" if slf[i + 4] > 0.5 else "")})
		hazard.slime = slime
		var drips: Array = []
		var dpf: PackedFloat32Array = sn.get("dp", PackedFloat32Array())
		for i in range(0, dpf.size() - 3, 4):
			var gp: Vector2 = co.to_guest(Vector2(dpf[i], dpf[i + 1]))
			drips.append({"x": gp.x, "y": gp.y, "t": dpf[i + 2], "fell": dpf[i + 3] > 0.5})
		hazard.drips = drips
		var walls: Array = []
		var wlf: PackedFloat32Array = sn.get("wl", PackedFloat32Array())
		for i in range(0, wlf.size() - 3, 4):
			var wp: Vector2 = co.to_guest(Vector2(wlf[i], wlf[i + 1]))
			walls.append({"x": wp.x, "gy": wp.y, "t": wlf[i + 2], "life": wlf[i + 3]})
		if not walls.is_empty() or hazard.has("walls"):
			hazard.walls = walls
		var cracks: Array = []
		var crf: PackedFloat32Array = sn.get("cr", PackedFloat32Array())
		for i in range(0, crf.size() - 2, 3):
			cracks.append({"x": co.to_guest(Vector2(crf[i], 0.0)).x, "t": crf[i + 1], "fell": crf[i + 2] > 0.5})
		hazard.cracks = cracks
		var h3: PackedFloat32Array = sn.get("h3", PackedFloat32Array())   # perigos do Grupo 3
		if not h3.is_empty():
			GardenBugs3.unpack(self, h3, co.to_guest)
		var h4: PackedFloat32Array = sn.get("h4", PackedFloat32Array())   # perigos do Grupo 4
		if not h4.is_empty():
			GardenBugs4.unpack(self, h4, co.to_guest)
	# raio de energia do anfitrião
	var bm: Array = sn.get("bm", [])
	if bm.size() == 5 and bm[0]:
		beam_seen = time
		beam_from = co.to_guest(Vector2(bm[1], bm[2]))
		beam_dir = Vector2(bm[3], bm[4])
	# acontecimentos: explosões e números de pontos
	for ev in sn.get("ev", []):
		if not ev is Array or ev.is_empty():
			continue
		match str(ev[0]):
			"x":
				if ev.size() >= 4:
					var p: Vector2 = co.to_guest(Vector2(ev[1], ev[2]))
					world.spawn_explosion(p, float(ev[3]) * k)
					if float(ev[3]) >= 1.0:
						_bus_play("explosao", p, 1.0, -8.0)
			"marca":
				if ev.size() >= 4 and world.chat:
					world.chat.on_mark_event(str(ev[1]), Vector2(float(ev[2]), float(ev[3])))
			"fala":
				if ev.size() >= 3 and world.chat:
					world.chat.on_event(str(ev[1]), str(ev[2]))
			"s":   # um som que tocou no anfitrião (tiro dos outros, acerto, item...)
				if ev.size() >= 6:
					_bus_play(str(ev[1]), co.to_guest(Vector2(float(ev[2]), float(ev[3]))), float(ev[4]), float(ev[5]))
			"pop":
				if ev.size() >= 6:
					var p2: Vector2 = co.to_guest(Vector2(ev[1], ev[2]))
					popups.append({"text": str(ev[3]), "pos": p2, "t": 0.0, "color": Color.hex(int(ev[4]) & 0xFFFFFFFF), "size": int(ev[5])})
					_bus_play("bip", p2, 2.0, -4.0)


## Altura da minhoca debaixo da terra (na faixa de terra lá embaixo).
func _under_y(e: Dictionary) -> float:
	if _bg() and _bg().ground_active():
		return _bg().front_base_y() + float(e.get("r0", e.r)) * 0.9 + 4.0
	return float(e.pos.y)


func _update_replica(delta: float) -> void:
	_update_few(delta)
	time += delta
	banner_t -= delta
	invuln -= delta
	# o perigo anda entre uma foto e outra (o vento empurra também quem é convidado)
	hazard.t = float(hazard.get("t", 0.0)) - delta
	hazard.time = float(hazard.get("time", 0.0)) + delta
	for w in hazard.get("webs", []):
		w.t += delta
	hazard.flash = maxf(0.0, float(hazard.get("flash", 0.0)) - delta)
	for e in enemies:
		if e.has("target"):
			e.target += e.vel * delta   # segue andando até a próxima foto
			e.pos = e.pos.lerp(e.target, clampf(delta * 14.0, 0.0, 1.0))
	for s in shots:
		s.pos += s.vel * delta
	for b in bomb_fx:
		b.t += delta
	bomb_fx = bomb_fx.filter(func(b): return b.t < 0.7)
	_update_popups(delta)
	_update_hud_fade(delta, world.ship_state.get("pos", Vector2.ZERO))
