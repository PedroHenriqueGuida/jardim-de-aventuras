class_name MissionParallax
extends Control
## Fundo em parallax do modo Missão (e papel de parede animado): fica atrás dos
## ícones, um cenário por fase. Tudo desenhado com primitivas, sem imagens.
##
## Usa o Parallax2D do Godot: cada camada que se mexe é um Parallax2D com
## `autoscroll` (anda sozinha), `repeat_size` (repete sem emenda) e
## `scroll_offset` (a nave empurra, mais nas camadas da frente). Como o desktop
## não tem Camera2D, `ignore_camera_scroll` fica ligado e o deslocamento da nave
## vai direto no `scroll_offset`. Dentro de cada Parallax2D há um Node2D que
## desenha a camada com primitivas UMA vez (o Godot guarda os comandos); só as
## camadas com animação própria (bolhas, olhos, discos...) redesenham, a cada
## 2 ou 3 quadros. O céu de fundo é um Node2D parado.
##
## Fases além das 5 primeiras repetem os cenários (theme_for).

const THEMES := ["pantano", "nebulosa", "frota", "abismo", "cristal"]
const FADE := 0.8
## Câmera virtual: o fundo segue a nave com uma mola amortecida (anda macio,
## sem tranco e sem passar do ponto). Quanto a câmera anda por pixel da nave:
const CAM_RANGE := Vector2(0.35, 0.65)
const CAM_STIFFNESS := 3.2   ## mais alto = alcança a nave mais rápido
## Perspectiva: com a câmera no alto você "vê mais chão" (morros, algas, picos
## esticam a partir da base); embaixo, o chão achata. Mais nas camadas da
## frente. Ao andar de lado o chão se inclina um pouco contra o movimento.
const PERSPECTIVE := 0.35
const LEAN := 0.00016
const LEAN_MAX := 0.12

var world   ## PedroWorld
## Papel de parede animado: mostra sempre este cenário (índice de THEMES),
## sem depender da missão. -1 = modo Missão (segue a fase em andamento).
var forced := -1
var level := -1         ## fase mostrada agora
var alpha := 0.0
var is_wallpaper := false   ## este é o do papel de parede (não o fundo da missão)
var time := 0.0
var cam := Vector2.ZERO       ## posição da câmera virtual (px, relativa ao centro)
var cam_vel := Vector2.ZERO   ## velocidade da câmera (px/s)
var _rng := RandomNumberGenerator.new()
var _items := {}        ## formas sorteadas (geradas ao trocar de fase)
var _layers: Array = []
var _built_size := Vector2.ZERO
var _frame := 0
var _t := PedroDraw.Tris.new()   ## lote de triângulos das camadas animadas (1 chamada)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	resized.connect(_on_resized)


## Cenário de uma fase: o que a fase pede ("theme"); sem fase, repete os 5.
static func theme_for(lv: int) -> String:
	var all := PedroMission.levels()
	if lv >= 0 and lv < all.size() and all[lv].has("theme"):
		return all[lv].theme
	return THEMES[posmod(lv, THEMES.size())]


## Tema da fase mostrada agora, guardado ao trocar de fase (theme_for monta a
## lista inteira de fases: caro demais para chamar a cada quadro).
var _theme := ""


func current_theme() -> String:
	return _theme if level >= 0 else ""


## Jardim de Aventuras: todos os cenários do jardim usam o mesmo chão (bichos de
## chão presos nele, flores/verduras que levam tiro, grama da frente). Muda o
## "estilo": cores do céu, dos morros e do chão, o que nasce no chão, enfeites.
const GARDEN_THEMES := ["pantano", "horta", "lago", "arvore", "ninho", "noite", "chuva", "colmeia", "formigueiro", "tunel", "cozinha", "lago_noite", "outono", "teia", "piquenique", "geada", "flor_gigante", "invasao", "planeta", "toca_cerebro"]
const GSTYLE := {
	"pantano": {"sky": [Color(0.14, 0.3, 0.5), Color(0.55, 0.62, 0.45)], "sun": [Vector2(0.78, 0.2), Color(1.0, 0.88, 0.5)],
		"ridges": [Color(0.3, 0.55, 0.32), Color(0.22, 0.45, 0.22), Color(0.15, 0.34, 0.15)],
		"field": [Color(0.42, 0.55, 0.32), Color(0.27, 0.42, 0.18), Color(0.2, 0.3, 0.12), Color(0.16, 0.22, 0.08, 0.25)],
		"grass": [[Color(0.38, 0.6, 0.3), Color(0.5, 0.7, 0.36)], [Color(0.25, 0.52, 0.2), Color(0.38, 0.66, 0.26)], [Color(0.16, 0.42, 0.14), Color(0.3, 0.58, 0.2)]],
		"heads": "flor", "stem": 2.6, "vines": true, "front": Color(1, 1, 1), "edge": Color(0.12, 0.26, 0.09)},
	# Horta: dia claro, terra marrom em canteiros, verduras no lugar das flores, cerca
	"horta": {"sky": [Color(0.36, 0.6, 0.88), Color(0.85, 0.9, 0.78)], "sun": [Vector2(0.2, 0.16), Color(1.0, 0.95, 0.62)],
		"ridges": [Color(0.45, 0.62, 0.38), Color(0.36, 0.52, 0.28), Color(0.5, 0.38, 0.24)],
		"field": [Color(0.55, 0.45, 0.3), Color(0.44, 0.32, 0.2), Color(0.34, 0.24, 0.14), Color(0.25, 0.16, 0.08, 0.45)],
		"grass": [[Color(0.42, 0.6, 0.28), Color(0.52, 0.68, 0.32)], [Color(0.3, 0.52, 0.2), Color(0.42, 0.62, 0.26)], [Color(0.22, 0.44, 0.15), Color(0.34, 0.56, 0.2)]],
		"heads": "horta", "stem": 1.8, "stem_line": false, "vines": false, "fence": true, "grounded": true, "front": Color(0.95, 1.0, 0.85), "edge": Color(0.3, 0.2, 0.1)},
	# Laguinho: manhã fresca, água no meio do chão, taboas e nenúfares
	"lago": {"sky": [Color(0.28, 0.55, 0.78), Color(0.78, 0.9, 0.88)], "sun": [Vector2(0.84, 0.14), Color(1.0, 0.96, 0.75)],
		"ridges": [Color(0.38, 0.6, 0.45), Color(0.28, 0.5, 0.36), Color(0.2, 0.4, 0.28)],
		"field": [Color(0.42, 0.6, 0.42), Color(0.3, 0.48, 0.3), Color(0.24, 0.36, 0.2), Color(0.55, 0.75, 0.85, 0.18)],
		"grass": [[Color(0.42, 0.62, 0.35), Color(0.55, 0.7, 0.4)], [Color(0.3, 0.55, 0.28), Color(0.45, 0.66, 0.32)], [Color(0.2, 0.45, 0.2), Color(0.35, 0.6, 0.25)]],
		"heads": "lago", "stem": 2.2, "vines": false, "pond": true, "front": Color(0.9, 1.0, 0.95), "edge": Color(0.15, 0.28, 0.14)},
	# Árvore Velha: fim de tarde dourado, troncos enormes, chão de folhas e cogumelos
	"arvore": {"sky": [Color(0.4, 0.5, 0.72), Color(0.98, 0.78, 0.5)], "sun": [Vector2(0.72, 0.3), Color(1.0, 0.75, 0.4)],
		"ridges": [Color(0.42, 0.5, 0.36), Color(0.32, 0.4, 0.26), Color(0.36, 0.26, 0.16)],
		"field": [Color(0.55, 0.48, 0.3), Color(0.45, 0.34, 0.2), Color(0.32, 0.23, 0.13), Color(0.75, 0.45, 0.15, 0.3)],
		"grass": [[Color(0.5, 0.55, 0.3), Color(0.62, 0.6, 0.32)], [Color(0.4, 0.48, 0.22), Color(0.55, 0.55, 0.25)], [Color(0.3, 0.4, 0.16), Color(0.45, 0.5, 0.2)]],
		"heads": "arvore", "stem": 1.3, "stem_line": false, "vines": true, "trunks": true, "front": Color(1.0, 0.92, 0.75), "edge": Color(0.25, 0.17, 0.08)},
	# Ninho no Alto: lá em cima da árvore; céu enorme, copas de outras árvores
	# lá longe, o "chão" é a copa cheia de folhas, com frutinhas e ovos no ninho
	"ninho": {"sky": [Color(0.3, 0.55, 0.95), Color(0.85, 0.93, 1.0)], "sun": [Vector2(0.2, 0.36), Color(1.0, 0.97, 0.8)],
		"ridges": [Color(0.55, 0.7, 0.6), Color(0.4, 0.6, 0.42), Color(0.28, 0.48, 0.28)],
		"field": [Color(0.38, 0.6, 0.3), Color(0.28, 0.5, 0.22), Color(0.2, 0.38, 0.15), Color(0.15, 0.3, 0.1, 0.3)],
		"grass": [[Color(0.4, 0.65, 0.3), Color(0.52, 0.75, 0.36)], [Color(0.3, 0.56, 0.22), Color(0.44, 0.68, 0.3)], [Color(0.22, 0.46, 0.16), Color(0.36, 0.6, 0.22)]],
		"heads": "ninho", "head_k": 1.5, "stem": 2.8, "stem_line": false, "vines": false, "branch": true, "front": Color(0.9, 1.0, 0.85), "edge": Color(0.32, 0.22, 0.12)},
	# Noite no Jardim: céu azul-escuro com estrelas e lua, tudo azulado; flores
	# que brilham no escuro e vaga-lumes voando (o pólen vira vaga-lume)
	"noite": {"sky": [Color(0.03, 0.05, 0.15), Color(0.13, 0.17, 0.32)], "sun": [Vector2(0.8, 0.15), Color(0.95, 0.95, 0.82)],
		"ridges": [Color(0.17, 0.26, 0.38), Color(0.13, 0.23, 0.29), Color(0.1, 0.2, 0.22)],
		"field": [Color(0.2, 0.32, 0.3), Color(0.16, 0.27, 0.23), Color(0.12, 0.2, 0.16), Color(0.3, 0.4, 0.8, 0.12)],
		"grass": [[Color(0.2, 0.36, 0.33), Color(0.28, 0.44, 0.4)], [Color(0.15, 0.32, 0.26), Color(0.23, 0.42, 0.33)], [Color(0.11, 0.27, 0.19), Color(0.18, 0.37, 0.26)]],
		"heads": "noite", "stem": 2.4, "stem_line": false, "vines": false, "night": true, "cloud": Color(0.55, 0.6, 0.8),
		"front": Color(0.55, 0.62, 0.8), "edge": Color(0.04, 0.09, 0.08)},
	# Dia de Chuva: céu cinza-azulado de nuvens pesadas, verde bem vivo e
	# molhado, poças no chão, cogumelos e flores pingando; chove sem parar
	"chuva": {"sky": [Color(0.36, 0.42, 0.52), Color(0.62, 0.68, 0.72)], "sun": [Vector2(0.3, 0.12), Color(0.85, 0.88, 0.9, 0.25)],
		"ridges": [Color(0.38, 0.5, 0.46), Color(0.28, 0.44, 0.36), Color(0.2, 0.36, 0.26)],
		"field": [Color(0.3, 0.5, 0.32), Color(0.22, 0.42, 0.24), Color(0.16, 0.32, 0.18), Color(0.55, 0.7, 0.85, 0.22)],
		"grass": [[Color(0.3, 0.56, 0.3), Color(0.42, 0.68, 0.38)], [Color(0.22, 0.5, 0.24), Color(0.34, 0.62, 0.32)], [Color(0.15, 0.42, 0.18), Color(0.26, 0.56, 0.26)]],
		"heads": "chuva", "stem": 2.3, "stem_line": false, "vines": false, "pond": true, "rain": true, "cloud": Color(0.5, 0.54, 0.62), "cloud_a": [0.55, 0.7],
		"front": Color(0.85, 0.95, 0.95), "edge": Color(0.1, 0.22, 0.12)},
	# Colmeia e Vespeiro: tarde dourada, colmeia enorme pendurada lá atrás e
	# favos de mel; flores de mel no chão
	"colmeia": {"sky": [Color(0.55, 0.62, 0.85), Color(1.0, 0.85, 0.55)], "sun": [Vector2(0.18, 0.22), Color(1.0, 0.88, 0.45)],
		"ridges": [Color(0.55, 0.62, 0.4), Color(0.45, 0.55, 0.3), Color(0.38, 0.45, 0.22)],
		"field": [Color(0.55, 0.58, 0.28), Color(0.45, 0.5, 0.2), Color(0.36, 0.4, 0.14), Color(1.0, 0.75, 0.2, 0.25)],
		"grass": [[Color(0.5, 0.62, 0.28), Color(0.62, 0.72, 0.32)], [Color(0.4, 0.56, 0.22), Color(0.55, 0.68, 0.28)], [Color(0.3, 0.48, 0.16), Color(0.45, 0.6, 0.2)]],
		"heads": "colmeia", "stem": 2.6, "vines": false, "hive": true, "front": Color(1.0, 0.95, 0.8), "edge": Color(0.25, 0.2, 0.08)},
	# Formigueiro por dentro: debaixo da terra; paredes de terra com câmaras
	# (ovos, folhinhas guardadas), raízes penduradas, chão de terra batida
	"formigueiro": {"under": true, "sky": [Color(0.3, 0.2, 0.12), Color(0.45, 0.32, 0.2)], "sun": [Vector2(0.5, 0.0), Color(0, 0, 0, 0)],
		"ridges": [Color(0.5, 0.36, 0.22), Color(0.42, 0.29, 0.17), Color(0.36, 0.24, 0.14)],
		"field": [Color(0.55, 0.4, 0.25), Color(0.47, 0.33, 0.2), Color(0.38, 0.26, 0.15), Color(0.2, 0.12, 0.05, 0.4)],
		"grass": [[Color(0.5, 0.38, 0.24), Color(0.6, 0.46, 0.3)], [Color(0.44, 0.32, 0.2), Color(0.55, 0.42, 0.27)], [Color(0.38, 0.27, 0.16), Color(0.5, 0.38, 0.24)]],
		"heads": "formigueiro", "stem": 0.0, "stem_line": false, "vines": false, "chambers": true, "dust": true,
		"front": Color(0.8, 0.58, 0.4), "edge": Color(0.22, 0.14, 0.07)},
	# Labirinto subterrâneo: mais fundo e escuro; túneis, raízes e pedras,
	# cogumelos que brilham (só se vê com a luz do inseto)
	"tunel": {"under": true, "sky": [Color(0.16, 0.12, 0.1), Color(0.26, 0.2, 0.15)], "sun": [Vector2(0.5, 0.0), Color(0, 0, 0, 0)],
		"ridges": [Color(0.34, 0.26, 0.2), Color(0.28, 0.21, 0.16), Color(0.23, 0.17, 0.12)],
		"field": [Color(0.38, 0.3, 0.22), Color(0.32, 0.25, 0.18), Color(0.26, 0.2, 0.14), Color(0.1, 0.08, 0.05, 0.4)],
		"grass": [[Color(0.36, 0.3, 0.22), Color(0.45, 0.38, 0.28)], [Color(0.3, 0.25, 0.18), Color(0.4, 0.33, 0.24)], [Color(0.25, 0.2, 0.14), Color(0.35, 0.28, 0.2)]],
		"heads": "tunel", "stem": 0.0, "stem_line": false, "vines": false, "roots": true, "dust": true,
		"front": Color(0.6, 0.48, 0.38), "edge": Color(0.12, 0.08, 0.05)},
	# ---- Grupo 3
	# Cozinha da Casa: parede de azulejo, armários lá em cima, a janela com o
	# sol (o flare entra por ela), bancada e piso quadriculado; migalhas no chão
	"cozinha": {"kitchen": true, "indoor": true, "sky": [Color(0.95, 0.9, 0.78), Color(0.86, 0.8, 0.66)], "sun": [Vector2(0.74, 0.2), Color(1.0, 0.93, 0.6)],
		"ridges": [Color(0.62, 0.42, 0.26), Color(0.92, 0.9, 0.86), Color(0.45, 0.3, 0.18)],
		"field": [Color(0.9, 0.86, 0.78), Color(0.82, 0.76, 0.66), Color(0.72, 0.66, 0.56), Color(0.55, 0.5, 0.42, 0.5)],
		"grass": [[Color(0.95, 0.85, 0.6), Color(0.85, 0.7, 0.45)], [Color(0.95, 0.85, 0.6), Color(0.85, 0.7, 0.45)], [Color(0.95, 0.85, 0.6), Color(0.85, 0.7, 0.45)]],
		"heads": "cozinha", "stem": 0.0, "stem_line": false, "vines": false, "no_grass": true, "grounded": true,
		"front": Color(1.0, 0.97, 0.9), "edge": Color(0.4, 0.32, 0.22)},
	# Lago à Noite: céu azul-marinho, lua, o lago grande com o reflexo dela,
	# nenúfares e flores de lótus brilhando
	"lago_noite": {"sky": [Color(0.02, 0.04, 0.12), Color(0.08, 0.14, 0.28)], "sun": [Vector2(0.24, 0.16), Color(0.98, 0.96, 0.85)],
		"ridges": [Color(0.12, 0.2, 0.32), Color(0.09, 0.17, 0.25), Color(0.07, 0.15, 0.18)],
		"field": [Color(0.14, 0.26, 0.28), Color(0.11, 0.22, 0.22), Color(0.08, 0.17, 0.15), Color(0.3, 0.45, 0.9, 0.12)],
		"grass": [[Color(0.14, 0.3, 0.3), Color(0.2, 0.38, 0.36)], [Color(0.1, 0.27, 0.24), Color(0.16, 0.35, 0.3)], [Color(0.07, 0.23, 0.18), Color(0.12, 0.32, 0.24)]],
		"heads": "lago_noite", "stem": 2.2, "stem_line": false, "vines": false, "night": true, "pond": true, "cloud": Color(0.4, 0.45, 0.6),
		"front": Color(0.5, 0.6, 0.8), "edge": Color(0.03, 0.07, 0.07)},
	# Outono e Folhas: tarde dourada, árvores de copa laranja e vermelha,
	# chão de folhas secas; folhas caindo sem parar
	"outono": {"sky": [Color(0.45, 0.55, 0.75), Color(1.0, 0.78, 0.5)], "sun": [Vector2(0.7, 0.32), Color(1.0, 0.78, 0.42)],
		"ridges": [Color(0.75, 0.5, 0.25), Color(0.62, 0.38, 0.18), Color(0.45, 0.28, 0.14)],
		"field": [Color(0.75, 0.52, 0.25), Color(0.62, 0.4, 0.18), Color(0.48, 0.3, 0.13), Color(0.8, 0.35, 0.1, 0.3)],
		"grass": [[Color(0.85, 0.6, 0.25), Color(0.95, 0.72, 0.3)], [Color(0.78, 0.45, 0.18), Color(0.9, 0.58, 0.22)], [Color(0.65, 0.35, 0.12), Color(0.8, 0.48, 0.16)]],
		"heads": "outono", "stem": 1.2, "stem_line": false, "vines": false, "trunks": true, "leaves": true,
		"canopy": [Color(0.78, 0.32, 0.12), Color(0.95, 0.55, 0.15)],
		"front": Color(1.0, 0.88, 0.7), "edge": Color(0.3, 0.16, 0.06)},
	# Teia Gigante: manhã de neblina, uma teia enorme lá atrás cheia de gotas
	# de orvalho brilhando; trevos e cogumelos molhados
	"teia": {"sky": [Color(0.62, 0.72, 0.8), Color(0.9, 0.92, 0.88)], "sun": [Vector2(0.18, 0.22), Color(1.0, 0.97, 0.85)],
		"ridges": [Color(0.55, 0.65, 0.6), Color(0.42, 0.55, 0.46), Color(0.32, 0.45, 0.35)],
		"field": [Color(0.42, 0.55, 0.42), Color(0.32, 0.45, 0.32), Color(0.24, 0.36, 0.24), Color(0.7, 0.8, 0.85, 0.2)],
		"grass": [[Color(0.4, 0.58, 0.4), Color(0.52, 0.68, 0.5)], [Color(0.3, 0.5, 0.3), Color(0.44, 0.62, 0.42)], [Color(0.22, 0.42, 0.22), Color(0.36, 0.55, 0.32)]],
		"heads": "teia", "stem": 2.0, "stem_line": false, "vines": false, "web": true,
		"front": Color(0.95, 1.0, 1.0), "edge": Color(0.14, 0.24, 0.15)},
	# Piquenique no Parque: dia bonito, árvores do parque, toalha xadrez no
	# chão; morangos, sanduíches e bolinhos espalhados
	"piquenique": {"sky": [Color(0.3, 0.58, 0.95), Color(0.85, 0.93, 1.0)], "sun": [Vector2(0.82, 0.16), Color(1.0, 0.96, 0.7)],
		"ridges": [Color(0.42, 0.68, 0.4), Color(0.32, 0.58, 0.3), Color(0.24, 0.48, 0.22)],
		"field": [Color(0.48, 0.7, 0.36), Color(0.36, 0.6, 0.26), Color(0.26, 0.48, 0.18), Color(0.2, 0.35, 0.1, 0.2)],
		"grass": [[Color(0.45, 0.7, 0.34), Color(0.58, 0.8, 0.4)], [Color(0.32, 0.6, 0.24), Color(0.46, 0.72, 0.3)], [Color(0.22, 0.5, 0.16), Color(0.36, 0.64, 0.22)]],
		"heads": "piquenique", "stem": 0.0, "stem_line": false, "vines": false, "picnic": true, "grounded": true,
		"front": Color(1.0, 1.0, 0.92), "edge": Color(0.15, 0.3, 0.1)},
	# ---- Grupo 4
	# Geada da Manhã: manhã gelada e clara, morros de neve, pinheirinhos com
	# neve, chão branco com geada; flocos caindo devagar
	"geada": {"sky": [Color(0.55, 0.72, 0.92), Color(0.98, 0.88, 0.85)], "sun": [Vector2(0.78, 0.24), Color(1.0, 0.95, 0.82)],
		"ridges": [Color(0.86, 0.92, 0.98), Color(0.76, 0.85, 0.95), Color(0.66, 0.78, 0.9)],
		"field": [Color(0.88, 0.93, 0.98), Color(0.8, 0.87, 0.95), Color(0.7, 0.8, 0.9), Color(0.6, 0.75, 0.95, 0.25)],
		"grass": [[Color(0.75, 0.85, 0.85), Color(0.92, 0.97, 1.0)], [Color(0.62, 0.76, 0.78), Color(0.86, 0.93, 0.98)], [Color(0.5, 0.66, 0.7), Color(0.8, 0.9, 0.95)]],
		"heads": "geada", "stem": 1.4, "stem_line": false, "vines": false, "frost": true, "snow": true,
		"front": Color(0.95, 1.0, 1.0), "edge": Color(0.4, 0.5, 0.62)},
	# Ventania na Flor Gigante: em cima de uma flor enorme; pétalas cor-de-rosa
	# gigantes atrás, o chão é a pétala, estames amarelos em volta, céu de vento
	"flor_gigante": {"sky": [Color(0.32, 0.6, 0.95), Color(0.8, 0.92, 1.0)], "sun": [Vector2(0.15, 0.18), Color(1.0, 0.97, 0.75)],
		"ridges": [Color(0.98, 0.72, 0.85), Color(0.95, 0.6, 0.78), Color(0.9, 0.5, 0.7)],
		"field": [Color(1.0, 0.78, 0.88), Color(0.96, 0.66, 0.8), Color(0.9, 0.55, 0.72), Color(1.0, 0.85, 0.3, 0.25)],
		"grass": [[Color(1.0, 0.85, 0.35), Color(1.0, 0.95, 0.55)], [Color(0.98, 0.78, 0.3), Color(1.0, 0.9, 0.45)], [Color(0.95, 0.7, 0.25), Color(1.0, 0.85, 0.4)]],
		"heads": "flor_gigante", "stem": 1.6, "stem_line": false, "vines": false, "petals": true,
		"front": Color(1.0, 0.95, 0.85), "edge": Color(0.6, 0.25, 0.4)},
	# Invasão!: fim de tarde vermelho e enfumaçado; cápsulas alienígenas
	# caídas nos morros, brilhando verde; riscos de cápsulas no céu
	"invasao": {"sky": [Color(0.25, 0.12, 0.22), Color(0.95, 0.42, 0.25)], "sun": [Vector2(0.62, 0.3), Color(1.0, 0.45, 0.25)],
		"ridges": [Color(0.42, 0.24, 0.24), Color(0.3, 0.2, 0.2), Color(0.22, 0.16, 0.16)],
		"field": [Color(0.34, 0.32, 0.22), Color(0.27, 0.25, 0.17), Color(0.2, 0.18, 0.12), Color(0.9, 0.35, 0.15, 0.15)],
		"grass": [[Color(0.35, 0.38, 0.22), Color(0.45, 0.45, 0.25)], [Color(0.28, 0.32, 0.18), Color(0.4, 0.4, 0.2)], [Color(0.22, 0.26, 0.14), Color(0.34, 0.35, 0.17)]],
		"heads": "invasao", "stem": 1.6, "stem_line": false, "vines": false, "invasion": true, "cloud": Color(0.3, 0.22, 0.24), "cloud_a": [0.5, 0.65],
		"front": Color(1.0, 0.75, 0.6), "edge": Color(0.12, 0.08, 0.06)},
	# Planeta dos Insetos: céu roxo com duas luas e estrelas, torres de pedra
	# alienígenas, o chão roxo com rachaduras que brilham, plantas estranhas
	"planeta": {"sky": [Color(0.1, 0.05, 0.2), Color(0.38, 0.2, 0.45)], "sun": [Vector2(0.72, 0.18), Color(0.55, 1.0, 0.85)],
		"ridges": [Color(0.3, 0.2, 0.4), Color(0.24, 0.15, 0.33), Color(0.18, 0.11, 0.26)],
		"field": [Color(0.34, 0.24, 0.4), Color(0.27, 0.19, 0.33), Color(0.2, 0.14, 0.26), Color(0.3, 1.0, 0.8, 0.15)],
		"grass": [[Color(0.25, 0.55, 0.55), Color(0.4, 0.8, 0.75)], [Color(0.5, 0.25, 0.55), Color(0.7, 0.4, 0.75)], [Color(0.2, 0.45, 0.45), Color(0.35, 0.7, 0.65)]],
		"heads": "planeta", "stem": 1.8, "stem_line": false, "vines": false, "alien": true, "cloud": Color(0.45, 0.3, 0.6), "cloud_a": [0.25, 0.35],
		"front": Color(0.7, 0.85, 1.0), "edge": Color(0.08, 0.04, 0.12)},
	# Toca do Cérebro: o ninho deles debaixo da terra; paredes de carne
	# cor-de-rosa com veias brilhando, ovos e gosma; escuro
	"toca_cerebro": {"under": true, "flesh": true, "sky": [Color(0.2, 0.08, 0.14), Color(0.36, 0.14, 0.24)], "sun": [Vector2(0.5, 0.0), Color(0, 0, 0, 0)],
		"ridges": [Color(0.5, 0.22, 0.32), Color(0.42, 0.18, 0.28), Color(0.34, 0.14, 0.24)],
		"field": [Color(0.42, 0.2, 0.3), Color(0.35, 0.16, 0.25), Color(0.28, 0.12, 0.2), Color(0.8, 0.3, 0.9, 0.2)],
		"grass": [[Color(0.6, 0.3, 0.42), Color(0.75, 0.4, 0.55)], [Color(0.52, 0.25, 0.36), Color(0.68, 0.35, 0.5)], [Color(0.45, 0.2, 0.3), Color(0.6, 0.3, 0.45)]],
		"heads": "toca_cerebro", "stem": 0.0, "stem_line": false, "vines": false, "dust": true,
		"front": Color(0.85, 0.55, 0.7), "edge": Color(0.14, 0.05, 0.1)},
}


