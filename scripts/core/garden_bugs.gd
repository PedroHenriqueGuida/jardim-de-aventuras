class_name GardenBugs
extends RefCounted
## Bichos e perigos das fases novas do Jardim (Grupo 1, fases 2 a 5).
##
## Os desenhos daqui são usados só para GERAR as imagens prontas (folhas de
## quadros em res://gerado/, tools/gerar_imagens.gd). No jogo cada bicho é uma
## imagem pronta; nada disto roda a cada quadro.
##
## Fase 2, Horta:
##   lagarta  anda pelo chão, devagar, leva mais tiros
##   lesminha rasteira (lesma): sempre lá embaixo, encostada na grama
##   minhoca  rasteira bem na base: sai da terra, fica um pouco e se esconde
##            (escondida não leva tiro) e aparece em outro lugar
##   Lagarta Gigante (chefão): corpo em gomos, cospe bolinhas de folha
##   perigo: o regador (uma faixa de gotas que cai; antes pisca o aviso)

const TYPES := {
	"lagarta": {"hp": 4, "r": 22.0, "speed": 72.0, "score": 25, "shoot": 0.0, "big": true},
	"lesminha": {"hp": 3, "r": 18.0, "speed": 42.0, "score": 20, "shoot": 0.0},
	"minhoca": {"hp": 2, "r": 16.0, "speed": 0.0, "score": 15, "shoot": 0.0},
	"minhoca_terra": {"hp": 2, "r": 15.0, "speed": 50.0, "score": 25, "shoot": 0.0},
	# Laguinho
	"mosquito": {"hp": 1, "r": 14.0, "speed": 150.0, "score": 15, "shoot": 2.6},
	"caramujo": {"hp": 5, "r": 18.0, "speed": 32.0, "score": 25, "shoot": 0.0},
	"sapo": {"hp": 6, "r": 24.0, "speed": 0.0, "score": 35, "shoot": 0.0, "big": true},
	# Árvore Velha
	"aranha": {"hp": 3, "r": 18.0, "speed": 60.0, "score": 25, "shoot": 3.2},
	"centopeia": {"hp": 3, "r": 18.0, "speed": 95.0, "score": 25, "shoot": 0.0},
	# Ninho no Alto
	"passarinho": {"hp": 3, "r": 22.0, "speed": 130.0, "score": 30, "shoot": 0.0, "big": true},
	"tatuzinho": {"hp": 3, "r": 17.0, "speed": 60.0, "score": 25, "shoot": 0.0},
	# Grupo 2 — Noite no Jardim
	"grilo": {"hp": 3, "r": 17.0, "speed": 150.0, "score": 25, "shoot": 0.0},
	"mariposa": {"hp": 2, "r": 20.0, "speed": 80.0, "score": 20, "shoot": 0.0},
	# Dia de Chuva
	"mede_palmo": {"hp": 3, "r": 19.0, "speed": 60.0, "score": 25, "shoot": 0.0},
	# Colmeia e Vespeiro
	"rola_mel": {"hp": 4, "r": 19.0, "speed": 55.0, "score": 30, "shoot": 0.0},
	"vespinha": {"hp": 2, "r": 17.0, "speed": 210.0, "score": 20, "shoot": 3.4},
	# Formigueiro por dentro
	"formiga_soldado": {"hp": 5, "r": 21.0, "speed": 70.0, "score": 35, "shoot": 0.0},
	"formiga_alada": {"hp": 2, "r": 18.0, "speed": 120.0, "score": 20, "shoot": 0.0},
	# Labirinto subterrâneo
	"larvinha": {"hp": 3, "r": 17.0, "speed": 0.0, "score": 25, "shoot": 0.0},
	"morceguinho": {"hp": 2, "r": 19.0, "speed": 140.0, "score": 25, "shoot": 0.0},
}
const BOSSES := {
	"lagarta_gigante": {"name": "Lagarta Gigante", "hp": 60, "r": 40.0, "score": 700},
	"sapo_guloso": {"name": "Sapo Guloso", "hp": 70, "r": 52.0, "score": 800},
	"aranha_tecela": {"name": "Aranha Tecelã", "hp": 80, "r": 50.0, "score": 900},
	"gaviao": {"name": "Gavião", "hp": 95, "r": 58.0, "score": 1000},
	"morcego": {"name": "Morcegão", "hp": 105, "r": 56.0, "score": 1100},
	"lesmao": {"name": "Lesmão de Lama", "hp": 115, "r": 58.0, "score": 1200},
	"vespa_rainha": {"name": "Vespa-Rainha", "hp": 125, "r": 54.0, "score": 1300},
	"besouro_rino": {"name": "Besouro-Rinoceronte", "hp": 135, "r": 56.0, "score": 1400},
	"toupeira": {"name": "Toupeira", "hp": 150, "r": 58.0, "score": 1600},
}
## Imagens a mais de um tipo (além de perfil/costas/frente): tatuzinho enrolado.
const EXTRA_VIEWS := {"tatuzinho": ["tatuzinho_bola"]}
## Bichos que cada chefão solta (as imagens deles já ficam prontas antes da luta).
const BOSS_SPAWNS := {"rainha": ["gosma"], "lagarta_gigante": ["lagarta", "minhoca"],
	"sapo_guloso": ["mosquito"], "aranha_tecela": ["aranha"], "gaviao": ["passarinho"], "morcego": ["mariposa"], "lesmao": ["lesminha"], "vespa_rainha": ["vespinha"],
	"besouro_rino": ["formiga_soldado"], "toupeira": ["larvinha", "morceguinho"]}
## Penduradas num fio que vem lá de cima (o fio é uma linha só por bicho).
const THREAD := ["aranha", "aranha_tecela"]
const GROUND := ["lagarta", "lesminha", "minhoca", "minhoca_terra", "caramujo", "sapo", "centopeia", "tatuzinho", "grilo", "mede_palmo", "rola_mel", "formiga_soldado", "larvinha"]
## Parte de cada tipo que é "rasteira" (sempre na base da tela).
const LOW := {"lesminha": 1.0, "minhoca": 1.0, "minhoca_terra": 1.0, "caramujo": 1.0, "centopeia": 1.0, "tatuzinho": 1.0, "grilo": 1.0, "mede_palmo": 1.0, "rola_mel": 1.0, "formiga_soldado": 1.0, "larvinha": 1.0}
const COLORS := {
	"lagarta": Color(0.5, 0.85, 0.3), "lesminha": Color(0.85, 0.6, 0.35), "minhoca": Color(1.0, 0.6, 0.65),
	"lagarta_gigante": Color(0.45, 0.8, 0.28),
	"mosquito": Color(0.75, 0.7, 0.6), "caramujo": Color(0.85, 0.65, 0.4), "sapo": Color(0.4, 0.8, 0.35),
	"sapo_guloso": Color(0.35, 0.75, 0.3),
	"aranha": Color(0.55, 0.45, 0.6), "centopeia": Color(0.9, 0.45, 0.2), "aranha_tecela": Color(0.6, 0.4, 0.7),
	"passarinho": Color(0.45, 0.7, 1.0), "tatuzinho": Color(0.6, 0.62, 0.7), "gaviao": Color(0.75, 0.55, 0.35),
	"grilo": Color(0.55, 0.62, 0.3), "mariposa": Color(0.85, 0.78, 0.6), "morcego": Color(0.55, 0.45, 0.7),
	"mede_palmo": Color(0.6, 0.85, 0.3), "lesmao": Color(0.6, 0.48, 0.32),
	"rola_mel": Color(0.3, 0.55, 0.65), "vespinha": Color(1.0, 0.8, 0.2), "vespa_rainha": Color(1.0, 0.7, 0.15),
	"formiga_soldado": Color(0.75, 0.25, 0.15), "formiga_alada": Color(0.55, 0.3, 0.2), "besouro_rino": Color(0.45, 0.3, 0.2),
	"larvinha": Color(0.95, 0.9, 0.78), "morceguinho": Color(0.5, 0.42, 0.62), "toupeira": Color(0.4, 0.38, 0.42),
}
## Tipos desenhados de perfil que se viram para o jogador (e não para onde andam).
const FACE_SHIP := ["mosquito", "sapo_guloso"]


static func color_of(type: String):
	var c = COLORS.get(type.get_slice("_costas", 0).get_slice("_frente", 0), null)
	return c if c != null else GardenBugs3.color_of(type)


# ================================================================ movimento