func is_garden() -> bool:
	return current_theme() in GARDEN_THEMES


func gstyle() -> Dictionary:
	return GSTYLE.get(current_theme(), GSTYLE.pantano)


func layer_count() -> int:
	return _layers.size()


## Quantas camadas redesenham sozinhas (as outras só andam).
func animated_layer_count() -> int:
	return _layers.filter(func(l): return l.every > 0).size()


func _process(delta: float) -> void:
	_settle_resize(delta)
	if forced >= 0 and world and world.in_mission():
		visible = false   # papel de parede animado: a missão desenha o dela por cima
		return
	if is_wallpaper and forced < 0:
		# papel de parede sem cenário escolhido: não desenha nada. (Antes ele
		# seguia a fase da missão e montava o MESMO cenário inteiro atrás do
		# fundo da missão: tudo desenhado duas vezes, sem aparecer.)
		if level >= 0:
			level = -1
			_clear_layers()
		visible = false
		return
	var want := forced
	if forced < 0 and world and world.in_mission():
		want = world.mission.level
	if want >= 0 and want != level:
		if alpha <= 0.01 or level < 0:
			_set_level(want)
		else:
			alpha = maxf(0.0, alpha - delta / (FADE * 0.5))   # some para trocar de cenário
	var target := 1.0 if want >= 0 and want == level else 0.0
	alpha = move_toward(alpha, target, delta / FADE)
	if alpha <= 0.0 and want < 0 and level >= 0:
		level = -1
		_clear_layers()
	visible = alpha > 0.0
	if not visible:
		return
	modulate.a = alpha
	time += delta
	_frame += 1
	var aim := Vector2.ZERO
	if world and world.is_ship_flying():
		aim = (world.ship_state.pos - get_global_rect().get_center()) * CAM_RANGE
	_follow(aim, delta)
	if _moon_cloud != null:
		_update_moon_cloud(delta)
	if _pollen != null and is_instance_valid(_pollen):
		_pollen.visible = not (world and world.eco)
	if _flare != null:
		if _flare.get_index() != get_child_count() - 1:
			move_child(_flare, -1)   # por cima de todas as camadas do cenário
		_flare.queue_redraw()
	_place_layers()


## Mola criticamente amortecida (o "smooth damp" das câmeras): chega no alvo
## macio, sem oscilar, e guarda a velocidade para a inclinação.
func _follow(target: Vector2, delta: float) -> void:
	if delta <= 0.0:
		return
	var x := cam - target
	var e := exp(-CAM_STIFFNESS * delta)
	var tmp := (cam_vel + x * CAM_STIFFNESS) * delta
	cam_vel = (cam_vel - tmp * CAM_STIFFNESS) * e
	cam = target + (x + tmp) * e


func _place_layers() -> void:
	var h := size.y
	var tilt := clampf(cam.y / maxf(1.0, h * 0.5 * CAM_RANGE.y), -1.0, 1.0)   # -1 nave no alto, 1 embaixo
	var lean := clampf(-cam_vel.x * LEAN, -LEAN_MAX, LEAN_MAX)
	var garden := is_garden()
	if garden and cam.distance_squared_to(_fl_cam) > 0.04:
		# as flores andam cada uma com a profundidade do chão onde estão
		# (as do fundo menos): redesenha a camada delas quando a câmera mexe
		_fl_cam = cam
		_flowers_dirty = true
		_flowers_settle = 2
	for l in _layers:
		if l.para:
			l.para.scroll_offset = -cam * l.depth
			if garden and l.ground:   # jardim: o chão sobe/desce menos com a câmera
				l.para.scroll_offset.y *= GROUND_CAM_Y
		if l.ground and garden:
			# jardim: o chão inteiro (terra, graminhas, flores e os bichos de chão)
			# só desliza junto, sem esticar: nada parece "subir" com a nave
			l.scale = Vector2.ONE
			l.position.y = 0.0
			l.skew = 0.0   # sem inclinar: os bichos de chão não inclinam junto
		elif l.ground:
			# estica/achata a partir da base (a base fica parada) e inclina
			var k: float = 1.0 - tilt * l.depth * PERSPECTIVE
			l.scale = Vector2(1.0, k)
			l.position.y = h * (1.0 - k)
			l.skew = lean * l.depth
		var light: bool = world != null and world.light_mode
		if l.has_meta("shine"):   # modo leve (aparelho fraco): sem o reflexo
			l.material = null if light else l.get_meta("shine")
		var every: int = l.every * (2 if light else 1)
		if every > 0 and _frame % every == 0:
			l.queue_redraw()
		elif l.every < 0 and _flowers_dirty:
			l.queue_redraw()
	if _flowers_dirty and _fl_anim.is_empty() and _petals.is_empty():
		_flowers_settle -= 1   # mais um quadro para desenhar as flores paradas
		if _flowers_settle <= 0:
			_flowers_dirty = false


func _set_level(lv: int) -> void:
	level = lv
	_theme = theme_for(lv)
	_rng.seed = 7700 + hash(theme_for(lv)) % 1000
	_items = _gen(theme_for(lv))
	_fl_order_cache = []
	_build_layers()


func _on_resized() -> void:
	# tolerância: a troca de resolução da fase (celular fraco) mexe o tamanho
	# em fração de pixel; refazer o cenário inteiro por isso dava um tranco
	# virar o celular manda vários tamanhos seguidos: espera parar de mudar e
	# remonta uma vez só (remontar a cada um travava tudo por muito tempo)
	if level >= 0 and (absf(size.x - _built_size.x) > 3.0 or absf(size.y - _built_size.y) > 3.0):
		if _resize_wait <= 0.0 and world and world.in_mission() and not is_wallpaper:
			world._show_res_msg()
		_resize_wait = RESIZE_SETTLE


const RESIZE_SETTLE := 0.45
var _resize_wait := 0.0

func _settle_resize(delta: float) -> void:
	if _resize_wait <= 0.0:
		return
	_resize_wait -= delta
	if _resize_wait <= 0.0 and level >= 0 and (absf(size.x - _built_size.x) > 3.0 or absf(size.y - _built_size.y) > 3.0):
		_build_layers()
		if world:
			world._res_msg_t = 0.6   # o aviso some logo depois


var _live_vps: Array = []   ## telas escondidas vivas (as camadas usam a textura delas)


func _clear_layers() -> void:
	if _flare != null and is_instance_valid(_flare):
		_flare.queue_free()
	_flare = null
	_trunk_layer = null
	if _moon_cloud != null and is_instance_valid(_moon_cloud):
		_moon_cloud.queue_free()
	_moon_cloud = null
	_flare_cover = 0.0
	_flare_ground = 1.0
	_sun_open = false
	_sun_left = 2.0
	_sun_peek = 0.0
	_cover_size = Vector2.ZERO
	for vp in _live_vps:
		if is_instance_valid(vp):
			vp.queue_free()
	_live_vps.clear()
	_obj_data.clear()
	_flower_layer = null
	_petal_pool = null   # os emissores eram filhos das camadas (somem junto)
	_flowers_dirty = true
	_flowers_settle = 2
	_front_tex = null
	_fl_anim.clear()
	_petals.clear()
	for l in _layers:
		var top: Node = l.para if l.para else l
		remove_child(top)   # sai já (não desenha mais um quadro com o cenário novo)
		top.queue_free()
	_layers.clear()


# ================================================================ camadas

## O desenho de uma camada (fica dentro de um Parallax2D, ou parado se depth = 0).
class Layer extends Node2D:
	var depth := 0.0     ## 0 = parada; maior = mais perto (anda mais)
	var speed := 0.0     ## px/s de andar sozinha (vezes depth)
	var top_hint := -9.0  ## onde o desenho começa (fração da altura); -9 = não sei (a imagem inteira)
	var every := 0       ## 0 = desenho fixo; N = redesenha a cada N quadros; -1 = só quando o dono pedir (lazy)
	var drawer: Callable ## func(camada, largura, altura)
	var host             ## o MissionParallax
	var para: Parallax2D ## o Parallax2D que move esta camada (null se parada)
	var ground := false  ## chão: ganha a perspectiva (estica e inclina)
	var tex: Texture2D   ## camada fixa já virou imagem (ver _bake_static)
	var tex_pos := Vector2.ZERO

	func _draw() -> void:
		if tex:
			draw_texture(tex, tex_pos)
		else:
			drawer.call(self, host.size.x, host.size.y)


func _layer(drawer: Callable, depth := 0.0, speed := 0.0, every := 0, ground := false) -> void:
	var l := Layer.new()
	l.ground = ground
	l.drawer = drawer
	l.depth = depth
	l.speed = speed
	l.every = every
	l.host = self
	if depth > 0.0:
		var p := Parallax2D.new()
		p.ignore_camera_scroll = true        # o desktop não tem Camera2D
		p.repeat_size = Vector2(size.x, 0)   # repete na horizontal, sem emenda
		p.repeat_times = 1   # 3 cópias (−L, 0, +L) já cobrem a tela; 2 desenhava 5
		p.autoscroll = Vector2(-speed * depth, 0)
		p.add_child(l)
		add_child(p)
		l.para = p
	else:
		add_child(l)
	_layers.append(l)


## Brilho que passa de vez em quando pelos objetos de fundo (um reflexo branco
## em diagonal). Um shader só desenha onde o objeto tem cor, então funciona na
## camada já virada imagem; barato (uma conta por pixel, sem textura extra).
const SHINE_SHADER := """
shader_type canvas_item;
uniform float period = 7.0;     // segundos entre um reflexo e outro
uniform float offset = 0.0;     // cada camada reflete numa hora
uniform float strength = 0.55;
varying vec2 lp;
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float t = mod(TIME + offset, period) / period;   // 0..1
	float pos = mix(-600.0, 2600.0, t);
	float d = lp.x + lp.y * 0.6 - pos;
	float band = exp(-d * d / 1800.0);
	c.rgb += vec3(band * strength) * c.a;
	COLOR = c;
}
"""
static var _shine_sh: Shader

func _shine_layer(drawer: Callable, depth := 0.0, speed := 0.0, every := 0, ground := false) -> void:
	_layer(drawer, depth, speed, every, ground)
	if _shine_sh == null:
		_shine_sh = Shader.new()
		_shine_sh.code = SHINE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shine_sh
	mat.set_shader_parameter("offset", float(_layers.size()) * 2.3)
	mat.set_shader_parameter("strength", 0.28 + depth * 0.35)
	_layers[-1].material = mat
	_layers[-1].set_meta("shine", mat)


func _build_layers() -> void:
	_clear_layers()
	_built_size = size
	match current_theme():
		"pantano", "horta", "lago", "arvore", "ninho", "noite", "chuva", "colmeia", "formigueiro", "tunel", "cozinha", "lago_noite", "outono", "teia", "piquenique", "geada", "flor_gigante", "invasao", "planeta", "toca_cerebro":
			# Jardim de Aventuras: o tema "pantano" virou o Canteiro de Flores; os
			# outros cenários do jardim usam a mesma montagem com outro estilo
			var gs := gstyle()
			_layer(_pantano_sky)
			if not gs.get("indoor", false):   # dentro de casa não tem nuvem
				_obj_layer(_goo.bind(0), _items.goo[0], 0.15, 14.0, 0.03, 0.05)   # nuvens
				_obj_layer(_goo.bind(1), _items.goo[1], 0.35, 14.0, 0.03, 0.05)
			_layer(_ridge.bind(0, gs.ridges[0]), 0.25, 14.0, 0, true)   # morros de grama
			_layers[-1].set_meta("horizon", 0)   # o sol se esconde atrás (ver _ground_hide)
			_layers[-1].top_hint = 0.12
			_layer(_ridge.bind(1, gs.ridges[1]), 0.55, 14.0, 0, true)
			_layers[-1].set_meta("horizon", 1)
			_layers[-1].top_hint = 0.18
			if gs.get("branch", false):   # ninho: galho grosso atravessando lá atrás
				_layer(func(ci, w, h): _ridge(ci, w, h, 2, gs.ridges[2]); _branch(ci, w, h), 0.85, 14.0, 0, true)
				_trunk_layer = _layers[-1]   # as copinhas em cima do galho tampam o sol
			elif gs.get("trunks", false):   # árvore velha: troncos enormes lá atrás
				_layer(func(ci, w, h): _trunks(ci, w, h); _ridge(ci, w, h, 2, gs.ridges[2]), 0.85, 14.0, 0, true)
				_trunk_layer = _layers[-1]
			elif gs.get("flesh", false):   # toca do Cérebro: paredes de carne com ovos
				_layer(func(ci, w, h): _ridge(ci, w, h, 2, gs.ridges[2]); _flesh_walls(ci, w, h), 0.85, 14.0, 0, true)
			elif gs.get("under", false):   # debaixo da terra: câmaras / túneis na parede de trás
				_layer(func(ci, w, h): _ridge(ci, w, h, 2, gs.ridges[2]); _burrows(ci, w, h), 0.85, 14.0, 0, true)
			elif gs.get("hive", false):   # colmeia: a colmeia pendurada e favos lá atrás
				_layer(func(ci, w, h): _ridge(ci, w, h, 2, gs.ridges[2]); _hive(ci, w, h), 0.85, 14.0, 0, true)
			elif gs.get("web", false):   # Teia Gigante: a teia enorme lá atrás
				_layer(func(ci, w, h): _ridge(ci, w, h, 2, gs.ridges[2]); _giant_web(ci, w, h), 0.85, 14.0, 0, true)
			elif gs.get("picnic", false):   # piquenique: árvores do parque
				_layer(func(ci, w, h): _park_trees(ci, w, h); _ridge(ci, w, h, 2, gs.ridges[2]), 0.85, 14.0, 0, true)
			elif gs.get("frost", false):   # geada: pinheirinhos com neve
				_layer(func(ci, w, h): _snow_pines(ci, w, h); _ridge(ci, w, h, 2, gs.ridges[2]), 0.85, 14.0, 0, true)
			elif gs.get("petals", false):   # flor gigante: pétalas enormes e estames atrás
				_layer(func(ci, w, h): _giant_petals(ci, w, h); _ridge(ci, w, h, 2, gs.ridges[2]), 0.85, 14.0, 0, true)
			elif gs.get("invasion", false):   # invasão: cápsulas caídas nos morros, fumaça
				_layer(func(ci, w, h): _ridge(ci, w, h, 2, gs.ridges[2]); _crashed_pods(ci, w, h), 0.85, 14.0, 0, true)
			elif gs.get("alien", false):   # planeta: torres de pedra e a colmeia deles
				_layer(func(ci, w, h): _alien_spires(ci, w, h); _ridge(ci, w, h, 2, gs.ridges[2]), 0.85, 14.0, 0, true)
			elif gs.get("fence", false):   # horta: cerca de madeira atrás dos canteiros
				_layer(func(ci, w, h): _ridge(ci, w, h, 2, gs.ridges[2]); _fence(ci, w, h), 0.85, 14.0, 0, true)
			else:
				_layer(_ridge.bind(2, gs.ridges[2]), 0.85, 14.0, 0, true)
			_layers[-1].set_meta("horizon", 2)
			_layers[-1].top_hint = 0.0 if gs.get("trunks", false) or gs.get("hive", false) or gs.get("under", false) or gs.get("web", false) or gs.get("picnic", false) or gs.get("kitchen", false) or gs.get("frost", false) or gs.get("petals", false) or gs.get("alien", false) else 0.22   # troncos vão até lá em cima
			# o chão onde andam formigas e besouros: terra + graminhas em 3 faixas,
			# as de longe pequenas e lentas, as de perto grandes e rápidas
			# o chão NÃO anda sozinho (velocidade 0): só a câmera mexe nele, com a
			# mesma profundidade que os bichos de chão usam naquela altura, assim
			# eles ficam "travados" no chão e não escorregam
			# (juntas em 3 camadas para desenhar menos telas inteiras por quadro)
			_layer(func(ci, w, h): _field(ci, w, h); _grass(ci, w, h, 0), _ground_depth_frac(gy(0.64)), 0.0, 0, true)
			_layers[-1].set_meta("horizon", -1)   # o chão: linha reta em GROUND_H
			_layers[-1].top_hint = GROUND_H - 0.06
			_layer(_grass.bind(1), _ground_depth_frac(gy(0.78)), 0.0, 0, true)
			_layers[-1].top_hint = gy(0.66)
			_layer(func(ci, w, h): _grass(ci, w, h, 2); _pantano_near(ci, w, h), _ground_depth_frac(0.91), 0.0, 0, true)   # grama da frente do chão + caules e folhas
			_layer(_flower_heads, _ground_depth_frac(0.91), 0.0, -1, true)       # cabeças das flores (imagens prontas; redesenha só quando anima)
			_flower_layer = _layers[-1]
			_make_petal_pool()
			_layer(func(_ci, _w, _h): pass, 0.6, 0.0, -1)   # pólen: partículas do Godot (ver _add_pollen)
			if gs.get("rain", false):
				_add_rain(_layers[-1])   # chuva: gotas caindo e respingos (partículas, na placa de vídeo)
			else:
				_add_pollen(_layers[-1])
			if gs.get("leaves", false):
				_add_leaves(_layers[-1])   # outono: folhas caindo girando
			if gs.get("snow", false):
				_add_snow(_layers[-1])   # geada: flocos caindo devagar
			if gs.get("kitchen", false):   # na cozinha o "horizonte" é o chão (armários não escondem o sol)
				for l in _layers:
					if l.has_meta("horizon") and int(l.get_meta("horizon")) >= 0:
						l.remove_meta("horizon")
						l.top_hint = 0.0   # armários lá em cima: a camada vai até o topo
			if _day_theme():
				_add_flare()
			elif gs.get("night", false):
				_add_moon_cloud()
		"nebulosa":
			_layer(_grad_sky.bind(Color(0.05, 0.01, 0.1), Color(0.14, 0.03, 0.2)))
			_layer(_stars.bind(Color(1.0, 0.85, 1.0)), 0.1, 8.0)
			_layer(_nebula_clouds, 0.2, 10.0)
			_obj_layer(_clumps.bind(0), _items.clumps[0], 0.15, 10.0)
			_obj_layer(_clumps.bind(1), _items.clumps[1], 0.45, 10.0)
			_layer(_nebula_eyes, 0.4, 10.0, 3)
			_layer(_floaters.bind("dust", Color(1.0, 0.7, 1.0), 0.0, false, 18.0), 0.7, 0.0, 2)
		"frota":
			_layer(_frota_sky)
			_layer(_streaks.bind(0), 0.15, 60.0)
			_obj_layer(_carriers.bind(0), _items.carriers[0], 0.1, 20.0)
			_obj_layer(_carriers.bind(1), _items.carriers[1], 0.3, 20.0)
			_layer(_streaks.bind(1), 0.35, 60.0)
			_layer(_streaks.bind(2), 0.7, 60.0)
			_layer(_frota_ships, 0.5, 40.0, 2)
			_layer(_floaters.bind("debris", Color(0.6, 0.75, 0.85), 0.0, false, 90.0), 0.8, 0.0, 2)
		"abismo":
			_layer(_abismo_sky)
			_layer(_stars.bind(Color(1.0, 0.6, 0.9)), 0.08, 3.0)
			_shine_layer(_reef.bind(0), 0.15, 10.0, 0, true)
			_layer(_kelp.bind(0), 0.25, 10.0, 0, true)
			_layer(_kelp.bind(1), 0.6, 10.0, 0, true)
			_shine_layer(_reef.bind(1), 0.7, 10.0, 0, true)
			_layer(_abismo_jellies, 0.5, 10.0, 2)
			_layer(_kelp.bind(2), 0.95, 10.0, 3, true)
			_layer(_floaters.bind("bubbles", Color(1.0, 0.8, 1.0), -55.0, true, 0.0), 0.7, 0.0, 2)
		"cristal":
			_layer(_grad_sky.bind(Color(0.02, 0.03, 0.1), Color(0.1, 0.12, 0.25)))
			_layer(_stars.bind(Color(0.85, 0.95, 1.0)), 0.08, 6.0)
			_layer(_aurora, 0.0, 0.0, 3)
			_obj_layer(_gems.bind(0), _items.gems[0], 0.12, 9.0)
			_obj_layer(_gems.bind(1), _items.gems[1], 0.35, 9.0)
			_layer(_spires.bind(0, Color(0.25, 0.3, 0.55)), 0.2, 9.0, 0, true)
			_layer(_spires.bind(1, Color(0.35, 0.45, 0.75)), 0.55, 9.0, 0, true)
			_layer(_spires.bind(2, Color(0.5, 0.65, 0.95)), 0.9, 9.0, 0, true)
			_layer(_cristal_float, 0.6, 9.0, 2)
		var th:
			# cenário de um pacote de missões
			for pk in PedroMission.packs():
				if pk.has_method("build_parallax") and th in pk.themes():
					pk.build_parallax(self, th)
					break
	_place_layers()
	_bake_static.call_deferred()


## Camadas que não se animam sozinhas (morros, algas, picos, nuvens...) viram
## Objetos de fundo que balançam e giram (gosma, gemas, discos...): cada um
## vira UMA imagem pronta e depois só a imagem gira e balança. Antes cada
## objeto era refeito com polígonos a cada 3 quadros (caro no celular).
## drawer: o desenho da camada inteira (usa a lista `items`, que é trocada
## por um item só na hora de gerar cada imagem). rot_amp/bob: o mesmo giro e
## balanço que o drawer usa (sin(t*0.5+g[3])*rot_amp e sin(t*0.7+g[3])*bob*r).
## Objetos com animação por dentro (luz piscando etc.) devem usar _shine_layer.
func _obj_layer(drawer: Callable, items: Array, depth: float, speed: float, rot_amp := 0.16, bob := 0.12) -> void:
	var data := {"items": items, "tex": [], "w": 0.0, "h": 0.0, "amp": rot_amp, "bob": bob, "pending": false, "drawer": drawer}
	_obj_data.append(data)
	_shine_layer(_obj_draw.bind(data), depth, speed, 3)


func _obj_draw(ci: CanvasItem, w: float, h: float, data: Dictionary) -> void:
	var items: Array = data.items
	var texs: Array = data.tex
	if texs.size() != items.size() or data.w != w or data.h != h:
		data.drawer.call(ci, w, h)   # ainda sem imagem: desenho direto
		if not data.pending and DisplayServer.get_name() != "headless":
			data.pending = true
			_obj_bake.call_deferred(data, w, h)
		return
	for i in items.size():
		var g: Array = items[i]
		var r: float = g[2]
		var bob: float = sin(time * 0.7 + g[3]) * data.bob * r
		var rot: float = sin(time * 0.5 + g[3]) * data.amp
		var c := Vector2(g[0] * w, g[1] * h + bob)
		var tx: Texture2D = texs[i][0]
		ci.draw_set_transform(c, rot, Vector2.ONE)
		ci.draw_texture(tx, texs[i][1])
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _obj_bake(data: Dictionary, w: float, h: float) -> void:
	PedroWorld.keep_awake(1.0)
	var items: Array = data.items
	var cells := []
	var total := 0
	for g in items:
		var cell := int(ceil(float(g[2]) * 3.6)) + 12
		cells.append(cell)
		total += cell
	var vp := SubViewport.new()
	vp.size = Vector2i(maxi(total, 1), maxi(1, cells.max() if not cells.is_empty() else 1))
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var x := 0
	for i in items.size():
		var g: Array = items[i]
		var painter := Node2D.new()
		# leva o objeto (parado, sem giro nem balanço) para o meio da célula
		var tb: float = -float(g[3]) / 0.5   # hora em que sin(t*0.5+g[3]) = 0: sem giro
		var bob_b: float = sin(tb * 0.7 + g[3]) * data.bob * float(g[2])   # o balanço nessa hora
		painter.position = Vector2(x + cells[i] / 2.0, cells[i] / 2.0) - Vector2(g[0] * w, g[1] * h + bob_b)
		painter.draw.connect(func():
			var saved := items.duplicate()
			var t0 := time
			time = tb
			items.clear()
			items.append(g)
			data.drawer.call(painter, w, h)
			items.clear()
			items.append_array(saved)
			time = t0)
		vp.add_child(painter)
		x += cells[i]
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	# sem get_image (no celular cada leitura travava o jogo): a tela escondida
	# fica viva, desenhada uma vez, e cada nuvem é um recorte da textura dela
	data.pending = false
	if not is_instance_valid(vp) or size != Vector2(w, h):
		if is_instance_valid(vp):
			vp.queue_free()
		return
	_live_vps.append(vp)
	var vt := vp.get_texture()
	var out := []
	x = 0
	for i in items.size():
		var cell: int = cells[i]
		var at := AtlasTexture.new()
		at.atlas = vt
		at.region = Rect2(x, 0, cell, cell)
		out.append([at, -Vector2(cell, cell) / 2.0])
		x += cell
	data.tex = out
	data.w = w
	data.h = h


## UMA imagem: dezenas de polígonos = 1 chamada de desenho. Ficam de fora o
## céu e as estrelas (já são baratos e ocupariam uma imagem da tela inteira).
## Só no modo com placa de vídeo; sem ela fica o desenho direto.
func _bake_static() -> void:
	PedroWorld.keep_awake(1.0)   # precisa de quadros desenhados para a imagem sair
	if DisplayServer.get_name() == "headless":
		return
	var w := size.x
	var h := size.y
	if w < 2.0 or h < 2.0:
		return
	var y0 := -h * 0.6
	var y1 := h + 500.0
	# todas as camadas de uma vez (2 quadros no total, não 2 por camada)
	var jobs: Array = []
	for l in _layers.duplicate():
		if not is_instance_valid(l) or l.every != 0 or l.tex != null:   # animadas e "lazy" ficam de fora
			continue
		if l.depth <= 0.0 or l.drawer.get_method() == "_stars":
			continue
		var vp := SubViewport.new()
		vp.size = Vector2i(int(w), int(y1 - y0))
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var painter := Node2D.new()
		painter.position = Vector2(0, -y0)
		var drawer: Callable = l.drawer
		painter.draw.connect(func(): drawer.call(painter, w, h))
		vp.add_child(painter)
		add_child(vp)
		jobs.append([l, vp])
	if jobs.is_empty():
		return
	PedroWorld.keep_awake(1.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	# SEM ler de volta (get_image + procurar a área usada travava ~3 s no
	# celular): cada tela escondida fica viva e a camada desenha um recorte dela,
	# a partir da altura onde começa o desenho (top_hint), para não pintar o
	# vazio de cima à toa
	for j in jobs:
		var l = j[0]
		var vp: SubViewport = j[1]
		if not is_instance_valid(l) or size != Vector2(w, h):
			vp.queue_free()
			continue
		_live_vps.append(vp)
		var top: float = maxf(y0, l.top_hint * h) if l.top_hint > -1.0 else y0
		var at := AtlasTexture.new()
		at.atlas = vp.get_texture()
		at.region = Rect2(0, top - y0, w, y1 - top)
		l.tex = at
		l.tex_pos = Vector2(0, top)
		l.queue_redraw()


func baked_count() -> int:
	return _layers.filter(func(l): return l.tex != null).size()


## Tudo da fase `lv` já pronto (camadas viraram imagem, grama da frente,
## nuvens)? O World espera isto antes de começar (sem engasgar depois).
func warm_ready(lv: int) -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	if level != lv or alpha < 0.99 or _built_size != size:
		return false
	for l in _layers:
		if not is_instance_valid(l) or l.every != 0 or l.depth <= 0.0 or l.drawer.get_method() == "_stars":
			continue
		if l.tex == null:
			return false
	for d in _obj_data:
		if d.pending or (d.tex as Array).size() != (d.items as Array).size():
			return false
	if is_garden():
		if not _front_strip_tried and ResourceLoader.exists("res://gerado/grama_frente.png"):
			_front_strip_tried = true
			_front_strip = load("res://gerado/grama_frente.png")
		if _front_strip == null and _front_tex == null:
			if not _front_pending:
				_bake_front.call_deferred(size.x)
			return false
		_ensure_flower_tex()
	return true


# ================================================================ formas sorteadas

func _gen(th: String) -> Dictionary:
	var it := {}
	it.stars = []
	for i in 130:   # vai além da tela em cima e embaixo: a câmera sobe e desce bastante
		it.stars.append([Vector2(_rng.randf(), _rng.randf_range(-0.4, 1.4)), _rng.randf_range(0.6, 2.0)])
	match th:
		"pantano", "horta", "lago", "arvore", "ninho", "noite", "chuva", "colmeia", "formigueiro", "tunel", "cozinha", "lago_noite", "outono", "teia", "piquenique", "geada", "flor_gigante", "invasao", "planeta", "toca_cerebro":
			it.hills = [_ridge_pts(14, 0.55 - (OLD_H - GROUND_H), 0.12), _ridge_pts(18, 0.68 - (OLD_H - GROUND_H), 0.1), _ridge_pts(24, 0.8 - (OLD_H - GROUND_H), 0.08)]
			it.shrooms = []
			# flores/verduras: espalhadas pelo chão todo, de lá do fundo (pequenas) até a frente
			for i in 20:
				it.shrooms.append([(i + _rng.randf_range(0.1, 0.9)) / 20.0, _rng.randf_range(24, 52), _rng.randf_range(16.0, 28.0), _rng.randi_range(1, 2),
					_rng.randf_range(GROUND_H + 0.03, 0.97)])
			it.vines = []
			for i in 6:
				it.vines.append([_rng.randf(), _rng.randf_range(0.08, 0.3), _rng.randf() * TAU])
			it.bubbles = _floater_list(38)
			it.goo = [_shape_list(7, 0.1, 0.32, 24.0, 40.0), _shape_list(5, 0.2, 0.4, 48.0, 80.0)]
			# graminhas: [x, y (fração da altura), tamanho, semente] em 3 faixas de profundidade
			it.grass = [[], [], []]
			var bands := [[gy(0.59), gy(0.72), 85, 7.0, 13.0], [gy(0.7), gy(0.86), 52, 16.0, 26.0], [gy(0.84), 1.02, 26, 30.0, 50.0]]
			for b in 3:
				var bd: Array = bands[b]
				for i in int(bd[2]):
					it.grass[b].append([(i + _rng.randf()) / bd[2], _rng.randf_range(bd[0], bd[1]), _rng.randf_range(bd[3], bd[4]), _rng.randf() * TAU])
			it.pebbles = []
			for i in 34:
				var y := _rng.randf_range(gy(0.6), 1.0)
				it.pebbles.append([_rng.randf(), y, lerpf(1.5, 7.0, (y - gy(0.6)) / (1.0 - gy(0.6)))])
		"nebulosa":
			it.clouds = []
			for i in 10:
				it.clouds.append([Vector2(_rng.randf(), _rng.randf()), _rng.randf_range(80, 220), _rng.randi_range(0, 2)])
			it.eyes = []
			for i in 7:
				it.eyes.append([Vector2(_rng.randf(), _rng.randf_range(0.1, 0.85)), _rng.randf_range(10, 30), _rng.randf() * 10.0])
			it.dust = _floater_list(52)
			it.clumps = [_shape_list(9, 0.08, 0.8, 14.0, 30.0), _shape_list(5, 0.1, 0.75, 34.0, 60.0)]
		"frota":
			it.planet = [Vector2(_rng.randf_range(0.15, 0.4), _rng.randf_range(0.2, 0.4)), _rng.randf_range(70, 120)]
			it.ships = []
			for i in 6:
				it.ships.append([Vector2(_rng.randf(), _rng.randf_range(0.15, 0.75)), _rng.randf_range(18, 50)])
			it.debris = _floater_list(26)
			it.carriers = [_shape_list(5, 0.12, 0.55, 30.0, 55.0), _shape_list(3, 0.2, 0.6, 70.0, 110.0)]
		"abismo":
			it.kelp = [[], [], []]
			for layer in 3:
				for i in 8 + layer * 3:
					it.kelp[layer].append([_rng.randf(), _rng.randf_range(0.25, 0.6) * (1.0 - layer * 0.15), _rng.randf() * TAU])
			it.jellies = []
			for i in 6:
				it.jellies.append([Vector2(_rng.randf(), _rng.randf_range(0.15, 0.8)), _rng.randf_range(12, 30), _rng.randf() * TAU])
			it.bubbles = _floater_list(44)
			it.reef = [_shape_list(9, 0.0, 0.0, 30.0, 60.0), _shape_list(6, 0.0, 0.0, 55.0, 95.0)]
			it.rays = []
			for i in 5:
				it.rays.append([_rng.randf(), _rng.randf_range(40, 110)])
		"cristal":
			it.spires = [_spire_list(9, 0.45, 1.0), _spire_list(13, 0.32, 0.75), _spire_list(16, 0.22, 0.55)]
			it.shards = []
			for i in 10:
				it.shards.append([Vector2(_rng.randf(), _rng.randf_range(0.1, 0.7)), _rng.randf_range(6, 16), _rng.randf() * TAU])
			it.snow = _floater_list(60)
			it.gems = [_shape_list(9, 0.06, 0.6, 10.0, 22.0), _shape_list(5, 0.08, 0.55, 26.0, 46.0)]
	return it


func _ridge_pts(n: int, base: float, amp: float) -> Array:
	var pts := []
	for i in n:
		pts.append(base - _rng.randf() * amp - (amp * 0.6 if i % 3 == 0 else 0.0))
	pts.append(pts[0])   # termina igual ao começo: emenda certinha na volta
	return pts


func _spire_list(n: int, h: float, w: float) -> Array:
	var s := []
	for i in n:
		s.append([(i + _rng.randf_range(0.1, 0.9)) / n, h * _rng.randf_range(0.5, 1.2), w * _rng.randf_range(0.04, 0.09)])
	return s


## Objetos de fundo espalhados na largura: [x, y (fração), tamanho, semente].
func _shape_list(n: int, y0: float, y1: float, r0: float, r1: float) -> Array:
	var a := []
	for i in n:
		a.append([(i + _rng.randf_range(0.15, 0.85)) / n, _rng.randf_range(y0, y1), _rng.randf_range(r0, r1), _rng.randf() * TAU])
	return a


## Contorno irregular (polígono "amassado") em volta de um centro.
static func _lumpy(c: Vector2, r: float, seed: float, n: int, wob: float, squash := 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		var rr := r * (1.0 + wob * sin(k * 2.3 + seed) + wob * 0.5 * sin(k * 5.1 + seed * 2.0))
		pts.append(c + Vector2(cos(a) * rr, sin(a) * rr * squash))
	return pts


func _floater_list(n: int) -> Array:
	var f := []
	for i in n:
		f.append([Vector2(_rng.randf(), _rng.randf()), _rng.randf_range(1.0, 4.0), _rng.randf_range(0.3, 1.0), _rng.randf() * TAU])
	return f


# ================================================================ desenhos (cada um é uma camada)

func _grad(ci: CanvasItem, w: float, h: float, top: Color, bottom: Color) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h + 420), Vector2(0, h + 420)]),
		PackedColorArray([top, top, bottom, bottom]))


func _grad_sky(ci: CanvasItem, w: float, h: float, top: Color, bottom: Color) -> void:
	_grad(ci, w, h, top, bottom)


func _stars(ci: CanvasItem, w: float, h: float, tint: Color) -> void:
	for s in _items.stars:
		PedroDraw.dot(ci, Vector2(s[0].x * w, s[0].y * h), s[1] * 0.8, Color(tint, 0.25 + s[1] * 0.25))


func _ridge(ci: CanvasItem, w: float, h: float, i: int, col: Color) -> void:
	if gstyle().get("kitchen", false):
		_kitchen_furniture(ci, w, h, i, col)
		return
	var pts: Array = _items.hills[i]
	var n := pts.size() - 1
	var poly := PackedVector2Array()
	for k in pts.size():
		poly.append(Vector2(k * w / n, pts[k] * h))
	poly.append(Vector2(w, h + 420))
	poly.append(Vector2(0, h + 420))
	ci.draw_colored_polygon(poly, col)


func _floaters(ci: CanvasItem, w: float, h: float, key: String, col: Color, vy: float, ring: bool, vx: float) -> void:
	for f in _items[key]:
		var depth: float = f[2]
		var x := fposmod(f[0].x * w - time * vx * depth + sin(time + f[3]) * 8.0, w)
		var y := fposmod(f[0].y * (h + 400.0) + time * vy * depth, h + 400.0) - 200.0
		var c := Color(col, 0.25 + depth * 0.5)
		if ring:
			PedroDraw.ring(ci, Vector2(x, y), f[1] * (1.0 + depth) + 0.6, c)
		else:
			ci.draw_rect(Rect2(x - f[1] * 0.4, y - f[1] * 0.4, f[1] * 0.8, f[1] * 0.8), c)


# --- Ninho no Alto: um galho grosso cruzando o fundo, com folhas
func _branch(ci: CanvasItem, w: float, h: float) -> void:
	var bark := Color(0.42, 0.3, 0.18)
	var pts := PackedVector2Array()
	var low := PackedVector2Array()
	for k in 17:
		var x := w * k / 16.0
		var y := h * (0.5 - (OLD_H - GROUND_H)) + sin(k * 0.8) * h * 0.02
		pts.append(Vector2(x, y))
		low.append(Vector2(x, y + h * 0.05))
	low.reverse()
	pts.append_array(low)
	ci.draw_colored_polygon(pts, bark)
	for k in 12:
		var lp := Vector2(w * (k + 0.5) / 12.0, h * (0.5 - (OLD_H - GROUND_H)) - 8.0 + sin(k * 2.1) * 6.0)
		PedroDraw.dot(ci, lp, 22.0 + 6.0 * sin(k * 1.3), Color(0.3, 0.52, 0.25, 0.95))


# --- Árvore Velha: troncos e galhos grandes (camada parada: imagem pronta)
func _trunks(ci: CanvasItem, w: float, h: float) -> void:
	var cnp: Array = gstyle().get("canopy", [Color(0.24, 0.38, 0.18), Color(0.32, 0.48, 0.22)])   # outono: laranja
	var cn0: Color = cnp[0]
	var cn1: Color = cnp[1]
	var bark := Color(0.36, 0.25, 0.16)
	var dark := Color(0.26, 0.17, 0.1)
	for t in [[0.25, 0.16], [0.68, 0.2]]:   # longe das beiradas (a camada repete de lado)
		var x: float = w * t[0]
		var tw: float = w * t[1] * 0.5
		var ty := tw * 1.2
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - tw * 0.8, ty), Vector2(x + tw * 0.8, ty), Vector2(x + tw * 1.3, h * (0.62 - (OLD_H - GROUND_H))), Vector2(x - tw * 1.3, h * (0.62 - (OLD_H - GROUND_H)))]), bark)
		for k in 7:   # casca: riscos
			var bx := x - tw * 0.9 + k * tw * 0.3
			ci.draw_line(Vector2(bx, ty), Vector2(bx + (k - 3) * 4.0, h * (0.6 - (OLD_H - GROUND_H))), dark, 3.0)
		for s in [-1.0, 1.0]:   # galho saindo para o lado, com folhas
			var b0 := Vector2(x + s * tw * 0.7, tw * 1.4 + h * 0.1)
			var b1 := b0 + Vector2(s * w * 0.15, -h * 0.08)
			ci.draw_line(b0, b1, bark, 16.0)
			for k in 4:
				PedroDraw.dot(ci, b0.lerp(b1, 0.4 + k * 0.2) + Vector2(0, -12), 34.0 - k * 4.0, Color(cn0, 0.9))
		# copa: um monte de folhas em cima do tronco (esconde onde a imagem acaba)
		for k in 9:
			var lp := Vector2(x + (k - 4) * tw * 0.45, tw * 1.05 + h * 0.03 + sin(k * 2.3) * h * 0.03)   # inteira dentro da imagem (sem corte reto)
			PedroDraw.dot(ci, lp, tw * (0.75 + 0.25 * sin(k * 1.7)), cn0)
			PedroDraw.dot(ci, lp + Vector2(-tw * 0.15, -tw * 0.2), tw * 0.45, cn1)


## Formas que tampam o sol na camada dos troncos (Árvore Velha) ou das
## copinhas no galho (Ninho no Alto), as mesmas que são desenhadas:
## círculos [centro, raio] e os troncos. Feito uma vez por tamanho de tela.
var _trunk_layer: Node2D
var _cover_shapes: Array = []
var _cover_size := Vector2.ZERO
var _flare_cover := 0.0
var _flare_ground := 1.0   ## 1 = sol todo à mostra; 0 = escondido atrás do chão   ## quanto da árvore está na frente do sol (0..1), suave

func _trunk_shapes(w: float, h: float) -> Array:
	if _cover_size == Vector2(w, h):
		return _cover_shapes
	_cover_size = Vector2(w, h)
	var circles: Array = []
	var quads: Array = []
	if current_theme() == "ninho":   # as mesmas copinhas de _branch
		for k in 12:
			circles.append([Vector2(w * (k + 0.5) / 12.0, h * (0.5 - (OLD_H - GROUND_H)) - 8.0 + sin(k * 2.1) * 6.0), 22.0 + 6.0 * sin(k * 1.3)])
		_cover_shapes = [circles, quads]
		return _cover_shapes
	for t in [[0.25, 0.16], [0.68, 0.2]]:
		var x: float = w * t[0]
		var tw: float = w * t[1] * 0.5
		var ty := tw * 1.2
		quads.append(PackedVector2Array([Vector2(x - tw * 0.8, ty), Vector2(x + tw * 0.8, ty), Vector2(x + tw * 1.3, h * (0.62 - (OLD_H - GROUND_H))), Vector2(x - tw * 1.3, h * (0.62 - (OLD_H - GROUND_H)))]))
		for sd in [-1.0, 1.0]:
			var b0 := Vector2(x + sd * tw * 0.7, tw * 1.4 + h * 0.1)
			var b1 := b0 + Vector2(sd * w * 0.15, -h * 0.08)
			for k in 4:
				circles.append([b0.lerp(b1, 0.4 + k * 0.2) + Vector2(0, -12), 34.0 - k * 4.0])
		for k in 9:
			var lp := Vector2(x + (k - 4) * tw * 0.45, tw * 1.05 + h * 0.03 + sin(k * 2.3) * h * 0.03)
			circles.append([lp, tw * (0.75 + 0.25 * sin(k * 1.7))])
	_cover_shapes = [circles, quads]
	return _cover_shapes


## 0..1: quanto do sol está atrás da árvore (9 pontos testados, o miolo vale mais).
func _tree_cover(sun_local: Vector2) -> float:
	if _trunk_layer == null or not is_instance_valid(_trunk_layer):
		return 0.0
	var w := size.x
	var sh := _trunk_shapes(w, size.y)
	var inv := _trunk_layer.get_global_transform().affine_inverse()
	var gsun := get_global_transform() * sun_local
	var hit := 0
	for k in 9:
		var off := Vector2.ZERO if k == 0 else Vector2.from_angle(k * TAU / 8.0) * 30.0
		var lp: Vector2 = inv * (gsun + off)
		lp.x = fposmod(lp.x, w)   # a camada repete de lado
		var inside := false
		for c in sh[0]:
			if lp.distance_squared_to(c[0]) < float(c[1]) * float(c[1]):
				inside = true
				break
		if not inside:
			for q in sh[1]:
				if Geometry2D.is_point_in_polygon(lp, q):
					inside = true
					break
		if inside:
			hit += 5 if k == 0 else 1   # o miolo do sol conta mais
	return hit / 13.0


const SUN_R := 52.0   ## raio do sol desenhado no céu (_pantano_sky)

## 0..1: quanto do sol (de cima a baixo) já entrou atrás dos morros ou do chão.
## Cada camada com "horizon" sabe a altura do topo dela em cada x; o sol é
## levado para o espaço da camada (que anda com a câmera) e comparado.
func _ground_hide(sun_local: Vector2) -> float:
	var w := size.x
	var h := size.y
	var gsun := get_global_transform() * sun_local
	var worst := 0.0
	for l in _layers:
		if not l.has_meta("horizon") or not is_instance_valid(l):
			continue
		var i: int = l.get_meta("horizon")
		var lp: Vector2 = l.get_global_transform().affine_inverse() * gsun
		var top := h * GROUND_H
		if i >= 0:
			var pts: Array = _items.hills[i]
			var n := pts.size() - 1
			var fx := fposmod(lp.x, w) / w * n
			var k := mini(int(fx), n - 1)
			top = lerpf(float(pts[k]), float(pts[k + 1]), fx - k) * h
			if i == 2 and gstyle().get("branch", false):   # ninho: o galho grosso (mesma linha de _branch)
				var bx := fposmod(lp.x, w) / w * 16.0
				var bk := mini(int(bx), 15)
				var by := lerpf(sin(bk * 0.8), sin((bk + 1) * 0.8), bx - bk) * h * 0.02 + h * (0.5 - (OLD_H - GROUND_H))
				top = minf(top, by)
		worst = maxf(worst, clampf((lp.y - top + SUN_R) / (2.0 * SUN_R), 0.0, 1.0))
	return worst


# --- Noite no Jardim: a nuvem que cobre a lua (perigo "escuro" da fase).
# Imagem pronta (GardenFX "moon_cloud"); entra pela direita no aviso, fica na
# frente da lua (só um pouquinho dela aparecendo) e sai pela esquerda.
var _moon_cloud: Node2D
var _mc_x := MC_FAR   ## onde a nuvem está em relação à lua (px)
const MC_FAR := 300.0
const MC_SPEED := 200.0

func _add_moon_cloud() -> void:
	_moon_cloud = Node2D.new()
	_moon_cloud.name = "NuvemDaLua"
	_moon_cloud.draw.connect(_draw_moon_cloud)
	add_child(_moon_cloud)
	move_child(_moon_cloud, _layers[0].get_index() + 1)   # logo em cima do céu (e da lua)
	_mc_x = MC_FAR


## A lua acende um pouquinho o escuro em volta dela (a beirada que espia por
## cima da nuvem continua aparecendo). [posição global, raio] ou [].
func moon_light() -> Array:
	if _moon_cloud == null or not visible:
		return []
	var g := get_global_transform()
	return [g * (size * Vector2(gstyle().sun[0])), 62.0 * g.get_scale().x]


func _update_moon_cloud(delta: float) -> void:
	var covering := false
	var m = world.mission if world else null
	if m != null and str(m.cur.get("hazard", "")) == "escuro":
		covering = str(m.hazard.get("st", "")) in ["aviso", "nuvem"]
	var old := _mc_x
	if covering:
		if _mc_x < -MC_FAR + 1.0:
			_mc_x = MC_FAR   # a última já saiu: a próxima vem da direita
		_mc_x = move_toward(_mc_x, 10.0, MC_SPEED * delta)   # para quase em cima (um fiapo da lua à mostra)
	elif _mc_x < MC_FAR:
		_mc_x = move_toward(_mc_x, -MC_FAR, MC_SPEED * 0.6 * delta)   # vai embora para a esquerda
	_moon_cloud.visible = absf(_mc_x) < MC_FAR - 1.0
	if _mc_x != old:
		_moon_cloud.queue_redraw()


func _draw_moon_cloud() -> void:
	var gs := gstyle()
	var moon := size * Vector2(gs.sun[0])
	var a := clampf(1.0 - (absf(_mc_x) - 60.0) / (MC_FAR - 80.0), 0.0, 1.0)   # aparece/some nas pontas
	var col: Color = Color(gs.get("cloud", Color(0.55, 0.6, 0.8))).lightened(0.25)
	col.a = 0.93 * a
	var sz := Vector2(250.0, 116.0)
	var c := moon + Vector2(_mc_x, 34.0)   # abaixo do meio: a beirada de cima da lua espia por cima
	# a lua clareia a beirada da nuvem (mesma imagem, um pouco maior e bem fraca por trás)
	_moon_cloud.draw_texture_rect(GardenFX.tex("moon_cloud"), Rect2(c - sz * 0.56 + Vector2(0, -6), sz * 1.12), false, Color(0.9, 0.92, 1.0, 0.18 * a))
	_moon_cloud.draw_texture_rect(GardenFX.tex("moon_cloud"), Rect2(c - sz / 2.0, sz), false, col)