static func update(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> bool:
	var sp: float = float(m.types[e.type].speed)
	match e.type:
		"lagarta":
			# anda num zigue-zague preguiçoso, parando de vez em quando
			e.vel = e.vel.rotated(sin(m.time * 0.9 + e.seed) * delta * 2.4)   # vira bastante: anda pelo chão todo
			var go := 0.35 + 0.65 * maxf(0.0, sin(m.time * 1.6 + e.seed))
			e.vel = e.vel.normalized() * sp * go if e.vel.length() > 0.1 else Vector2.RIGHT * sp
		"lesminha":
			# quase só de lado, bem devagar
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			e.vel = Vector2(signf(e.vel.x) * sp * (0.7 + 0.3 * sin(m.time * 2.0 + e.seed)), depth_wander(m, e, sp))
		"minhoca", "larvinha":
			_worm(m, e, delta, area)
		"minhoca_terra":   # rasteja de lado lá embaixo da terra
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			e.vel = Vector2(signf(e.vel.x) * sp * (0.6 + 0.4 * absf(sin(m.time * 2.0 + e.seed))), 0.0)
		"mosquito":
			_mosquito_move(m, e, delta, area, ship)
		"caramujo":
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			e.vel = Vector2(signf(e.vel.x) * sp, depth_wander(m, e, sp))
		"sapo":
			_frog(m, e, delta, area, ship)
		"aranha":
			# desce e sobe no fio (ioiô), balançando de leve para os lados
			if not e.has("ax"):
				e.ax = e.pos.x
			e.ay = float(e.get("ay", 0.3)) + delta * 0.25
			var depth := area.size.y * (0.25 + 0.3 * (0.5 + 0.5 * sin(float(e.ay) * 1.6 + e.seed)))
			e.goal = Vector2(float(e.ax) + sin(m.time * 0.9 + e.seed) * 30.0, area.position.y + depth)
			e.vel = (e.goal - e.pos) * 3.0
			e.ax = float(e.ax) + sin(m.time * 0.3 + e.seed) * delta * 40.0
		"passarinho":
			# voa em ondas e, de vez em quando, dá um mergulho no jogador
			e.goal_t -= delta
			var diving: bool = e.get("dive", 0.0) > 0.0
			if diving:
				e.dive = float(e.dive) - delta
				e.vel = e.vel.lerp((ship - e.pos).normalized() * sp * 2.4, delta * 2.5)
			else:
				if e.goal_t <= 0.0:
					e.goal_t = m.rng.randf_range(1.5, 3.0)
					e.goal = Vector2(m.rng.randf_range(area.position.x + 60, area.end.x - 60), m.rng.randf_range(area.position.y + 40, area.position.y + area.size.y * 0.5))
					if m.rng.randf() < 0.35 and e.t > 2.0:
						e.dive = 1.1
				e.vel = e.vel.lerp((e.goal - e.pos).limit_length(sp) + Vector2(0, sin(m.time * 3.0 + e.seed) * 40.0), delta * 2.0)
		"grilo":
			# fica paradinho e de repente dá um pulo comprido (para a frente ou
			# para o fundo do chão); no ar sobe e desce (e.hop: altura do pulo)
			e.ht = float(e.get("ht", m.rng.randf_range(0.4, 1.4))) - delta
			if float(e.get("hj", 0.0)) > 0.0:   # pulando
				e.hj = float(e.hj) - delta
				var k: float = 1.0 - float(e.hj) / 0.45
				e.hop = sin(clampf(k, 0.0, 1.0) * PI) * e.r * 2.2
				if e.hj <= 0.0:
					e.hop = 0.0
					e.vel = Vector2.ZERO
					e.ht = m.rng.randf_range(0.6, 1.6)
			else:
				e.vel = Vector2.ZERO
				if e.ht <= 0.0:
					e.hj = 0.45
					var dir: Vector2 = Vector2(1.0 if m.rng.randf() < 0.5 else -1.0, m.rng.randf_range(-0.5, 0.5))
					if ship.x != INF and m.rng.randf() < 0.4:   # às vezes pula na direção do jogador
						dir.x = signf(ship.x - e.pos.x) if absf(ship.x - e.pos.x) > 10.0 else dir.x
					e.vel = dir.normalized() * sp * 2.2
		"mede_palmo":
			# lagarta mede-palmo: dobra o corpo num arco e estica (anda aos
			# pulinhos, só na hora em que estica), no ritmo da própria imagem
			var at: float = m.time + float(int(float(e.seed) * 7.0)) * EnemySprites.PERIOD / EnemySprites.FRAMES
			var go := maxf(0.0, cos(at * 4.0))
			if absf(e.vel.x) < 1.0 and e.get("dx", 0.0) == 0.0:
				e.dx = 1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0
			var dx := float(e.get("dx", 1.0))
			if absf(e.vel.x) > 1.0:
				dx = signf(e.vel.x)
				e.dx = dx
			e.vel = Vector2(dx * sp * 2.4 * go + 0.001 * dx, depth_wander(m, e, sp) * go)
		"rola_mel":
			# besourinho empurrando uma bola de mel: anda de lado, para, empurra de novo
			if absf(e.vel.x) < 1.0 and float(e.get("dx", 0.0)) == 0.0:
				e.dx = 1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0
			if absf(e.vel.x) > 1.0:
				e.dx = signf(e.vel.x)
			var push := 0.25 + 0.75 * maxf(0.0, sin(m.time * 1.3 + e.seed))
			e.vel = Vector2(float(e.dx) * sp * push + 0.001 * float(e.dx), depth_wander(m, e, sp) * 0.5)
		"vespinha":
			# esquadrilha: voam em "V" de 3, atravessando a tela juntas em onda
			# (a posição sai do relógio: todas da mesma esquadrilha andam juntas)
			var g := int(float(e.seed) * 3.0) % 3          # qual esquadrilha
			var slot := int(float(e.seed) * 7.0) % 3       # lugar no "V"
			var dirx := 1.0 if g != 1 else -1.0
			var span := area.size.x + 300.0
			var x0 := fposmod(m.time * sp * dirx + g * 420.0 - slot * 55.0 * dirx, span) - 150.0
			var y0 := area.position.y + area.size.y * (0.16 + 0.14 * g) + absf(slot - 1) * -28.0 + float(slot) * 0.0
			y0 += sin(m.time * 1.6 + g) * area.size.y * 0.08
			var target := Vector2(area.position.x + x0, y0 + (30.0 if slot != 1 else 0.0))
			if target.distance_to(e.pos) > 260.0:   # deu a volta na tela: pula para o outro lado
				e.pos = target
			e.vel = (target - e.pos) / maxf(delta, 0.001)
			e.vel = e.vel.limit_length(sp * 3.0)
		"formiga_soldado":
			# patrulha devagar; se o inseto passa baixinho perto, dispara de lado nele
			e.fs = float(e.get("fs", 0.0)) - delta
			if e.fs > 0.0:   # correndo
				e.vel = Vector2(float(e.get("fdx", 1.0)) * sp * 3.4, 0.0)
			else:
				if absf(e.vel.x) < 1.0:
					e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
				e.vel = Vector2(signf(e.vel.x) * sp, depth_wander(m, e, sp))
				if e.fs < -1.6 and absf(ship.x - e.pos.x) < 280.0 and ship.y > e.pos.y - 160.0:
					e.fs = 0.8
					e.fdx = signf(ship.x - e.pos.x)
		"formiga_alada":
			# voa em zigue-zague nervoso, em bando
			e.goal_t -= delta
			if e.goal_t <= 0.0:
				e.goal_t = m.rng.randf_range(0.6, 1.3)
				e.goal = ship.lerp(Vector2(m.rng.randf_range(area.position.x, area.end.x), m.rng.randf_range(area.position.y, area.position.y + area.size.y * 0.6)), 0.6)
			e.vel = e.vel.lerp((e.goal - e.pos).limit_length(sp) + Vector2(sin(m.time * 9.0 + e.seed) * 60.0, 0), delta * 3.0)
		"morceguinho":
			# voa em ondas e de vez em quando dá um rasante no jogador
			e.goal_t -= delta
			if float(e.get("dive", 0.0)) > 0.0:
				e.dive = float(e.dive) - delta
				e.vel = e.vel.lerp((ship - e.pos).normalized() * sp * 2.3, delta * 2.5)
			else:
				if e.goal_t <= 0.0:
					e.goal_t = m.rng.randf_range(1.2, 2.4)
					e.goal = Vector2(m.rng.randf_range(area.position.x + 60, area.end.x - 60), m.rng.randf_range(area.position.y + 40, area.position.y + area.size.y * 0.5))
					if m.rng.randf() < 0.4 and e.t > 2.0:
						e.dive = 1.0
				e.vel = e.vel.lerp((e.goal - e.pos).limit_length(sp) + Vector2(0, sin(m.time * 8.0 + e.seed) * 50.0), delta * 2.0)
		"mariposa":
			# atraída pela luz do inseto: chega perto e fica rodeando, tremendo
			# as asas; de vez em quando dá uma volta maior
			var to: Vector2 = ship - e.pos
			var orbit := 110.0 + 40.0 * sin(m.time * 0.7 + e.seed)
			var tang := Vector2(-to.y, to.x).normalized() * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			var want: Vector2 = to.normalized() * (to.length() - orbit) * 1.2 + tang * sp
			want += Vector2(sin(m.time * 5.0 + e.seed) * 50.0, cos(m.time * 6.3 + e.seed) * 40.0)
			e.vel = e.vel.lerp(want.limit_length(sp * 1.6), delta * 2.2)
		"tatuzinho":
			# anda na base e às vezes se enrola (bolinha: os tiros não entram)
			e.rt = float(e.get("rt", m.rng.randf_range(2.0, 4.0))) - delta
			if e.get("roll", false):
				e.vel = e.vel.lerp(Vector2(signf(e.vel.x) * sp * 2.2, 0.0), delta * 3.0)   # rola mais rápido
				e.spin += e.vel.x * delta / maxf(1.0, e.r)
				if e.rt <= 0.0:
					e.roll = false
					e.hide = false
					e.rt = m.rng.randf_range(2.5, 4.5)
			else:
				if absf(e.vel.x) < 1.0:
					e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
				e.vel = Vector2(signf(e.vel.x) * sp, depth_wander(m, e, sp))
				if e.rt <= 0.0:
					e.roll = true
					e.hide = true   # enrolado: não leva tiro
					e.rt = m.rng.randf_range(1.4, 2.2)
		"centopeia":
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			e.vel = Vector2(signf(e.vel.x) * sp * (0.8 + 0.4 * absf(sin(m.time * 1.3 + e.seed))), depth_wander(m, e, sp))
		_:
			return false
	return true


## Sapo: fica parado, de vez em quando dá um pulinho pelo chão, e estica a
## língua no jogador quando ele chega perto (antes infla a bochecha: aviso).
static func _frog(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> void:
	e.vel = e.vel.lerp(Vector2.ZERO, minf(1.0, delta * 4.0))
	e.hop_t = float(e.get("hop_t", m.rng.randf_range(1.5, 3.5))) - delta
	if e.hop_t <= 0.0:
		e.hop_t = m.rng.randf_range(2.5, 4.5)
		e.vel = Vector2(m.rng.randf_range(-1.0, 1.0), m.rng.randf_range(-0.4, 0.4)).normalized() * 180.0
	e.face = -1.0 if ship.x < e.pos.x else 1.0
	e.cool -= delta
	if e.cool <= 0.0 and e.t > 1.2 and m.ship_alive() and e.pos.distance_to(ship) < 420.0:
		e.cool = m.rng.randf_range(3.5, 5.0)
		tongue(m, e, (ship - e.pos).normalized(), 0.7, 380.0)


## Mosquito: fica um tempo parado no ar, indo devagar de um lado para o outro
## e tremendo; aí dispara rápido para outro ponto e chega com um tranco
## elástico (passa um pouco do ponto e volta).
const MQ_DASH_SPEED := 620.0   ## px/s médios da arrancada (no pico ~2x isso: rápido, mas dá para ver)


static func _mosquito_move(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> void:
	if not e.has("mq_to"):   # começa parado onde nasceu
		e.mq_from = e.pos
		e.mq_to = e.pos
		e.mq_k = 1.0
		e.mq_dur = 0.4
		e.goal_t = m.rng.randf_range(0.6, 1.2)
		if e.vel.length() > 1.0:   # cuspido pelo sapo: sai disparado da boca
			e.mq_to = (e.pos + e.vel.normalized() * 110.0).clamp(area.position + Vector2(30, 30), area.end - Vector2(30, 30))
			e.mq_k = 0.0
			e.mq_dur = 0.45
	var anchor: Vector2
	if float(e.mq_k) < 1.0:   # arrancada até o ponto novo
		e.mq_k = minf(1.0, float(e.mq_k) + delta / float(e.mq_dur))
		anchor = Vector2(e.mq_from).lerp(Vector2(e.mq_to), _dash_ease(float(e.mq_k)))
	else:   # pairando
		anchor = e.mq_to
		e.goal_t -= delta
		if e.goal_t <= 0.0:
			var roll: float = m.rng.randf()
			var to: Vector2
			if roll < 0.18:   # de vez em quando: viagem longa, quase atravessando a tela
				var left: bool = e.pos.x > area.get_center().x
				to = Vector2(area.position.x + area.size.x * (m.rng.randf_range(0.05, 0.18) if left else m.rng.randf_range(0.82, 0.95)),
					m.rng.randf_range(area.position.y + area.size.y * 0.1, area.position.y + area.size.y * 0.65))
			elif roll < 0.55:   # perto do jogador
				to = ship + Vector2(m.rng.randf_range(-160, 160), m.rng.randf_range(-120, 60))
			else:
				to = Vector2(m.rng.randf_range(area.position.x, area.end.x), m.rng.randf_range(area.position.y, area.position.y + area.size.y * 0.6))
			to = to.clamp(area.position + Vector2(30, 30), area.end - Vector2(30, 30))
			e.mq_from = e.mq_to
			e.mq_to = to
			e.mq_k = 0.0
			e.mq_dur = clampf(Vector2(e.mq_from).distance_to(to) / MQ_DASH_SPEED, 0.35, 1.5)
			e.goal_t = m.rng.randf_range(0.7, 1.5)
	# de lado a lado devagar, tremendo para cima e para baixo
	var hover := Vector2(sin(m.time * 1.7 + e.seed) * 26.0, sin(m.time * 14.0 + e.seed) * 5.0 + sin(m.time * 2.3 + e.seed) * 8.0)
	e.vel = (anchor + hover - e.pos) / maxf(delta, 0.001)
	e.vel = e.vel.limit_length(1600.0)


## Arrancada: acelera e freia macio até passar 10% do ponto, e volta (o
## "elástico"). A velocidade máxima fica só ~2x a média (antes, 5x: no
## navegador com poucos quadros ele parecia se teletransportar).
static func _dash_ease(x: float) -> float:
	const OVER := 0.1
	if x < 0.75:
		var u := x / 0.75
		return (1.0 + OVER) * u * u * (3.0 - 2.0 * u)
	var w := (x - 0.75) / 0.25
	return 1.0 + OVER - OVER * w * w * (3.0 - 2.0 * w)


## 0 → 1 passando um pouco do 1 e voltando (o "elástico" da chegada).
static func _ease_out_back(x: float) -> float:
	const C1 := 2.0
	const C3 := C1 + 1.0
	return 1.0 + C3 * pow(x - 1.0, 3.0) + C1 * pow(x - 1.0, 2.0)


## O sapo está com a língua de fora (aviso ou esticada)? Aí ele não sai do lugar.
static func tongue_out(m, e: Dictionary) -> bool:
	for l in m.lasers:
		if l.get("tongue", false) and is_same(l.get("owner"), e):
			return true
	return false


## Língua de sapo: um "laser" cor-de-rosa que sai da boca, com aviso antes.
static func tongue(m, e: Dictionary, dir: Vector2, warn: float, length: float, from := Vector2.INF) -> void:
	m.lasers.append({"from": e.pos if from == Vector2.INF else from, "dir": dir, "t": 0.0, "warn": warn, "dur": 0.35, "hit_windows": true,
		"owner": e, "len": length, "tongue": true})


## Rasteiros também vão para o fundo e voltam para a frente (dentro da faixa
## deles lá embaixo), como a formiga faz: não ficam numa fileira só.
static func depth_wander(m, e: Dictionary, sp: float) -> float:
	return sin(m.time * 0.55 + e.seed * 1.7) * sp * 0.7


## Minhoca: sai da terra (0,4 s), fica de fora, se esconde (0,4 s), fica
## escondida e aparece em outro ponto da base. Escondida: não leva tiro, não encosta.
static func _worm(m, e: Dictionary, delta: float, area: Rect2) -> void:
	e.vel = Vector2.ZERO
	var st := str(e.get("wst", "sai"))
	e.wt = float(e.get("wt", 0.0)) + delta
	match st:
		"sai":
			e.pop = clampf(float(e.wt) / 0.4, 0.0, 1.0)
			if e.wt >= 0.4:
				e.wst = "fora"
				e.wt = 0.0
				e.wlen = m.rng.randf_range(2.2, 3.8)
		"fora":
			e.pop = 1.0
			if e.wt >= float(e.get("wlen", 3.0)):
				e.wst = "entra"
				e.wt = 0.0
		"entra":
			e.pop = 1.0 - clampf(float(e.wt) / 0.4, 0.0, 1.0)
			if e.wt >= 0.4:
				e.wst = "escondida"
				e.wt = 0.0
				e.wlen = m.rng.randf_range(1.2, 2.6)
		"escondida":
			e.pop = 0.0
			if e.wt >= float(e.get("wlen", 2.0)):
				# outro buraco, longe do de antes
				var g: Vector2 = e.gpos
				g.x = clampf(g.x + m.rng.randf_range(160.0, 420.0) * (1.0 if m.rng.randf() < 0.5 else -1.0),
					area.position.x + e.r0 + 10.0, area.end.x - e.r0 - 10.0)
				e.gpos = g
				e.wst = "sai"
				e.wt = 0.0
	e.hide = float(e.get("pop", 0.0)) < 0.5


static func hidden(e: Dictionary) -> bool:
	return e.get("hide", false)


# ================================================================ chefão

static func update_boss(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2, _rate: float, to_ship: Vector2) -> bool:
	match e.type:
		"lagarta_gigante":
			# serpenteia pela metade de baixo (é uma lagarta: não sobe muito)
			var c := area.get_center()
			e.goal = c + Vector2(sin(m.time * 0.55) * area.size.x * 0.38, area.size.y * 0.08 + sin(m.time * 1.1) * area.size.y * 0.22)
			e.max_speed = 200.0 if e.phase == 1 else 260.0
			_trail(e, 11, 20.0)
			if e.cool <= 0.0:   # cospe bolinhas de folha em leque
				e.cool = 2.3
				var n := 7 if e.phase == 1 else 11
				for k in n:
					var a := (k - (n - 1) / 2.0) * 0.2
					m._shoot(e.pos, to_ship.rotated(a) * 190.0, Color(0.55, 0.95, 0.3), 7.0)
			if e.cool2 <= 0.0:
				e.cool2 = 6.0 if e.phase == 1 else 4.2
				for k in 2:   # chama lagartinhas (e minhocas, se estiver brava)
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						var t := "minhoca" if (e.phase == 2 and k == 1) else "lagarta"
						m.spawn_enemy(t, e.pos + Vector2(-40 + 80 * k, 30), 0.0).t = 0.2
		"sapo_guloso":
			# voa carregado por um monte de moscões (desenhados embaixo dele):
			# passeia balançando pela tela, estica a língua, solta bolhas e
			# de vez em quando cospe mosquitinhos chatos
			# vira para o jogador, mas com folga (não fica trocando quando ele
			# passa por cima) e nunca com a língua de fora: ela sai da boca
			if not tongue_out(m, e) and absf(ship.x - e.pos.x) > e.r * 0.5:
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			e.wt = float(e.get("wt", 0.0)) - delta
			if e.wt <= 0.0:
				e.wt = m.rng.randf_range(2.0, 3.5)
				e.wgoal = Vector2(m.rng.randf_range(area.position.x + 110, area.end.x - 110),
					m.rng.randf_range(area.position.y + area.size.y * 0.25, area.position.y + area.size.y * 0.7))
			var wob := Vector2(sin(m.time * 2.3) * 22.0, sin(m.time * 3.1) * 16.0)   # os moscões não voam firmes
			e.goal = Vector2(e.get("wgoal", e.pos)) + wob
			e.max_speed = 150.0 if e.phase == 1 else 210.0
			if e.cool <= 0.0:   # língua: só para o lado em que ele está olhando
				e.cool = 2.6 if e.phase == 1 else 1.8
				var td := to_ship
				if td.x * float(e.get("face", 1.0)) < 0.0 or td == Vector2.ZERO:
					td = Vector2(float(e.get("face", 1.0)) * 0.3, 1.0 if to_ship.y >= 0.0 else -1.0).normalized()
				tongue(m, e, td, 0.75, 620.0, e.pos + Vector2(float(e.get("face", 1.0)) * e.r * 0.55, -e.r * 0.05))
			if e.cool2 <= 0.0:   # bolhas d'água em leque
				e.cool2 = 3.4 if e.phase == 1 else 2.4
				for k in 5:
					m._shoot(e.pos, to_ship.rotated((k - 2) * 0.28) * 170.0, Color(0.6, 0.85, 1.0), 8.0)
			e.mq = float(e.get("mq", 3.0)) - delta
			if e.mq <= 0.0:   # mosquitinhos saindo da boca
				e.mq = m.rng.randf_range(4.0, 6.0) if e.phase == 1 else m.rng.randf_range(2.6, 4.0)
				var mouth: Vector2 = e.pos + Vector2(float(e.face) * e.r * 0.55, -e.r * 0.05)
				for k in (1 if e.phase == 1 else 2):
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						var q: Dictionary = m.spawn_enemy("mosquito", mouth, 0.0)
						q.t = 0.25
						q.vel = Vector2(float(e.face) * 160.0, -40.0 + 80.0 * k)
		"aranha_tecela":
			# passeia lá em cima pendurada; de vez em quando desce num bote
			var st := str(e.get("ast", "alto"))
			e.at = float(e.get("at", 4.0)) - delta
			if st == "alto":
				e.goal = Vector2(area.get_center().x + sin(m.time * 0.45) * area.size.x * 0.36, area.position.y + e.r + 40.0)
				e.max_speed = 200.0
				if e.at <= 0.0:
					e.ast = "bote"
					e.at = 1.6
					e.by = clampf(ship.y, area.position.y + area.size.y * 0.35, area.end.y - 80.0)
			else:
				e.goal = Vector2(e.pos.x + (ship.x - e.pos.x) * 0.02, float(e.by) if e.at > 0.8 else area.position.y + e.r + 40.0)
				e.max_speed = 420.0
				if e.at <= 0.0:
					e.ast = "alto"
					e.at = m.rng.randf_range(4.0, 6.0) if e.phase == 1 else m.rng.randf_range(2.6, 4.0)
			if e.cool <= 0.0:   # bolinhas de teia em leque para baixo
				e.cool = 1.9
				for k in 6:
					m._shoot(e.pos, Vector2.DOWN.rotated((k - 2.5) * 0.3) * 175.0, Color(0.95, 0.95, 1.0), 6.0)
			if e.cool2 <= 0.0:   # tece uma teia nova no ar e solta aranhinhas
				e.cool2 = 5.5 if e.phase == 1 else 3.8
				add_web(m, Vector2(m.rng.randf_range(area.position.x + 100, area.end.x - 100), m.rng.randf_range(area.position.y + area.size.y * 0.3, area.position.y + area.size.y * 0.7)))
				if m.enemies.size() < PedroMission.MAX_ENEMIES:
					m.spawn_enemy("aranha", e.pos + Vector2(m.rng.randf_range(-60, 60), 30), 0.0).t = 0.2
		"gaviao":
			# plana em círculos lá em cima; mergulha cruzando a tela e volta
			var st := str(e.get("gst", "alto"))
			e.gt = float(e.get("gt", 3.5)) - delta
			if st == "alto":
				e.goal = Vector2(area.get_center().x + cos(m.time * 0.6) * area.size.x * 0.35, area.position.y + e.r + 30.0 + sin(m.time * 1.2) * 30.0)
				e.max_speed = 260.0
				if e.cool <= 0.0:   # penas em leque
					e.cool = 2.2 if e.phase == 1 else 1.6
					for k in 7:
						m._shoot(e.pos, to_ship.rotated((k - 3) * 0.18) * 200.0, Color(0.85, 0.7, 0.5), 6.0)
				if e.gt <= 0.0:
					e.gst = "mergulho"
					e.gt = 1.4
					var left: bool = e.pos.x > area.get_center().x
					e.gx = area.position.x + 60.0 if left else area.end.x - 60.0
					e.gy = clampf(ship.y + 40.0, area.position.y + area.size.y * 0.4, area.end.y - 60.0)
			else:
				e.goal = Vector2(float(e.gx), float(e.gy)) if e.gt > 0.5 else Vector2(float(e.gx), area.position.y + e.r + 30.0)
				e.max_speed = 620.0
				e.accel = 6.0
				if e.gt <= 0.0:
					e.gst = "alto"
					e.accel = 2.0
					e.gt = m.rng.randf_range(4.0, 6.0) if e.phase == 1 else m.rng.randf_range(2.8, 4.0)
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						m.spawn_enemy("passarinho", e.pos, 0.0).t = 0.2
						if e.phase == 2 and m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("passarinho", e.pos + Vector2(40, 0), 0.0).t = 0.2
		"vespa_rainha":
			# Vespa-Rainha: paira lá em cima soltando ferrões em leque; de vez
			# em quando avisa (fica tremendo) e dá uma investida reta no
			# jogador; chama esquadrilhas de vespinhas
			var st := str(e.get("vst", "alto"))
			e.vt = float(e.get("vt", 3.5)) - delta
			if absf(ship.x - e.pos.x) > e.r * 0.5 and st != "investida":
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			match st:
				"alto":
					e.goal = Vector2(area.get_center().x + sin(m.time * 0.5) * area.size.x * 0.34, area.position.y + e.r + 50.0 + sin(m.time * 1.7) * 25.0)
					e.max_speed = 240.0
					e.accel = 2.0
					if e.cool <= 0.0:
						e.cool = 2.0 if e.phase == 1 else 1.5
						for k in 5:
							m._shoot(e.pos + Vector2(0, e.r * 0.5), to_ship.rotated((k - 2) * 0.16) * 230.0, Color(1.0, 0.85, 0.3), 5.0)
					if e.vt <= 0.0:
						e.vst = "mira"
						e.vt = 0.8
						e.vto = ship
				"mira":   # treme no lugar: vai investir!
					e.goal = e.pos + Vector2(sin(m.time * 60.0) * 6.0, 0)
					e.max_speed = 80.0
					if e.vt <= 0.0:
						e.vst = "investida"
						e.vt = 0.9
						var vto: Vector2 = e.get("vto", ship)
						e.vgo = e.pos + (vto - e.pos).normalized() * minf(900.0, e.pos.distance_to(vto) + 220.0)
				"investida":
					e.goal = e.get("vgo", e.pos)
					e.max_speed = 760.0
					e.accel = 7.0
					if e.vt <= 0.0:
						e.vst = "alto"
						e.accel = 2.0
						e.vt = m.rng.randf_range(4.0, 5.5) if e.phase == 1 else m.rng.randf_range(2.8, 3.8)
						for q in (2 if e.phase == 1 else 3):
							if m.enemies.size() < PedroMission.MAX_ENEMIES:
								m.spawn_enemy("vespinha", e.pos + Vector2(-50 + 50 * q, -20), 0.0).t = 0.2
		"besouro_rino":
			# Besouro-Rinoceronte: anda pesado pela metade de baixo; bate o pé
			# (treme e a terra cai do teto) e dá uma chifrada correndo de lado
			var st := str(e.get("rst", "anda"))
			e.rt = float(e.get("rt", 3.0)) - delta
			match st:
				"anda":
					e.goal = Vector2(area.get_center().x + sin(m.time * 0.45) * area.size.x * 0.34, area.position.y + area.size.y * 0.66)
					e.max_speed = 140.0
					e.accel = 2.0
					if absf(e.vel.x) > 3.0:
						e.face = signf(e.vel.x)
					if e.cool <= 0.0:   # espinhos do chifre em leque
						e.cool = 2.3 if e.phase == 1 else 1.7
						var horn: Vector2 = e.pos + Vector2(float(e.get("face", 1.0)) * e.r * 0.9, -e.r * 0.5)
						for k in 5:
							m._shoot(horn, (ship - horn).normalized().rotated((k - 2) * 0.2) * 210.0, Color(0.85, 0.7, 0.45), 6.0)
					if e.rt <= 0.0:
						e.rst = "pisa"
						e.rt = 0.9
						e.face = -1.0 if ship.x < e.pos.x else 1.0
				"pisa":   # treme no lugar e derruba terra do teto
					e.goal = e.pos + Vector2(sin(m.time * 50.0) * 5.0, 0)
					e.max_speed = 60.0
					if e.rt <= 0.0:
						e.rst = "chifrada"
						e.rt = 1.3
						_cave_in(m, area, 3 if e.phase == 1 else 5)
				"chifrada":
					e.goal = Vector2(area.position.x + 80.0 if float(e.face) < 0.0 else area.end.x - 80.0, e.pos.y)
					e.max_speed = 640.0
					e.accel = 6.0
					if e.rt <= 0.0:
						e.rst = "anda"
						e.accel = 2.0
						e.rt = m.rng.randf_range(4.0, 5.5) if e.phase == 1 else m.rng.randf_range(2.8, 3.8)
						if e.phase == 2 and m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("formiga_soldado", e.pos + Vector2(-float(e.face) * 60.0, 20.0), 0.0).t = 0.2
		"toupeira":
			# Toupeira: cava por baixo (escondida: não leva tiro), aparece num
			# montinho perto do jogador, joga terra para todo lado e cava de novo
			var st := str(e.get("tst", "fora"))
			e.tt = float(e.get("tt", 3.5)) - delta
			match st:
				"fora":
					e.hide = false
					e.goal = e.pos
					e.max_speed = 40.0
					if e.cool <= 0.0:
						e.cool = 1.4 if e.phase == 1 else 1.0
						var n := 9 if e.phase == 1 else 13
						for k in n:   # leque de torrões para cima e para os lados
							var a := -PI + PI * (k + 0.5) / n
							m._shoot(e.pos + Vector2(0, -e.r * 0.4), Vector2.from_angle(a) * 190.0, Color(0.5, 0.36, 0.22), 7.0)
					if e.tt <= 0.0:
						e.tst = "cava"
						e.tt = 0.6
				"cava":   # afundando
					e.dig = clampf(float(e.get("dig", 0.0)) + delta / 0.6, 0.0, 1.0)
					if e.tt <= 0.0:
						e.tst = "baixo"
						e.hide = true
						e.tt = 1.6 if e.phase == 1 else 1.1
						e.mto = Vector2(clampf(ship.x + m.rng.randf_range(-120.0, 120.0), area.position.x + 80.0, area.end.x - 80.0),
							clampf(ship.y + 60.0, area.position.y + area.size.y * 0.55, area.end.y - 70.0))
				"baixo":   # anda por baixo da terra até o montinho novo
					e.hide = true
					e.dig = 1.0
					e.goal = e.get("mto", e.pos)
					e.max_speed = 520.0
					if e.tt <= 0.0:
						e.tst = "sobe"
						e.tt = 0.5
				"sobe":
					e.hide = false
					e.dig = clampf(float(e.get("dig", 1.0)) - delta / 0.5, 0.0, 1.0)
					e.goal = e.pos
					if e.tt <= 0.0:
						e.tst = "fora"
						e.dig = 0.0
						e.tt = m.rng.randf_range(2.6, 3.6) if e.phase == 1 else m.rng.randf_range(1.8, 2.6)
						if e.phase == 2:   # brava: chama morceguinhos e larvinhas
							for q in 2:
								if m.enemies.size() < PedroMission.MAX_ENEMIES:
									m.spawn_enemy("morceguinho" if q == 0 else "larvinha", e.pos + Vector2(-60 + 120 * q, -20), 0.0).t = 0.2
		"lesmao":
			# Lesmão de Lama: escorrega pela metade de baixo, deixa um rastro de
			# baba (gruda: o inseto fica lento em cima dela) e cospe bolas de lama
			var c := area.get_center()
			e.goal = Vector2(c.x + sin(m.time * 0.35) * area.size.x * 0.38, area.position.y + area.size.y * (0.62 + 0.08 * sin(m.time * 0.8)))
			e.max_speed = 120.0 if e.phase == 1 else 170.0
			e.face = -1.0 if e.vel.x < -3.0 else (1.0 if e.vel.x > 3.0 else float(e.get("face", 1.0)))
			e.sl = float(e.get("sl", 0.0)) - delta
			if e.sl <= 0.0:
				e.sl = 0.7
				add_slime(m, e.pos + Vector2(-float(e.face) * e.r * 0.6, e.r * 0.5))
			if e.cool <= 0.0:   # bolas de lama em leque
				e.cool = 2.2 if e.phase == 1 else 1.6
				var n := 5 if e.phase == 1 else 7
				var mouth: Vector2 = e.pos + Vector2(float(e.face) * e.r * 0.7, -e.r * 0.2)
				var aim: Vector2 = (ship - mouth).normalized()
				for k in n:
					m._shoot(mouth, aim.rotated((k - (n - 1) / 2.0) * 0.2) * 190.0, Color(0.55, 0.4, 0.22), 8.0)
			if e.phase == 2 and e.cool2 <= 0.0:   # bravo: solta lesminhas
				e.cool2 = 6.0
				for q in 2:
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						m.spawn_enemy("lesminha", e.pos + Vector2(-50 + 100 * q, 30), 0.0).t = 0.2
		"morcego":
			# Morcegão: voa em oito lá em cima, solta ondas de som (anéis de
			# tiros) e mergulha rasante no jogador; bravo, chama mariposas
			var st := str(e.get("bst", "alto"))
			e.bt = float(e.get("bt", 3.0)) - delta
			if st == "alto":
				var cx := area.get_center().x
				e.goal = Vector2(cx + sin(m.time * 0.7) * area.size.x * 0.36, area.position.y + e.r + 40.0 + sin(m.time * 1.4) * 40.0)
				e.max_speed = 280.0
				e.accel = 2.0
				if absf(ship.x - e.pos.x) > e.r * 0.5:
					e.face = -1.0 if ship.x < e.pos.x else 1.0
				if e.cool <= 0.0:   # onda de som: anel de tiros que se abre
					e.cool = 2.6 if e.phase == 1 else 1.9
					var n := 12 if e.phase == 1 else 16
					var off: float = m.rng.randf() * TAU
					for k in n:
						m._shoot(e.pos, Vector2.from_angle(off + TAU * k / n) * 150.0, Color(0.75, 0.6, 1.0), 6.0)
				if e.bt <= 0.0:
					e.bst = "rasante"
					e.bt = 1.6
					e.bx = ship.x
					e.by = clampf(ship.y, area.position.y + area.size.y * 0.35, area.end.y - 70.0)
					e.face = -1.0 if ship.x < e.pos.x else 1.0
			else:
				# desce até a altura do jogador e passa reto, depois sobe de novo
				var k := 1.0 - float(e.bt) / 1.6
				if k < 0.5:
					e.goal = Vector2(float(e.bx), float(e.by))
				else:
					e.goal = Vector2(float(e.bx) + float(e.face) * area.size.x * 0.5, area.position.y + e.r + 40.0)
				e.max_speed = 560.0
				e.accel = 5.0
				if e.bt <= 0.0:
					e.bst = "alto"
					e.bt = m.rng.randf_range(4.0, 5.5) if e.phase == 1 else m.rng.randf_range(2.6, 3.6)
					if e.phase == 2:
						for q in 2:
							if m.enemies.size() < PedroMission.MAX_ENEMIES:
								m.spawn_enemy("mariposa", e.pos + Vector2(-40 + 80 * q, 20), 0.0).t = 0.2
		_:
			return false
	return true


## Guarda posições passadas para o corpo em gomos.
static func _trail(e: Dictionary, n: int, gap: float) -> void:
	var tr: Array = e.trail
	if tr.is_empty() or tr[0].distance_to(e.pos) > gap:
		tr.push_front(e.pos)
		if tr.size() > n:
			tr.pop_back()


# ================================================================ perigos do cenário

## Regador (Horta): a cada 7-10 s uma faixa pisca (aviso) e depois cai uma
## chuva de gotas nela. As gotas são tiros dos inimigos (machucam).
static func update_level(m, delta: float, area: Rect2, _ship: Vector2) -> void:
	if m.hazard.has("slime"):   # baba do Lesmão / poça de mel envelhece e some
		var sl: Array = m.hazard.slime
		var bg = m._bg()
		for s2 in sl:
			s2.t += delta
			if bg and s2.has("g"):   # presa no chão (anda com o cenário, não com a tela)
				s2.pos = bg.ground_to_screen(s2.g)
		m.hazard.slime = sl.filter(func(q): return q.t < q.life)
	if not m.state in ["wave", "boss"]:
		return
	match str(m.cur.get("hazard", "")):
		"regador":
			_watering(m, delta, area)
		"teia":
			_webs(m, delta, area)
		"vento":
			_wind(m, delta, area)
		"escuro":
			_moon(m, delta)
		"raio":
			_storm(m, delta, area)
		"mel":
			_honey(m, delta, area)
		"desmorona":
			var hz: Dictionary = m.hazard
			hz.t = float(hz.get("t", 4.0)) - delta
			if hz.t <= 0.0:
				hz.t = m.rng.randf_range(3.5, 5.5) if m.state == "wave" else m.rng.randf_range(5.0, 7.0)
				_cave_in(m, area, 3)
			_cave_tick(m, delta, area)
		"paredes":
			_walls(m, delta, area)
		_:
			GardenBugs3.update_level(m, delta, area)   # perigos do Grupo 3
	GardenBugs3.sweep(m)
	if m.hazard.has("cracks") and str(m.cur.get("hazard", "")) != "desmorona":
		_cave_tick(m, delta, area)   # a chifrada do besouro também derruba terra


## Formigueiro: terra caindo do teto. Antes, rachaduras e poeirinha lá em
## cima onde vão cair; depois, os torrões (tiros grandes e lentos).
static func _cave_in(m, area: Rect2, n: int) -> void:
	var cr: Array = m.hazard.get("cracks", [])
	var ship_x: float = m.world.ship_state.get("pos", area.get_center()).x if m.world else area.get_center().x
	for k in n:
		var x: float = (ship_x + m.rng.randf_range(-260.0, 260.0)) if k == 0 else m.rng.randf_range(area.position.x + 40.0, area.end.x - 40.0)
		cr.append({"x": clampf(x, area.position.x + 30.0, area.end.x - 30.0), "t": 0.0})
	m.hazard.cracks = cr


static func _cave_tick(m, delta: float, area: Rect2) -> void:
	var cr: Array = m.hazard.get("cracks", [])
	for c in cr:
		c.t += delta
		if c.t >= 1.0 and not c.get("fell", false):
			c.fell = true
			for q in 3:
				m._shoot(Vector2(float(c.x) + (q - 1) * 14.0, area.position.y + 8.0), Vector2(m.rng.randf_range(-15, 15), m.rng.randf_range(230.0, 290.0)), Color(0.48, 0.34, 0.2), 11.0 - q * 2.0)
	m.hazard.cracks = cr.filter(func(c): return c.t < 1.4)


## Labirinto: paredes de terra que fecham o túnel. Aparecem num lugar (antes a
## terra treme ali), crescem de cima e de baixo deixando só uma passagem, e
## depois voltam. O inseto não atravessa (World.block_walls).
const WALL_W := 46.0
const WALL_GAP := 190.0

static func _walls(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 5.0)) - delta
	var ws: Array = hz.get("walls", [])
	var bg = m._bg()
	for w in ws:
		w.t += delta
		# presa no chão onde nasceu: anda junto com o cenário quando a câmera mexe
		# (como os bichos do chão), em vez de ficar grudada na tela
		if bg and w.has("g"):
			var sp: Vector2 = bg.ground_to_screen(w.g)
			w.x = sp.x
			w.gy = float(w.gy0) + (sp.y - Vector2(w.g).y)
	hz.walls = ws.filter(func(w): return w.t < w.life)
	if hz.t <= 0.0 and hz.walls.size() < 3:
		hz.t = m.rng.randf_range(4.0, 6.5)
		var ship: Vector2 = m.world.ship_state.get("pos", area.get_center()) if m.world else area.get_center()
		var side := 1.0 if ship.x < area.get_center().x else -1.0
		var x: float = clampf(ship.x + side * m.rng.randf_range(160.0, 320.0), area.position.x + 60.0, area.end.x - 60.0)
		var gy: float = m.rng.randf_range(area.position.y + area.size.y * 0.25, area.end.y - area.size.y * 0.2)
		var wall := {"x": x, "gy": gy, "gy0": gy, "t": 0.0, "life": 7.0}
		var bg2 = m._bg()
		if bg2 and bg2.ground_active():   # o ponto do chão (lá na frente) onde ela caiu
			var foot := Vector2(x, area.end.y - 10.0)
			wall.g = bg2.screen_to_ground(foot, foot)
			wall.gy0 = gy - (bg2.ground_to_screen(wall.g).y - Vector2(wall.g).y)
		hz.walls = hz.walls + [wall]


## Quanto a parede já fechou (0 = nada, 1 = toda): treme 0,8 s, cresce, fica, volta.
static func wall_k(w: Dictionary) -> float:
	var t: float = w.t
	if t < 0.8:
		return 0.0
	if t < 1.4:
		return (t - 0.8) / 0.6
	if t > float(w.life) - 0.6:
		return clampf((float(w.life) - t) / 0.6, 0.0, 1.0)
	return 1.0


## Os dois pedaços de uma parede (de cima e de baixo), em coordenadas do jogo.
static func wall_rects(m, w: Dictionary) -> Array:
	var area: Rect2 = m.world.play_area()
	var k := wall_k(w)
	if k <= 0.0:
		return []
	var gy: float = w.gy
	var top_h := (gy - WALL_GAP / 2.0 - area.position.y) * k
	var bot_h := (area.end.y - (gy + WALL_GAP / 2.0)) * k
	return [Rect2(float(w.x) - WALL_W / 2.0, area.position.y, WALL_W, top_h),
		Rect2(float(w.x) - WALL_W / 2.0, area.end.y - bot_h, WALL_W, bot_h)]


static func block_walls(m, prev: Vector2, now: Vector2) -> Vector2:
	for w in m.hazard.get("walls", []):
		for r in wall_rects(m, w):
			var rr: Rect2 = r.grow(14.0)
			if rr.has_point(now):
				if not rr.grow_individual(0, 0, 0, 0).has_point(Vector2(prev.x, now.y)):
					now.x = prev.x   # vinha de lado: para na parede
				elif now.y < rr.get_center().y:
					now.y = rr.position.y - 0.5   # empurra para fora (em cima)
				else:
					now.y = rr.end.y + 0.5
	return now


## Colmeia: gotas de mel pingam lá de cima (antes, um pinguinho aparece no
## topo). A gota machuca; onde ela cai no chão fica uma poça que gruda.
static func _honey(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 3.0)) - delta
	var drips: Array = hz.get("drips", [])
	var bg = m._bg()
	for d in drips:
		d.t += delta
		if bg and d.has("g"):   # onde o pingo vai cair também fica preso no chão
			var gp: Vector2 = bg.ground_to_screen(d.g)
			d.x = gp.x
			d.y = gp.y
		if d.t >= 0.9 and not d.get("fell", false):   # cai
			d.fell = true
			m._shoot(Vector2(d.x, area.position.y + 10.0), Vector2(0, 260.0), Color(1.0, 0.72, 0.15), 9.0)
		if d.get("fell", false) and d.t >= 0.9 + (float(d.y) - area.position.y) / 260.0:
			add_slime(m, Vector2(d.x, d.y), "mel")
			d.done = true
	hz.drips = drips.filter(func(d): return not d.get("done", false))
	if hz.t <= 0.0:
		hz.t = m.rng.randf_range(1.6, 2.8) if m.state == "wave" else m.rng.randf_range(1.2, 2.0)
		var x: float = m.rng.randf_range(area.position.x + 40.0, area.end.x - 40.0)
		var y: float = m.rng.randf_range(area.position.y + area.size.y * 0.5, area.end.y - 40.0)
		var nd := {"x": x, "y": y, "t": 0.0}
		if bg and bg.ground_active():
			nd.g = bg.screen_to_ground(Vector2(x, y), Vector2(x, y))
		hz.drips = hz.get("drips", []) + [nd]


## Dia de Chuva: de tempos em tempos cai um raio. Antes, um risquinho pisca
## onde ele vai cair (em cima do jogador, quando ele chegou). O raio é um
## "laser" de cima a baixo (machuca quem estiver nele, bichos também) e
## clareia a tela toda por um instante.
static func _storm(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 6.0)) - delta
	hz.flash = maxf(0.0, float(hz.get("flash", 0.0)) - delta)
	if hz.t <= 0.0:
		hz.t = m.rng.randf_range(7.0, 11.0) if m.state == "wave" else m.rng.randf_range(5.0, 8.0)
		var x: float = m.world.ship_state.get("pos", area.get_center()).x if m.world else area.get_center().x
		x = clampf(x + m.rng.randf_range(-30.0, 30.0), area.position.x + 30.0, area.end.x - 30.0)
		m.lasers.append({"from": Vector2(x, area.position.y), "dir": Vector2.DOWN, "t": 0.0, "warn": 1.1, "dur": 0.28,
			"hit_windows": false, "owner": null, "len": area.size.y, "bolt": true, "seed": m.rng.randf() * 100.0})
	for l in m.lasers:   # na hora em que cai: clarão e queima os bichos no caminho
		if l.get("bolt", false) and not l.get("zap", false) and l.t >= l.warn:
			l.zap = true
			hz.flash = 0.35
			m._bus_play("explosao", l.from + Vector2(0, area.size.y * 0.5), 1.0, -2.0)
			for i in range(m.enemies.size() - 1, -1, -1):
				var e: Dictionary = m.enemies[i]
				if not e.boss and absf(e.pos.x - l.from.x) < 40.0 + e.r * 0.5:
					m._damage_enemy(i, Vector2.DOWN, 3, e.pos)