## Lagos do chão (os mesmos de _field) onde estão na tela agora:
## [[centro, meia-largura], ...]. O peixe do Lago à Noite só pula deles.
func pond_spots() -> Array:
	var out: Array = []
	if not gstyle().get("pond", false):
		return out
	var field: Node2D = null
	for l in _layers:
		if is_instance_valid(l) and l.has_meta("horizon") and int(l.get_meta("horizon")) == -1:
			field = l
	if field == null:
		return out
	var w := size.x
	var h := size.y
	var xf := field.get_global_transform()
	var vis := get_global_rect().grow(w * 0.3)
	for px in [0.25, 0.78]:
		for rep in [-1, 0, 1]:   # a camada repete de lado
			var lc := Vector2(w * px + rep * w, h * gy(0.69))
			var gc: Vector2 = xf * lc
			if vis.has_point(gc):
				out.append([gc, w * 0.2 * xf.get_scale().x])
	return out


# ---- Grupo 3: cenários (tudo desenhado uma vez nas camadas prontas)

## Cozinha: parede de azulejos e a janela (o sol fica nela).
func _kitchen_wall(ci: CanvasItem, w: float, h: float, sun: Vector2, sc: Color) -> void:
	var tile := 46.0
	var grout := Color(0.8, 0.74, 0.6, 0.45)
	for k in int(w / tile) + 1:
		ci.draw_line(Vector2(k * tile, h * 0.3), Vector2(k * tile, h), grout, 2.0)
	for k in int(h / tile) + 1:
		ci.draw_line(Vector2(0, h * 0.3 + k * tile), Vector2(w, h * 0.3 + k * tile), grout, 2.0)
	# janela: céu azul lá fora, o sol, moldura de madeira em cruz
	var win := Rect2(sun.x - 110.0, h * 0.04, 220.0, h * 0.36)
	ci.draw_rect(win, Color(0.55, 0.78, 0.98))
	ci.draw_rect(Rect2(win.position.x, win.end.y - win.size.y * 0.3, win.size.x, win.size.y * 0.3), Color(0.55, 0.78, 0.55))   # gramado lá fora
	for k in 3:
		PedroDraw.dot(ci, sun, 50.0 + k * 18.0, Color(sc.lightened(0.1), 0.08))
	PedroDraw.dot(ci, sun, 34.0, sc)
	var wood := Color(0.75, 0.55, 0.32)
	ci.draw_rect(win, wood, false, 12.0)
	ci.draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), wood, 8.0)
	ci.draw_line(Vector2(win.position.x, win.get_center().y), Vector2(win.end.x, win.get_center().y), wood, 8.0)
	ci.draw_rect(Rect2(win.position.x - 18.0, win.end.y, win.size.x + 36.0, 14.0), wood.darkened(0.15))   # parapeito
	ci.draw_rect(Rect2(win.position.x + 20.0, win.end.y - 22.0, 26.0, 22.0), Color(0.8, 0.42, 0.25))   # vasinho
	for q in 3:
		PedroDraw.dot(ci, Vector2(win.position.x + 26.0 + q * 7.0, win.end.y - 30.0 - q % 2 * 6.0), 8.0, Color(0.3, 0.6, 0.3))


## Cozinha: 0 = armários lá em cima, 1 = bancada, 2 = pés da mesa e da cadeira.
func _kitchen_furniture(ci: CanvasItem, w: float, h: float, i: int, col: Color) -> void:
	var sun_x: float = w * Vector2(gstyle().sun[0]).x
	match i:
		0:   # armários de cima (com espaço para a janela)
			var y0 := h * 0.02
			var y1 := h * 0.26
			var x := 0.0
			while x < w:
				var cw := 150.0
				if absf(x + cw * 0.5 - sun_x) < 190.0:
					x += cw
					continue
				ci.draw_rect(Rect2(x + 4, y0, cw - 8, y1 - y0), col)
				ci.draw_rect(Rect2(x + 14, y0 + 10, cw - 28, y1 - y0 - 20), col.lightened(0.1))
				PedroDraw.dot(ci, Vector2(x + cw - 26, (y0 + y1) / 2.0), 5.0, Color(0.85, 0.8, 0.6))
				x += cw
		1:   # bancada: tampo claro e portas embaixo
			var top := h * 0.44
			var bot := h * GROUND_H + 4.0
			ci.draw_rect(Rect2(0, top, w, bot - top), Color(0.55, 0.38, 0.24))
			ci.draw_rect(Rect2(0, top - 12.0, w, 16.0), col)
			ci.draw_rect(Rect2(0, top - 12.0, w, 4.0), col.lightened(0.1))
			var x := 0.0
			var k := 0
			while x < w:
				ci.draw_rect(Rect2(x + 6, top + 14, 128, bot - top - 22), Color(0.6, 0.42, 0.27))
				PedroDraw.dot(ci, Vector2(x + 116, top + 34), 4.0, Color(0.85, 0.8, 0.6))
				if k % 3 == 1:   # uma panela e uma lata em cima da bancada
					ci.draw_rect(Rect2(x + 30, top - 46, 58, 34), Color(0.75, 0.25, 0.2))
					ci.draw_rect(Rect2(x + 22, top - 50, 74, 8), Color(0.6, 0.18, 0.14))
				elif k % 3 == 2:
					ci.draw_rect(Rect2(x + 50, top - 52, 30, 40), Color(0.92, 0.88, 0.75))
					ci.draw_rect(Rect2(x + 50, top - 40, 30, 12), Color(0.85, 0.3, 0.25))
				x += 140.0
				k += 1
		_:   # rodapé da bancada, geladeira e lixeira (perto, encostados no chão)
			var gy0 := h * GROUND_H
			ci.draw_rect(Rect2(0, gy0 - 10.0, w, 12.0), col)
			var fx := w * 0.08
			ci.draw_rect(Rect2(fx, h * 0.12, 130.0, gy0 - h * 0.12), Color(0.9, 0.92, 0.94))   # geladeira
			ci.draw_rect(Rect2(fx, h * 0.12, 130.0, 6.0), Color(1, 1, 1))
			ci.draw_line(Vector2(fx, h * 0.3), Vector2(fx + 130.0, h * 0.3), Color(0.7, 0.72, 0.75), 3.0)
			ci.draw_rect(Rect2(fx + 108.0, h * 0.18, 8.0, 50.0), Color(0.65, 0.67, 0.7))
			ci.draw_rect(Rect2(fx + 108.0, h * 0.34, 8.0, 70.0), Color(0.65, 0.67, 0.7))
			var lx := w * 0.86   # lixeira
			ci.draw_rect(Rect2(lx, gy0 - 70.0, 54.0, 70.0), Color(0.35, 0.6, 0.4))
			ci.draw_rect(Rect2(lx - 4.0, gy0 - 78.0, 62.0, 10.0), Color(0.28, 0.5, 0.32))


## Cozinha: piso quadriculado em perspectiva.
func _kitchen_floor(ci: CanvasItem, w: float, h: float, top: float) -> void:
	var fc: Array = gstyle().field
	var rows := 9
	var cols := 14
	var mid := w / 2.0
	for r in rows:
		var f0 := float(r) / rows
		var f1 := float(r + 1) / rows
		var y0 := top + (h + 60.0 - top) * f0 * f0
		var y1 := top + (h + 60.0 - top) * f1 * f1
		var spread0 := 1.0 + f0 * 0.6
		var spread1 := 1.0 + f1 * 0.6
		for c in cols:
			if (r + c) % 2 == 0:
				continue
			var xa := w * float(c) / cols
			var xb := w * float(c + 1) / cols
			ci.draw_colored_polygon(PackedVector2Array([Vector2(mid + (xa - mid) * spread0, y0), Vector2(mid + (xb - mid) * spread0, y0),
				Vector2(mid + (xb - mid) * spread1, y1), Vector2(mid + (xa - mid) * spread1, y1)]), fc[2])


## Piquenique: toalha xadrez vermelha e branca no chão (em perspectiva) e a cesta.
func _picnic_blanket(ci: CanvasItem, w: float, h: float, _top: float) -> void:
	var y0 := h * gy(0.7)
	var y1 := h * gy(0.86)
	var x0 := w * 0.3
	var x1 := w * 0.7
	var n := 8
	var mid := (x0 + x1) / 2.0
	for r in 4:
		var fa := float(r) / 4.0
		var fb := float(r + 1) / 4.0
		var ya := lerpf(y0, y1, fa)
		var yb := lerpf(y0, y1, fb)
		var sa := 1.0 + fa * 0.25
		var sb := 1.0 + fb * 0.25
		for c in n:
			var xa := lerpf(x0, x1, float(c) / n) - mid
			var xb := lerpf(x0, x1, float(c + 1) / n) - mid
			var colr := Color(0.9, 0.2, 0.22) if (r + c) % 2 == 0 else Color(0.98, 0.95, 0.92)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(mid + xa * sa, ya), Vector2(mid + xb * sa, ya), Vector2(mid + xb * sb, yb), Vector2(mid + xa * sb, yb)]), colr)
	var bc := Vector2(x1 - 30.0, y0 + 10.0)
	ci.draw_rect(Rect2(bc - Vector2(44, 30), Vector2(88, 40)), Color(0.75, 0.55, 0.3))
	for q in 5:
		ci.draw_line(bc + Vector2(-44, -30 + q * 8), bc + Vector2(44, -30 + q * 8), Color(0.6, 0.42, 0.22), 2.0)
	ci.draw_arc(bc + Vector2(0, -30), 34.0, PI, TAU, 16, Color(0.6, 0.42, 0.22), 6.0)


## Piquenique: árvores redondas do parque lá atrás.
func _park_trees(ci: CanvasItem, w: float, h: float) -> void:
	for t in [[0.12, 0.9], [0.33, 1.1], [0.58, 0.85], [0.86, 1.0]]:
		var x: float = w * t[0]
		var s: float = t[1]
		var base := h * (GROUND_H - 0.02)
		ci.draw_rect(Rect2(x - 10 * s, base - h * 0.2 * s, 20 * s, h * 0.2 * s + 10), Color(0.42, 0.3, 0.2))
		for k in 5:
			var p := Vector2(x + sin(k * 2.4) * 40.0 * s, base - h * 0.24 * s - absf(cos(k * 1.3)) * 40.0 * s)
			PedroDraw.dot(ci, p, 46.0 * s, Color(0.26, 0.52, 0.24))
			PedroDraw.dot(ci, p + Vector2(-12, -14) * s, 26.0 * s, Color(0.36, 0.64, 0.3))


## Teia Gigante: a teia enorme presa nos galhos lá atrás, com gotas de orvalho.
func _giant_web(ci: CanvasItem, w: float, h: float) -> void:
	var c := Vector2(w * 0.5, h * 0.2)
	var R := minf(w * 0.42, h * 0.5)
	var spokes := 16
	var silk := Color(1.0, 1.0, 1.0, 0.55)
	ci.draw_line(Vector2(w * 0.04, -20.0), Vector2(w * 0.2, h * 0.12), Color(0.38, 0.3, 0.22), 14.0)
	ci.draw_line(Vector2(w * 0.96, -20.0), Vector2(w * 0.8, h * 0.1), Color(0.38, 0.3, 0.22), 14.0)
	for k in spokes:
		var a := TAU * k / spokes + 0.1
		ci.draw_line(c, c + Vector2.from_angle(a) * R, silk, 1.6)
	for ring in range(1, 12):
		var rr := R * ring / 11.0
		var pts := PackedVector2Array()
		for k in spokes + 1:
			var a := TAU * k / spokes + 0.1
			var sag := 1.0 - 0.06 * absf(sin(a * 0.5))   # cada volta cede um pouquinho
			pts.append(c + Vector2.from_angle(a) * rr * sag)
		ci.draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.42), 1.2)
	for k in 60:   # gotas de orvalho
		var a := TAU * fmod(k * 0.618, 1.0)
		var rr := R * (0.15 + 0.82 * fmod(k * 0.381, 1.0))
		var p := c + Vector2.from_angle(a) * rr
		PedroDraw.dot(ci, p, 2.5 + fmod(k * 0.7, 2.0), Color(0.85, 0.95, 1.0, 0.75))
		PedroDraw.dot(ci, p + Vector2(-0.8, -0.8), 1.0, Color(1, 1, 1))
	ci.draw_line(c + Vector2.from_angle(1.9) * R, Vector2(w * 0.3, h * GROUND_H), silk, 1.4)
	ci.draw_line(c + Vector2.from_angle(1.2) * R, Vector2(w * 0.7, h * GROUND_H), silk, 1.4)


## Outono: folhas caindo girando (partículas do Godot com a imagem pronta da folha).
func _add_leaves(l: Node2D) -> void:
	var p := GardenFX.make({"amount": 14, "lifetime": 8.0, "one_shot": false, "texture": GardenFX.tex("folha"),
		"dir": Vector2(0.4, 1.0), "spread": 25.0, "vel": Vector2(30, 60), "gravity": Vector2(10, 12),
		"scale": Vector2(0.35, 0.6), "box": Vector2(size.x * 0.6, 10.0), "preprocess": 8.0,
		"local_coords": true, "spin": Vector2(-120, 120)}, _fx_gpu())
	p.position = Vector2(size.x / 2.0, -size.y * 0.1)
	l.add_child(p)


# --- Debaixo da terra: buracos de câmaras na parede de trás (formigueiro: com
# ovinhos e folhinhas guardadas; labirinto: túneis escuros e pedras). Parado.
func _burrows(ci: CanvasItem, w: float, h: float) -> void:
	var gs := gstyle()
	var gy0 := h * (0.6 - (OLD_H - GROUND_H))
	for k in 5:
		var cx := w * (0.1 + k * 0.2) + sin(k * 2.3) * w * 0.03
		var cy := gy0 - h * (0.08 + 0.12 * absf(sin(k * 1.9)))
		var rw := w * (0.05 + 0.02 * absf(sin(k * 3.7)))
		ci.draw_set_transform(Vector2(cx, cy), 0.0, Vector2(1.0, 0.6))
		ci.draw_circle(Vector2.ZERO, rw * 1.08, Color(0.2, 0.13, 0.07))
		ci.draw_circle(Vector2.ZERO, rw, Color(0.12, 0.08, 0.04))
		ci.draw_set_transform(Vector2.ZERO)
		if gs.get("chambers", false):
			for q in 6:   # ovinhos brancos e folhas guardadas no fundo da câmara
				var ep := Vector2(cx + (q - 2.5) * rw * 0.28, cy + rw * 0.32 - absf(q - 2.5) * 2.0)
				if q % 3 == 2:
					PedroDraw.dot(ci, ep, rw * 0.14, Color(0.4, 0.6, 0.25))
				else:
					ci.draw_set_transform(ep, 0.3, Vector2(0.7, 1.0))
					ci.draw_circle(Vector2.ZERO, rw * 0.13, Color(0.95, 0.92, 0.82))
					ci.draw_set_transform(Vector2.ZERO)
		else:
			ci.draw_line(Vector2(cx - rw * 1.5, cy + rw * 0.2), Vector2(cx - rw * 0.9, cy), Color(0.12, 0.08, 0.04), rw * 0.5)   # túnel saindo
	if gs.get("roots", false):   # raízes grossas atravessando
		for k in 3:
			var y := gy0 - h * (0.04 + k * 0.11)
			var pts := PackedVector2Array()
			for q in 9:
				pts.append(Vector2(w * q / 8.0, y + sin(q * 1.4 + k * 2.0) * h * 0.02))
			ci.draw_polyline(pts, Color(0.45, 0.32, 0.2), 7.0 - k * 1.5)


# --- Colmeia: um galho lá em cima com a colmeia pendurada (camadas de papel
# ondulado) e placas de favo de mel encostadas nos morros. Camada parada.
func _hive(ci: CanvasItem, w: float, h: float) -> void:
	var gy0 := h * (0.6 - (OLD_H - GROUND_H))
	# placas de favo (hexágonos) em dois lugares
	for pc in [[0.12, 0.9], [0.62, 1.1]]:
		var ox: float = w * pc[0]
		var sz: float = 13.0 * pc[1]
		for row in 6:
			for col in 9:
				var hc := Vector2(ox + col * sz * 1.75 + (row % 2) * sz * 0.87, gy0 - 20.0 - row * sz * 1.5)
				if absf(col - 4) + absf(row - 2.5) > 6.0:
					continue
				var pts := PackedVector2Array()
				for k in 6:
					pts.append(hc + Vector2.from_angle(TAU * k / 6.0 + PI / 6.0) * sz)
				ci.draw_colored_polygon(pts, Color(0.85, 0.6, 0.15))
				var inner := PackedVector2Array()
				for k in 6:
					inner.append(hc + Vector2.from_angle(TAU * k / 6.0 + PI / 6.0) * sz * 0.72)
				ci.draw_colored_polygon(inner, Color(1.0, 0.75, 0.2) if (row + col) % 3 else Color(0.95, 0.85, 0.55))
	# a colmeia pendurada num galho que atravessa lá em cima
	var hx := w * 0.42
	ci.draw_line(Vector2(w * 0.2, h * 0.05), Vector2(w * 0.7, h * 0.09), Color(0.38, 0.26, 0.15), 14.0)
	for k in 8:
		var f := float(k) / 7.0
		var y := h * 0.08 + f * h * 0.26
		var rw := w * 0.05 * (0.55 + sin(f * PI) * 0.75)
		PedroDraw.dot(ci, Vector2(hx, y), rw, Color(0.72, 0.58, 0.38).lerp(Color(0.6, 0.46, 0.28), k % 2))
	PedroDraw.dot(ci, Vector2(hx, h * 0.3), w * 0.012, Color(0.15, 0.1, 0.05))   # entrada


# --- Horta: cerca de madeira na beira do campo (fica numa camada parada: imagem pronta)
func _fence(ci: CanvasItem, w: float, h: float) -> void:
	var base := h * (0.6 - (OLD_H - GROUND_H))
	var top := h * (0.515 - (OLD_H - GROUND_H))
	var wood := Color(0.62, 0.45, 0.28)
	var dark := Color(0.45, 0.31, 0.18)
	ci.draw_rect(Rect2(0, top + (base - top) * 0.25, w, h * 0.012), dark)   # travessas
	ci.draw_rect(Rect2(0, top + (base - top) * 0.62, w, h * 0.012), dark)
	var step := 26.0
	var n := int(w / step) + 1
	for i in n:
		var x := i * step
		var pt := top + (5.0 if i % 2 else 0.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, base), Vector2(x - 6, pt + 6), Vector2(x, pt), Vector2(x + 6, pt + 6), Vector2(x + 6, base)]), wood)
		ci.draw_line(Vector2(x + 4, pt + 6), Vector2(x + 4, base), Color(1, 1, 1, 0.12), 2.0)


# --- Fase 1: Canteiro de Flores (tema "pantano")
func _pantano_sky(ci: CanvasItem, w: float, h: float) -> void:
	# fim de tarde no jardim: azul em cima, amarelado perto do chão
	var gs := gstyle()
	_grad(ci, w, h, gs.sky[0], gs.sky[1])
	var sun := Vector2(w, h) * Vector2(gs.sun[0])
	var sc: Color = gs.sun[1]
	if gs.get("under", false) and not gs.get("flesh", false):   # teto de terra: pedrinhas e raízes penduradas
		for st in _items.stars:
			if st[0].y < 0.7:
				PedroDraw.dot(ci, Vector2(st[0].x * w, st[0].y * h), st[1] * 2.2, Color(gs.sky[1].lightened(0.12), 0.5))
		for k in 14:
			var x := w * (k + 0.5) / 14.0 + sin(k * 3.1) * 20.0
			var ln := h * (0.06 + 0.1 * absf(sin(k * 1.7)))
			var pts := PackedVector2Array()
			for q in 6:
				pts.append(Vector2(x + sin(q * 1.3 + k) * 6.0, ln * q / 5.0))
			ci.draw_polyline(pts, Color(0.55, 0.42, 0.28, 0.8), 3.0)
		return
	if gs.get("kitchen", false):
		_kitchen_wall(ci, w, h, sun, sc)
		return
	if gs.get("flesh", false) or gs.get("alien", false) or gs.get("invasion", false):
		_alien_sky(ci, w, h, sun, sc, gs)
		return
	if gs.get("night", false):   # estrelas e a lua (com as manchinhas)
		for st in _items.stars:
			if st[0].y < 0.6:
				PedroDraw.dot(ci, Vector2(st[0].x * w, st[0].y * h), st[1] * 0.9, Color(1.0, 1.0, 0.92, 0.35 + st[1] * 0.25))
		for k in 3:
			PedroDraw.dot(ci, sun, 60.0 + k * 30.0, Color(0.75, 0.8, 1.0, 0.05))
		PedroDraw.dot(ci, sun, 44.0, sc)
		for p in [Vector2(-12, -8), Vector2(10, 6), Vector2(-4, 16), Vector2(16, -14)]:
			PedroDraw.dot(ci, sun + p, 6.0 + absf(p.x) * 0.2, sc.darkened(0.12))
		return
	for k in 3:
		PedroDraw.dot(ci, sun, 70.0 + k * 26.0, Color(sc.lightened(0.1), 0.07))
	PedroDraw.dot(ci, sun, 52.0, sc)


# ---------------------------------------------------------------- grama na frente
# Jardim de Aventuras: tufos altos de grama na beirada de baixo, desenhados POR
# CIMA dos inimigos (o mundo chama draw_front depois de desenhar a missão e antes
# do jogador). Formigas e besouros bem na frente "entram" no mato. Um lote de
# triângulos só (1 chamada de desenho), balançando com o vento.
var _front: Array = []
var _front_tris := PedroDraw.Tris.new()
const FRONT_DEPTH := 1.6

## Altura (global) da base da grama da frente: abaixo dela é a faixa de terra.
func front_base_y() -> float:
	var r := get_global_rect()
	return r.end.y + 30.0 - cam.y * FRONT_DEPTH * GROUND_CAM_Y


## -1 = nave lá no alto, 1 = lá embaixo (o mesmo que _place_layers usa).
func tilt() -> float:
	return clampf(cam.y / maxf(1.0, size.y * 0.5 * CAM_RANGE.y), -1.0, 1.0)


# ---------------------------------------------------------------- chão que anda com a câmera
# Os bichos de chão ficam "presos" no chão do cenário: guardam a posição no
# chão (gpos, sem câmera) e a posição na tela é calculada como a das camadas
# de chão (deslocamento da câmera × profundidade + o achatamento a partir da
# base). A profundidade vai de GROUND_D_FAR (horizonte) a GROUND_D_NEAR (base).
const GROUND_D_FAR := 0.9
const GROUND_D_NEAR := 1.3
const GROUND_H := 0.46   ## horizonte do chão (igual a _field): o chão começa no meio da tela
const OLD_H := 0.58      ## onde ficava o horizonte (as alturas antigas são convertidas por gy)


## Converte uma altura do chão pensada para o horizonte antigo (0.58) para o
## horizonte de agora: o chão ficou mais alto e tudo nele se espalha até o meio.
static func gy(f: float) -> float:
	return GROUND_H + (f - OLD_H) * (1.0 - GROUND_H) / (1.0 - OLD_H)
## Quanto o chão do jardim sobe/desce com a câmera (1 = como os outros cenários).
const GROUND_CAM_Y := 0.4

func ground_active() -> bool:
	return visible and level >= 0 and is_garden()


# ---------------------------------------------------------------- flores que levam tiro
# As cabeças das flores são desenhadas a cada quadro (num lote só de
# triângulos). Tiro nelas: a flor balança, dá um pulinho e solta pétalas
# voando; o mundo toca o som de pétala e a missão pode soltar prêmios.
const FLOWER_COLORS := [Color(0.95, 0.4, 0.55), Color(1.0, 0.85, 0.3), Color(0.75, 0.55, 1.0), Color(1.0, 1.0, 1.0)]
var _flower_layer = null
var _fl_anim := {}      ## índice -> {"t": hora do tiro, "dir": direção do tiro}
var _petals: Array = [] ## pétalas soltas voando (coordenadas da camada)
var _ft := PedroDraw.Tris.new()


func _flower_head(i: int, w: float, h: float) -> Array:
	var m: Array = _items.shrooms[i]
	var yf: float = m[4] if m.size() > 4 else 0.86 + 0.04 * m[3]
	var k := _head_persp(yf)
	var base: float = h * yf
	var rad: float = float(m[2]) * float(gstyle().get("head_k", 1.0)) * k
	var y: float = base - m[1] * float(gstyle().stem) * k
	if gstyle().get("grounded", false):   # verduras: assentadas no chão (a parte de baixo encosta nele)
		var bf: Array = HEAD_BOTTOM.get(str(gstyle().heads), [0.7, 0.7, 0.7, 0.7])
		y = base - float(bf[i % bf.size()]) * FLOWER_TEX / 2.0 * rad / FLOWER_TEX_R * 0.9
	# a parte de cima não passa do horizonte do chão (senão parece que flutua no céu)
	y = maxf(y, h * GROUND_H + rad * 0.35)
	return [Vector2(m[0] * w, y), rad, base]


## Quanto a flor i anda a mais/a menos que a camada das flores: cada uma acompanha
## a profundidade do chão onde está (a do fundo anda menos que a da frente).
func _head_shift(i: int) -> Vector2:
	if _flower_layer == null or not is_instance_valid(_flower_layer):
		return Vector2.ZERO
	var m: Array = _items.shrooms[i]
	var yf: float = m[4] if m.size() > 4 else 0.86 + 0.04 * m[3]
	var dd: float = _ground_depth_frac(yf) - float(_flower_layer.depth)
	return Vector2(-cam.x * dd, -cam.y * dd * GROUND_CAM_Y)


## Lá no fundo do chão menor, na frente maior (perspectiva das flores/verduras).
static func _head_persp(yf: float) -> float:
	return lerpf(0.55, 1.1, clampf((yf - GROUND_H - 0.03) / (0.97 - GROUND_H - 0.03), 0.0, 1.0))


var _petal_pool = null        ## GardenFX.Pool das pétalas
var _flowers_dirty := true
var _fl_cam := Vector2.INF   ## câmera do último desenho das flores


func _make_petal_pool() -> void:
	if _petal_pool == null and _flower_layer != null and is_instance_valid(_flower_layer):
		_petal_pool = GardenFX.Pool.new(_flower_layer, {"amount": 3, "lifetime": 1.0, "texture": GardenFX.tex("petal"),
			"spread": 55.0, "vel": Vector2(80, 170), "gravity": Vector2(0, 280), "spin": Vector2(-420, 420),
			"scale": Vector2(1.0, 1.6), "damping": 25.0, "local_coords": true}, 4, _fx_gpu())


func _fx_gpu() -> bool:
	return GardenFX.use_gpu(world != null and world.light_mode)


## Pólen no ar: um emissor contínuo (partículas do Godot) numa camada que anda
## com a câmera; enche a tela desde o começo (preprocess).
var _pollen: Node   ## partículas de pólen / vaga-lume (somem no modo econômico)

func _add_pollen(l: Node2D) -> void:
	var p := GardenFX.make({"amount": 24, "lifetime": 9.0, "one_shot": false, "texture": GardenFX.tex("dot"),
		"dir": Vector2.UP, "spread": 180.0, "vel": Vector2(4, 14), "gravity": Vector2(-7, -3),
		"scale": Vector2(0.22, 0.5), "box": Vector2(size.x * 0.55, size.y * 0.5 + 120.0), "preprocess": 9.0,
		"local_coords": true}, _fx_gpu())
	p.position = size / 2.0
	p.modulate = Color(1.0, 0.95, 0.7, 0.85)
	if gstyle().get("dust", false):   # debaixo da terra: poeirinha marrom caindo devagar
		p.modulate = Color(0.75, 0.6, 0.45, 0.6)
	elif gstyle().get("night", false):   # à noite o pólen vira vaga-lume: verde-amarelo e brilhante
		p.modulate = Color(1.3, 1.6, 0.45, 1.0)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = add
	l.add_child(p)
	_pollen = p


## Chuva: riscos de gota caindo rápido pela tela toda (um emissor só) e
## respingos no chão. Partículas do Godot: a placa de vídeo faz o trabalho.
func _add_rain(l: Node2D) -> void:
	var gpu := _fx_gpu()
	var rain := GardenFX.make({"amount": 160 if gpu else 70, "lifetime": 0.9, "one_shot": false, "texture": GardenFX.tex("streak"),
		"dir": Vector2(0.12, 1.0), "spread": 2.0, "vel": Vector2(820, 980), "gravity": Vector2.ZERO,
		"scale": Vector2(0.7, 1.2), "box": Vector2(size.x * 0.65, 20.0), "preprocess": 1.0, "local_coords": true}, gpu)
	rain.position = Vector2(size.x / 2.0, -size.y * 0.35)
	rain.modulate = Color(0.85, 0.92, 1.0, 0.55)
	l.add_child(rain)
	var splash := GardenFX.make({"amount": 40 if gpu else 16, "lifetime": 0.35, "one_shot": false, "texture": GardenFX.tex("dot"),
		"dir": Vector2.UP, "spread": 70.0, "vel": Vector2(30, 70), "gravity": Vector2(0, 260),
		"scale": Vector2(0.12, 0.25), "box": Vector2(size.x * 0.6, size.y * 0.22), "local_coords": true}, gpu)
	splash.position = Vector2(size.x / 2.0, size.y * 0.78)
	splash.modulate = Color(0.85, 0.95, 1.0, 0.7)
	l.add_child(splash)


# ---------------------------------------------------------------- brilho do sol nas fases de dia
# Flare de lente: raios girando devagar em volta do sol e uma fileira de
# círculos/anéis/hexágonos coloridos na linha do sol até o "centro da lente",
# que anda com a câmera (mexer o inseto mexe o flare). Tudo imagens prontas
# somadas à tela (ADD), ~10 quadradinhos: quase de graça.
var _flare: Node2D
const FLARE_GHOSTS := [   # [posição na linha (0 = sol, 1 = centro da lente), tamanho, imagem, cor]
	[0.42, 10.0, "flare_disc", Color(1.0, 0.9, 0.6, 0.30)],
	[0.52, 18.0, "flare_hex", Color(0.55, 0.9, 1.0, 0.24)],
	[0.62, 9.0, "flare_disc", Color(1.0, 0.8, 0.5, 0.32)],
	[0.72, 30.0, "flare_ring", Color(0.75, 1.0, 0.6, 0.22)],
	[0.84, 14.0, "flare_hex", Color(1.0, 0.6, 0.8, 0.26)],
	[0.96, 22.0, "flare_disc", Color(0.6, 0.75, 1.0, 0.18)],
	[1.08, 8.0, "flare_disc", Color(1.0, 1.0, 0.8, 0.34)],
	[1.2, 26.0, "flare_hex", Color(0.7, 1.0, 0.85, 0.2)],
	[1.34, 44.0, "flare_ring", Color(1.0, 0.7, 0.45, 0.18)],
]
const FLARE_SWING := 2.4   ## quanto a linha de reflexos gira quando a câmera anda
var _flare_boost := 0.0
var _rain_jit := 1.0     ## dia de chuva: brilho tremendo (gotas na frente do sol)
var _rain_jit_t := -1.0
const RAIN_GLINTS := 9
var _sun_open := false   ## dia de chuva: o sol está aparecendo entre as nuvens?
var _sun_left := 2.0     ## segundos até abrir/fechar
var _sun_peek := 0.0     ## 0..1 quanto aparece (suave)    ## sobe quando a câmera se mexe, apaga devagar quando para


func _day_theme() -> bool:
	return current_theme() in ["pantano", "horta", "lago", "arvore", "ninho", "colmeia", "chuva", "cozinha", "outono", "teia", "piquenique", "geada", "flor_gigante"]


func _add_flare() -> void:
	_flare = Node2D.new()
	_flare.name = "BrilhoDoSol"
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flare.material = add
	_flare.draw.connect(_draw_flare)
	add_child(_flare)


func _draw_flare() -> void:
	var gs := gstyle()
	var sun := size * Vector2(gs.sun[0])
	# o centro da "lente" anda bem mais que a câmera: a linha de reflexos
	# gira em volta do sol quando o inseto vai de um lado para o outro
	var lens := size / 2.0 - cam * FLARE_SWING
	var axis := lens - sun
	var dt := get_process_delta_time()
	var spd := clampf(cam_vel.length() / 260.0, 0.0, 1.0)
	_flare_boost = maxf(spd, _flare_boost - dt * 0.6)
	# atrás da árvore o sol passa só um pouco pelas folhas
	_flare_cover = move_toward(_flare_cover, _tree_cover(sun), dt * 3.0)
	var through := 1.0 - 0.7 * _flare_cover
	# sol entrando atrás do morro / do chão: os raios não atravessam a grama.
	# Com até metade do sol à mostra fica forte; depois vai sumindo
	_flare_ground = move_toward(_flare_ground, 1.0 - smoothstep(0.45, 0.85, _ground_hide(sun)), dt * 3.0)
	through *= _flare_ground
	var a := 1.0
	if world and world.get("light_mode"):
		a = 0.7
	a *= through
	var rainy := current_theme() == "chuva"
	if rainy:
		# dia de chuva: o sol só aparece de vez em quando entre as nuvens, mais
		# fraco, e tremendo (gotas passando na frente)
		# aberto 5-9 s, fechado 3-6 s (sem buracos longos); o relâmpago fecha
		# e o sol volta 2-3 s depois
		var m = world.mission if world else null
		var flashing: bool = m != null and float(m.hazard.get("flash", 0.0)) > 0.0
		_sun_left -= dt
		if flashing and _sun_open:
			_sun_open = false
			_sun_left = randf_range(2.0, 3.0)
		elif _sun_left <= 0.0:
			_sun_open = not _sun_open
			_sun_left = randf_range(5.0, 9.0) if _sun_open else randf_range(3.0, 6.0)
		_sun_peek = move_toward(_sun_peek, 1.0 if _sun_open and not flashing else 0.0, dt * (0.6 if _sun_open else 1.2))
		var peek := smoothstep(0.0, 1.0, _sun_peek)
		if time - _rain_jit_t > 0.06:   # tremidinha da chuva: muda ~16x por segundo
			_rain_jit_t = time
			_rain_jit = randf_range(0.6, 1.0)
		a *= 0.8 * peek * _rain_jit
		if a < 0.01:
			return
	# raios em volta do sol (duas camadas girando para lados opostos)
	var rays := GardenFX.tex("rays")
	for k in 2:
		var rot := time * (0.05 if k == 0 else -0.035) + k * 0.4
		var sz := (260.0 if k == 0 else 190.0)
		_flare.draw_set_transform(sun, rot, Vector2.ONE)
		_flare.draw_texture_rect(rays, Rect2(-sz, -sz, sz * 2.0, sz * 2.0), false, Color(1.0, 0.95, 0.75, (0.22 if k == 0 else 0.16) * a))
	_flare.draw_set_transform(Vector2.ZERO)
	_flare.draw_texture_rect(GardenFX.tex("flare_disc"), Rect2(sun - Vector2(110, 110), Vector2(220, 220)), false, Color(1.0, 0.95, 0.7, 0.25 * a))
	# os "fantasmas" da lente, na linha do sol até o outro lado do centro
	var pulse := (0.85 + 0.15 * sin(time * 0.7)) * (0.55 + 0.65 * _flare_boost)
	for g in FLARE_GHOSTS:
		var p: Vector2 = sun + axis * float(g[0])
		var r: float = g[1]
		var col: Color = g[3]
		col.a *= a * pulse
		_flare.draw_texture_rect(GardenFX.tex(g[2]), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, col)
	if rainy:   # gotas brilhando na frente do sol (riscos caindo inclinados, como a chuva)
		var st := GardenFX.tex("streak")
		var slant := Vector2(0.12, 1.0).angle() - PI / 2.0
		for i in RAIN_GLINTS:
			var ph := fmod(time * 1.7 + i * 0.37, 1.0)   # cada gota atravessa o brilho e volta lá em cima
			var off := Vector2((fmod(i * 53.0, 220.0) - 110.0) + ph * 26.0, ph * 220.0 - 110.0)
			var fade := sin(ph * PI)
			_flare.draw_set_transform(sun + off, slant, Vector2.ONE)
			_flare.draw_texture_rect(st, Rect2(-1.5, -18, 3, 36), false, Color(1.0, 0.97, 0.85, 0.7 * fade * a))
		_flare.draw_set_transform(Vector2.ZERO)


## O jogador trocou GPU/CPU: refaz os emissores do cenário.
func fx_reset() -> void:
	if _petal_pool:
		_petal_pool.free_all()
	_petal_pool = null
	if level >= 0:
		_build_layers()
var _flowers_settle := 2
var _last_petal_t := -1.0
const FLOWER_TEX := 96          ## tamanho da imagem pronta de cada cabeça de flor
const FLOWER_TEX_R := 96 * 0.3  ## o "r" da flor dentro da imagem
const MAX_PETALS := 24
static var _flower_tex: Array = []   ## uma imagem por cor
static var _petal_tex: Texture2D


## Imagem pronta de uma cabeça de flor (pétalas, miolo, brilho), feita pixel a
## pixel uma vez só (sem placa de vídeo, sem desenhar polígonos a cada quadro).
static func _make_flower_tex(col: Color) -> ImageTexture:
	var S := FLOWER_TEX
	var r := FLOWER_TEX_R
	var c := Vector2(S, S) / 2.0
	var circles: Array = [[c, r * 1.5, Color(col, 0.18)]]
	for k in 7:
		circles.append([c + Vector2.from_angle(TAU * k / 7.0) * r * 0.78, r * 0.52, col.darkened(0.25)])
	for k in 7:
		circles.append([c + Vector2.from_angle(TAU * k / 7.0) * r * 0.72, r * 0.44, col])
	circles.append([c, r * 0.45, Color(1.0, 0.7, 0.15)])
	circles.append([c + Vector2(-r * 0.12, -r * 0.12), r * 0.15, Color(1, 1, 1, 0.4)])
	return _paint_circles(circles)


## O que nasce no chão de cada cenário (além das flores): verduras da horta...
## Cada uma é uma lista de círculos pintados pixel a pixel uma vez (imagem pronta).
const HEAD_COLORS := {
	"flor": [Color(0.95, 0.4, 0.55), Color(1.0, 0.85, 0.3), Color(0.75, 0.55, 1.0), Color(1.0, 1.0, 1.0)],
	"horta": [Color(0.5, 0.8, 0.35), Color(0.95, 0.25, 0.2), Color(1.0, 0.6, 0.15), Color(0.45, 0.75, 0.3)],
	"lago": [Color(1.0, 0.6, 0.75), Color(0.55, 0.38, 0.2), Color(1.0, 0.85, 0.25), Color(1.0, 1.0, 1.0)],
	"arvore": [Color(0.95, 0.25, 0.2), Color(0.7, 0.5, 0.3), Color(0.6, 0.4, 0.2), Color(1.0, 0.55, 0.15)],
	"ninho": [Color(0.75, 0.88, 1.0), Color(0.9, 0.15, 0.3), Color(1.0, 1.0, 1.0), Color(0.55, 0.38, 0.2)],
	"noite": [Color(0.45, 0.75, 1.0), Color(0.4, 1.0, 0.85), Color(0.95, 0.95, 1.0), Color(1.0, 0.75, 0.35)],
	"chuva": [Color(0.75, 0.55, 0.35), Color(0.55, 0.6, 1.0), Color(0.35, 0.65, 0.3), Color(1.0, 0.85, 0.2)],
	"colmeia": [Color(1.0, 0.82, 0.15), Color(0.7, 0.55, 0.95), Color(1.0, 0.55, 0.2), Color(1.0, 0.75, 0.2)],
	"formigueiro": [Color(0.97, 0.94, 0.85), Color(0.4, 0.62, 0.25), Color(0.75, 0.55, 0.3), Color(0.95, 0.9, 0.75)],
	"tunel": [Color(0.5, 1.0, 0.85), Color(0.55, 0.5, 0.45), Color(0.6, 0.45, 0.3), Color(0.7, 0.85, 1.0)],
	"cozinha": [Color(0.95, 0.85, 0.55), Color(1.0, 0.85, 0.3), Color(0.55, 0.3, 0.5), Color(1.0, 1.0, 1.0)],
	"lago_noite": [Color(1.0, 0.7, 0.85), Color(1.0, 1.0, 0.95), Color(0.35, 0.65, 0.35), Color(0.55, 0.4, 0.25)],
	"outono": [Color(0.9, 0.45, 0.12), Color(0.6, 0.4, 0.2), Color(0.95, 0.6, 0.15), Color(0.85, 0.25, 0.15)],
	"teia": [Color(0.35, 0.65, 0.35), Color(0.95, 0.9, 0.85), Color(0.85, 0.95, 1.0), Color(0.75, 0.3, 0.55)],
	"piquenique": [Color(0.92, 0.15, 0.2), Color(0.98, 0.85, 0.6), Color(0.95, 0.55, 0.75), Color(0.85, 0.15, 0.15)],
	"geada": [Color(0.85, 0.95, 1.0), Color(0.85, 0.15, 0.2), Color(0.55, 0.4, 0.28), Color(0.95, 0.75, 0.85)],
	"flor_gigante": [Color(1.0, 0.88, 0.25), Color(0.75, 0.9, 1.0), Color(1.0, 0.7, 0.2), Color(0.4, 0.75, 0.35)],
	"invasao": [Color(0.4, 1.0, 0.35), Color(0.45, 0.32, 0.38), Color(0.95, 0.5, 0.2), Color(0.5, 0.45, 0.4)],
	"planeta": [Color(0.4, 1.0, 0.85), Color(1.0, 0.45, 0.9), Color(0.65, 0.55, 1.0), Color(0.95, 0.9, 0.4)],
	"toca_cerebro": [Color(0.7, 0.85, 0.4), Color(0.85, 0.5, 1.0), Color(0.95, 0.55, 0.65), Color(0.45, 1.0, 0.6)],
}