## Baba do Lesmão no chão: gruda (fica lento em cima), some sozinha.
const SLIME_R := 56.0

static func add_slime(m, pos: Vector2, kind := "") -> void:
	var sl: Array = m.hazard.get("slime", [])
	if sl.size() >= 10:
		sl.pop_front()
	var q := {"pos": pos, "t": 0.0, "life": 7.0, "k": kind}
	var bg = m._bg()
	if bg and bg.ground_active():   # o ponto do chão onde caiu (como as paredes do Labirinto)
		q.g = bg.screen_to_ground(pos, pos)
	sl.append(q)
	m.hazard.slime = sl


## Noite (Noite no Jardim): é escuro, só se enxerga perto de quem tem luz.
## De tempos em tempos uma nuvem cobre a lua e fica mais escuro ainda.
const DARK := 0.7          ## escuridão de sempre (0 = nada, 1 = preto)
const DARK_CLOUD := 0.88    ## com a nuvem na frente da lua
const RAIN_DARK := 0.3      ## dia de chuva: nublado
const TUNNEL_DARK := 0.74   ## Labirinto: debaixo da terra

static func _moon(m, delta: float) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 8.0)) - delta
	match str(hz.get("st", "")):
		"":
			if hz.t <= 0.0:
				hz.st = "aviso"
				hz.t = 1.5
				m._banner("Uma nuvem vai cobrir a lua!", "", 1.4)
		"aviso":
			if hz.t <= 0.0:
				hz.st = "nuvem"
				hz.t = 5.0
		"nuvem":
			if hz.t <= 0.0:
				hz.st = ""
				hz.t = m.rng.randf_range(10.0, 14.0) if m.state == "wave" else m.rng.randf_range(8.0, 11.0)