static func _make_head_tex(kind: String, i: int) -> ImageTexture:
	if kind == "flor":
		return _make_flower_tex(HEAD_COLORS.flor[i])
	var S := FLOWER_TEX
	var r := FLOWER_TEX_R
	var c := Vector2(S, S) / 2.0
	var cs: Array = []
	if kind in ["cozinha", "lago_noite", "outono", "teia", "piquenique", "geada", "flor_gigante", "invasao", "planeta", "toca_cerebro"]:
		_head3(kind, i, c, r, cs)
		return _paint_circles(cs)
	if kind == "formigueiro":
		var gc4: Color = HEAD_COLORS.formigueiro[i]
		match i:
			0:   # montinho de ovos
				for p in [Vector2(-0.4, 0.2), Vector2(0.0, 0.25), Vector2(0.4, 0.2), Vector2(-0.2, -0.15), Vector2(0.2, -0.15), Vector2(0, -0.5)]:
					cs.append([c + p * r, r * 0.3, gc4.darkened(0.08)])
					cs.append([c + p * r + Vector2(-r * 0.08, -r * 0.08), r * 0.1, Color(1, 1, 1, 0.6)])
			1:   # pedaço de folha cortada pelas formigas
				for k in 6:
					var f := float(k) / 5.0
					cs.append([c + Vector2(lerpf(-r * 0.7, r * 0.7, f), sin(f * PI) * -r * 0.2), r * (0.2 + 0.3 * sin(f * PI)), gc4.lerp(gc4.darkened(0.2), f)])
			2:   # sementes guardadas
				for k in 5:
					cs.append([c + Vector2((k - 2) * r * 0.32, r * 0.2 - absf(k - 2) * r * 0.1), r * 0.25, gc4.lerp(gc4.darkened(0.25), k % 2)])
			_:   # jardim de fungo das formigas (bolinhas brancas)
				for k in 9:
					cs.append([c + Vector2(sin(k * 2.4) * r * 0.55, cos(k * 1.9) * r * 0.35), r * 0.24, gc4.lerp(Color(0.85, 0.82, 0.7), k % 2)])
		return _paint_circles(cs)
	if kind == "tunel":
		var gc5: Color = HEAD_COLORS.tunel[i]
		match i:
			0, 3:   # cogumelinhos que brilham (verde-água / azul)
				for k in 4:
					cs.append([c, r * (1.2 - k * 0.12), Color(gc5, 0.07)])
				for q in 3:
					var mc := c + Vector2((q - 1) * r * 0.45, -absf(q - 1) * -r * 0.1)
					for k in 3:
						cs.append([mc + Vector2(0, r * 0.4 - k * r * 0.15), r * 0.1, Color(0.85, 0.9, 0.85)])
					cs.append([mc + Vector2(0, -r * 0.05), r * 0.25, gc5])
			1:   # pedras
				cs.append([c + Vector2(-r * 0.25, r * 0.2), r * 0.45, gc5])
				cs.append([c + Vector2(r * 0.3, r * 0.3), r * 0.35, gc5.darkened(0.15)])
				cs.append([c + Vector2(-r * 0.35, 0), r * 0.12, Color(1, 1, 1, 0.25)])
			_:   # raiz saindo do chão
				for k in 7:
					var f := float(k) / 6.0
					cs.append([c + Vector2(sin(f * 4.0) * r * 0.3, r * 0.7 - f * r * 1.3), r * (0.22 - f * 0.1), gc5])
		return _paint_circles(cs)
	if kind == "colmeia":
		var gc3: Color = HEAD_COLORS.colmeia[i]
		match i:
			0:   # girassol
				for k in 12:
					cs.append([c + Vector2.from_angle(TAU * k / 12.0) * r * 0.62, r * 0.28, gc3])
				cs.append([c, r * 0.45, Color(0.45, 0.28, 0.1)])
				cs.append([c + Vector2(-r * 0.12, -r * 0.12), r * 0.15, Color(0.6, 0.4, 0.15)])
			1:   # lavanda (espiga de bolinhas roxas)
				for k in 7:
					cs.append([c + Vector2(sin(k * 1.7) * r * 0.12, r * 0.6 - k * r * 0.2), r * (0.24 - k * 0.015), gc3.lerp(gc3.lightened(0.2), k % 2)])
			2:   # flor laranja aberta
				for k in 5:
					cs.append([c + Vector2.from_angle(TAU * k / 5.0 - PI / 2.0) * r * 0.48, r * 0.38, gc3])
				cs.append([c, r * 0.25, Color(1.0, 0.95, 0.5)])
			_:   # pedacinho de favo pingando mel
				for k in 7:
					var hp := c + (Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * (k - 1) / 6.0) * r * 0.55)
					cs.append([hp, r * 0.3, Color(0.85, 0.6, 0.15)])
					cs.append([hp, r * 0.2, gc3])
				cs.append([c + Vector2(r * 0.2, r * 0.85), r * 0.12, Color(1.0, 0.75, 0.2)])
		return _paint_circles(cs)
	if kind == "chuva":
		var gc2: Color = HEAD_COLORS.chuva[i]
		match i:
			0:   # cogumelo marrom molhado
				for k in 4:
					cs.append([c + Vector2(0, r * 0.75 - k * r * 0.22), r * 0.25, Color(0.92, 0.88, 0.78)])
				cs.append([c + Vector2(0, -r * 0.05), r * 0.78, gc2.darkened(0.25)])
				for x in [-0.45, 0.0, 0.45]:
					cs.append([c + Vector2(r * x, -r * 0.2 + absf(x) * r * 0.3), r * 0.5, gc2])
			1:   # flor azul fechadinha (botão) com folhas
				for k in 2:
					cs.append([c + Vector2((k * 2 - 1) * r * 0.4, r * 0.4), r * 0.32, Color(0.3, 0.6, 0.3)])
				cs.append([c + Vector2(0, -r * 0.05), r * 0.5, gc2.darkened(0.15)])
				cs.append([c + Vector2(-r * 0.15, -r * 0.15), r * 0.32, gc2])
			2:   # folha larga (de guarda-chuva) inclinada
				for k in 7:
					var f := float(k) / 6.0
					cs.append([c + Vector2(lerpf(-r * 0.9, r * 0.9, f), -r * 0.1 + sin(f * PI) * -r * 0.25), r * (0.2 + 0.4 * sin(f * PI)), gc2.lerp(gc2.darkened(0.25), f)])
			_:   # dente-de-leão amarelo
				for k in 10:
					cs.append([c + Vector2.from_angle(TAU * k / 10.0) * r * 0.55, r * 0.28, gc2])
				cs.append([c, r * 0.35, gc2.darkened(0.2)])
		# gotas d'água brilhando em cima
		for p in [Vector2(-0.35, -0.55), Vector2(0.4, -0.35), Vector2(0.05, -0.75)]:
			cs.append([c + p * r, r * 0.1, Color(0.85, 0.95, 1.0, 0.9)])
			cs.append([c + p * r + Vector2(-r * 0.03, -r * 0.03), r * 0.04, Color(1, 1, 1)])
		return _paint_circles(cs)
	if kind == "noite":
		# coisas que brilham no escuro: um halo bem fraquinho em volta
		var gc: Color = HEAD_COLORS.noite[i]
		for k in 4:
			cs.append([c, r * (1.25 - k * 0.12), Color(gc, 0.07)])
		match i:
			1:   # cogumelo que brilha
				for k in 4:
					cs.append([c + Vector2(0, r * 0.75 - k * r * 0.22), r * 0.24, Color(0.75, 0.9, 0.85)])
				cs.append([c + Vector2(0, -r * 0.05), r * 0.72, gc.darkened(0.25)])
				for x in [-0.42, 0.0, 0.42]:
					cs.append([c + Vector2(r * x, -r * 0.2 + absf(x) * r * 0.3), r * 0.46, gc])
				for p in [Vector2(-0.3, -0.35), Vector2(0.25, -0.45), Vector2(0.05, -0.1)]:
					cs.append([c + p * r, r * 0.1, Color(1, 1, 1, 0.8)])
			3:   # flor-lanterna (laranja, fechadinha)
				for k in 3:
					cs.append([c + Vector2((k - 1) * r * 0.3, r * 0.05), r * 0.45, gc.darkened(0.15)])
				cs.append([c + Vector2(0, -r * 0.1), r * 0.42, gc])
				cs.append([c + Vector2(0, -r * 0.1), r * 0.22, Color(1.0, 0.95, 0.6)])
				cs.append([c + Vector2(0, -r * 0.6), r * 0.12, Color(0.3, 0.5, 0.3)])
			_:   # flores abertas (azul, branca) com miolo aceso
				for k in 6:
					cs.append([c + Vector2.from_angle(TAU * k / 6.0) * r * 0.62, r * 0.4, gc.darkened(0.1)])
				for k in 6:
					cs.append([c + Vector2.from_angle(TAU * k / 6.0 + 0.5) * r * 0.45, r * 0.3, gc])
				cs.append([c, r * 0.3, Color(1.0, 1.0, 0.75)])
		return _paint_circles(cs)
	if kind == "ninho":
		match i:
			0:   # ninho com ovinhos azuis
				for k in 9:
					cs.append([c + Vector2((k - 4) * r * 0.22, r * 0.35 + absf(k - 4) * -r * 0.05), r * 0.35, Color(0.55, 0.4, 0.22).lerp(Color(0.4, 0.28, 0.14), k % 2)])
				for x in [-0.35, 0.0, 0.35]:
					cs.append([c + Vector2(r * x, -r * 0.05 - (0.1 if x == 0.0 else 0.0) * r), r * 0.28, Color(0.7, 0.85, 1.0)])
					cs.append([c + Vector2(r * x - r * 0.08, -r * 0.15), r * 0.08, Color(1, 1, 1, 0.6)])
				for k in 7:
					cs.append([c + Vector2((k - 3) * r * 0.27, r * 0.25), r * 0.22, Color(0.62, 0.46, 0.26)])
			1:   # cacho de frutinhas vermelhas
				for k in 3:
					cs.append([c + Vector2((k - 1) * r * 0.5, -r * 0.45), r * 0.32, Color(0.3, 0.6, 0.25)])
				for p in [Vector2(-0.3, 0.05), Vector2(0.3, 0.05), Vector2(0, 0.35), Vector2(-0.15, 0.62), Vector2(0.2, 0.6)]:
					cs.append([c + p * r, r * 0.27, Color(0.85, 0.12, 0.25)])
					cs.append([c + p * r + Vector2(-r * 0.08, -r * 0.08), r * 0.07, Color(1, 1, 1, 0.6)])
			2:   # florzinha branca da copa
				for k in 5:
					cs.append([c + Vector2.from_angle(TAU * k / 5.0) * r * 0.42, r * 0.33, Color(1, 1, 1)])
				cs.append([c, r * 0.22, Color(1.0, 0.8, 0.3)])
			_:   # pinha
				for k in 5:
					for j in 3:
						cs.append([c + Vector2((j - 1) * r * (0.32 - k * 0.04), -r * 0.6 + k * r * 0.3), r * (0.22 - k * 0.015), Color(0.55, 0.36, 0.18).lerp(Color(0.4, 0.25, 0.12), (j + k) % 2)])
		return _paint_circles(cs)
	if kind == "arvore":
		match i:
			0, 1:   # cogumelo (vermelho de bolinhas / marrom)
				var cap: Color = Color(0.9, 0.2, 0.15) if i == 0 else Color(0.65, 0.45, 0.28)
				for k in 4:
					cs.append([c + Vector2(0, r * 0.75 - k * r * 0.22), r * 0.26, Color(0.95, 0.9, 0.78)])
				cs.append([c + Vector2(0, -r * 0.05), r * 0.78, cap.darkened(0.2)])
				for x in [-0.45, 0.0, 0.45]:
					cs.append([c + Vector2(r * x, -r * 0.2 + absf(x) * r * 0.3), r * 0.5, cap])
				if i == 0:
					for p in [Vector2(-0.35, -0.35), Vector2(0.25, -0.5), Vector2(0.05, -0.1), Vector2(0.5, -0.15)]:
						cs.append([c + p * r, r * 0.12, Color(1, 1, 1)])
				else:
					cs.append([c + Vector2(-r * 0.3, -r * 0.4), r * 0.15, Color(1, 1, 1, 0.3)])
			2:   # bolota
				cs.append([c + Vector2(0, r * 0.25), r * 0.55, Color(0.6, 0.38, 0.18)])
				cs.append([c + Vector2(-r * 0.15, r * 0.15), r * 0.15, Color(1, 1, 1, 0.3)])
				for k in 5:
					cs.append([c + Vector2((k - 2) * r * 0.2, -r * 0.25), r * 0.3, Color(0.45, 0.32, 0.16)])
				cs.append([c + Vector2(0, -r * 0.6), r * 0.1, Color(0.35, 0.22, 0.1)])
			_:   # folha seca no chão
				for k in 7:
					var f := float(k) / 6.0
					cs.append([c + Vector2(lerpf(-r * 0.8, r * 0.8, f), sin(f * PI) * -r * 0.1), r * (0.15 + 0.32 * sin(f * PI)), Color(0.95, 0.5, 0.12).lerp(Color(0.8, 0.3, 0.1), f)])
				for k in 5:
					cs.append([c + Vector2(lerpf(-r * 0.7, r * 0.7, k / 4.0), 0), r * 0.05, Color(0.55, 0.25, 0.08)])
		return _paint_circles(cs)
	if kind == "lago":
		match i:
			0, 3:   # nenúfar (rosa / branco) sobre a folha redonda
				var pc: Color = HEAD_COLORS.lago[i]
				cs.append([c + Vector2(0, r * 0.45), r * 1.05, Color(0.22, 0.5, 0.25)])
				cs.append([c + Vector2(0, r * 0.4), r * 0.95, Color(0.32, 0.62, 0.3)])
				for k in 6:
					cs.append([c + Vector2(0, -r * 0.05) + Vector2.from_angle(TAU * k / 6.0 - PI / 2.0) * r * 0.42, r * 0.33, pc.darkened(0.15)])
				for k in 6:
					cs.append([c + Vector2(0, -r * 0.1) + Vector2.from_angle(TAU * k / 6.0 - PI / 2.0 + 0.5) * r * 0.32, r * 0.28, pc])
				cs.append([c + Vector2(0, -r * 0.08), r * 0.22, Color(1.0, 0.8, 0.2)])
			1:   # taboa: espiga marrom comprida e folhas
				for k in 3:
					cs.append([c + Vector2((k - 1) * r * 0.45, r * 0.4), r * 0.3, Color(0.3, 0.6, 0.25)])
				for k in 6:
					cs.append([c + Vector2(0, -r * 0.7 + k * r * 0.22), r * 0.28, Color(0.5, 0.33, 0.16)])
				cs.append([c + Vector2(-r * 0.08, -r * 0.5), r * 0.1, Color(1, 1, 1, 0.25)])
				cs.append([c + Vector2(0, -r * 1.0), r * 0.08, Color(0.4, 0.3, 0.15)])
			_:   # íris amarela
				for k in 3:
					cs.append([c + Vector2.from_angle(TAU * k / 3.0 - PI / 2.0) * r * 0.45, r * 0.42, Color(0.95, 0.75, 0.15)])
				for k in 3:
					cs.append([c + Vector2.from_angle(TAU * k / 3.0 + PI / 6.0) * r * 0.4, r * 0.32, Color(1.0, 0.9, 0.35)])
				cs.append([c, r * 0.2, Color(0.6, 0.35, 0.6)])
		return _paint_circles(cs)
	match i:
		0:   # repolho: folhas por fora, cabeça clarinha no meio
			cs.append([c + Vector2(0, r * 0.15), r * 1.25, Color(0.2, 0.45, 0.18)])
			for k in 7:
				cs.append([c + Vector2.from_angle(TAU * k / 7.0 + 0.3) * r * 0.75 + Vector2(0, r * 0.1), r * 0.55, Color(0.36, 0.62, 0.28)])
			cs.append([c, r * 0.72, Color(0.62, 0.84, 0.45)])
			cs.append([c + Vector2(r * 0.15, r * 0.1), r * 0.45, Color(0.72, 0.9, 0.55)])
			cs.append([c + Vector2(-r * 0.25, -r * 0.25), r * 0.18, Color(1, 1, 1, 0.35)])
		1:   # tomate no pé
			cs.append([c + Vector2(0, r * 0.15), r * 0.9, Color(0.7, 0.1, 0.08)])
			cs.append([c + Vector2(-r * 0.06, r * 0.08), r * 0.82, Color(0.93, 0.22, 0.16)])
			cs.append([c + Vector2(-r * 0.35, -r * 0.15), r * 0.22, Color(1, 1, 1, 0.45)])
			for k in 5:
				cs.append([c + Vector2(0, -r * 0.62) + Vector2.from_angle(TAU * k / 5.0) * r * 0.25, r * 0.17, Color(0.2, 0.5, 0.15)])
			cs.append([c + Vector2(0, -r * 0.62), r * 0.13, Color(0.28, 0.58, 0.2)])
		2:   # abóbora: gomos laranja, cabinho e uma folha
			cs.append([c + Vector2(r * 0.95, -r * 0.35), r * 0.45, Color(0.25, 0.55, 0.2)])
			for x in [-0.55, 0.55, -0.25, 0.25]:
				cs.append([c + Vector2(r * x, r * 0.2), r * 0.62, Color(0.85, 0.45, 0.08)])
			cs.append([c + Vector2(0, r * 0.2), r * 0.62, Color(1.0, 0.58, 0.14)])
			cs.append([c + Vector2(-r * 0.2, 0), r * 0.18, Color(1, 1, 1, 0.3)])
			cs.append([c + Vector2(0, -r * 0.5), r * 0.16, Color(0.45, 0.3, 0.12)])
		_:   # cenoura saindo da terra: rama verde em leque e o topo laranja
			for k in 5:
				var a := -PI / 2.0 + (k - 2) * 0.42
				cs.append([c + Vector2(0, r * 0.25) + Vector2.from_angle(a) * r * 0.85, r * 0.3, Color(0.3, 0.62, 0.22)])
				cs.append([c + Vector2(0, r * 0.25) + Vector2.from_angle(a) * r * 0.5, r * 0.22, Color(0.24, 0.52, 0.18)])
			cs.append([c + Vector2(0, r * 0.55), r * 0.45, Color(0.95, 0.5, 0.12)])
			cs.append([c + Vector2(-r * 0.12, r * 0.45), r * 0.13, Color(1, 1, 1, 0.3)])
	return _paint_circles(cs)


## Cabeças do Grupo 3 (tudo feito de bolinhas, vira imagem pronta).
static func _head3(kind: String, i: int, c: Vector2, r: float, cs: Array) -> void:
	var gc: Color = HEAD_COLORS[kind][i]
	match kind:
		"cozinha":
			match i:
				0:   # pedaço de pão
					cs.append([c + Vector2(0, r * 0.1), r * 0.7, Color(0.75, 0.5, 0.25)])
					cs.append([c + Vector2(-r * 0.05, 0), r * 0.55, gc])
					for p in [Vector2(-0.2, -0.1), Vector2(0.2, 0.1), Vector2(0.0, 0.25)]:
						cs.append([c + p * r, r * 0.08, gc.darkened(0.15)])
				1:   # queijo com furinhos
					cs.append([c, r * 0.65, gc])
					cs.append([c + Vector2(r * 0.3, r * 0.2), r * 0.45, gc.lightened(0.1)])
					for p in [Vector2(-0.25, -0.2), Vector2(0.15, -0.3), Vector2(0.3, 0.3)]:
						cs.append([c + p * r, r * 0.12, gc.darkened(0.25)])
				2:   # uvas
					for p in [Vector2(0, -0.45), Vector2(-0.25, -0.15), Vector2(0.25, -0.15), Vector2(-0.12, 0.15), Vector2(0.12, 0.15), Vector2(0, 0.42)]:
						cs.append([c + p * r, r * 0.26, gc])
						cs.append([c + p * r + Vector2(-r * 0.08, -r * 0.08), r * 0.08, Color(1, 1, 1, 0.45)])
				_:   # cubinhos de açúcar
					for p in [Vector2(-0.3, 0.2), Vector2(0.3, 0.25), Vector2(0, -0.2)]:
						for k in 4:
							cs.append([c + p * r + Vector2((k % 2 - 0.5) * r * 0.22, (k / 2 - 0.5) * r * 0.22), r * 0.16, gc.darkened(0.05 * k)])
		"lago_noite":
			for k in 4:   # todas brilham um pouquinho
				cs.append([c, r * (1.2 - k * 0.12), Color(gc, 0.07)])
			match i:
				0, 1:   # flor de lótus aberta
					for k in 7:
						cs.append([c + Vector2.from_angle(PI + k * PI / 6.0) * r * 0.45, r * 0.3, gc])
					cs.append([c + Vector2(0, r * 0.1), r * 0.28, Color(1.0, 0.9, 0.5)])
				2:   # nenúfar (folha redonda)
					cs.append([c + Vector2(0, r * 0.2), r * 0.7, gc])
					cs.append([c + Vector2(r * 0.25, r * 0.05), r * 0.25, gc.darkened(0.25)])
				_:   # taboa
					for k in 6:
						cs.append([c + Vector2(0, r * 0.7 - k * r * 0.28), r * 0.2, gc])
		"outono":
			match i:
				0, 3:   # montinho de folhas secas
					for k in 8:
						cs.append([c + Vector2(sin(k * 2.3) * r * 0.5, r * 0.2 - k * r * 0.05 + cos(k * 1.7) * r * 0.15), r * 0.3, gc.lerp(Color(0.95, 0.7, 0.2), fmod(k * 0.37, 1.0))])
				1:   # bolotas (com chapeuzinho)
					for x in [-0.35, 0.35]:
						cs.append([c + Vector2(r * x, r * 0.15), r * 0.3, gc])
						cs.append([c + Vector2(r * x, -r * 0.12), r * 0.3, gc.darkened(0.35)])
				_:   # aboborinha
					for x in [-0.3, 0.0, 0.3]:
						cs.append([c + Vector2(r * x, r * 0.1), r * 0.42, gc.darkened(absf(x) * 0.3)])
					cs.append([c + Vector2(0, -r * 0.4), r * 0.12, Color(0.4, 0.5, 0.2)])
		"teia":
			match i:
				0:   # trevo
					for a in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
						cs.append([c + Vector2.from_angle(a - PI / 2.0) * r * 0.35, r * 0.35, gc])
				1:   # cogumelo branco molhado
					for k in 3:
						cs.append([c + Vector2(0, r * 0.6 - k * r * 0.2), r * 0.18, Color(0.95, 0.92, 0.85)])
					cs.append([c + Vector2(0, -r * 0.1), r * 0.55, gc.darkened(0.08)])
					cs.append([c + Vector2(-r * 0.15, -r * 0.25), r * 0.2, Color(1, 1, 1, 0.6)])
				2:   # gota de orvalho grande
					cs.append([c, r * 0.5, Color(gc, 0.6)])
					cs.append([c + Vector2(-r * 0.15, -r * 0.15), r * 0.15, Color(1, 1, 1, 0.9)])
				_:   # amorinhas
					for p in [Vector2(-0.3, 0), Vector2(0.3, 0.1), Vector2(0, -0.3)]:
						cs.append([c + p * r, r * 0.25, gc])
						cs.append([c + p * r + Vector2(-r * 0.07, -r * 0.07), r * 0.07, Color(1, 1, 1, 0.5)])
		"piquenique":
			match i:
				0:   # morango
					cs.append([c + Vector2(0, r * 0.1), r * 0.55, gc])
					cs.append([c + Vector2(0, r * 0.45), r * 0.3, gc])
					for p in [Vector2(-0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.35), Vector2(-0.1, 0.25)]:
						cs.append([c + p * r, r * 0.05, Color(1.0, 0.9, 0.4)])
					for a in [-0.6, 0.0, 0.6]:
						cs.append([c + Vector2(r * a * 0.5, -r * 0.45), r * 0.18, Color(0.3, 0.65, 0.25)])
				1:   # sanduíche (pão, alface, queijo)
					cs.append([c + Vector2(0, r * 0.15), r * 0.6, gc])
					cs.append([c + Vector2(r * 0.05, 0), r * 0.55, Color(0.4, 0.75, 0.3)])
					cs.append([c + Vector2(0, -r * 0.1), r * 0.52, Color(1.0, 0.85, 0.3)])
					cs.append([c + Vector2(0, -r * 0.2), r * 0.5, gc.lightened(0.1)])
				2:   # bolinho com cobertura e cereja
					cs.append([c + Vector2(0, r * 0.3), r * 0.45, Color(0.8, 0.55, 0.3)])
					cs.append([c + Vector2(0, -r * 0.05), r * 0.5, gc])
					cs.append([c + Vector2(0, -r * 0.5), r * 0.16, Color(0.9, 0.1, 0.15)])
				_:   # maçã
					cs.append([c + Vector2(-r * 0.15, r * 0.1), r * 0.45, gc])
					cs.append([c + Vector2(r * 0.15, r * 0.1), r * 0.45, gc])
					cs.append([c + Vector2(-r * 0.2, -r * 0.1), r * 0.15, Color(1, 1, 1, 0.4)])
					cs.append([c + Vector2(r * 0.1, -r * 0.45), r * 0.12, Color(0.35, 0.6, 0.25)])

		"geada":
			match i:
				0:   # cristal de gelo (estrelinha de 6 pontas)
					for k in 6:
						var a := TAU * k / 6.0
						for q in 3:
							cs.append([c + Vector2.from_angle(a) * r * (0.15 + q * 0.2), r * (0.16 - q * 0.03), gc])
					cs.append([c, r * 0.18, Color(1, 1, 1)])
				1:   # frutinhas vermelhas com geada
					for p in [Vector2(-0.3, 0.1), Vector2(0.25, 0.15), Vector2(0, -0.25)]:
						cs.append([c + p * r, r * 0.27, gc])
						cs.append([c + p * r + Vector2(-r * 0.08, -r * 0.08), r * 0.1, Color(0.95, 0.97, 1.0, 0.9)])
					cs.append([c + Vector2(0, -r * 0.55), r * 0.12, Color(0.3, 0.45, 0.25)])
				2:   # pinha com neve em cima
					for k in 5:
						cs.append([c + Vector2(0, r * 0.5 - k * r * 0.22), r * (0.38 - absf(k - 2) * 0.06), gc.darkened(0.05 * (k % 2))])
					for k in 3:
						cs.append([c + Vector2((k - 1) * r * 0.18, -r * 0.45), r * 0.18, Color(0.97, 0.98, 1.0)])
				_:   # florzinha congelada
					for k in 5:
						cs.append([c + Vector2.from_angle(TAU * k / 5.0 - PI / 2.0) * r * 0.35, r * 0.25, gc])
					cs.append([c, r * 0.2, Color(1.0, 0.9, 0.5)])
					for k in 5:
						cs.append([c + Vector2.from_angle(TAU * k / 5.0) * r * 0.45, r * 0.06, Color(0.9, 0.97, 1.0)])
		"flor_gigante":
			match i:
				0:   # bolinhas de pólen amontoadas
					for k in 7:
						cs.append([c + Vector2(sin(k * 2.1) * r * 0.4, cos(k * 1.3) * r * 0.25 + r * 0.1), r * 0.22, gc.lerp(Color(1.0, 0.95, 0.6), fmod(k * 0.37, 1.0))])
				1:   # gota de orvalho grande na pétala
					cs.append([c, r * 0.5, Color(gc, 0.55)])
					cs.append([c + Vector2(-r * 0.15, -r * 0.18), r * 0.15, Color(1, 1, 1, 0.9)])
				2:   # estame (cabecinha laranja no talo)
					for k in 4:
						cs.append([c + Vector2(0, r * 0.7 - k * r * 0.2), r * 0.08, Color(0.95, 0.85, 0.5)])
					cs.append([c + Vector2(0, -r * 0.2), r * 0.35, gc])
					cs.append([c + Vector2(-r * 0.1, -r * 0.3), r * 0.12, gc.lightened(0.3)])
				_:   # sementinhas verdes
					for p in [Vector2(-0.3, 0.1), Vector2(0.3, 0.15), Vector2(0, -0.2)]:
						cs.append([c + p * r, r * 0.22, gc])
		"invasao":
			match i:
				0:   # gosma verde brilhando no chão (de cápsula)
					for k in 4:
						cs.append([c, r * (0.9 - k * 0.15), Color(gc, 0.08)])
					cs.append([c + Vector2(0, r * 0.2), r * 0.45, gc.darkened(0.3)])
					cs.append([c + Vector2(-r * 0.1, r * 0.1), r * 0.25, gc])
				1:   # caco de cápsula espetado no chão
					for k in 5:
						cs.append([c + Vector2(k * r * 0.08 - r * 0.15, r * 0.5 - k * r * 0.25), r * (0.25 - k * 0.03), gc.lerp(gc.darkened(0.3), k * 0.2)])
					cs.append([c + Vector2(r * 0.05, -r * 0.2), r * 0.06, Color(0.5, 1.0, 0.4)])
				2:   # brasinha (planta queimada ainda acesa)
					for k in 3:
						cs.append([c + Vector2((k - 1) * r * 0.3, r * 0.3), r * 0.22, Color(0.25, 0.18, 0.12)])
					cs.append([c + Vector2(0, r * 0.15), r * 0.18, gc])
					cs.append([c + Vector2(0, r * 0.1), r * 0.08, Color(1.0, 0.9, 0.4)])
				_:   # pedras chamuscadas
					for p in [Vector2(-0.3, 0.2), Vector2(0.25, 0.25), Vector2(0, -0.1)]:
						cs.append([c + p * r, r * 0.3, gc])
						cs.append([c + p * r + Vector2(-r * 0.08, -r * 0.1), r * 0.1, gc.lightened(0.2)])
		"planeta":
			for k in 3:   # tudo brilha um pouquinho no escuro
				cs.append([c, r * (1.15 - k * 0.14), Color(gc, 0.08)])
			match i:
				0:   # planta-lâmpada: talo curvo e bulbo brilhante
					for k in 5:
						cs.append([c + Vector2(sin(k * 0.6) * r * 0.2, r * 0.7 - k * r * 0.25), r * 0.08, Color(0.3, 0.5, 0.45)])
					cs.append([c + Vector2(r * 0.15, -r * 0.45), r * 0.3, gc])
					cs.append([c + Vector2(r * 0.08, -r * 0.52), r * 0.12, Color(1, 1, 1, 0.8)])
				1:   # tentáculos (planta que mexe)
					for t2 in [-0.35, 0.0, 0.35]:
						for k in 5:
							cs.append([c + Vector2(t2 * r + sin(k * 0.9 + t2 * 5.0) * r * 0.12, r * 0.6 - k * r * 0.25), r * (0.13 - k * 0.015), gc])
				2:   # cristais roxos
					for k in 3:
						var a := -PI / 2.0 + (k - 1) * 0.5
						for q in 4:
							cs.append([c + Vector2(0, r * 0.4) + Vector2.from_angle(a) * r * q * 0.25, r * (0.2 - q * 0.03), gc.lightened(q * 0.08)])
				_:   # ovinhos amarelos brilhando
					for p in [Vector2(-0.25, 0.2), Vector2(0.25, 0.2), Vector2(0, -0.15)]:
						cs.append([c + p * r, r * 0.25, gc])
						cs.append([c + p * r + Vector2(-r * 0.06, -r * 0.06), r * 0.08, Color(1, 1, 1, 0.7)])
		"toca_cerebro":
			match i:
				0:   # cacho de ovos verdes grudentos
					for p in [Vector2(-0.3, 0.25), Vector2(0.3, 0.25), Vector2(0, 0.25), Vector2(-0.15, -0.1), Vector2(0.15, -0.1), Vector2(0, -0.4)]:
						cs.append([c + p * r, r * 0.24, gc])
						cs.append([c + p * r + Vector2(-r * 0.07, -r * 0.07), r * 0.07, Color(1, 1, 0.8, 0.6)])
				1:   # nó de veia brilhando
					for k in 4:
						cs.append([c, r * (0.9 - k * 0.15), Color(gc, 0.08)])
					cs.append([c, r * 0.35, gc])
					cs.append([c, r * 0.15, Color(1, 0.9, 1)])
				2:   # bolha de carne pulsante
					cs.append([c + Vector2(0, r * 0.15), r * 0.5, gc.darkened(0.2)])
					cs.append([c + Vector2(-r * 0.1, 0), r * 0.35, gc])
					cs.append([c + Vector2(-r * 0.2, -r * 0.12), r * 0.1, Color(1, 1, 1, 0.5)])
				_:   # poça de gosma verde brilhante
					for k in 3:
						cs.append([c + Vector2(0, r * 0.3), r * (0.75 - k * 0.15), Color(gc, 0.25 + k * 0.25)])


static func _paint_circles(circles: Array) -> ImageTexture:
	var S := FLOWER_TEX
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	# cada círculo só mexe nos pixels do quadradinho dele (rápido)
	for ci in circles:
		var cc: Vector2 = ci[0]
		var rr: float = ci[1]
		var src: Color = ci[2]
		for y in range(maxi(0, int(cc.y - rr - 1.0)), mini(S, int(cc.y + rr + 2.0))):
			for x in range(maxi(0, int(cc.x - rr - 1.0)), mini(S, int(cc.x + rr + 2.0))):
				var cov := clampf(rr - Vector2(x + 0.5, y + 0.5).distance_to(cc) + 0.5, 0.0, 1.0)
				if cov > 0.0:
					img.set_pixel(x, y, img.get_pixel(x, y).blend(Color(src, src.a * cov)))
	return ImageTexture.create_from_image(img)


## Onde fica a parte de baixo do desenho de cada verdura (fração da metade da
## imagem, a partir do meio): para assentar no chão sem flutuar.
const HEAD_BOTTOM := {"horta": [0.86, 0.66, 0.51, 0.61]}

static var _head_tex := {}   ## tipo ("flor", "horta") -> [imagens]
static var _flower_kind := ""