## Quanto está escuro agora (0 = dia). Só na fase da noite.
static func darkness(m) -> float:
	if m.loading:
		return 0.0
	var d3 := GardenBugs3.darkness(m)
	if d3 >= 0.0:
		return d3
	if str(m.cur.get("hazard", "")) == "paredes":   # Labirinto: túnel escuro
		return TUNNEL_DARK
	if str(m.cur.get("hazard", "")) == "raio":   # chuva: nublado (o raio clareia tudo)
		return 0.0 if float(m.hazard.get("flash", 0.0)) > 0.12 else RAIN_DARK
	if str(m.cur.get("hazard", "")) != "escuro":
		return 0.0
	var hz: Dictionary = m.hazard
	match str(hz.get("st", "")):
		"aviso":
			return lerpf(DARK, DARK_CLOUD, clampf(1.0 - float(hz.get("t", 0.0)) / 1.5, 0.0, 1.0))
		"nuvem":
			var t: float = float(hz.get("t", 0.0))
			return lerpf(DARK, DARK_CLOUD, clampf(t / 0.8, 0.0, 1.0))   # clareia no fim
	return DARK


## Vento (Ninho no Alto): de vez em quando vem uma rajada de lado; antes, umas
## folhinhas passam avisando. Durante a rajada o inseto é empurrado.
static func _wind(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 6.0)) - delta
	hz.time = float(hz.get("time", 0.0)) + delta
	match str(hz.get("st", "")):
		"":
			if hz.t <= 0.0:
				hz.st = "aviso"
				hz.t = 1.2
				hz.dir = 1.0 if m.rng.randf() < 0.5 else -1.0
		"aviso":
			if hz.t <= 0.0:
				hz.st = "rajada"
				hz.t = 2.4
		"rajada":
			if hz.t <= 0.0:
				hz.st = ""
				hz.t = m.rng.randf_range(8.0, 11.0)


## Empurrão do vento agora (px/s) para o mundo somar na posição do inseto.
static func wind_push(m) -> Vector2:
	var hz: Dictionary = m.hazard
	if str(hz.get("st", "")) != "rajada":
		return Vector2.ZERO
	var k: float = sin(clampf(1.0 - float(hz.t) / 2.4, 0.0, 1.0) * PI)   # aumenta e diminui
	return Vector2(float(hz.dir) * 230.0 * k, 0.0)


## Teias no ar (Árvore Velha): aparecem de tempos em tempos e duram um pouco.
## Dentro de uma teia o inseto fica lento (gruda). Não machucam.
const WEB_R := 70.0

static func add_web(m, pos: Vector2) -> void:
	var webs: Array = m.hazard.get("webs", [])
	if webs.size() >= 3:
		webs.pop_front()
	webs.append({"pos": pos, "t": 0.0, "life": 10.0, "rot": m.rng.randf() * TAU})
	m.hazard.webs = webs


static var _slime_tex: Texture2D

## Poça de baba: mancha marrom-esverdeada brilhante, mais forte no meio.
static func slime_tex() -> Texture2D:
	if _slime_tex != null:
		return _slime_tex
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(S, S) / 2.0) / (S * 0.5)
			var wob := 0.08 * sin(atan2(y - S * 0.5, x - S * 0.5) * 5.0)
			var a := clampf((1.0 + wob - d) * 4.0, 0.0, 1.0) * 0.75
			var col := Color(0.55, 0.62, 0.35).lerp(Color(0.8, 0.9, 0.6), clampf(1.0 - d * 1.6, 0.0, 1.0))
			img.set_pixel(x, y, Color(col, a))
	_slime_tex = ImageTexture.create_from_image(img)
	return _slime_tex


static func _webs(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	var webs: Array = hz.get("webs", [])
	for w in webs:
		w.t += delta
	hz.webs = webs.filter(func(w): return w.t < w.life)
	hz.t = float(hz.get("t", 4.0)) - delta
	if hz.t <= 0.0:
		hz.t = m.rng.randf_range(6.0, 9.0)
		add_web(m, Vector2(m.rng.randf_range(area.position.x + 90, area.end.x - 90),
			m.rng.randf_range(area.position.y + area.size.y * 0.2, area.position.y + area.size.y * 0.75)))


## Quanto o inseto consegue andar aqui (1 = normal; dentro da teia, bem menos;
## em cima da baba do Lesmão, metade).
## Cor do que está grudando na nave em `pos` (para as gotinhas que sobem);
## alfa 0 = não está em nada.
static func goo_color(m, pos: Vector2) -> Color:
	if m.hazard.has("strands") and GardenBugs3.strand_touch(m, pos):
		return Color(0.95, 0.95, 1.0)
	for w in m.hazard.get("webs", []):
		if w.t > 0.6 and pos.distance_to(w.pos) < WEB_R:
			return Color(0.95, 0.95, 1.0)
	for s in m.hazard.get("slime", []):
		var d: Vector2 = pos - Vector2(s.pos)
		if s.t > 0.3 and Vector2(d.x, d.y * 2.2).length() < SLIME_R:
			match str(s.get("k", "")):
				"mel": return Color(1.0, 0.72, 0.15)
				"fedor": return Color(0.55, 0.85, 0.3)
				"polen": return Color(1.0, 0.85, 0.3)
			return Color(0.8, 0.9, 0.75)   # baba do Lesmão
	return Color(0, 0, 0, 0)


static func move_factor(m, pos: Vector2) -> float:
	if GardenBugs3.strand_touch(m, pos):   # Teia Gigante: grudou no fio
		m.hazard.stuck = GardenBugs3.STRAND_STICK
		return 0.1
	for w in m.hazard.get("webs", []):   # teia: segura bem (era 0.35)
		if w.t > 0.6 and pos.distance_to(w.pos) < WEB_R:
			return 0.2
	for s in m.hazard.get("slime", []):
		var d: Vector2 = pos - Vector2(s.pos)
		if s.t > 0.3 and Vector2(d.x, d.y * 2.2).length() < SLIME_R:
			return 0.3 if str(s.get("k", "")) == "mel" else 0.5   # mel gruda mais (era 0.5)
	return 1.0


static func _watering(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 5.0)) - delta
	match str(hz.get("st", "")):
		"":
			if hz.t <= 0.0:
				hz.st = "aviso"
				hz.t = 1.1
				hz.x = m.rng.randf_range(area.position.x + 80.0, area.end.x - 80.0)
		"aviso":
			if hz.t <= 0.0:
				hz.st = "chuva"
				hz.t = 1.3
				hz.drop = 0.0
		"chuva":
			hz.drop = float(hz.get("drop", 0.0)) - delta
			if hz.drop <= 0.0:
				hz.drop = 0.07
				var x: float = float(hz.x) + m.rng.randf_range(-34.0, 34.0)
				m._shoot(Vector2(x, area.position.y + 30.0), Vector2(m.rng.randf_range(-10, 10), 330.0), Color(0.45, 0.75, 1.0), 5.0)
			if hz.t <= 0.0:
				hz.st = ""
				hz.t = m.rng.randf_range(7.0, 10.0) if m.state == "wave" else m.rng.randf_range(9.0, 12.0)


## O aviso e o regador lá em cima (só enquanto acontece: poucos desenhos).
static func draw_level(m, ci: CanvasItem, origin: Vector2) -> void:
	var hz: Dictionary = m.hazard
	GardenBugs3.draw_level(m, ci, origin)
	for sl in hz.get("slime", []):   # baba do Lesmão: imagem pronta, achatada no chão
		var a2: float = clampf(float(sl.t) / 0.3, 0.0, 1.0) * clampf((float(sl.life) - float(sl.t)) / 1.0, 0.0, 1.0)
		var sz2 := Vector2(SLIME_R * 2.2, SLIME_R * 1.0)
		ci.draw_texture_rect(slime_tex(), Rect2(Vector2(sl.pos) - origin - sz2 / 2.0, sz2), false,
			Color(1.6, 1.15, 0.25, 0.85 * a2) if str(sl.get("k", "")) == "mel" else (Color(0.75, 1.3, 0.45, 0.6 * a2) if str(sl.get("k", "")) == "fedor" else
				(Color(1.6, 1.35, 0.45, 0.75 * a2) if str(sl.get("k", "")) == "polen" else Color(1, 1, 1, 0.8 * a2))))
	var ar: Rect2 = m.world.play_area() if m.world else Rect2()
	for c in hz.get("cracks", []):   # rachadura e poeira caindo onde a terra vai desabar
		if not c.get("fell", false):
			var top := Vector2(float(c.x), ar.position.y) - origin
			var bl := 0.4 + 0.4 * absf(sin(float(c.t) * 16.0))
			ci.draw_polyline(PackedVector2Array([top + Vector2(-26, 2), top + Vector2(-10, 12), top + Vector2(0, 4), top + Vector2(12, 16), top + Vector2(26, 2)]), Color(0.15, 0.08, 0.03, bl), 3.0)
			for q in 3:
				PedroDraw.dot(ci, top + Vector2((q - 1) * 10.0, 14.0 + fmod(float(c.t) * 120.0 + q * 23.0, 60.0)), 2.5, Color(0.6, 0.45, 0.3, 0.8))
	for w in hz.get("walls", []):   # paredes de terra do labirinto
		if float(w.t) < 0.8:   # aviso: a terra treme e cai poeira na linha
			var x0: float = float(w.x) - origin.x
			var bl2 := 0.25 + 0.25 * absf(sin(float(w.t) * 20.0))
			ci.draw_rect(Rect2(x0 - WALL_W / 2.0, ar.position.y - origin.y, WALL_W, ar.size.y), Color(0.55, 0.38, 0.2, bl2 * 0.5))
			ci.draw_rect(Rect2(x0 - WALL_W / 2.0, float(w.gy) - WALL_GAP / 2.0 - origin.y, WALL_W, WALL_GAP), Color(0.0, 0.0, 0.0, 0.0))
		for r in wall_rects(m, w):
			var rr: Rect2 = r
			rr.position -= origin
			ci.draw_rect(rr, Color(0.36, 0.24, 0.14))
			ci.draw_rect(Rect2(rr.position.x + 6.0, rr.position.y, 8.0, rr.size.y), Color(0.45, 0.32, 0.2))
			for q in int(rr.size.y / 34.0):   # pedrinhas na terra
				PedroDraw.dot(ci, rr.position + Vector2(14.0 + fmod(q * 17.0, 24.0), 16.0 + q * 34.0), 4.0, Color(0.5, 0.42, 0.34))
			var edge_y: float = rr.end.y if rr.position.y <= ar.position.y - origin.y + 1.0 else rr.position.y
			ci.draw_line(Vector2(rr.position.x - 3.0, edge_y), Vector2(rr.end.x + 3.0, edge_y), Color(0.25, 0.16, 0.08), 5.0)
	for dp in hz.get("drips", []):   # pinguinho de mel aparecendo lá em cima (aviso)
		if not dp.get("fell", false):
			var top := Vector2(float(dp.x), m.world.play_area().position.y + 6.0) - origin
			var g2: float = clampf(float(dp.t) / 0.9, 0.0, 1.0)
			ci.draw_rect(Rect2(top.x - 30.0, top.y - 6.0, 60.0, 8.0), Color(1.0, 0.72, 0.15, 0.85))
			PedroDraw.dot(ci, top + Vector2(0, 4.0 + 14.0 * g2), 4.0 + 6.0 * g2, Color(1.0, 0.75, 0.2, 0.95))
	for w in hz.get("webs", []):   # teias: uma imagem pronta cada (aparece e some devagar)
		var a: float = clampf(float(w.t) / 0.6, 0.0, 1.0) * clampf((float(w.life) - float(w.t)) / 0.8, 0.0, 1.0)
		var tex := web_tex()
		var sz := WEB_R * 2.3
		ci.draw_set_transform(Vector2(w.pos) - origin, float(w.rot), Vector2.ONE * (0.6 + 0.4 * a))
		ci.draw_texture_rect(tex, Rect2(-sz / 2.0, -sz / 2.0, sz, sz), false, Color(1, 1, 1, 0.85 * a))
		ci.draw_set_transform(Vector2.ZERO)
	var st := str(hz.get("st", ""))
	if str(m.cur.get("hazard", "")) == "vento" and st != "":
		_draw_wind(m, ci, origin, st)
		return
	if st == "" or str(m.cur.get("hazard", "")) != "regador":
		return
	var area: Rect2 = m.world.play_area()
	var x: float = float(hz.x) - origin.x
	var y0: float = area.position.y - origin.y
	var h: float = area.size.y
	if st == "aviso":   # faixa azul piscando: "sai daí!"
		var blink := 0.12 + 0.1 * sin(m.time * 22.0)
		ci.draw_rect(Rect2(x - 40.0, y0, 80.0, h), Color(0.45, 0.75, 1.0, blink))
	# o regador inclinado lá em cima
	var c := Vector2(x + 20.0, y0 + 18.0)
	var tip: float = 0.0 if st == "aviso" else 0.5
	ci.draw_set_transform(c, tip, Vector2.ONE)
	ci.draw_rect(Rect2(-18, -12, 36, 26), Color(0.35, 0.62, 0.45))
	ci.draw_rect(Rect2(-18, -12, 36, 5), Color(0.45, 0.75, 0.55))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-18, 6), Vector2(-40, -6), Vector2(-42, -2), Vector2(-18, 12)]), Color(0.3, 0.55, 0.4))
	ci.draw_arc(Vector2(0, -12), 13.0, PI, TAU, 10, Color(0.3, 0.55, 0.4), 4.0)
	ci.draw_set_transform(Vector2.ZERO)


# ================================================================ desenhos (viram imagem pronta)

static func draw(m, ci: CanvasItem, e: Dictionary, c: Vector2, hit: float) -> bool:
	var r: float = e.r
	var t: float = m.time
	match e.type:
		"lagarta":
			_caterpillar_side(ci, c, r, t, hit)
		"lagarta_frente":
			_caterpillar_view(ci, c, r, t, hit, true)
		"lagarta_costas":
			_caterpillar_view(ci, c, r, t, hit, false)
		"lesminha":
			_slug_side(ci, c, r, t, hit)
		"lesminha_frente":
			_slug_view(ci, c, r, t, hit, true)
		"lesminha_costas":
			_slug_view(ci, c, r, t, hit, false)
		"minhoca", "minhoca_frente", "minhoca_costas":
			_worm_up(ci, c, r, t, hit)
		"minhoca_terra", "minhoca_terra_frente", "minhoca_terra_costas":
			_worm_crawl(ci, c, r, t, hit)
		"lagarta_gigante":
			_giant_head(ci, c, r, t, hit)
		"mosquito":
			_mosquito(ci, c, r, t, hit)
		"caramujo", "caramujo_frente", "caramujo_costas":
			_snail(ci, c, r, t, hit, e.type)
		"sapo", "sapo_guloso":
			_frog_side(ci, c, r, t, hit, e.type == "sapo_guloso")
		"sapo_frente", "sapo_costas":
			_frog_view(ci, c, r, t, hit, e.type == "sapo_frente")
		"aranha", "aranha_tecela":
			_spider(ci, c, r, t, hit, e.type == "aranha_tecela")
		"centopeia", "centopeia_frente", "centopeia_costas":
			_centipede(ci, c, r, t, hit, e.type)
		"passarinho":
			_bird(ci, c, r, t, hit, false)
		"gaviao":
			_hawk(ci, c, r, t, hit)
		"tatuzinho", "tatuzinho_frente", "tatuzinho_costas":
			_pillbug(ci, c, r, t, hit, false)
		"grilo":
			_cricket(ci, c, r, t, hit)
		"grilo_frente", "grilo_costas":
			_cricket_view(ci, c, r, t, hit, e.type == "grilo_frente")
		"mariposa":
			_moth(ci, c, r, t, hit)
		"morcego":
			_bat(ci, c, r, t, hit)
		"mede_palmo", "mede_palmo_frente", "mede_palmo_costas":
			_inchworm(ci, c, r, t, hit)
		"lesmao":
			_big_slug(ci, c, r, t, hit)
		"rola_mel", "rola_mel_frente", "rola_mel_costas":
			_dung_beetle(ci, c, r, t, hit)
		"vespinha":
			_small_wasp(ci, c, r, t, hit)
		"vespa_rainha":
			_queen_wasp(ci, c, r, t, hit)
		"formiga_soldado", "formiga_soldado_frente", "formiga_soldado_costas":
			_soldier_ant(ci, c, r, t, hit)
		"formiga_alada":
			_winged_ant(ci, c, r, t, hit)
		"besouro_rino":
			_rhino(ci, c, r, t, hit)
		"larvinha", "larvinha_frente", "larvinha_costas":
			_grub(ci, c, r, t, hit)
		"morceguinho":
			_bat(ci, c, r, t, hit)
		"toupeira":
			_mole(ci, c, r, t, hit)
		"tatuzinho_bola":
			_pillbug(ci, c, r, t, hit, true)
		_:
			return GardenBugs3.draw(m, ci, e, c, hit)   # bichos do Grupo 3
	return true


static func _circle(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r, col)


static func _eye(ci: CanvasItem, c: Vector2, r: float, look: Vector2) -> void:
	ci.draw_circle(c, r, Color.WHITE)
	ci.draw_circle(c + look * r * 0.35, r * 0.55, Color(0.08, 0.06, 0.06))
	ci.draw_circle(c + look * r * 0.35 + Vector2(-r * 0.2, -r * 0.2), r * 0.18, Color(1, 1, 1, 0.9))


## Lagarta de perfil (olhando para +X): 6 gomos que ondulam andando.
static func _caterpillar_side(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.45, 0.78, 0.25).lerp(Color.WHITE, hit)
	var belly := Color(0.75, 0.9, 0.45).lerp(Color.WHITE, hit)
	var dark := Color(0.2, 0.4, 0.12)
	var n := 6
	for k in n:   # do rabo para a cabeça
		var f := float(k) / (n - 1)
		var x := c.x + lerpf(-r * 1.1, r * 0.4, f)
		var lift := maxf(0.0, sin(t * 6.0 - k * 1.1)) * r * 0.2
		var y := c.y + r * 0.1 - lift
		var sr := r * (0.38 + 0.06 * f)
		ci.draw_line(Vector2(x, y + sr * 0.6), Vector2(x - r * 0.05, c.y + r * 0.5), dark, maxf(1.5, r * 0.07))   # perninha
		_circle(ci, Vector2(x, y), sr, body)
		_circle(ci, Vector2(x - sr * 0.15, y + sr * 0.35), sr * 0.55, belly)
		if k % 2 == 0:
			_circle(ci, Vector2(x, y - sr * 0.45), sr * 0.22, Color(1.0, 0.85, 0.2))   # pintinha amarela
	var hc := Vector2(c.x + r * 0.8, c.y - r * 0.12 - maxf(0.0, sin(t * 6.0 - 6.6)) * r * 0.1)
	_circle(ci, hc, r * 0.5, body.lightened(0.08))
	ci.draw_line(hc + Vector2(-r * 0.05, -r * 0.35), hc + Vector2(r * 0.05, -r * 0.75), dark, 2.0)   # anteninhas
	ci.draw_line(hc + Vector2(r * 0.15, -r * 0.32), hc + Vector2(r * 0.35, -r * 0.68), dark, 2.0)
	_circle(ci, hc + Vector2(r * 0.05, -r * 0.75), r * 0.07, Color(1.0, 0.85, 0.2))
	_circle(ci, hc + Vector2(r * 0.35, -r * 0.68), r * 0.07, Color(1.0, 0.85, 0.2))
	_eye(ci, hc + Vector2(r * 0.15, -r * 0.08), r * 0.15, Vector2.RIGHT)
	ci.draw_arc(hc + Vector2(r * 0.18, r * 0.12), r * 0.14, 0.2, PI - 0.4, 8, dark, 2.0)   # sorriso


## Lagarta vindo (de frente: carinha grande) ou indo (de costas: gomos).
static func _caterpillar_view(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, front: bool) -> void:
	var body := Color(0.45, 0.78, 0.25).lerp(Color.WHITE, hit)
	var dark := Color(0.2, 0.4, 0.12)
	var bob := sin(t * 6.0) * r * 0.05
	if front:
		for k in 3:   # corpo atrás, subindo
			_circle(ci, c + Vector2(sin(t * 3.0 + k) * r * 0.08, -r * (0.55 + k * 0.28) + bob), r * (0.36 - k * 0.04), body.darkened(0.1 + k * 0.08))
		var hc := c + Vector2(0, r * 0.05 + bob)
		_circle(ci, hc, r * 0.5, body.lightened(0.08))
		for s in [-1.0, 1.0]:
			ci.draw_line(hc + Vector2(s * r * 0.2, -r * 0.4), hc + Vector2(s * r * 0.42, -r * 0.82), dark, 2.0)
			_circle(ci, hc + Vector2(s * r * 0.42, -r * 0.82), r * 0.07, Color(1.0, 0.85, 0.2))
			_eye(ci, hc + Vector2(s * r * 0.2, -r * 0.08), r * 0.15, Vector2.DOWN * 0.4)
		ci.draw_arc(hc + Vector2(0, r * 0.15), r * 0.16, 0.3, PI - 0.3, 8, dark, 2.0)
	else:
		for k in range(3, -1, -1):   # do mais longe (cabeça) para o mais perto (rabo)
			var f := float(k) / 3.0
			_circle(ci, c + Vector2(sin(t * 6.0 - k) * r * 0.06, r * 0.25 - r * 0.7 * f + bob), r * (0.42 - 0.1 * f), body.darkened(0.05 * k))
			_circle(ci, c + Vector2(0, r * 0.25 - r * 0.7 * f - r * 0.18 + bob), r * 0.08, Color(1.0, 0.85, 0.2))


## Lesma de perfil: corpo baixinho e comprido, brilho de gosma, olhinhos em antenas.
static func _slug_side(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.82, 0.55, 0.3).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.35)
	var wave := sin(t * 3.0)
	var pts := PackedVector2Array()
	for k in 17:   # contorno: barriga reta, costas em arco que "anda"
		var a := PI + PI * k / 16.0
		var x := cos(a) * r * 1.15
		var y := sin(a) * r * (0.62 + 0.05 * sin(t * 3.0 + k * 0.6))
		pts.append(c + Vector2(x, y + r * 0.35))
	pts.append(c + Vector2(r * 1.05, r * 0.42))
	pts.append(c + Vector2(-r * 1.05, r * 0.42))
	ci.draw_colored_polygon(pts, body)
	ci.draw_line(c + Vector2(-r * 1.0, r * 0.42), c + Vector2(r * 1.0, r * 0.42), dark, maxf(2.0, r * 0.1))
	ci.draw_arc(c + Vector2(-r * 0.1, r * 0.3), r * 0.55, PI + 0.5, TAU - 0.6, 10, Color(1, 1, 1, 0.35), 2.0)   # brilho
	for k in 3:
		_circle(ci, c + Vector2(-r * 0.6 + k * r * 0.4, r * 0.05 + sin(k * 2.0) * r * 0.05), r * 0.07, dark)
	var head := c + Vector2(r * 0.78, r * 0.05)
	for s in [0.0, 1.0]:   # antenas com olhinho
		var tip: Vector2 = head + Vector2(r * (0.18 + 0.22 * s), -r * (0.7 - 0.08 * s) + wave * r * 0.04)
		ci.draw_line(head + Vector2(r * 0.1 * s, 0), tip, dark, maxf(2.0, r * 0.08))
		_circle(ci, tip, r * 0.1, Color(0.15, 0.1, 0.08))
		_circle(ci, tip + Vector2(-r * 0.03, -r * 0.03), r * 0.035, Color.WHITE)
	ci.draw_arc(head + Vector2(r * 0.15, r * 0.2), r * 0.1, 0.2, PI - 0.6, 6, dark, 1.5)


static func _slug_view(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, front: bool) -> void:
	var body := Color(0.82, 0.55, 0.3).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.35)
	ci.draw_set_transform(c + Vector2(0, r * 0.2), 0.0, Vector2(1.0, 0.55 + 0.03 * sin(t * 3.0)))
	ci.draw_circle(Vector2.ZERO, r * 0.75, body)
	ci.draw_arc(Vector2(-r * 0.1, -r * 0.1), r * 0.5, PI + 0.4, TAU - 0.5, 10, Color(1, 1, 1, 0.35), 3.0)
	ci.draw_set_transform(Vector2.ZERO)
	if front:
		for s in [-1.0, 1.0]:
			var tip: Vector2 = c + Vector2(s * r * 0.3, -r * 0.55)
			ci.draw_line(c + Vector2(s * r * 0.15, 0), tip, dark, maxf(2.0, r * 0.08))
			_circle(ci, tip, r * 0.11, Color(0.15, 0.1, 0.08))
			_circle(ci, tip + Vector2(-r * 0.03, -r * 0.03), r * 0.04, Color.WHITE)
		ci.draw_arc(c + Vector2(0, r * 0.15), r * 0.14, 0.3, PI - 0.3, 8, dark, 2.0)


## Minhoca saindo da terra: montinho na base, corpo cor-de-rosa balançando.
static func _worm_up(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.98, 0.58, 0.62).lerp(Color.WHITE, hit)
	var ring := body.darkened(0.18)
	var base := c + Vector2(0, r * 0.85)
	ci.draw_set_transform(base + Vector2(0, r * 0.05), 0.0, Vector2(1.0, 0.4))
	ci.draw_circle(Vector2.ZERO, r * 0.7, Color(0.38, 0.25, 0.14))   # montinho de terra
	ci.draw_set_transform(Vector2.ZERO)
	var n := 7
	var prev := base
	for k in n:
		var f := float(k + 1) / n
		var sway := sin(t * 4.0 - f * 2.5) * r * 0.35 * f
		var p := base + Vector2(sway, -r * 1.7 * f)
		ci.draw_line(prev, p, body, r * 0.42)
		_circle(ci, p, r * 0.21, body)
		if k % 2 == 1:
			ci.draw_line(p + Vector2(-r * 0.2, 0), p + Vector2(r * 0.2, 0), ring, 2.0)
		prev = p
	_circle(ci, prev, r * 0.28, body.lightened(0.05))
	_eye(ci, prev + Vector2(-r * 0.1, -r * 0.05), r * 0.1, Vector2.RIGHT * 0.5)
	_eye(ci, prev + Vector2(r * 0.12, -r * 0.05), r * 0.1, Vector2.RIGHT * 0.5)
	ci.draw_arc(prev + Vector2(0, r * 0.1), r * 0.1, 0.3, PI - 0.3, 6, ring.darkened(0.3), 1.5)
	ci.draw_set_transform(base + Vector2(0, r * 0.1), 0.0, Vector2(1.0, 0.3))
	ci.draw_circle(Vector2.ZERO, r * 0.45, Color(0.3, 0.2, 0.1, 0.9))   # a terra na frente do corpo
	ci.draw_set_transform(Vector2.ZERO)


## Cabeça da Lagarta Gigante vista de cima (olhando para +X); o corpo são os gomos.
static func _giant_head(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.45, 0.8, 0.28).lerp(Color.WHITE, hit)
	var dark := Color(0.18, 0.38, 0.1)
	for s in [-1.0, 1.0]:   # antenas para a frente, balançando
		var tip: Vector2 = c + Vector2(r * 1.05, s * r * (0.55 + 0.08 * sin(t * 4.0 + s)))
		ci.draw_line(c + Vector2(r * 0.4, s * r * 0.3), tip, dark, maxf(2.5, r * 0.07))
		_circle(ci, tip, r * 0.1, Color(1.0, 0.8, 0.2))
	_circle(ci, c, r * 0.95, dark)
	_circle(ci, c + Vector2(-r * 0.04, 0), r * 0.88, body)
	_circle(ci, c + Vector2(r * 0.25, 0), r * 0.55, Color(0.95, 0.85, 0.35).lerp(Color.WHITE, hit))   # cara amarela
	for s in [-1.0, 1.0]:
		_eye(ci, c + Vector2(r * 0.35, s * r * 0.32), r * 0.2, Vector2.RIGHT)
		ci.draw_line(c + Vector2(r * 0.18, s * r * 0.5), c + Vector2(r * 0.5, s * r * 0.48), dark, 3.0)   # sobrancelha brava
	for s in [-1.0, 1.0]:   # mandíbulas mastigando
		var op := 0.15 + 0.12 * sin(t * 8.0)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.7, s * r * 0.05), c + Vector2(r * 0.95, s * r * (0.1 + op)), c + Vector2(r * 0.78, s * r * 0.22)]), Color(0.3, 0.2, 0.1))
	for k in 3:   # pintinhas
		_circle(ci, c + Vector2(-r * 0.45 + k * r * 0.05, (k - 1) * r * 0.45), r * 0.1, Color(1.0, 0.85, 0.2))


## Mosquito de perfil: corpo fininho, pernas compridas penduradas, ferrão, asas batendo.
static func _mosquito(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.45, 0.4, 0.35).lerp(Color.WHITE, hit)
	var dark := Color(0.2, 0.17, 0.15)
	# asa batendo muito rápido (igual aos mosquitões do Sapo Guloso): com 24
	# quadros na folha, ela troca de lado a cada quadro
	var flap := sin(t * 48.0 + 0.7)
	for k in 3:   # pernas
		var hip: Vector2 = c + Vector2(-r * 0.1 + k * r * 0.2, r * 0.1)
		ci.draw_polyline(PackedVector2Array([hip, hip + Vector2(-r * 0.25 + k * r * 0.1, r * 0.5), hip + Vector2(-r * 0.35 + k * r * 0.15, r * 1.0)]), dark, 1.5)
	ci.draw_set_transform(c + Vector2(-r * 0.45, r * 0.05), 0.25, Vector2(1.0, 0.45))
	ci.draw_circle(Vector2.ZERO, r * 0.6, body)   # barriga comprida
	ci.draw_set_transform(Vector2.ZERO)
	for k in 3:
		ci.draw_line(c + Vector2(-r * 0.75 + k * r * 0.25, -r * 0.15), c + Vector2(-r * 0.7 + k * r * 0.25, r * 0.25), body.darkened(0.3), 2.0)
	_circle(ci, c + Vector2(r * 0.2, -r * 0.05), r * 0.28, body.lightened(0.1))   # tórax
	_circle(ci, c + Vector2(r * 0.52, -r * 0.08), r * 0.2, body)
	_eye(ci, c + Vector2(r * 0.6, -r * 0.14), r * 0.12, Vector2.RIGHT)
	ci.draw_line(c + Vector2(r * 0.68, 0), c + Vector2(r * 1.25, r * 0.25), dark, 2.0)   # ferrão
	for s in [0.0, 1.0]:
		var wa: float = -0.9 + flap * 0.6 - float(s) * 0.35
		ci.draw_set_transform(c + Vector2(r * 0.1, -r * 0.25), wa, Vector2(1.0, 0.35))
		ci.draw_circle(Vector2(-r * 0.52, 0), r * 0.54, Color(0.85, 0.92, 1.0, 0.35 - float(s) * 0.1))
		ci.draw_set_transform(Vector2.ZERO)


## Caramujo: casco em espiral nas costas, corpo mole embaixo (de perfil; as
## vistas de frente/costas usam o mesmo desenho, ele quase não anda para os lados).
static func _snail(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, kind: String) -> void:
	var skin := Color(0.85, 0.75, 0.55).lerp(Color.WHITE, hit)
	var shell := Color(0.72, 0.45, 0.22).lerp(Color.WHITE, hit)
	var dark := shell.darkened(0.4)
	var front := kind.ends_with("_frente")
	var back := kind.ends_with("_costas")
	if not front and not back:   # corpo comprido no chão
		ci.draw_set_transform(c + Vector2(r * 0.1, r * 0.45), 0.0, Vector2(1.0, 0.3))
		ci.draw_circle(Vector2.ZERO, r * 1.05, skin)
		ci.draw_set_transform(Vector2.ZERO)
		var head := c + Vector2(r * 0.85, r * 0.2)
		for k in 2:
			var tip: Vector2 = head + Vector2(r * (0.15 + 0.2 * k), -r * (0.55 - 0.1 * k) + sin(t * 3.0 + k) * r * 0.04)
			ci.draw_line(head, tip, skin.darkened(0.15), maxf(2.0, r * 0.08))
			_circle(ci, tip, r * 0.08, Color(0.15, 0.1, 0.08))
	else:
		ci.draw_set_transform(c + Vector2(0, r * 0.45), 0.0, Vector2(1.0, 0.35))
		ci.draw_circle(Vector2.ZERO, r * 0.65, skin)
		ci.draw_set_transform(Vector2.ZERO)
	var sc := c + Vector2(-r * 0.1 if not (front or back) else 0.0, -r * 0.05)
	_circle(ci, sc, r * 0.62, dark)
	_circle(ci, sc, r * 0.56, shell)
	var prev := sc
	for k in 22:   # espiral do casco
		var a := k * 0.55
		var p := sc + Vector2.from_angle(a) * r * 0.5 * (1.0 - k / 24.0)
		if k > 0:
			ci.draw_line(prev, p, dark, 2.0)
		prev = p
	_circle(ci, sc + Vector2(-r * 0.2, -r * 0.25), r * 0.12, Color(1, 1, 1, 0.35))
	if front:
		for s in [-1.0, 1.0]:
			var tip: Vector2 = c + Vector2(s * r * 0.3, -r * 0.75)
			ci.draw_line(c + Vector2(s * r * 0.1, r * 0.3), tip, skin.darkened(0.15), maxf(2.0, r * 0.08))
			_circle(ci, tip, r * 0.09, Color(0.15, 0.1, 0.08))