func _ensure_flower_tex() -> void:
	var kind: String = gstyle().get("heads", "flor")
	if _flower_kind == kind and not _flower_tex.is_empty():
		return
	_flower_kind = kind
	if not _head_tex.has(kind):
		var arr: Array = []
		for i in 4:   # prontas no projeto (tools/gerar_imagens.gd); senão, faz agora
			var p := "res://gerado/%s_%d.png" % [kind, i]
			arr.append(load(p) if ResourceLoader.exists(p) else _make_head_tex(kind, i))
		_head_tex[kind] = arr
	_flower_tex = _head_tex[kind]
	if _petal_tex != null:
		return
	# pétala solta: um losango claro (a cor vem do modulate)
	var img := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		for x in 16:
			var d := absf((x + 0.5 - 8.0) / 8.0) + absf((y + 0.5 - 4.0) / 4.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 3.0, 0.0, 1.0)))
	_petal_tex = ImageTexture.create_from_image(img)


func _flower_heads(ci: CanvasItem, w: float, h: float) -> void:
	if _items.is_empty() or not _items.has("shrooms"):
		return
	_ensure_flower_tex()
	var S := float(FLOWER_TEX)
	var stems: bool = gstyle().get("stem_line", true)
	for i in _fl_order():
		var fh := _flower_head(i, w, h)
		var sh := _head_shift(i)
		var c: Vector2 = fh[0] + sh
		var r: float = fh[1]
		var base: float = float(fh[2]) + sh.y
		var pk := r / maxf(1.0, float(_items.shrooms[i][2]) * float(gstyle().get("head_k", 1.0)))
		if stems:   # caule e folhinha (até o chão onde a flor nasce)
			ci.draw_line(Vector2(c.x, base + 6.0), c, Color(0.2, 0.5, 0.18), maxf(2.0, 5.0 * pk))
			var lf := Vector2(c.x, lerpf(base, c.y, 0.45))
			ci.draw_colored_polygon(PackedVector2Array([lf, lf + Vector2(r * 0.9, -r * 0.5), lf + Vector2(r * 1.3, -r * 0.05), lf + Vector2(r * 0.5, r * 0.15)]), Color(0.28, 0.62, 0.22))
		elif gstyle().get("grounded", false):   # verdura no chão: sombra achatada bem onde ela encosta + terrinha
			ci.draw_set_transform(Vector2(c.x, base), 0.0, Vector2(1.0, 0.28))
			ci.draw_circle(Vector2.ZERO, r * 1.0, Color(0.18, 0.1, 0.04, 0.35))
			ci.draw_circle(Vector2.ZERO, r * 0.7, Color(0.3, 0.18, 0.08, 0.45))
			ci.draw_set_transform(Vector2.ZERO)
		else:   # verduras e cia: uma sombrinha no chão embaixo
			PedroDraw.dot(ci, Vector2(c.x, c.y + r * 0.6), r * 0.75, Color(0.2, 0.12, 0.05, 0.25))
		var spin := 0.0
		var sc := 1.0
		if _fl_anim.has(i):
			var k: float = time - float(_fl_anim[i].t)
			if k > 1.2:
				_fl_anim.erase(i)
			else:
				var dmp := exp(-k * 5.0)
				spin = sin(k * 22.0) * 0.6 * dmp                       # balança
				c += Vector2(_fl_anim[i].dir) * 10.0 * sin(k * 18.0) * dmp   # empurrada pelo tiro
				sc = 1.0 + 0.3 * exp(-k * 9.0)                          # pulinho
		var z := r / FLOWER_TEX_R * sc
		ci.draw_set_transform(c, spin, Vector2(z, z))
		ci.draw_texture(_flower_tex[i % _flower_tex.size()], Vector2(-S, -S) / 2.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


var _fl_order_cache: Array = []

## Ordem de desenho: as do fundo primeiro (as da frente ficam por cima).
func _fl_order() -> Array:
	if _fl_order_cache.size() != _items.shrooms.size():
		var idx: Array = range(_items.shrooms.size())
		idx.sort_custom(func(a, b): return float(_items.shrooms[a][4] if _items.shrooms[a].size() > 4 else 1.0) < float(_items.shrooms[b][4] if _items.shrooms[b].size() > 4 else 1.0))
		_fl_order_cache = idx
	return _fl_order_cache


var _fl_cache: Array = []      ## [centro global, raio] de cada flor neste quadro
var _fl_cache_frame := -1
var _fl_top := INF             ## altura (global) acima da qual não há flor nenhuma

func _flower_cache() -> void:
	var f := Engine.get_process_frames()
	if f == _fl_cache_frame:
		return
	_fl_cache_frame = f
	_fl_cache.clear()
	_fl_top = INF
	var r := get_global_rect()
	var w := r.size.x
	var d: float = _flower_layer.depth
	var off := r.position + Vector2(-cam.x * d, -cam.y * d * GROUND_CAM_Y)
	for i in _items.shrooms.size():
		var fh := _flower_head(i, w, r.size.y)
		var c: Vector2 = off + fh[0] + _head_shift(i)
		c.x = r.position.x + fposmod(c.x - r.position.x, w)   # a cópia que está na tela
		var rad: float = float(fh[1]) * 1.1
		_fl_cache.append([c, rad])
		_fl_top = minf(_fl_top, c.y - rad)


## Um tiro de `a` a `b` (globais) passou por uma flor? Devolve o índice ou -1.
## Barato: a lista é calculada uma vez por quadro e tiro longe do chão nem testa.
func flower_hit(a: Vector2, b: Vector2) -> int:
	if not ground_active() or _flower_layer == null or not is_instance_valid(_flower_layer) or not _items.has("shrooms"):
		return -1
	_flower_cache()
	if maxf(a.y, b.y) < _fl_top:
		return -1
	for i in _fl_cache.size():
		var c: Vector2 = _fl_cache[i][0]
		var rad: float = _fl_cache[i][1]
		if absf(c.y - a.y) > rad + absf(b.y - a.y) or absf(c.x - a.x) > rad + absf(b.x - a.x):
			continue
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < rad:
			return i
	return -1


## Centro (global) da flor i, onde ela está agora.
func flower_center(i: int) -> Vector2:
	var r := get_global_rect()
	var d: float = _flower_layer.depth
	var fh := _flower_head(i, r.size.x, r.size.y)
	var c: Vector2 = r.position + fh[0] + _head_shift(i) + Vector2(-cam.x * d, -cam.y * d * GROUND_CAM_Y)
	c.x = r.position.x + fposmod(c.x - r.position.x, r.size.x)
	return c


## A flor i levou um tiro na direção `dir`: balança e solta pétalas.
func bump_flower(i: int, dir: Vector2) -> void:
	_fl_anim[i] = {"t": time, "dir": dir.normalized()}
	_flowers_dirty = true
	_flowers_settle = 2
	var fh := _flower_head(i, size.x, size.y)
	var hc: Array = HEAD_COLORS.get(gstyle().get("heads", "flor"), FLOWER_COLORS)
	var col: Color = hc[i % hc.size()]
	# pétalas: partículas do Godot (GPU ou CPU), presas na camada das flores
	_make_petal_pool()
	if _petal_pool:
		_petal_pool.fire(fh[0] + _head_shift(i), col, (dir.normalized() + Vector2(0, -1.3)).normalized())


## Profundidade do chão numa altura dada como fração da tela (0..1).
func _ground_depth_frac(fy: float) -> float:
	return lerpf(GROUND_D_FAR, GROUND_D_NEAR, clampf((fy - GROUND_H) / (1.0 - GROUND_H), 0.0, 1.0))


func _ground_depth(local_y: float) -> float:
	var h := size.y
	var f := clampf((local_y - h * GROUND_H) / maxf(1.0, h * (1.0 - GROUND_H)), 0.0, 1.0)
	return lerpf(GROUND_D_FAR, GROUND_D_NEAR, f)


## Ponto do chão (coordenadas globais, sem câmera) -> onde aparece na tela.
## O retângulo da tela, guardado por quadro (cada bicho do chão converte a
## posição duas vezes por quadro; get_global_rect() é caro chamado tantas vezes).
var _gr_frame := -1
var _gr := Rect2()

func _grect() -> Rect2:
	var f := Engine.get_process_frames()
	if f != _gr_frame:
		_gr_frame = f
		_gr = get_global_rect()
	return _gr


func ground_to_screen(g: Vector2) -> Vector2:
	if not ground_active():
		return g
	var r := _grect()
	var p := g - r.position
	var d := _ground_depth(p.y)
	return r.position + Vector2(p.x - cam.x * d, p.y - cam.y * d * GROUND_CAM_Y)


## O contrário: onde está na tela -> ponto do chão. near_g: o ponto do chão de
## antes (para saber a profundidade).
func screen_to_ground(s: Vector2, near_g: Vector2) -> Vector2:
	if not ground_active():
		return s
	var r := _grect()
	var d := _ground_depth(near_g.y - r.position.y)
	var p := s - r.position
	return r.position + Vector2(p.x + cam.x * d, p.y + cam.y * d * GROUND_CAM_Y)


var _obj_data: Array = []   ## dados das camadas de objetos (para saber se já viraram imagem)
var _front_tex: Texture2D
var _front_pending := false
const FRONT_H := 170   ## altura da faixa de grama da frente na imagem pronta


## A grama da frente vira UMA imagem (faixa da largura da tela + sobra): depois
## é só desenhar essa imagem (2 vezes, para emendar na volta), sem triângulos.
func _bake_front(w: float) -> void:
	_front_pending = true
	PedroWorld.keep_awake(1.0)
	var span := int(w + 160.0)
	var vp := SubViewport.new()
	vp.size = Vector2i(span, FRONT_H)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(func():
		var t := PedroDraw.Tris.new()
		_front_blades(t, 0.0, float(FRONT_H) - 4.0, float(span), 1.0, false)
		t.flush(painter))
	vp.add_child(painter)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	_front_pending = false
	if img != null and not img.is_empty():
		_front_tex = ImageTexture.create_from_image(img)


## Os tufos da grama da frente, com a base em y = base_y, a partir de x0.
func _front_blades(t, x0: float, base_y: float, span: float, a: float, sway: bool) -> void:
	var cols := [Color(0.1, 0.3, 0.09, a), Color(0.2, 0.45, 0.14, a), Color(0.14, 0.38, 0.11, a)]
	for g in _front:
		var x: float = x0 + g[0] * span
		var s: float = g[1]
		var n: int = g[3]
		for b in n:
			var f := float(b) / (n - 1) - 0.5
			var lean: float = f * 1.0 + sin(g[2] + b * 1.9) * 0.15 + (sin(time * 1.6 + g[2] + b * 0.7) * 0.14 if sway else 0.0)
			var hgt: float = s * (1.4 + 0.5 * cos(g[2] * 3.0 + b * 1.3))
			var root := Vector2(x + f * s * 0.9, base_y)
			var tip := root + Vector2(sin(lean) * hgt, -cos(lean) * hgt)
			var half := maxf(2.0, s * 0.11)
			t.poly(PackedVector2Array([root - Vector2(half, 0), tip, root + Vector2(half, 0)]), cols[b % 3])


const FRONT_STRIP := 2048.0   ## largura da faixa pronta da grama da frente (emenda nas pontas)
static var _front_strip: Texture2D
static var _front_strip_tried := false


static func front_items() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 22:
		out.append([(i + rng.randf()) / 22.0, rng.randf_range(38.0, 78.0), rng.randf() * TAU, rng.randi_range(6, 10)])
	return out


## Para tools/gerar_imagens.gd: desenha a faixa de grama da frente (emendando).
static func export_front(parent: Node, dir: String) -> void:
	var items := front_items()
	var vp := SubViewport.new()
	vp.size = Vector2i(int(FRONT_STRIP), FRONT_H)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(func():
		var t := PedroDraw.Tris.new()
		var cols := [Color(0.1, 0.3, 0.09), Color(0.2, 0.45, 0.14), Color(0.14, 0.38, 0.11)]
		for shift in [-FRONT_STRIP, 0.0, FRONT_STRIP]:
			for g in items:
				var x: float = shift + g[0] * FRONT_STRIP
				var s: float = g[1]
				var n: int = g[3]
				for b in n:
					var f := float(b) / (n - 1) - 0.5
					var lean: float = f * 1.0 + sin(g[2] + b * 1.9) * 0.15
					var hgt: float = s * (1.4 + 0.5 * cos(g[2] * 3.0 + b * 1.3))
					var root := Vector2(x + f * s * 0.9, float(FRONT_H) - 4.0)
					var tip := root + Vector2(sin(lean) * hgt, -cos(lean) * hgt)
					var half := maxf(2.0, s * 0.11)
					t.poly(PackedVector2Array([root - Vector2(half, 0), tip, root + Vector2(half, 0)]), cols[b % 3])
		t.flush(painter))
	vp.add_child(painter)
	parent.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(dir + "grama_frente.png")
	vp.queue_free()


func draw_front(ci: CanvasItem, origin: Vector2) -> void:
	if not visible or level < 0 or not is_garden() or gstyle().get("no_grass", false):   # cozinha: sem grama na frente
		return
	if _front.is_empty():
		_front = front_items()
	if not _front_strip_tried:
		_front_strip_tried = true
		if ResourceLoader.exists("res://gerado/grama_frente.png"):
			_front_strip = load("res://gerado/grama_frente.png")
	var r := get_global_rect()
	var w := r.size.x
	var t := _front_tris
	# presa no chão: desliza com a câmera como o chão (a nave sobe, ela desce
	# e sai por baixo; a nave desce, ela sobe com a beirada de terra)
	var hfac := 1.0
	var base_y := r.end.y - origin.y + 30.0 - cam.y * FRONT_DEPTH * GROUND_CAM_Y
	var bottom := r.end.y - origin.y + 20.0
	if base_y < bottom:   # a beirada da frente do chão aparece: terra escura até embaixo
		t.poly(PackedVector2Array([Vector2(r.position.x - origin.x, base_y - 4.0), Vector2(r.end.x - origin.x, base_y - 4.0),
			Vector2(r.end.x - origin.x, bottom), Vector2(r.position.x - origin.x, bottom)]), Color(gstyle().edge, alpha))
	var span := w + 160.0
	if _front_strip != null:   # faixa pronta: repete até cobrir a tela
		t.flush(ci)
		var sw := FRONT_STRIP
		var xs: float = fposmod(-cam.x * FRONT_DEPTH, sw) + r.position.x - origin.x - sw
		var ys := base_y - float(FRONT_H) + 4.0
		while xs < r.end.x - origin.x:
			ci.draw_texture(_front_strip, Vector2(xs, ys), Color(gstyle().front, alpha * 0.82))   # um pouco transparente: dá para ver quem está atrás
			xs += sw
		return
	if _front_tex == null and not _front_pending and DisplayServer.get_name() != "headless":
		_bake_front.call_deferred(w)
	if _front_tex != null and absf(_front_tex.get_width() - span) < 2.0:
		t.flush(ci)   # a beirada de terra (se tiver)
		var x: float = fposmod(-cam.x * FRONT_DEPTH, span) - 80.0 + r.position.x - origin.x
		var y := base_y - float(FRONT_H) + 4.0
		ci.draw_texture(_front_tex, Vector2(x, y), Color(1, 1, 1, alpha))
		ci.draw_texture(_front_tex, Vector2(x - span, y), Color(1, 1, 1, alpha))
		return
	if _front_tex != null and not _front_pending:   # a tela mudou de largura: refaz
		_front_tex = null
	# ainda sem imagem: desenha os triângulos (só nos primeiros quadros)
	var x0: float = fposmod(-cam.x * FRONT_DEPTH, span) - 80.0 + r.position.x - origin.x
	_front_blades(t, x0, base_y, span, alpha, false)
	_front_blades(t, x0 - span, base_y, span, alpha, false)
	t.flush(ci)


## O chão do jardim: terra com grama rala, mais clara e "enevoada" lá no fundo
## (horizonte em 58% da altura, deixando os morros aparecerem) e mais escura e forte na frente. Pedrinhas que
## crescem quanto mais perto estão.
func _field(ci: CanvasItem, w: float, h: float) -> void:
	var top := h * GROUND_H
	var fc: Array = gstyle().field
	var far: Color = fc[0]
	var mid: Color = fc[1]
	var near: Color = fc[2]
	var mid_y := h * gy(0.75)
	ci.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(w, top), Vector2(w, mid_y), Vector2(0, mid_y)]),
		PackedColorArray([far, far, mid, mid]))
	ci.draw_polygon(PackedVector2Array([Vector2(0, mid_y), Vector2(w, mid_y), Vector2(w, h + 420), Vector2(0, h + 420)]),
		PackedColorArray([mid, mid, near, near]))
	if gstyle().get("pond", false):   # laguinho: água no meio do chão (2 lagos, emenda na volta)
		for px in [0.25, 0.78]:
			var pc := Vector2(w * px, h * gy(0.69))
			ci.draw_set_transform(pc, 0.0, Vector2(1.0, 0.16))
			PedroDraw.dot(ci, Vector2.ZERO, w * 0.24, Color(0.2, 0.38, 0.35))
			PedroDraw.dot(ci, Vector2(0, -w * 0.01), w * 0.225, Color(0.3, 0.55, 0.7))
			PedroDraw.dot(ci, Vector2(-w * 0.05, -w * 0.06), w * 0.1, Color(0.6, 0.82, 0.92, 0.5))
			ci.draw_set_transform(Vector2.ZERO)
			for k in 5:   # folhas de nenúfar boiando
				var lp := pc + Vector2((k - 2) * w * 0.07 + sin(k * 3.0) * 12.0, sin(k * 1.7) * h * 0.02)
				ci.draw_set_transform(lp, 0.0, Vector2(1.0, 0.4))
				PedroDraw.dot(ci, Vector2.ZERO, 16.0 + k % 2 * 6.0, Color(0.3, 0.6, 0.3))
				ci.draw_set_transform(Vector2.ZERO)
	if gstyle().get("kitchen", false):
		_kitchen_floor(ci, w, h, top)
		return
	if gstyle().get("pond", false) and gstyle().get("night", false):   # a lua refletida tremendo na água
		var sx: float = w * Vector2(gstyle().sun[0]).x
		for px in [0.25, 0.78]:
			if absf(w * px - sx) < w * 0.26:
				var rc := Vector2(sx, h * gy(0.69))
				for k in 5:
					ci.draw_set_transform(rc + Vector2(sin(k * 2.1) * 8.0, (k - 2) * 7.0), 0.0, Vector2(1.0, 0.12))
					PedroDraw.dot(ci, Vector2.ZERO, 46.0 - absf(k - 2) * 10.0, Color(1.0, 0.98, 0.8, 0.35))
					ci.draw_set_transform(Vector2.ZERO)
	if gstyle().get("picnic", false):
		_picnic_blanket(ci, w, h, top)
	# faixas de terra mais escura (sulcos), cada vez mais grossas para a frente
	for k in 6:
		var f := float(k + 1) / 7.0
		var y := top + (h - top) * f * f
		ci.draw_line(Vector2(0, y), Vector2(w, y), fc[3], 1.0 + f * 5.0)
	pass   # as pedrinhas são desenhadas nas faixas de grama (cada uma na sua profundidade)


## Tufos de grama de uma faixa (0 = fundo, 1 = meio, 2 = frente).
func _grass(ci: CanvasItem, w: float, h: float, band: int) -> void:
	var col: Array = gstyle().grass[band]
	if gstyle().get("no_grass", false):   # cozinha: só migalhas espalhadas no piso
		var lims0 := [[0.0, gy(0.72)], [gy(0.72), gy(0.86)], [gy(0.86), 2.0]]
		for p in _items.pebbles:
			if p[1] >= lims0[band][0] and p[1] < lims0[band][1]:
				var pc := Vector2(p[0] * w, p[1] * h)
				PedroDraw.dot(ci, pc, p[2] * 0.7, col[0])
				PedroDraw.dot(ci, pc + Vector2(p[2] * 0.5, p[2] * 0.2), p[2] * 0.45, col[1])
		return
	var lims := [[0.0, gy(0.72)], [gy(0.72), gy(0.86)], [gy(0.86), 2.0]]
	for p in _items.pebbles:
		if p[1] >= lims[band][0] and p[1] < lims[band][1]:
			var pc := Vector2(p[0] * w, p[1] * h)
			PedroDraw.dot(ci, pc, p[2], Color(0.5, 0.45, 0.36, 0.8))
			PedroDraw.dot(ci, pc + Vector2(-p[2] * 0.3, -p[2] * 0.3), p[2] * 0.4, Color(0.7, 0.66, 0.55, 0.6))
	for g in _items.grass[band]:
		var base := Vector2(g[0] * w, g[1] * h)
		var s: float = g[2]
		var blades := 4 + band * 2
		for b in blades:
			var f := (float(b) / (blades - 1)) - 0.5   # -0.5 .. 0.5
			var lean := f * 0.9 + sin(g[3] + b * 1.7) * 0.15
			var hgt := s * (1.6 + 0.6 * cos(g[3] * 2.0 + b))
			var tip := base + Vector2(sin(lean) * hgt, -cos(lean) * hgt)
			var half := maxf(1.0, s * 0.13)
			ci.draw_colored_polygon(PackedVector2Array([base + Vector2(f * s * 0.8 - half, 0), tip, base + Vector2(f * s * 0.8 + half, 0)]),
				col[b % 2])


## Flores de caule comprido no chão e folhas penduradas de um galho lá em cima.
func _pantano_near(ci: CanvasItem, w: float, h: float) -> void:
	var petals := [Color(0.95, 0.4, 0.55), Color(1.0, 0.85, 0.3), Color(0.75, 0.55, 1.0), Color(1.0, 1.0, 1.0)]
	# (os caules das flores ficam em _flower_heads: cada flor anda na profundidade dela)
	if not gstyle().get("vines", true):
		return
	for v in _items.vines:   # folhas penduradas
		var x: float = v[0] * w
		var len: float = v[1] * h
		var end := Vector2(x + sin(v[2]) * 6.0, len)
		ci.draw_line(Vector2(x, -420), end, Color(0.25, 0.45, 0.15, 0.9), 3.0)
		for k in 3:
			var p := Vector2(x, -420).lerp(end, 0.55 + k * 0.2)
			var sgn := 1.0 if k % 2 == 0 else -1.0
			ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(sgn * 16, 6), p + Vector2(sgn * 22, 18), p + Vector2(sgn * 6, 12)]), Color(0.3, 0.6, 0.22, 0.95))


# --- Fase 2: Nebulosa dos Olhos
func _nebula_clouds(ci: CanvasItem, w: float, h: float) -> void:
	var tints := [Color(0.7, 0.2, 0.9, 0.07), Color(0.95, 0.3, 0.6, 0.06), Color(0.3, 0.4, 1.0, 0.06)]
	for c in _items.clouds:
		var p := Vector2(c[0].x * w, c[0].y * h)
		PedroDraw.dot(ci, p, c[1], tints[c[2]])
		PedroDraw.dot(ci, p, c[1] * 0.6, tints[c[2]])


func _nebula_eyes(ci: CanvasItem, w: float, h: float) -> void:
	var ship: Vector2 = Vector2(w, h) / 2.0
	if world and world.is_ship_flying():
		ship = world.ship_state.pos - get_global_rect().position
	for e in _items.eyes:
		var p := Vector2(e[0].x * w, e[0].y * h)
		var r: float = e[1]
		_t.dot(p, r * 1.6, Color(0.8, 0.3, 1.0, 0.08))
		if fmod(time + e[2], 5.0) < 0.15:   # piscou
			_t.line(p - Vector2(r, 0), p + Vector2(r, 0), Color(0.6, 0.3, 0.8, 0.3), 2.0)
			continue
		_t.dot(p, r, Color(0.75, 0.7, 0.85, 0.22))
		var look := (ship - p).normalized() * r * 0.35
		_t.dot(p + look, r * 0.5, Color(0.6, 0.25, 0.55, 0.3))
		_t.dot(p + look, r * 0.22, Color(0.05, 0.0, 0.08, 0.4))
	_t.flush(ci)


# --- Fase 3: Frota dos Discos
func _frota_sky(ci: CanvasItem, w: float, h: float) -> void:
	_grad(ci, w, h, Color(0.0, 0.02, 0.07), Color(0.02, 0.07, 0.16))
	var pc := Vector2(_items.planet[0].x * w, _items.planet[0].y * h)
	var pr: float = _items.planet[1]
	PedroDraw.dot(ci, pc, pr * 1.25, Color(0.3, 0.7, 1.0, 0.07))
	PedroDraw.dot(ci, pc, pr, Color(0.12, 0.35, 0.55))
	PedroDraw.dot(ci, pc + Vector2(-pr * 0.25, -pr * 0.25), pr * 0.7, Color(0.18, 0.5, 0.7))
	var ring := PackedVector2Array()
	for k in 41:
		var a := TAU * k / 40.0
		ring.append(pc + Vector2(cos(a) * pr * 1.9, sin(a) * pr * 0.42).rotated(-0.25))
	ci.draw_polyline(ring, Color(0.6, 0.95, 1.0, 0.6), 4.0)


func _streaks(ci: CanvasItem, w: float, h: float, k: int) -> void:
	var depth: float = [0.15, 0.35, 0.7][k]
	var n := 0
	for s in _items.stars:
		n += 1
		if n % 3 != k:
			continue
		var p := Vector2(s[0].x * w, s[0].y * h)
		ci.draw_line(p, p + Vector2(depth * 30.0, 0), Color(0.75, 0.95, 1.0, 0.3 + depth * 0.6), s[1])