## Sapo de perfil (olhando para +X): sentado, papo que pulsa, olho saltado.
static func _frog_side(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, king: bool) -> void:
	var skin := (Color(0.32, 0.68, 0.28) if not king else Color(0.3, 0.6, 0.25)).lerp(Color.WHITE, hit)
	var belly := Color(0.88, 0.92, 0.6).lerp(Color.WHITE, hit)
	var dark := skin.darkened(0.4)
	var breath := 0.5 + 0.5 * sin(t * 4.0)
	if king:   # moscões de trás
		for k in 3:
			_carrier_fly(ci, c + Vector2(-r * 0.85 + k * r * 0.75, r * 0.78 + (k % 2) * r * 0.14), r * 0.42, t, k * 2.3, hit * 0.5, true)
	# perna de trás dobrada
	ci.draw_set_transform(c + Vector2(-r * 0.45, r * 0.35), -0.3, Vector2(1.0, 0.6))
	ci.draw_circle(Vector2.ZERO, r * 0.5, dark)
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_set_transform(c + Vector2(-r * 0.05, r * 0.1), -0.25, Vector2(1.0, 0.72))
	ci.draw_circle(Vector2.ZERO, r * 0.75, skin)   # corpo
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_set_transform(c + Vector2(r * 0.4, r * 0.32), 0.0, Vector2(1.0, 0.6 + 0.15 * breath))
	ci.draw_circle(Vector2.ZERO, r * 0.38, belly)   # papo
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_line(c + Vector2(r * 0.2, r * 0.4), c + Vector2(r * 0.35, r * 0.78), dark, maxf(2.5, r * 0.1))   # braço
	ci.draw_line(c + Vector2(-r * 0.6, r * 0.6), c + Vector2(-r * 0.1, r * 0.8), dark, maxf(3.0, r * 0.12))   # pé
	_circle(ci, c + Vector2(r * 0.35, -r * 0.42), r * 0.26, skin)   # olho saltado
	_eye(ci, c + Vector2(r * 0.38, -r * 0.45), r * 0.18, Vector2.RIGHT)
	ci.draw_arc(c + Vector2(r * 0.25, r * 0.0), r * 0.5, -0.1, 0.7, 10, dark, 2.5)   # boca larga
	for k in 3:   # pintas
		_circle(ci, c + Vector2(-r * 0.45 + k * r * 0.25, -r * 0.3 + (k % 2) * r * 0.15), r * 0.08, dark)
	if king:   # moscões da frente carregando o sapo (os de trás ficam atrás do corpo)
		for k in 3:
			_carrier_fly(ci, c + Vector2(-r * 0.55 + k * r * 0.7, r * 1.02 + (k % 2) * r * 0.1), r * 0.46, t, k * 1.7 + 0.4, hit)
	if king:   # coroa de folha
		var cr := c + Vector2(r * 0.15, -r * 0.62)
		ci.draw_colored_polygon(PackedVector2Array([cr + Vector2(-r * 0.3, 0), cr + Vector2(-r * 0.25, -r * 0.3), cr + Vector2(-r * 0.1, -r * 0.12),
			cr + Vector2(0, -r * 0.35), cr + Vector2(r * 0.1, -r * 0.12), cr + Vector2(r * 0.25, -r * 0.3), cr + Vector2(r * 0.3, 0)]), Color(1.0, 0.85, 0.2))


static func _frog_view(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, front: bool) -> void:
	var skin := Color(0.32, 0.68, 0.28).lerp(Color.WHITE, hit)
	var dark := skin.darkened(0.4)
	for s in [-1.0, 1.0]:   # pernas dobradas dos lados
		ci.draw_set_transform(c + Vector2(s * r * 0.55, r * 0.35), 0.0, Vector2(0.7, 0.5))
		ci.draw_circle(Vector2.ZERO, r * 0.5, dark)
		ci.draw_set_transform(Vector2.ZERO)
	ci.draw_set_transform(c + Vector2(0, r * 0.1), 0.0, Vector2(1.0, 0.75))
	ci.draw_circle(Vector2.ZERO, r * 0.7, skin)
	ci.draw_set_transform(Vector2.ZERO)
	for s in [-1.0, 1.0]:
		_circle(ci, c + Vector2(s * r * 0.35, -r * 0.38), r * 0.24, skin)
		if front:
			_eye(ci, c + Vector2(s * r * 0.35, -r * 0.4), r * 0.17, Vector2.DOWN * 0.3)
	if front:
		ci.draw_arc(c + Vector2(0, -r * 0.05), r * 0.45, 0.35, PI - 0.35, 12, dark, 2.5)
		ci.draw_set_transform(c + Vector2(0, r * 0.35), 0.0, Vector2(1.0, 0.5 + 0.1 * sin(t * 4.0)))
		ci.draw_circle(Vector2.ZERO, r * 0.3, Color(0.88, 0.92, 0.6))
		ci.draw_set_transform(Vector2.ZERO)
	else:
		for k in 4:
			_circle(ci, c + Vector2((k - 1.5) * r * 0.25, r * 0.05 + (k % 2) * r * 0.15), r * 0.08, dark)


static var _web_tex: Texture2D

## Imagem pronta da teia (feita pixel a pixel uma vez: raios e voltas).
static func web_tex() -> Texture2D:
	if _web_tex != null:
		return _web_tex
	var S := 160
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var c := Vector2(S, S) / 2.0
	var R := S * 0.47
	var plot := func(p: Vector2, a: float):
		var x := int(p.x)
		var y := int(p.y)
		if x >= 0 and y >= 0 and x < S and y < S:
			var old := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(1, 1, 1, maxf(old.a, a)))
	var spokes := 10
	for k in spokes:
		var d := Vector2.from_angle(TAU * k / spokes)
		for i in int(R):
			plot.call(c + d * i, 0.85 - 0.3 * i / R)
	for ring in 6:
		var rr := R * (0.18 + ring * 0.16)
		for k in spokes:   # cada volta é feita de retas entre os raios (com uma barriguinha)
			var a0 := TAU * k / spokes
			var a1 := TAU * (k + 1) / spokes
			var p0 := c + Vector2.from_angle(a0) * rr
			var p1 := c + Vector2.from_angle(a1) * rr
			var n := int(p0.distance_to(p1)) + 1
			for i in n:
				var f := float(i) / n
				var p := p0.lerp(p1, f) - (p0.lerp(p1, 0.5) - c).normalized() * sin(f * PI) * rr * 0.06
				plot.call(p, 0.7)
	_web_tex = ImageTexture.create_from_image(img)
	return _web_tex


## Aranha pendurada (vista de frente): 8 pernas mexendo, olhinhos, a tecelã tem coroa de teia.
static func _spider(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, queen: bool) -> void:
	var body := (Color(0.35, 0.28, 0.4) if not queen else Color(0.45, 0.25, 0.5)).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.45)
	for s in [-1.0, 1.0]:
		for k in 4:
			var ph: float = t * 6.0 + k * 1.3 + (0.0 if s > 0 else PI)
			var hip: Vector2 = c + Vector2(s * r * 0.25, -r * 0.1 + k * r * 0.14)
			var knee: Vector2 = hip + Vector2(s * r * (0.55 + 0.05 * k), -r * (0.45 - k * 0.22) + sin(ph) * r * 0.08)
			var foot: Vector2 = knee + Vector2(s * r * 0.25, r * (0.5 + k * 0.1))
			ci.draw_polyline(PackedVector2Array([hip, knee, foot]), dark, maxf(2.0, r * 0.08))
	_circle(ci, c + Vector2(0, r * 0.35), r * 0.55, body)   # barriga
	_circle(ci, c + Vector2(-r * 0.15, r * 0.2), r * 0.15, Color(1, 1, 1, 0.25))
	_circle(ci, c + Vector2(0, -r * 0.2), r * 0.36, body.lightened(0.1))   # cabeça
	for s in [-1.0, 1.0]:
		_eye(ci, c + Vector2(s * r * 0.14, -r * 0.25), r * 0.12, Vector2.DOWN * 0.4)
		_circle(ci, c + Vector2(s * r * 0.3, -r * 0.42), r * 0.05, Color(0.1, 0.05, 0.1))
	if queen:   # marca dourada nas costas e uma coroa
		_circle(ci, c + Vector2(0, r * 0.4), r * 0.18, Color(1.0, 0.8, 0.25))
		var cr := c + Vector2(0, -r * 0.52)
		ci.draw_colored_polygon(PackedVector2Array([cr + Vector2(-r * 0.28, 0), cr + Vector2(-r * 0.22, -r * 0.25), cr + Vector2(-r * 0.08, -r * 0.08),
			cr + Vector2(0, -r * 0.3), cr + Vector2(r * 0.08, -r * 0.08), cr + Vector2(r * 0.22, -r * 0.25), cr + Vector2(r * 0.28, 0)]), Color(1.0, 0.85, 0.2))


## Centopeia de perfil: muitos gominhos e perninhas correndo.
static func _centipede(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, kind: String) -> void:
	var body := Color(0.85, 0.42, 0.18).lerp(Color.WHITE, hit)
	var dark := Color(0.35, 0.15, 0.06)
	if kind.ends_with("_frente") or kind.ends_with("_costas"):
		for k in range(4, -1, -1):
			_circle(ci, c + Vector2(sin(t * 8.0 + k) * r * 0.08, r * 0.3 - k * r * 0.2), r * (0.35 - 0.03 * k), body.darkened(0.06 * k))
		if kind.ends_with("_frente"):
			for s in [-1.0, 1.0]:
				_eye(ci, c + Vector2(s * r * 0.14, r * 0.2), r * 0.11, Vector2.DOWN * 0.3)
		return
	var n := 8
	for k in n:
		var x := c.x - r * 1.2 + k * r * 0.3
		var y := c.y + r * 0.2 + sin(t * 10.0 - k * 0.9) * r * 0.06
		for s in [0.0, 1.0]:
			var ph: float = t * 16.0 + k * 1.1 + s * PI
			ci.draw_line(Vector2(x, y), Vector2(x + sin(ph) * r * 0.12, c.y + r * 0.55), dark if s > 0.5 else dark.lightened(0.2), 1.5)
		_circle(ci, Vector2(x, y), r * 0.22, body if k % 2 == 0 else body.darkened(0.12))
	var hc := Vector2(c.x + r * 1.2, c.y + r * 0.12)
	_circle(ci, hc, r * 0.26, body.lightened(0.05))
	_eye(ci, hc + Vector2(r * 0.06, -r * 0.05), r * 0.1, Vector2.RIGHT)
	ci.draw_line(hc + Vector2(r * 0.1, -r * 0.2), hc + Vector2(r * 0.45, -r * 0.5), dark, 1.5)
	ci.draw_line(hc + Vector2(r * 0.2, -r * 0.15), hc + Vector2(r * 0.55, -r * 0.3), dark, 1.5)


## Folhinhas voando de lado (aviso: poucas e devagar; rajada: muitas e rápidas).
static func _draw_wind(m, ci: CanvasItem, origin: Vector2, st: String) -> void:
	var hz: Dictionary = m.hazard
	var area: Rect2 = m.world.play_area()
	var n := 10 if st == "aviso" else 26
	var spd := 260.0 if st == "aviso" else 900.0
	var d: float = float(hz.dir)
	var t: float = float(hz.time)
	for k in n:
		var y := area.position.y + fposmod(k * 97.0, area.size.y)
		var x := fposmod(k * 211.0 + t * spd, area.size.x + 80.0) - 40.0
		if d < 0.0:
			x = area.size.x - x
		var p := Vector2(area.position.x + x, y + sin(t * 4.0 + k) * 10.0) - origin
		ci.draw_line(p, p - Vector2(d * (14.0 if st == "aviso" else 40.0), 0), Color(1, 1, 1, 0.35), 2.0)
		PedroDraw.dot(ci, p, 4.0, Color(0.45, 0.7, 0.3, 0.9))


## Passarinho (azul, peito amarelo) ou Gavião (marrom, peito claro, bico curvo), de perfil.
static func _bird(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, hawk: bool) -> void:
	var body := (Color(0.35, 0.6, 0.95) if not hawk else Color(0.55, 0.38, 0.22)).lerp(Color.WHITE, hit)
	var chest := (Color(1.0, 0.85, 0.3) if not hawk else Color(0.95, 0.9, 0.8)).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.4)
	var flap := sin(t * (10.0 if not hawk else 5.0))
	# asa de lá
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.1, -r * 0.15), c + Vector2(-r * 0.7, -r * (0.2 + 0.7 * flap)), c + Vector2(r * 0.25, -r * 0.1)]), dark)
	# rabo
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.05), c + Vector2(-r * 1.15, -r * 0.25), c + Vector2(-r * 1.1, r * 0.15), c + Vector2(-r * 0.55, r * 0.15)]), dark)
	ci.draw_set_transform(c + Vector2(-r * 0.05, r * 0.05), -0.1, Vector2(1.0, 0.68))
	ci.draw_circle(Vector2.ZERO, r * 0.65, body)   # corpo
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_set_transform(c + Vector2(r * 0.15, r * 0.2), -0.1, Vector2(1.0, 0.6))
	ci.draw_circle(Vector2.ZERO, r * 0.42, chest)   # peito
	ci.draw_set_transform(Vector2.ZERO)
	var hc := c + Vector2(r * 0.55, -r * 0.3)
	_circle(ci, hc, r * 0.36, body)
	if hawk:   # bico curvo amarelo e sobrancelha brava
		ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(r * 0.28, -r * 0.1), hc + Vector2(r * 0.65, 0), hc + Vector2(r * 0.55, r * 0.18), hc + Vector2(r * 0.3, r * 0.1)]), Color(1.0, 0.8, 0.2))
		_eye(ci, hc + Vector2(r * 0.1, -r * 0.06), r * 0.12, Vector2.RIGHT)
		ci.draw_line(hc + Vector2(-r * 0.05, -r * 0.22), hc + Vector2(r * 0.25, -r * 0.14), dark.darkened(0.3), 3.0)
	else:
		ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(r * 0.3, -r * 0.05), hc + Vector2(r * 0.6, r * 0.05), hc + Vector2(r * 0.3, r * 0.12)]), Color(1.0, 0.65, 0.2))
		_eye(ci, hc + Vector2(r * 0.12, -r * 0.06), r * 0.13, Vector2.RIGHT)
	# asa de cá, batendo
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.2, -r * 0.05), c + Vector2(-r * 0.55, -r * (0.1 + 0.85 * flap)), c + Vector2(r * 0.05, -r * (0.15 + 0.5 * flap)), c + Vector2(r * 0.3, 0)]), body.lightened(0.12))
	ci.draw_line(c + Vector2(r * 0.05, r * 0.45), c + Vector2(r * 0.12, r * 0.7), Color(1.0, 0.65, 0.2), 2.0)   # perninha


## Tatuzinho de perfil (gomos cinza em arco) ou enrolado (bolinha listrada).
static func _pillbug(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, ball: bool) -> void:
	var shell := Color(0.55, 0.57, 0.65).lerp(Color.WHITE, hit)
	var dark := shell.darkened(0.4)
	if ball:
		_circle(ci, c + Vector2(0, r * 0.15), r * 0.72, dark)
		_circle(ci, c + Vector2(0, r * 0.12), r * 0.66, shell)
		for k in 5:
			var a := -0.9 + k * 0.45
			ci.draw_arc(c + Vector2(0, r * 0.12), r * 0.66, a - 1.2, a + 1.2, 6, dark, 2.0)
		_circle(ci, c + Vector2(-r * 0.25, -r * 0.15), r * 0.15, Color(1, 1, 1, 0.35))
		return
	for k in 7:   # perninhas
		var x := c.x - r * 0.7 + k * r * 0.22
		ci.draw_line(Vector2(x, c.y + r * 0.35), Vector2(x + sin(t * 14.0 + k * 1.3) * r * 0.08, c.y + r * 0.6), dark, 1.5)
	ci.draw_set_transform(c + Vector2(0, r * 0.25), 0.0, Vector2(1.0, 0.55))
	ci.draw_circle(Vector2.ZERO, r * 0.95, dark)
	ci.draw_circle(Vector2(0, -r * 0.05), r * 0.9, shell)
	ci.draw_set_transform(Vector2.ZERO)
	for k in 6:   # listras dos gomos
		var x := c.x - r * 0.65 + k * r * 0.26
		ci.draw_line(Vector2(x, c.y - r * 0.2 + absf(k - 2.5) * r * 0.06), Vector2(x, c.y + r * 0.35), dark, 2.0)
	_circle(ci, c + Vector2(r * 0.85, r * 0.15), r * 0.22, dark)
	_eye(ci, c + Vector2(r * 0.88, r * 0.08), r * 0.09, Vector2.RIGHT)
	ci.draw_line(c + Vector2(r * 1.0, r * 0.0), c + Vector2(r * 1.3, -r * 0.25), dark, 1.5)


## Minhoca rastejando dentro da terra (de lado): o corpo encolhe e estica, com
## terrinha em volta.
static func _worm_crawl(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.98, 0.58, 0.62).lerp(Color.WHITE, hit)
	var ring := body.darkened(0.2)
	var stretch := 1.0 + 0.18 * sin(t * 4.0)
	var n := 9
	var prev := Vector2.INF
	for k in n:
		var f := float(k) / (n - 1)
		var p := c + Vector2(lerpf(-r * 1.2, r * 1.0, f) * stretch, sin(t * 4.0 - f * 5.0) * r * 0.12)
		if prev != Vector2.INF:
			ci.draw_line(prev, p, body, r * 0.42)
		_circle(ci, p, r * 0.21, body)
		if k % 2 == 1 and k < n - 1:
			ci.draw_line(p + Vector2(0, -r * 0.2), p + Vector2(0, r * 0.2), ring, 2.0)
		prev = p
	_circle(ci, prev, r * 0.27, body.lightened(0.05))
	_eye(ci, prev + Vector2(r * 0.06, -r * 0.08), r * 0.1, Vector2.RIGHT)
	for k in 5:   # terrinha
		_circle(ci, c + Vector2(-r * 1.1 + k * r * 0.55, r * 0.38 + sin(k * 2.0) * r * 0.06), r * 0.1, Color(0.32, 0.22, 0.12))


## Gavião de perfil, planando: asas largas e compridas com "dedos" nas pontas,
## rabo em leque, bico curvo, peito claro listrado e garras à mostra.
static func _hawk(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var brown := Color(0.5, 0.33, 0.18).lerp(Color.WHITE, hit)
	var dark := Color(0.3, 0.19, 0.1).lerp(Color.WHITE, hit * 0.5)
	var cream := Color(0.96, 0.9, 0.78).lerp(Color.WHITE, hit)
	var flap := sin(t * 3.2)   # bate devagar: mais plana do que bate
	# asa de lá (mais escura, atrás do corpo)
	_hawk_wing(ci, c + Vector2(-r * 0.05, -r * 0.2), r * 1.0, -0.35 - 0.35 * flap, dark.darkened(0.15))
	# rabo em leque
	var tb := c + Vector2(-r * 0.55, r * 0.05)
	ci.draw_colored_polygon(PackedVector2Array([tb + Vector2(0, -r * 0.12), tb + Vector2(-r * 0.75, -r * 0.3), tb + Vector2(-r * 0.85, 0),
		tb + Vector2(-r * 0.75, r * 0.3), tb + Vector2(0, r * 0.14)]), brown)
	for k in 3:
		ci.draw_line(tb + Vector2(-r * 0.2, (k - 1) * r * 0.07), tb + Vector2(-r * 0.8, (k - 1) * r * 0.25), dark, 2.0)
	# corpo comprido e aerodinâmico
	ci.draw_set_transform(c + Vector2(0, r * 0.02), -0.05, Vector2(1.0, 0.5))
	ci.draw_circle(Vector2.ZERO, r * 0.68, brown)
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_set_transform(c + Vector2(r * 0.15, r * 0.14), -0.05, Vector2(1.0, 0.42))
	ci.draw_circle(Vector2.ZERO, r * 0.42, cream)
	ci.draw_set_transform(Vector2.ZERO)
	for k in 4:   # listras do peito
		var p := c + Vector2(-r * 0.05 + k * r * 0.14, r * 0.12 + (k % 2) * r * 0.05)
		ci.draw_line(p, p + Vector2(r * 0.06, r * 0.03), dark, 2.0)
	# garras
	for k in 2:
		var f := c + Vector2(r * (0.05 + 0.12 * k), r * 0.32)
		ci.draw_line(f, f + Vector2(r * 0.05, r * 0.18), Color(0.95, 0.75, 0.2), 3.0)
		for g in 3:
			ci.draw_line(f + Vector2(r * 0.05, r * 0.18), f + Vector2(r * (0.0 + 0.06 * g), r * 0.26), Color(0.15, 0.1, 0.05), 2.0)
	# cabeça e bico curvo
	var hc := c + Vector2(r * 0.68, -r * 0.12)
	_circle(ci, hc, r * 0.27, brown)
	_circle(ci, hc + Vector2(r * 0.04, r * 0.08), r * 0.17, cream)
	ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(r * 0.2, -r * 0.1), hc + Vector2(r * 0.48, -r * 0.03), hc + Vector2(r * 0.45, r * 0.12),
		hc + Vector2(r * 0.36, r * 0.06), hc + Vector2(r * 0.22, r * 0.08)]), Color(1.0, 0.8, 0.2))
	ci.draw_line(hc + Vector2(r * 0.45, r * 0.12), hc + Vector2(r * 0.4, r * 0.17), Color(0.2, 0.15, 0.05), 2.5)
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.06), r * 0.1, Vector2.RIGHT)
	ci.draw_line(hc + Vector2(-r * 0.06, -r * 0.16), hc + Vector2(r * 0.2, -r * 0.1), Color(0.15, 0.1, 0.05), 3.0)   # sobrancelha brava
	# asa de cá, por cima do corpo
	_hawk_wing(ci, c + Vector2(r * 0.05, -r * 0.12), r * 1.15, -0.2 - 0.45 * flap, brown)


static func _hawk_wing(ci: CanvasItem, root: Vector2, span: float, ang: float, col: Color) -> void:
	var d := Vector2.from_angle(ang - PI * 0.5 - 0.35)   # para cima e para trás
	var side := d.orthogonal()
	var tip := root + d * span
	var pts := PackedVector2Array([root + side * span * 0.18, root - side * span * 0.2])
	# borda de trás com as penas compridas ("dedos")
	for k in 5:
		var f := float(k) / 4.0
		var p := root.lerp(tip, 0.35 + 0.65 * f) - side * span * (0.25 - 0.12 * f)
		pts.append(p)
		pts.append(p + d * span * 0.08 - side * span * 0.12)
	pts.append(tip + d * span * 0.05)
	pts.append(tip + side * span * 0.08)
	pts.append(root.lerp(tip, 0.5) + side * span * 0.2)
	ci.draw_colored_polygon(pts, col)
	ci.draw_line(root, root.lerp(tip, 0.9), col.lightened(0.15), 2.0)


## Moscão que ajuda a carregar o Sapo Guloso: corpo verde-metálico, olhão
## vermelho e asas grandes batendo bem rápido (cada um num ritmo).
static func _carrier_fly(ci: CanvasItem, c: Vector2, r: float, t: float, ph: float, hit: float, back := false) -> void:
	var body := Color(0.2, 0.45, 0.4).lerp(Color.WHITE, hit)
	if back:
		body = body.darkened(0.25)
	# asa de inseto: bate muito rápido. A folha do Sapo Guloso tem 24 quadros e
	# este ritmo (12 batidas por volta) faz a asa trocar de lado a cada quadro
	var flap := sin(t * 48.0 + 0.7 + fposmod(ph, 1.8))
	for s in [-1.0, 1.0]:   # asas grandes para os lados, transparentes, batendo
		var a: float = (0.0 if s > 0.0 else PI) - float(s) * (0.35 + 0.55 * flap)
		ci.draw_set_transform(c + Vector2(0, -r * 0.2), a, Vector2(1.0, 0.42))
		ci.draw_circle(Vector2(r * 0.85, 0), r * 0.85, Color(0.85, 0.95, 1.0, 0.5 if not back else 0.32))
		ci.draw_arc(Vector2(r * 0.85, 0), r * 0.85, 0, TAU, 16, Color(0.6, 0.75, 0.85, 0.5), 2.0)
		ci.draw_set_transform(Vector2.ZERO)
	ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.7))
	ci.draw_circle(Vector2.ZERO, r * 0.6, body)
	ci.draw_set_transform(Vector2.ZERO)
	_circle(ci, c + Vector2(-r * 0.15, -r * 0.15), r * 0.15, Color(1, 1, 1, 0.3))
	_circle(ci, c + Vector2(r * 0.5, 0), r * 0.3, Color(0.75, 0.15, 0.12).lerp(Color.WHITE, hit))   # olhão vermelho
	for k in 3:   # perninhas segurando
		ci.draw_line(c + Vector2(-r * 0.2 + k * r * 0.2, -r * 0.3), c + Vector2(-r * 0.25 + k * r * 0.22, -r * 0.6), Color(0.1, 0.1, 0.1), 1.5)


# ================================================================ Grupo 2: Noite no Jardim

## Grilo de perfil (olhando para a direita): corpo verde-oliva, pernas de trás
## enormes dobradas, antenas compridas.
static func _cricket(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.45, 0.52, 0.22).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.45)
	var light := body.lightened(0.18)
	# pernas da frente e do meio
	for k in 2:
		var x := c.x + r * (0.35 - k * 0.35)
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y + r * 0.15), Vector2(x + r * 0.1, c.y + r * 0.45), Vector2(x + r * 0.22, c.y + r * 0.55)]), dark, 2.0)
	# perna de trás: coxa grossa para cima e canela fina para baixo
	var knee := c + Vector2(-r * 0.9, -r * 0.55)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.2, -r * 0.05), knee + Vector2(0, -r * 0.08), knee + Vector2(r * 0.08, r * 0.1), c + Vector2(-r * 0.1, r * 0.2)]), dark)
	ci.draw_line(knee, c + Vector2(-r * 1.05, r * 0.55), dark, 2.5)
	ci.draw_line(c + Vector2(-r * 1.05, r * 0.55), c + Vector2(-r * 0.8, r * 0.58), dark, 2.0)
	# corpo
	ci.draw_set_transform(c + Vector2(-r * 0.1, 0), 0.0, Vector2(1.0, 0.55))
	ci.draw_circle(Vector2.ZERO, r * 0.75, body)
	ci.draw_set_transform(Vector2.ZERO)
	# asas dobradas por cima (com listrinhas)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.85, -r * 0.05), c + Vector2(r * 0.2, -r * 0.4), c + Vector2(r * 0.35, -r * 0.2), c + Vector2(-r * 0.7, r * 0.1)]), light)
	for k in 3:
		ci.draw_line(c + Vector2(-r * (0.6 - k * 0.25), -r * (0.08 + k * 0.09)), c + Vector2(-r * (0.45 - k * 0.25), r * 0.05), dark, 1.0)
	# cabeça e olho
	var hc := c + Vector2(r * 0.62, -r * 0.08)
	_circle(ci, hc, r * 0.34, body)
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.08), r * 0.12, Vector2.RIGHT)
	# antenas balançando
	for k in 2:
		var tip := hc + Vector2(r * (1.0 - k * 0.3), -r * (1.1 - k * 0.15)) + Vector2(sin(t * 4.0 + k) * r * 0.1, 0)
		ci.draw_polyline(PackedVector2Array([hc + Vector2(r * 0.1, -r * 0.25), hc + Vector2(r * 0.5, -r * 0.8), tip]), dark, 1.5)


## Grilo visto de frente / de costas (andando para o fundo do chão ou vindo).
static func _cricket_view(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, front: bool) -> void:
	var body := Color(0.45, 0.52, 0.22).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.45)
	for sd in [-1.0, 1.0]:   # pernas de trás em "V"
		ci.draw_polyline(PackedVector2Array([c + Vector2(sd * r * 0.25, r * 0.1), c + Vector2(sd * r * 0.8, -r * 0.45), c + Vector2(sd * r * 0.85, r * 0.55)]), dark, 2.5)
	ci.draw_set_transform(c, 0.0, Vector2(0.65, 1.0))
	ci.draw_circle(Vector2.ZERO, r * 0.6, body)
	ci.draw_set_transform(Vector2.ZERO)
	if front:
		_circle(ci, c + Vector2(0, -r * 0.45), r * 0.32, body)
		_eye(ci, c + Vector2(-r * 0.14, -r * 0.5), r * 0.1, Vector2.DOWN)
		_eye(ci, c + Vector2(r * 0.14, -r * 0.5), r * 0.1, Vector2.DOWN)
	for sd in [-1.0, 1.0]:
		ci.draw_line(c + Vector2(sd * r * 0.1, -r * 0.7), c + Vector2(sd * r * 0.45 + sin(t * 4.0) * r * 0.08, -r * 1.3), dark, 1.5)


## Mariposa vista de cima: asas grandes e peludinhas (cor de poeira), com
## "olhos" desenhados nas asas, batendo rápido.
static func _moth(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var wing := Color(0.82, 0.74, 0.55).lerp(Color.WHITE, hit)
	var dark := wing.darkened(0.35)
	var flap := 0.55 + 0.45 * sin(t * 20.0)   # 0,1..1 (fecha e abre)
	for sd in [-1.0, 1.0]:
		ci.draw_set_transform(c, 0.0, Vector2(sd * flap, 1.0))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(r * 0.1, -r * 0.2), Vector2(r * 0.95, -r * 0.75), Vector2(r * 1.1, -r * 0.1), Vector2(r * 0.25, r * 0.1)]), wing)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(r * 0.1, r * 0.05), Vector2(r * 0.8, r * 0.25), Vector2(r * 0.55, r * 0.75), Vector2(r * 0.12, r * 0.35)]), wing.darkened(0.1))
		ci.draw_circle(Vector2(r * 0.65, -r * 0.35), r * 0.17, dark)
		ci.draw_circle(Vector2(r * 0.65, -r * 0.35), r * 0.08, Color(0.95, 0.85, 0.5))
		ci.draw_line(Vector2(r * 0.15, -r * 0.15), Vector2(r * 0.95, -r * 0.6), dark, 1.0)
		ci.draw_set_transform(Vector2.ZERO)
	ci.draw_set_transform(c, 0.0, Vector2(0.45, 1.0))
	ci.draw_circle(Vector2(0, r * 0.1), r * 0.45, Color(0.6, 0.5, 0.36).lerp(Color.WHITE, hit))   # corpo peludo
	ci.draw_set_transform(Vector2.ZERO)
	_circle(ci, c + Vector2(0, -r * 0.32), r * 0.18, Color(0.55, 0.45, 0.32))
	for sd in [-1.0, 1.0]:   # antenas em pena
		ci.draw_line(c + Vector2(sd * r * 0.05, -r * 0.45), c + Vector2(sd * r * 0.35, -r * 0.8), dark, 1.5)


## Morcegão de perfil (olhando para a direita): asas de couro com dedos,
## orelhonas, olhinho vermelho e dentinhos.
static func _bat(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var skin := Color(0.32, 0.26, 0.42).lerp(Color.WHITE, hit)
	var dark := skin.darkened(0.45)
	var memb := Color(0.42, 0.32, 0.5).lerp(Color.WHITE, hit)
	var flap := sin(t * 8.0)
	for far in [true, false]:   # asa de lá (escura, um pouco atrasada) e a de cá
		var k := 0.5 - 0.5 * (sin(t * 8.0 - 0.5) if far else flap)   # 0 = lá em cima, 1 = lá embaixo
		var a := -2.0 - 1.75 * k   # de cima para trás e para baixo
		var sh := c + Vector2(r * 0.05, -r * (0.2 if far else 0.12))
		var tip := sh + Vector2.from_angle(a) * r * 1.55
		var wrist := sh + Vector2.from_angle(a + 0.55) * r * 0.85
		var rear := c + Vector2(-r * 0.45, r * 0.15)
		var pts := PackedVector2Array([sh, wrist, tip])
		for q in 4:   # borda de trás em curvinhas (entre os dedos)
			var f := float(q + 1) / 4.0
			var p := tip.lerp(rear, f)
			pts.append(p + (sh - p).normalized() * r * 0.12 * (1.0 if q % 2 == 0 else 0.0))
		ci.draw_colored_polygon(pts, dark if far else memb)
		for q in 3:   # dedos da asa
			ci.draw_line(wrist, tip.lerp(rear, float(q) / 3.0), dark.darkened(0.25), 2.0)
		ci.draw_line(sh, wrist, dark.darkened(0.25), 3.0)
	# corpo peludo
	ci.draw_set_transform(c + Vector2(-r * 0.05, r * 0.05), 0.0, Vector2(1.0, 0.75))
	ci.draw_circle(Vector2.ZERO, r * 0.5, skin)
	ci.draw_set_transform(Vector2.ZERO)
	var hc := c + Vector2(r * 0.45, -r * 0.18)
	for k in 2:   # orelhonas
		var ex := hc + Vector2(-r * 0.12 + k * r * 0.2, -r * 0.2)
		ci.draw_colored_polygon(PackedVector2Array([ex + Vector2(-r * 0.1, 0), ex + Vector2(-r * 0.02, -r * 0.42), ex + Vector2(r * 0.12, 0)]), skin)
		ci.draw_colored_polygon(PackedVector2Array([ex + Vector2(-r * 0.05, -r * 0.02), ex + Vector2(-r * 0.01, -r * 0.3), ex + Vector2(r * 0.06, -r * 0.02)]), Color(0.75, 0.45, 0.55))
	_circle(ci, hc, r * 0.3, skin)
	_circle(ci, hc + Vector2(r * 0.25, r * 0.05), r * 0.14, skin.lightened(0.1))   # focinho
	_circle(ci, hc + Vector2(r * 0.08, -r * 0.06), r * 0.08, Color(1.0, 0.25, 0.2))   # olho
	_circle(ci, hc + Vector2(r * 0.1, -r * 0.08), r * 0.03, Color(1, 1, 1))
	for k in 2:   # dentinhos
		var tx := hc + Vector2(r * (0.22 + k * 0.08), r * 0.17)
		ci.draw_colored_polygon(PackedVector2Array([tx, tx + Vector2(r * 0.05, 0), tx + Vector2(r * 0.025, r * 0.08)]), Color(1, 1, 1))
	ci.draw_line(c + Vector2(-r * 0.1, r * 0.4), c + Vector2(-r * 0.15, r * 0.6), dark, 2.0)   # pezinhos
	ci.draw_line(c + Vector2(r * 0.1, r * 0.4), c + Vector2(r * 0.12, r * 0.6), dark, 2.0)


# ================================================================ Grupo 2: Dia de Chuva

## Lagarta mede-palmo de perfil: corpo verde em arco (sobe e estica).
static func _inchworm(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.5, 0.78, 0.25).lerp(Color.WHITE, hit)
	var arch := 0.5 + 0.5 * sin(t * 4.0)   # 0 = esticada, 1 = em arco
	var half := r * lerpf(1.25, 0.7, arch)
	var n := 9
	for k in n:
		var f := float(k) / (n - 1)
		var x := lerpf(-half, half, f)
		var y := r * 0.45 - sin(f * PI) * r * 1.3 * arch
		_circle(ci, c + Vector2(x, y), r * 0.3, body.darkened(0.08 * (k % 2)))
	var hc := c + Vector2(half + r * 0.1, r * 0.3)
	_circle(ci, hc, r * 0.32, body.lightened(0.08))
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.08), r * 0.1, Vector2.RIGHT)
	for sd in [-1.0, 1.0]:   # pezinhos nas pontas (agarrados no chão)
		var px: float = c.x + sd * half
		ci.draw_line(Vector2(px, c.y + r * 0.6), Vector2(px + r * 0.1, c.y + r * 0.78), body.darkened(0.4), 2.0)