func _frota_ships(ci: CanvasItem, w: float, h: float) -> void:
	for s in _items.ships:
		var p := Vector2(s[0].x * w, s[0].y * h + sin(time * 1.4 + s[0].x * 12.0) * 6.0)
		var r: float = s[1]
		var hull := PackedVector2Array()
		for k in 14:
			var a := TAU * k / 14.0
			hull.append(p + Vector2(cos(a) * r, sin(a) * r * 0.28))
		_t.poly(hull, Color(0.25, 0.35, 0.45, 0.35))
		_t.dot(p - Vector2(0, r * 0.15), r * 0.35, Color(0.4, 1.0, 0.9, 0.25))
		var on := int(time * 4.0 + s[0].x * 10.0) % 2 == 0
		_t.dot(p + Vector2(r * 0.7, 0), 2.5, Color(1.0, 0.9, 0.3) if on else Color(1.0, 0.3, 0.3))
	_t.flush(ci)


# --- Fase 4: Abismo dos Polvos
func _abismo_sky(ci: CanvasItem, w: float, h: float) -> void:
	_grad(ci, w, h, Color(0.08, 0.02, 0.12), Color(0.02, 0.01, 0.05))
	for r in _items.rays:
		var x: float = r[0] * w
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - r[1] * 0.3, 0), Vector2(x + r[1] * 0.3, 0), Vector2(x + r[1] * 1.6, h), Vector2(x - r[1] * 0.4, h)]), Color(1.0, 0.5, 0.9, 0.035))


func _kelp(ci: CanvasItem, w: float, h: float, layer: int) -> void:
	var cols := [Color(0.25, 0.05, 0.25), Color(0.18, 0.03, 0.2), Color(0.1, 0.02, 0.12)]
	var sway := 1.0 if layer == 2 else 0.0   # só a da frente balança (as outras ficam paradas)
	for k in _items.kelp[layer]:
		var x: float = k[0] * w
		var hh: float = k[1] * h
		var pts := PackedVector2Array()
		for s in 7:
			var t := s / 6.0
			pts.append(Vector2(x + sin(time * 1.2 * sway + k[2] + t * 3.0) * 14.0 * t, h + 10 - hh * t))
		_t.polyline(pts, cols[layer], 10.0 - layer * 2.0)
		_t.dot(pts[6], 5.0 - layer, Color(1.0, 0.4, 0.8, 0.5))
	_t.flush(ci)


func _abismo_jellies(ci: CanvasItem, w: float, h: float) -> void:
	for j in _items.jellies:
		var p := Vector2(j[0].x * w, j[0].y * h + sin(time * 0.9 + j[2]) * 18.0)
		var r: float = j[1] * (1.0 + 0.12 * sin(time * 3.0 + j[2]))
		_t.dot(p, r * 1.6, Color(1.0, 0.5, 0.9, 0.06))
		var bell := PackedVector2Array()
		for k in 9:
			var a := PI + PI * k / 8.0
			bell.append(p + Vector2(cos(a) * r, sin(a) * r * 0.8))
		_t.poly(bell, Color(0.95, 0.55, 1.0, 0.25))
		for t in 3:
			var tx := p.x - r * 0.5 + r * 0.5 * t
			_t.line(Vector2(tx, p.y), Vector2(tx + sin(time * 2.0 + t) * 5.0, p.y + r * 1.8), Color(1.0, 0.6, 1.0, 0.3), 1.5)
	_t.flush(ci)


# --- Fase 5: Trono de Cristal
func _aurora(ci: CanvasItem, w: float, h: float) -> void:
	var cols := [Color(0.4, 1.0, 0.85, 0.2), Color(0.6, 0.5, 1.0, 0.16), Color(0.4, 0.8, 1.0, 0.12)]
	for band in 3:
		var pts := PackedVector2Array()
		for i in 17:
			pts.append(Vector2(i * w / 16.0, h * (0.18 + band * 0.07) + sin(i * 0.7 + time * 0.6 + band) * 24.0))
		_t.polyline(pts, cols[band], 24.0 - band * 6.0)
	_t.flush(ci)


func _spires(ci: CanvasItem, w: float, h: float, layer: int, col: Color) -> void:
	for s in _items.spires[layer]:
		var x: float = s[0] * w
		var base := h + 4
		var hw: float = s[2] * w * 0.5
		var top: float = base - s[1] * h
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - hw, base), Vector2(x, top), Vector2(x + hw, base)]), Color(col, 0.85))
		ci.draw_line(Vector2(x, top), Vector2(x - hw * 0.3, base), Color(1, 1, 1, 0.18), 1.5)
		if layer == 2:
			PedroDraw.dot(ci, Vector2(x, top + 6), 3.0, Color(0.8, 1.0, 1.0, 0.8))


func _cristal_float(ci: CanvasItem, w: float, h: float) -> void:
	for sh in _items.shards:
		var p := Vector2(sh[0].x * w, sh[0].y * h + sin(time + sh[2]) * 10.0)
		var r: float = sh[1]
		var a: float = time * 0.8 + sh[2]
		_t.poly(PackedVector2Array([p + Vector2(0, -r).rotated(a), p + Vector2(r * 0.5, 0).rotated(a), p + Vector2(0, r).rotated(a), p + Vector2(-r * 0.5, 0).rotated(a)]), Color(0.7, 0.85, 1.0, 0.25))
	_t.flush(ci)
	_floaters(ci, w, h, "snow", Color(1, 1, 1), 35.0, false, 12.0)


# ================================================================ objetos poligonais de fundo
# Regra para não brigar com o jogo: tudo escuro, pouco saturado e meio
# transparente; quanto mais longe, menor e mais apagado. Inimigos, tiros e
# itens são claros e com contorno, então se destacam por cima. Camadas fixas
# (viram imagem uma vez em _bake_static).

# --- Canteiro de Flores: nuvens (tema "pantano")
func _goo(ci: CanvasItem, w: float, h: float, layer: int) -> void:
	if gstyle().get("under", false):
		return   # debaixo da terra não tem nuvem
	# Jardim de Aventuras: nuvens fofas passando (as mais perto um pouco maiores e mais claras)
	var base: Color = [Color(1.0, 0.97, 0.92, 0.35), Color(1.0, 0.98, 0.94, 0.5)][layer]
	if gstyle().has("cloud"):   # à noite / na chuva: nuvens de outra cor
		base = Color(gstyle().cloud, gstyle().get("cloud_a", [0.18, 0.28])[layer])
	for g in _items.goo[layer]:
		var c := Vector2(g[0] * w, g[1] * h * 0.8)
		var r: float = g[2]
		ci.draw_set_transform(c + Vector2(0, sin(time * 0.7 + g[3]) * 0.05 * r), sin(time * 0.5 + g[3]) * 0.03, Vector2.ONE)
		for k in 5:
			var off := Vector2((k - 2) * r * 0.45, -absf(sin(g[3] * 3.0 + k)) * r * 0.35 * (1.0 if k % 2 else 0.6))
			PedroDraw.dot(ci, off, r * (0.45 + 0.12 * sin(g[3] + k * 1.7)), base)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-r * 1.1, 0), Vector2(r * 1.1, 0), Vector2(r * 0.95, r * 0.3), Vector2(-r * 0.95, r * 0.3)]), base)

# --- Nebulosa: aglomerados de gás em polígonos, alguns com um olho fechado
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
func _clumps(ci: CanvasItem, w: float, h: float, layer: int) -> void:
	var base: Color = [Color(0.5, 0.27, 0.66, 0.85), Color(0.42, 0.2, 0.58, 0.95)][layer]
	for g in _items.clumps[layer]:
		var c := Vector2(g[0] * w, g[1] * h)
		var r: float = g[2]
		ci.draw_set_transform(c + Vector2(0, sin(time * 0.7 + g[3]) * 0.12 * r), sin(time * 0.5 + g[3]) * 0.16, Vector2.ONE)   # balança e gira devagar
		c = Vector2.ZERO
		var body := _lumpy(c, r, g[3], 14, 0.18)
		ci.draw_colored_polygon(body, base)
		body.append(body[0])
		ci.draw_polyline(body, Color(base.lightened(0.3), base.a), 2.0)
		ci.draw_colored_polygon(_lumpy(c + Vector2(r * 0.5, r * 0.1), r * 0.6, g[3] + 2.0, 10, 0.15), base.darkened(0.2))
		if int(g[3] * 10.0) % 2 == 0:   # olho dormindo
			ci.draw_arc(c + Vector2(0, -r * 0.05), r * 0.3, 0.2, PI - 0.2, 8, Color(0.75, 0.5, 0.9, base.a), 2.0)

# --- Frota: naves-transportadoras e discos estacionados ao longe
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
func _carriers(ci: CanvasItem, w: float, h: float, layer: int) -> void:
	var hull: Color = [Color(0.26, 0.38, 0.52, 0.95), Color(0.22, 0.33, 0.46, 1.0)][layer]
	for g in _items.carriers[layer]:
		var c := Vector2(g[0] * w, g[1] * h)
		var r: float = g[2]
		ci.draw_set_transform(c + Vector2(0, sin(time * 0.7 + g[3]) * 0.12 * r), sin(time * 0.5 + g[3]) * 0.16, Vector2.ONE)   # balança e gira devagar
		c = Vector2.ZERO
		var disc := PackedVector2Array()
		for k in 20:
			var a := TAU * k / 20.0
			disc.append(c + Vector2(cos(a) * r, sin(a) * r * 0.22))
		ci.draw_colored_polygon(disc, hull)
		disc.append(disc[0])
		ci.draw_polyline(disc, Color(hull.lightened(0.3), hull.a), 1.5)
		var dome := PackedVector2Array()
		for k in 9:
			var a := PI + PI * k / 8.0
			dome.append(c + Vector2(cos(a) * r * 0.4, sin(a) * r * 0.3 - r * 0.05))
		ci.draw_colored_polygon(dome, hull.lightened(0.08))
		ci.draw_rect(Rect2(c + Vector2(-r * 0.08, r * 0.15), Vector2(r * 0.16, r * 0.5)), hull.darkened(0.2))   # torre de atracação
		for k in 6:
			PedroDraw.dot(ci, c + Vector2(-r * 0.75 + k * r * 0.3, r * 0.02), 1.5 + layer, Color(0.5, 0.9, 1.0, 0.35))

# --- Abismo: rochas do fundo do mar com corais e conchas (chão)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
func _reef(ci: CanvasItem, w: float, h: float, layer: int) -> void:
	var rock: Color = [Color(0.4, 0.16, 0.45), Color(0.36, 0.13, 0.4)][layer]
	var coral: Color = [Color(0.9, 0.35, 0.7, 0.9), Color(0.85, 0.3, 0.65, 1.0)][layer]
	var floor_y := h * (0.82 + 0.06 * layer)
	for g in _items.reef[layer]:
		var c := Vector2(g[0] * w, floor_y)
		var r: float = g[2]
		ci.draw_set_transform(c + Vector2(0, sin(time * 0.7 + g[3]) * 0.0 * r), sin(time * 0.5 + g[3]) * 0.05, Vector2.ONE)   # balança e gira devagar
		c = Vector2.ZERO
		var body := _lumpy(c, r, g[3], 12, 0.15, 0.6)
		ci.draw_colored_polygon(body, rock)
		body.append(body[0])
		ci.draw_polyline(body, rock.lightened(0.25), 2.0)
		for k in 3:   # leque de coral
			var b := c + Vector2(-r * 0.4 + k * r * 0.4, -r * 0.45)
			var tip := b + Vector2(sin(g[3] + k) * r * 0.3, -r * (0.5 + 0.2 * (k % 2)))
			ci.draw_line(b, tip, coral, 4.0 - layer)
			ci.draw_line(b.lerp(tip, 0.5), b.lerp(tip, 0.5) + Vector2(r * 0.2, -r * 0.2), coral, 3.0 - layer)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ci.draw_rect(Rect2(0, floor_y + 4, w, h), rock)

# --- Cristal: gemas facetadas flutuando (face clara e face escura)
func _gems(ci: CanvasItem, w: float, h: float, layer: int) -> void:
	var a0: float = [0.88, 1.0][layer]
	for g in _items.gems[layer]:
		var c := Vector2(g[0] * w, g[1] * h)
		var r: float = g[2]
		ci.draw_set_transform(c + Vector2(0, sin(time * 0.7 + g[3]) * 0.12 * r), sin(time * 0.5 + g[3]) * 0.16, Vector2.ONE)   # balança e gira devagar
		c = Vector2.ZERO
		var rot: float = g[3] * 0.3
		var top := c + Vector2(0, -r * 1.4).rotated(rot)
		var bot := c + Vector2(0, r * 1.1).rotated(rot)
		var l := c + Vector2(-r * 0.7, 0).rotated(rot)
		var m := c + Vector2(r * 0.05, r * 0.15).rotated(rot)
		var rr := c + Vector2(r * 0.7, 0).rotated(rot)
		ci.draw_colored_polygon(PackedVector2Array([top, l, m]), Color(0.55, 0.72, 1.0, a0))
		ci.draw_colored_polygon(PackedVector2Array([top, m, rr]), Color(0.36, 0.46, 0.8, a0))
		ci.draw_colored_polygon(PackedVector2Array([l, bot, m]), Color(0.4, 0.5, 0.85, a0))
		ci.draw_colored_polygon(PackedVector2Array([m, bot, rr]), Color(0.24, 0.3, 0.58, a0))
		ci.draw_line(top, m, Color(0.7, 0.85, 1.0, a0 * 0.5), 1.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- Grupo 4: fundos

## Geada: pinheirinhos escuros com neve nas pontas, em cima dos morros.
func _snow_pines(ci: CanvasItem, w: float, h: float) -> void:
	var base := h * (GROUND_H - 0.03)
	for k in 9:
		var x := w * (k + 0.5) / 9.0 + sin(k * 2.7) * w * 0.03
		var s := 0.7 + 0.4 * absf(sin(k * 1.9))
		var b := base - h * 0.02 * absf(cos(k * 1.3))
		ci.draw_rect(Rect2(x - 5 * s, b - 20 * s, 10 * s, 22 * s), Color(0.35, 0.25, 0.2))
		for q in 3:
			var y := b - 20 * s - q * 34 * s
			var hw := (46.0 - q * 12.0) * s
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - hw, y), Vector2(x, y - 50 * s), Vector2(x + hw, y)]), Color(0.18, 0.36, 0.32))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - hw * 0.55, y - 22 * s), Vector2(x, y - 50 * s), Vector2(x + hw * 0.55, y - 22 * s)]), Color(0.95, 0.97, 1.0))


## Flor gigante: pétalas enormes abertas atrás (como se o jogo fosse em cima
## da flor) e estames compridos com cabecinhas de pólen.
func _giant_petals(ci: CanvasItem, w: float, h: float) -> void:
	var c := Vector2(w * 0.5, h * (GROUND_H + 0.25))
	for k in 7:
		var a := PI + (k + 0.5) * PI / 7.0
		var tip := c + Vector2.from_angle(a) * h * 0.95
		var side := Vector2.from_angle(a + PI / 2.0) * h * 0.2
		var mid := c.lerp(tip, 0.55)
		var col := Color(0.98, 0.7, 0.85).lerp(Color(0.92, 0.5, 0.72), fmod(k * 0.37, 1.0))
		ci.draw_colored_polygon(PackedVector2Array([c, mid + side, tip + side * 0.3, tip, tip - side * 0.3, mid - side]), col)
		ci.draw_line(c, tip, col.darkened(0.12), 3.0)   # nervura
	for k in 11:   # estames
		var a := PI + (k + 0.5) * PI / 11.0
		var tip := c + Vector2.from_angle(a) * h * (0.45 + 0.08 * absf(sin(k * 1.7)))
		ci.draw_line(c, tip, Color(0.95, 0.9, 0.6), 4.0)
		PedroDraw.dot(ci, tip, 12.0, Color(1.0, 0.75, 0.15))
		PedroDraw.dot(ci, tip + Vector2(-3, -4), 5.0, Color(1.0, 0.95, 0.55))


## Invasão: cápsulas alienígenas enormes caídas e espetadas nos morros, com
## brilho verde e colunas de fumaça subindo.
func _crashed_pods(ci: CanvasItem, w: float, h: float) -> void:
	var base := h * (GROUND_H - 0.03)
	for k in 4:
		var x := w * (0.15 + k * 0.24) + sin(k * 3.1) * w * 0.04
		var s := 0.8 + 0.4 * absf(sin(k * 2.2))
		var tilt := sin(k * 1.7) * 0.5
		for q in 6:   # fumaça
			PedroDraw.dot(ci, Vector2(x + sin(q * 1.3 + k) * 14.0 + q * 6.0, base - 60 * s - q * h * 0.06), (22.0 + q * 7.0) * s, Color(0.35, 0.3, 0.32, 0.35 - q * 0.04))
		ci.draw_set_transform(Vector2(x, base - 20 * s), tilt, Vector2(1.0, 1.0))
		PedroDraw.dot(ci, Vector2.ZERO, 70.0 * s, Color(0.4, 1.0, 0.35, 0.12))
		ci.draw_set_transform(Vector2(x, base - 20 * s), tilt, Vector2(0.62, 1.0))
		ci.draw_circle(Vector2.ZERO, 45.0 * s, Color(0.3, 0.2, 0.27))
		ci.draw_set_transform(Vector2.ZERO)
		for q in 3:   # frestas verdes
			var p := Vector2(x, base - 20 * s) + Vector2.from_angle(tilt - PI / 2.0) * (q - 1) * 22.0 * s
			ci.draw_line(p + Vector2.from_angle(tilt) * -22.0 * s, p + Vector2.from_angle(tilt) * 22.0 * s, Color(0.5, 1.0, 0.4, 0.9), 3.0)


## Planeta: torres de pedra finas e tortas, com pontas que brilham, e a
## colmeia deles (um cone enorme cheio de buracos) lá atrás.
func _alien_spires(ci: CanvasItem, w: float, h: float) -> void:
	var base := h * (GROUND_H - 0.02)
	var hc := Vector2(w * 0.7, base)   # a colmeia
	ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-w * 0.12, 0), hc + Vector2(-w * 0.03, -h * 0.5), hc + Vector2(w * 0.03, -h * 0.5), hc + Vector2(w * 0.12, 0)]), Color(0.28, 0.17, 0.32))
	for q in 8:
		var p := hc + Vector2(sin(q * 2.3) * w * 0.05 * (1.0 - q * 0.08), -h * 0.06 - q * h * 0.055)
		PedroDraw.dot(ci, p, 9.0 - q * 0.6, Color(0.1, 0.05, 0.12))
		PedroDraw.dot(ci, p + Vector2(1, 2), 3.0, Color(1.0, 0.85, 0.3, 0.8))
	for k in 8:
		var x := w * (k + 0.5) / 8.0 + sin(k * 2.9) * w * 0.04
		if absf(x - hc.x) < w * 0.1:
			continue
		var tall := h * (0.25 + 0.2 * absf(sin(k * 1.7)))
		var lean := sin(k * 3.3) * 30.0
		var col := Color(0.36, 0.22, 0.44).lerp(Color(0.25, 0.4, 0.5), fmod(k * 0.31, 1.0))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 22, base), Vector2(x - 6 + lean, base - tall), Vector2(x + 4 + lean, base - tall - 10), Vector2(x + 20, base)]), col)
		PedroDraw.dot(ci, Vector2(x + lean, base - tall - 4), 12.0, Color(0.4, 1.0, 0.85, 0.3))
		PedroDraw.dot(ci, Vector2(x + lean, base - tall - 4), 5.0, Color(0.7, 1.0, 0.95))


## Toca do Cérebro: paredes de carne com câmaras de ovos brilhando e veias.
func _flesh_walls(ci: CanvasItem, w: float, h: float) -> void:
	var gy0 := h * (0.6 - (OLD_H - GROUND_H))
	for k in 3:   # veias grossas atravessando
		var y := gy0 - h * (0.05 + k * 0.12)
		var pts := PackedVector2Array()
		for q in 11:
			pts.append(Vector2(w * q / 10.0, y + sin(q * 1.2 + k * 2.0) * h * 0.025))
		ci.draw_polyline(pts, Color(0.6, 0.25, 0.45), 9.0 - k * 2.0)
		ci.draw_polyline(pts, Color(0.85, 0.5, 1.0, 0.6), 2.5)
	for k in 5:   # câmaras com ovos
		var cx := w * (0.1 + k * 0.2) + sin(k * 2.3) * w * 0.03
		var cy := gy0 - h * (0.08 + 0.12 * absf(sin(k * 1.9)))
		var rw := w * (0.05 + 0.02 * absf(sin(k * 3.7)))
		ci.draw_set_transform(Vector2(cx, cy), 0.0, Vector2(1.0, 0.6))
		ci.draw_circle(Vector2.ZERO, rw * 1.1, Color(0.45, 0.15, 0.28))
		ci.draw_circle(Vector2.ZERO, rw, Color(0.15, 0.05, 0.1))
		ci.draw_set_transform(Vector2.ZERO)
		for q in 5:
			var ep := Vector2(cx + (q - 2) * rw * 0.33, cy + rw * 0.25 - absf(q - 2) * 3.0)
			PedroDraw.dot(ci, ep, rw * 0.2, Color(0.55, 0.75, 0.3))
			PedroDraw.dot(ci, ep + Vector2(-2, -2), rw * 0.07, Color(0.95, 1.0, 0.6, 0.8))


## Céu dos alienígenas: planeta (estrelas, duas luas), invasão (fim de tarde
## vermelho com fumaça e riscos de cápsulas) e a toca (teto de carne com
## veias penduradas que brilham).
func _alien_sky(ci: CanvasItem, w: float, h: float, sun: Vector2, sc: Color, gs: Dictionary) -> void:
	if gs.get("flesh", false):
		for k in 16:
			var x := w * (k + 0.5) / 16.0 + sin(k * 3.1) * 20.0
			var ln := h * (0.06 + 0.12 * absf(sin(k * 1.7)))
			var pts := PackedVector2Array()
			for q in 6:
				pts.append(Vector2(x + sin(q * 1.3 + k) * 7.0, ln * q / 5.0))
			ci.draw_polyline(pts, Color(0.55, 0.22, 0.38), 5.0)
			ci.draw_polyline(pts, Color(0.85, 0.45, 1.0, 0.5), 1.5)
			PedroDraw.dot(ci, pts[5], 5.0, Color(0.9, 0.55, 1.0, 0.8))
		return
	for st in _items.stars:
		if st[0].y < 0.55:
			PedroDraw.dot(ci, Vector2(st[0].x * w, st[0].y * h), st[1] * 0.9, Color(1.0, 0.95, 1.0, (0.35 if gs.get("alien", false) else 0.15) + st[1] * 0.2))
	if gs.get("alien", false):   # duas luas: uma grande verde-água com anel, uma pequena rosa
		for k in 3:
			PedroDraw.dot(ci, sun, 70.0 + k * 28.0, Color(sc, 0.06))
		PedroDraw.dot(ci, sun, 50.0, sc)
		for p in [Vector2(-14, -10), Vector2(12, 8), Vector2(-4, 18)]:
			PedroDraw.dot(ci, sun + p, 8.0, sc.darkened(0.15))
		ci.draw_set_transform(sun, -0.35, Vector2(1.0, 0.25))
		ci.draw_arc(Vector2.ZERO, 82.0, 0.0, TAU, 48, Color(0.85, 0.95, 1.0, 0.55), 5.0)
		ci.draw_set_transform(Vector2.ZERO)
		var m2 := Vector2(w * 0.22, h * 0.12)
		PedroDraw.dot(ci, m2, 34.0, Color(1.0, 0.55, 0.75, 0.12))
		PedroDraw.dot(ci, m2, 20.0, Color(1.0, 0.65, 0.8))
		return
	# invasão: sol vermelho baixo, riscos de cápsulas caindo, brilho no horizonte
	for k in 3:
		PedroDraw.dot(ci, sun, 70.0 + k * 30.0, Color(sc, 0.08))
	PedroDraw.dot(ci, sun, 46.0, sc)
	for k in 5:
		var p0 := Vector2(w * (0.1 + k * 0.2), h * (0.05 + 0.08 * absf(sin(k * 2.1))))
		var p1 := p0 + Vector2(-60.0 - k * 10.0, 90.0)
		ci.draw_line(p0, p1, Color(1.0, 0.7, 0.35, 0.5), 3.0)
		PedroDraw.dot(ci, p1, 5.0, Color(1.0, 0.9, 0.6))


## Geada: flocos de neve caindo devagar, balançando (partículas do Godot).
func _add_snow(l: Node2D) -> void:
	var p := GardenFX.make({"amount": 40, "lifetime": 10.0, "one_shot": false, "texture": GardenFX.tex("dot"),
		"dir": Vector2(0.15, 1.0), "spread": 20.0, "vel": Vector2(18, 40), "gravity": Vector2(4, 6),
		"scale": Vector2(0.25, 0.6), "box": Vector2(size.x * 0.6, 10.0), "preprocess": 10.0,
		"local_coords": true}, _fx_gpu())
	p.position = Vector2(size.x / 2.0, -size.y * 0.1)
	p.modulate = Color(1.0, 1.0, 1.0, 0.9)
	l.add_child(p)