## Lesmão de Lama de perfil (olhando para a direita): corpão marrom molhado,
## dois chifrinhos com olhos que balançam, boca brava.
static func _big_slug(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.55, 0.42, 0.28).lerp(Color.WHITE, hit)
	var belly := Color(0.72, 0.6, 0.42).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.35)
	var wave := sin(t * 4.0)
	ci.draw_set_transform(c + Vector2(-r * 0.15, r * 0.25), 0.0, Vector2(1.0, 0.45))
	ci.draw_circle(Vector2.ZERO, r * 1.05, dark)
	ci.draw_set_transform(Vector2.ZERO)
	for k in 6:   # corpo em ondas (ele anda contraindo)
		var f := float(k) / 5.0
		var x := lerpf(-r * 0.95, r * 0.55, f)
		var y := -r * 0.05 - sin(f * PI) * r * 0.35 + sin(t * 4.0 - f * 3.0) * r * 0.05
		_circle(ci, c + Vector2(x, y), r * (0.42 + 0.12 * sin(f * PI)), body)
	ci.draw_set_transform(c + Vector2(-r * 0.15, r * 0.28), 0.0, Vector2(1.0, 0.28))
	ci.draw_circle(Vector2.ZERO, r * 0.95, belly)
	ci.draw_set_transform(Vector2.ZERO)
	for p in [Vector2(-0.6, -0.25), Vector2(-0.2, -0.4), Vector2(0.15, -0.3), Vector2(-0.45, 0.0)]:   # manchas e brilho molhado
		_circle(ci, c + p * r, r * 0.09, dark)
	_circle(ci, c + Vector2(-r * 0.35, -r * 0.45), r * 0.12, Color(1, 1, 1, 0.35))
	var hc := c + Vector2(r * 0.7, -r * 0.05)
	_circle(ci, hc, r * 0.36, body)
	for k in 2:   # chifrinhos com olhos
		var base := hc + Vector2(r * (0.0 + k * 0.15), -r * 0.25)
		var tip := base + Vector2(r * (0.15 + k * 0.1) + wave * r * 0.06, -r * (0.6 - k * 0.08))
		ci.draw_line(base, tip, body, r * 0.12)
		_circle(ci, tip, r * 0.13, belly)
		_eye(ci, tip + Vector2(r * 0.03, 0), r * 0.08, Vector2.RIGHT)
	ci.draw_arc(hc + Vector2(r * 0.18, r * 0.12), r * 0.14, 0.2, PI - 0.2, 8, dark.darkened(0.3), 2.5)   # boca


# ================================================================ Grupo 2: Colmeia e Vespeiro

## Besourinho azul-esverdeado empurrando uma bola de mel (perfil, para a direita).
static func _dung_beetle(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var shell := Color(0.2, 0.45, 0.55).lerp(Color.WHITE, hit)
	var dark := shell.darkened(0.5)
	var ball := c + Vector2(r * 0.75, r * 0.05)
	var roll := t * 4.0
	_circle(ci, ball, r * 0.62, Color(0.95, 0.65, 0.12).lerp(Color.WHITE, hit))   # bola de mel
	_circle(ci, ball + Vector2.from_angle(roll) * r * 0.3, r * 0.14, Color(1.0, 0.85, 0.35))
	_circle(ci, ball + Vector2(-r * 0.2, -r * 0.25), r * 0.13, Color(1, 1, 1, 0.5))
	for k in 3:   # perninhas
		var x := c.x - r * 0.5 + k * r * 0.35
		ci.draw_line(Vector2(x, c.y + r * 0.2), Vector2(x + sin(t * 8.0 + k) * r * 0.12, c.y + r * 0.55), dark, 2.0)
	ci.draw_set_transform(c + Vector2(-r * 0.25, 0), -0.15, Vector2(1.0, 0.75))
	ci.draw_circle(Vector2.ZERO, r * 0.55, shell)
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_line(c + Vector2(-r * 0.6, -r * 0.05), c + Vector2(r * 0.15, -r * 0.3), dark, 1.5)
	_circle(ci, c + Vector2(-r * 0.4, -r * 0.25), r * 0.12, Color(1, 1, 1, 0.35))
	var hc := c + Vector2(r * 0.25, r * 0.0)
	_circle(ci, hc, r * 0.22, dark)
	_eye(ci, hc + Vector2(r * 0.05, -r * 0.05), r * 0.07, Vector2.RIGHT)


## Vespinha (das esquadrilhas), de perfil para a direita: amarela e preta,
## asas batendo rápido (24 quadros na folha), ferrãozinho.
static func _small_wasp(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var yel := Color(1.0, 0.78, 0.1).lerp(Color.WHITE, hit)
	var blk := Color(0.12, 0.1, 0.08)
	var flap := sin(t * 48.0 + 0.7)
	for k in 3:   # abdômen listrado
		_circle(ci, c + Vector2(-r * (0.35 + k * 0.22), r * 0.08 + k * r * 0.04), r * (0.38 - k * 0.07), yel if k % 2 == 0 else blk)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.95, r * 0.12), c + Vector2(-r * 1.25, r * 0.3), c + Vector2(-r * 0.9, r * 0.28)]), blk)
	_circle(ci, c + Vector2(r * 0.1, 0), r * 0.3, blk)
	_circle(ci, c + Vector2(r * 0.48, -r * 0.05), r * 0.28, yel)
	_eye(ci, c + Vector2(r * 0.58, -r * 0.1), r * 0.1, Vector2.RIGHT)
	ci.draw_line(c + Vector2(r * 0.6, -r * 0.3), c + Vector2(r * 0.85, -r * 0.6), blk, 1.5)
	for far in [true, false]:
		var a := -1.9 + flap * 0.55 + (0.15 if far else 0.0)
		var base := c + Vector2(r * 0.05, -r * 0.2)
		ci.draw_set_transform(base + Vector2.from_angle(a) * r * 0.42, a, Vector2(1.0, 0.38))
		ci.draw_circle(Vector2.ZERO, r * 0.42, Color(0.85, 0.92, 1.0, 0.35 if far else 0.55))
		ci.draw_set_transform(Vector2.ZERO)


## Vespa-Rainha de perfil (para a direita): grandona, coroa, abdômen listrado
## comprido e ferrão grande; asas batendo.
static func _queen_wasp(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var yel := Color(1.0, 0.72, 0.08).lerp(Color.WHITE, hit)
	var blk := Color(0.14, 0.1, 0.08)
	var flap := sin(t * 24.0)
	for k in 5:   # abdômen grande listrado
		var f := float(k) / 4.0
		_circle(ci, c + Vector2(-r * (0.25 + f * 0.75), r * (0.15 + f * 0.18)), r * (0.48 - f * 0.18), yel if k % 2 == 0 else blk)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.05, r * 0.3), c + Vector2(-r * 1.55, r * 0.6), c + Vector2(-r * 1.0, r * 0.48)]), blk)   # ferrão
	for k in 3:   # pernas
		var x := c.x + r * (0.0 + k * 0.18)
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y + r * 0.2), Vector2(x - r * 0.1, c.y + r * 0.5), Vector2(x + r * 0.02, c.y + r * 0.72)]), blk, 2.5)
	_circle(ci, c + Vector2(r * 0.15, 0), r * 0.36, blk)   # tórax
	var hc := c + Vector2(r * 0.62, -r * 0.1)
	_circle(ci, hc, r * 0.34, yel)
	_circle(ci, hc + Vector2(r * 0.12, -r * 0.05), r * 0.16, blk)   # olhão composto
	_circle(ci, hc + Vector2(r * 0.16, -r * 0.1), r * 0.05, Color(1, 1, 1, 0.8))
	ci.draw_line(hc + Vector2(r * 0.25, r * 0.15), hc + Vector2(r * 0.38, r * 0.25), blk, 3.0)   # mandíbula
	for k in 2:   # antenas
		ci.draw_polyline(PackedVector2Array([hc + Vector2(r * 0.05, -r * 0.3), hc + Vector2(r * (0.15 + k * 0.15), -r * 0.65), hc + Vector2(r * (0.35 + k * 0.15), -r * 0.75)]), blk, 2.0)
	var crown := hc + Vector2(-r * 0.12, -r * 0.38)   # coroa
	ci.draw_colored_polygon(PackedVector2Array([crown + Vector2(-r * 0.2, 0), crown + Vector2(-r * 0.22, -r * 0.2), crown + Vector2(-r * 0.1, -r * 0.08),
		crown + Vector2(0, -r * 0.25), crown + Vector2(r * 0.1, -r * 0.08), crown + Vector2(r * 0.22, -r * 0.2), crown + Vector2(r * 0.2, 0)]), Color(1.0, 0.85, 0.2))
	for far in [true, false]:   # asas
		var a := -1.85 + flap * 0.5 + (0.2 if far else 0.0)
		var base := c + Vector2(r * 0.1, -r * 0.3)
		ci.draw_set_transform(base + Vector2.from_angle(a) * r * 0.6, a, Vector2(1.0, 0.36))
		ci.draw_circle(Vector2.ZERO, r * 0.62, Color(0.85, 0.92, 1.0, 0.3 if far else 0.5))
		ci.draw_set_transform(Vector2.ZERO)


# ================================================================ Grupo 2: Formigueiro e Labirinto

## Formiga-soldado de perfil (para a direita): cabeçona com mandíbulas grandes.
static func _soldier_ant(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.7, 0.2, 0.12).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.45)
	for k in 3:   # pernas
		var x := c.x - r * 0.25 + k * r * 0.25
		var sw := sin(t * 12.0 + k * 2.0) * r * 0.12
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y), Vector2(x - r * 0.15 + sw, c.y + r * 0.3), Vector2(x - r * 0.05 + sw, c.y + r * 0.55)]), dark, 2.0)
	_circle(ci, c + Vector2(-r * 0.6, r * 0.05), r * 0.42, body)   # abdômen
	_circle(ci, c + Vector2(-r * 0.05, -r * 0.02), r * 0.22, body)
	var hc := c + Vector2(r * 0.48, -r * 0.08)
	_circle(ci, hc, r * 0.4, body.darkened(0.1))   # cabeçona
	_eye(ci, hc + Vector2(r * 0.1, -r * 0.12), r * 0.1, Vector2.RIGHT)
	var bite := 0.15 * sin(t * 8.0)
	for sd in [-1.0, 1.0]:   # mandíbulas
		ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(r * 0.3, sd * r * 0.06), hc + Vector2(r * 0.8, sd * r * (0.22 + bite)), hc + Vector2(r * 0.85, sd * r * (0.08 + bite)), hc + Vector2(r * 0.32, sd * r * 0.16)]), dark)
	ci.draw_polyline(PackedVector2Array([hc + Vector2(0, -r * 0.35), hc + Vector2(r * 0.2, -r * 0.7), hc + Vector2(r * 0.5, -r * 0.75)]), dark, 1.5)


## Formiga alada vista de cima: corpinho escuro e asas transparentes batendo.
static func _winged_ant(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.45, 0.22, 0.12).lerp(Color.WHITE, hit)
	var flap := 0.6 + 0.4 * sin(t * 40.0)
	for sd in [-1.0, 1.0]:
		ci.draw_set_transform(c + Vector2(sd * r * 0.45 * flap, -r * 0.1), sd * 0.3, Vector2(1.0, 0.4))
		ci.draw_circle(Vector2.ZERO, r * 0.55, Color(0.9, 0.95, 1.0, 0.45))
		ci.draw_set_transform(Vector2.ZERO)
	_circle(ci, c + Vector2(0, r * 0.45), r * 0.3, body)
	_circle(ci, c + Vector2(0, r * 0.05), r * 0.18, body)
	_circle(ci, c + Vector2(0, -r * 0.3), r * 0.24, body)
	for sd in [-1.0, 1.0]:
		ci.draw_line(c + Vector2(sd * r * 0.08, -r * 0.45), c + Vector2(sd * r * 0.3, -r * 0.75), body.darkened(0.3), 1.5)


## Besouro-Rinoceronte de perfil (para a direita): carapaça marrom brilhante e
## o chifre enorme curvado para cima.
static func _rhino(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var shell := Color(0.42, 0.26, 0.14).lerp(Color.WHITE, hit)
	var dark := shell.darkened(0.5)
	for k in 3:   # pernas fortes
		var x := c.x - r * 0.45 + k * r * 0.4
		var sw := sin(t * 8.0 + k * 2.0) * r * 0.1
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y + r * 0.2), Vector2(x - r * 0.15 + sw, c.y + r * 0.5), Vector2(x + sw, c.y + r * 0.72)]), dark, 4.0)
	ci.draw_set_transform(c + Vector2(-r * 0.2, 0), 0.0, Vector2(1.0, 0.72))
	ci.draw_circle(Vector2.ZERO, r * 0.75, shell)
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_line(c + Vector2(-r * 0.2, -r * 0.54), c + Vector2(-r * 0.2, r * 0.5), dark, 2.0)   # risco das asas
	_circle(ci, c + Vector2(-r * 0.45, -r * 0.3), r * 0.15, Color(1, 1, 1, 0.3))
	var hc := c + Vector2(r * 0.55, -r * 0.05)
	_circle(ci, hc, r * 0.34, shell.darkened(0.15))
	var horn := PackedVector2Array([hc + Vector2(r * 0.1, -r * 0.2), hc + Vector2(r * 0.45, -r * 0.55), hc + Vector2(r * 0.5, -r * 1.05),
		hc + Vector2(r * 0.62, -r * 0.5), hc + Vector2(r * 0.35, -r * 0.05)])
	ci.draw_colored_polygon(horn, dark)
	_eye(ci, hc + Vector2(r * 0.12, r * 0.02), r * 0.09, Vector2.RIGHT)


## Larvinha branca (de besouro) que sai da terra: corpo em gomos curvado.
static func _grub(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.95, 0.9, 0.78).lerp(Color.WHITE, hit)
	var base := c + Vector2(0, r * 0.85)
	ci.draw_set_transform(base + Vector2(0, r * 0.05), 0.0, Vector2(1.0, 0.4))
	ci.draw_circle(Vector2.ZERO, r * 0.7, Color(0.3, 0.2, 0.12))   # buraco
	ci.draw_set_transform(Vector2.ZERO)
	for k in 6:
		var f := float(k) / 5.0
		var p := base + Vector2(sin(f * PI * 0.9 + sin(t * 4.0) * 0.2) * r * 0.45, -f * r * 1.4)
		_circle(ci, p, r * (0.42 - f * 0.1), body.darkened(0.06 * (k % 2)))
	var hc := base + Vector2(sin(PI * 0.9) * r * 0.45, -r * 1.5)
	_circle(ci, hc, r * 0.3, Color(0.75, 0.45, 0.2).lerp(Color.WHITE, hit))
	_eye(ci, hc + Vector2(r * 0.08, 0), r * 0.07, Vector2.RIGHT)


## Toupeira de frente: corpo cinza aveludado, mãozonas rosadas de cavar,
## focinho estrela e olhinhos pequenos. Cavando (e.dig): afunda na terra.
static func _mole(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var fur := Color(0.32, 0.3, 0.36).lerp(Color.WHITE, hit)
	var pink := Color(0.95, 0.6, 0.65).lerp(Color.WHITE, hit)
	ci.draw_set_transform(c + Vector2(0, r * 0.75), 0.0, Vector2(1.0, 0.3))
	ci.draw_circle(Vector2.ZERO, r * 1.05, Color(0.35, 0.24, 0.14))   # montinho de terra
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_set_transform(c + Vector2(0, r * 0.1), 0.0, Vector2(0.95, 1.0))
	ci.draw_circle(Vector2.ZERO, r * 0.75, fur)
	ci.draw_set_transform(Vector2.ZERO)
	_circle(ci, c + Vector2(-r * 0.25, -r * 0.35), r * 0.2, fur.lightened(0.08))
	var dig := sin(t * 8.0) * 0.25
	for sd in [-1.0, 1.0]:   # mãozonas cavando
		var hp := c + Vector2(sd * r * 0.75, r * (0.25 + dig * sd * 0.3))
		_circle(ci, hp, r * 0.3, pink)
		for k in 4:
			var cl := hp + Vector2.from_angle(-PI / 2.0 + sd * (0.3 + k * 0.35)) * r * 0.32
			ci.draw_line(hp, cl, Color(0.95, 0.92, 0.85), 2.5)
	_eye(ci, c + Vector2(-r * 0.2, -r * 0.25), r * 0.07, Vector2.DOWN)
	_eye(ci, c + Vector2(r * 0.2, -r * 0.25), r * 0.07, Vector2.DOWN)
	var nose := c + Vector2(0, -r * 0.02)
	for k in 8:   # focinho estrela
		_circle(ci, nose + Vector2.from_angle(TAU * k / 8.0) * r * 0.14, r * 0.07, pink)
	_circle(ci, nose, r * 0.09, pink.darkened(0.2))
