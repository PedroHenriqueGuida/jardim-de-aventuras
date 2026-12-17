class_name GardenBugs3
extends RefCounted
## Bichos, chefões e perigos do Grupo 3 (fases 11 a 15).
##
## Mesmas regras do GardenBugs: os desenhos daqui só servem para GERAR as
## imagens prontas (folhas de quadros); no jogo cada bicho é uma imagem.
## Movimentos de animação usam frequências múltiplas de 4 (sin(t * 4k)) para
## o ciclo fechar certinho nos quadros prontos (EnemySprites.PERIOD).
##
## Fase 11, Cozinha da Casa (perigo: Chinelo!)
##   barata         corre em disparadas e para; muda de direção do nada
##   mosca_fruta    enxame miudinho que voa junto, rodeando
##   formiga_acucar andam em fila, uma atrás da outra, pelo mesmo caminho
##   ooteca         capsulinha de ovos do Baratão: se não destruir, vira baratas
##   Baratão (chefão): corre pelo chão, depois voa desgovernado e solta ootecas
## Fase 12, Lago à Noite (perigo: peixe que pula; vaga-lumes amigos dão luz)
##   pernilongo     enxame chato (anda como o mosquito)
##   patinador      desliza rapidíssimo pela água, para e desliza de novo
##   libelula_noite voa e dá investidas
##   Barata-d'água (chefão): mergulha (só ondinhas), sobe de surpresa
## Fase 13, Outono e Folhas (perigo: rajada de folhas)
##   bicho_folha    parece uma folha caída; só anda quando o inseto chega perto
##   percevejo      voa devagar; quando morre deixa uma nuvem de fedor (lento)
##   taturana       lagarta peluda, devagar
##   Louva-a-deus (chefão): camuflado nas folhas, ergue as garras e dá o bote
## Fase 14, Teia Gigante (perigo: fios grudentos; o tiro corta)
##   aranhinha      desce e sobe pelo fio
##   opiliao        pernas compridas, corpo pequenino, anda devagar
##   mosca_presa    presa na teia, se debatendo (não sai do lugar)
##   Aranha-Rainha (chefão): anda pela teia, solta fios e vem quando você gruda
## Fase 15, Piquenique no Parque (perigo: marcha das formigas)
##   formiguinha    em colunas que atravessam o chão
##   mosca_varejeira verdona: paira e mergulha no inseto
##   borboleta      voa leve, solta pólen
##   formigao       formigona carregando migalha, aguenta muito tiro
##   General Formigão (chefão): comanda as colunas, joga torrões de açúcar

const TYPES := {
	# Cozinha da Casa
	"barata": {"hp": 3, "r": 19.0, "speed": 150.0, "score": 25, "shoot": 0.0},
	"mosca_fruta": {"hp": 1, "r": 11.0, "speed": 120.0, "score": 10, "shoot": 0.0},
	"formiga_acucar": {"hp": 2, "r": 14.0, "speed": 80.0, "score": 15, "shoot": 0.0},
	"ooteca": {"hp": 3, "r": 14.0, "speed": 0.0, "score": 15, "shoot": 0.0},
	# Lago à Noite
	"pernilongo": {"hp": 1, "r": 12.0, "speed": 150.0, "score": 15, "shoot": 0.0},
	"patinador": {"hp": 2, "r": 17.0, "speed": 200.0, "score": 20, "shoot": 0.0},
	"libelula_noite": {"hp": 3, "r": 21.0, "speed": 160.0, "score": 30, "shoot": 0.0},
	# Outono e Folhas
	"bicho_folha": {"hp": 3, "r": 20.0, "speed": 70.0, "score": 25, "shoot": 0.0},
	"percevejo": {"hp": 2, "r": 17.0, "speed": 70.0, "score": 20, "shoot": 0.0},
	"taturana": {"hp": 4, "r": 19.0, "speed": 40.0, "score": 25, "shoot": 0.0},
	# Teia Gigante
	"aranhinha": {"hp": 2, "r": 15.0, "speed": 60.0, "score": 20, "shoot": 3.6},
	"opiliao": {"hp": 3, "r": 15.0, "speed": 45.0, "score": 25, "shoot": 0.0},
	"mosca_presa": {"hp": 2, "r": 16.0, "speed": 0.0, "score": 15, "shoot": 0.0},
	# Piquenique no Parque
	"formiguinha": {"hp": 1, "r": 12.0, "speed": 110.0, "score": 10, "shoot": 0.0},
	"mosca_varejeira": {"hp": 3, "r": 19.0, "speed": 140.0, "score": 25, "shoot": 0.0},
	"borboleta": {"hp": 2, "r": 21.0, "speed": 90.0, "score": 20, "shoot": 3.0},
	"formigao": {"hp": 6, "r": 22.0, "speed": 55.0, "score": 40, "shoot": 0.0, "big": true},
}
const BOSSES := {
	"baratao": {"name": "Baratão Voador", "hp": 165, "r": 58.0, "score": 1700},
	"barata_dagua": {"name": "Barata-d'água", "hp": 175, "r": 56.0, "score": 1800},
	"louva_deus": {"name": "Louva-a-deus Gigante", "hp": 185, "r": 60.0, "score": 1900},
	"aranha_rainha": {"name": "Aranha-Rainha", "hp": 200, "r": 62.0, "score": 2000},
	"general_formigao": {"name": "General Formigão", "hp": 220, "r": 64.0, "score": 2200},
}
const BOSS_SPAWNS := {"baratao": ["barata", "ooteca"], "barata_dagua": ["pernilongo"], "louva_deus": ["bicho_folha"],
	"aranha_rainha": ["aranhinha"], "general_formigao": ["formiguinha", "formigao"]}
const GROUND := ["barata", "formiga_acucar", "ooteca", "patinador", "bicho_folha", "taturana", "opiliao", "formiguinha", "formigao"]
const LOW := {"barata": 1.0, "formiga_acucar": 1.0, "ooteca": 1.0, "patinador": 1.0, "bicho_folha": 1.0, "taturana": 1.0, "opiliao": 1.0, "formiguinha": 1.0, "formigao": 1.0}
const THREAD := ["aranhinha"]
const COLORS := {
	"barata": Color(0.55, 0.32, 0.18), "mosca_fruta": Color(0.85, 0.55, 0.3), "formiga_acucar": Color(0.3, 0.2, 0.15),
	"ooteca": Color(0.5, 0.3, 0.16), "baratao": Color(0.5, 0.28, 0.15),
	"pernilongo": Color(0.7, 0.72, 0.8), "patinador": Color(0.4, 0.45, 0.5), "libelula_noite": Color(0.35, 0.75, 0.95), "barata_dagua": Color(0.42, 0.36, 0.25),
	"bicho_folha": Color(0.85, 0.55, 0.2), "percevejo": Color(0.45, 0.55, 0.3), "taturana": Color(0.95, 0.75, 0.35), "louva_deus": Color(0.75, 0.6, 0.25),
	"aranhinha": Color(0.45, 0.4, 0.5), "opiliao": Color(0.55, 0.42, 0.3), "mosca_presa": Color(0.4, 0.45, 0.5), "aranha_rainha": Color(0.35, 0.25, 0.4),
	"formiguinha": Color(0.78, 0.26, 0.1), "mosca_varejeira": Color(0.25, 0.75, 0.4), "borboleta": Color(1.0, 0.6, 0.25), "formigao": Color(0.5, 0.18, 0.1),
	"general_formigao": Color(0.55, 0.15, 0.1),
}
## Para o EnemySprites: como girar/espelhar cada um e quantos quadros.
const ROTATE := {"barata": "side", "formiga_acucar": "side", "ooteca": "side", "baratao": "face_r", "patinador": "side",
	"libelula_noite": "side", "barata_dagua": "face_r", "bicho_folha": "side", "percevejo": "side", "taturana": "side",
	"louva_deus": "face_r", "opiliao": "side", "formiguinha": "side", "mosca_varejeira": "side", "borboleta": "side",
	"formigao": "side", "general_formigao": "face_r", "pernilongo": "side_ship", "mosca_fruta": "side"}
const FRAMES_OF := {"pernilongo": 24, "mosca_fruta": 24, "libelula_noite": 24, "mosca_varejeira": 24, "baratao": 24, "percevejo": 24}


static func color_of(type: String):
	var c = COLORS.get(type.get_slice("_costas", 0).get_slice("_frente", 0), null)
	return c if c != null else GardenBugs4.color_of(type)


static func is_mine(type: String) -> bool:
	var b := type.get_slice("_costas", 0).get_slice("_frente", 0)
	return TYPES.has(b) or BOSSES.has(b)


# ================================================================ movimento

static func update(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> bool:
	if not TYPES.has(e.type):
		return GardenBugs4.update(m, e, delta, area, ship)   # bichos do Grupo 4
	var sp: float = float(m.types[e.type].speed)
	match e.type:
		"barata", "patinador":
			# disparada curta, freia, fica paradinha e dispara para outro lado
			e.bt = float(e.get("bt", m.rng.randf_range(0.2, 0.8))) - delta
			if e.bt <= 0.0:
				if float(e.get("run", 0.0)) > 0.0:
					e.run = 0.0
					e.bt = m.rng.randf_range(0.35, 0.9) if e.type == "barata" else m.rng.randf_range(0.6, 1.3)
				else:
					e.run = 1.0
					e.bt = m.rng.randf_range(0.45, 0.85) if e.type == "barata" else m.rng.randf_range(0.3, 0.5)
					var dir := Vector2(1.0 if m.rng.randf() < 0.5 else -1.0, m.rng.randf_range(-0.6, 0.6))
					if m.rng.randf() < 0.35 and ship.x != INF:   # às vezes vem para o lado do inseto
						dir.x = signf(ship.x - e.pos.x) if absf(ship.x - e.pos.x) > 20.0 else dir.x
					e.rdir = dir.normalized()
			var want: Vector2 = Vector2(e.get("rdir", Vector2.RIGHT)) * sp * (1.0 if float(e.get("run", 0.0)) > 0.0 else 0.0)
			e.vel = e.vel.lerp(want, minf(1.0, delta * (9.0 if e.type == "barata" else 5.0)))
			if e.vel.length() < 3.0 and float(e.get("run", 0.0)) <= 0.0:
				e.vel = Vector2(0.001 * signf(Vector2(e.get("rdir", Vector2.RIGHT)).x + 0.01), 0.0)   # parada: continua virada
		"mosca_fruta":
			# enxame: cada mosquinha roda em volta do centro do bando, que passeia
			var g := int(float(e.seed) * 5.0) % 2
			var cx := area.get_center().x + sin(m.time * 0.35 + g * 2.0) * area.size.x * 0.35
			var cy := area.position.y + area.size.y * (0.3 + 0.12 * g) + sin(m.time * 0.6 + g) * area.size.y * 0.12
			var ctr := Vector2(cx, cy).lerp(ship, 0.25) if ship.x != INF else Vector2(cx, cy)
			var a: float = m.time * (2.2 + fmod(float(e.seed), 1.0)) + float(e.seed) * 7.0
			var rad := 40.0 + 30.0 * fmod(float(e.seed) * 3.7, 1.0)
			var target := ctr + Vector2(cos(a), sin(a * 1.3) * 0.7) * rad
			e.vel = e.vel.lerp((target - e.pos) * 3.0, minf(1.0, delta * 6.0)).limit_length(sp * 2.5)
		"formiga_acucar", "formiguinha":
			# em fila: andam de lado e a "altura" no chão sai de uma trilha que
			# depende só do x (todas passam pelo mesmo caminho, uma atrás da outra)
			if e.get("march", false):   # coluna da marcha (piquenique): atravessa e vai embora
				e.vel = Vector2(float(e.mdir) * sp, 0.0)
				var lane: float = float(e.lane) + sin(e.pos.x * 0.012) * 18.0
				e.vel.y = (lane - e.pos.y) * 3.0
				if (float(e.mdir) > 0.0 and e.pos.x > area.end.x + 60.0) or (float(e.mdir) < 0.0 and e.pos.x < area.position.x - 60.0):
					e.gone = true
			else:
				if absf(e.vel.x) < 1.0 and float(e.get("dx", 0.0)) == 0.0:
					e.dx = 1.0 if int(float(e.seed) * 3.0) % 2 == 0 else -1.0
				if absf(e.vel.x) > 1.0:
					e.dx = signf(e.vel.x)
				# a inclinação da trilha (derivada do caminho) vira a velocidade vertical
				var vx: float = float(e.get("dx", 1.0)) * sp
				e.vel = Vector2(vx, cos(e.pos.x * 0.009 + 1.3) * 0.009 * area.size.y * 0.09 * vx)
		"ooteca":
			# capsulinha parada; depois de um tempo nascem baratinhas dela
			e.vel = Vector2.ZERO
			e.hatch = float(e.get("hatch", 5.0)) - delta
			if e.hatch <= 0.0:
				for k in 2:
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						var b: Dictionary = m.spawn_enemy("barata", e.pos + Vector2(-16 + 32 * k, 0), 0.0)
						b.t = 0.35
				e.gone = true
		"pernilongo":
			GardenBugs._mosquito_move(m, e, delta, area, ship)
		"libelula_noite", "mosca_varejeira":
			# paira mudando de ponto; de vez em quando mergulha no inseto
			e.goal_t -= delta
			if float(e.get("dive", 0.0)) > 0.0:
				e.dive = float(e.dive) - delta
				e.vel = e.vel.lerp((ship - e.pos).normalized() * sp * 2.6, delta * 3.0)
			else:
				if e.goal_t <= 0.0:
					e.goal_t = m.rng.randf_range(0.9, 2.0)
					e.goal = Vector2(m.rng.randf_range(area.position.x + 60, area.end.x - 60), m.rng.randf_range(area.position.y + 40, area.position.y + area.size.y * 0.55))
					if m.rng.randf() < 0.35 and e.t > 2.0:
						e.dive = 0.9
				var jit := Vector2(sin(m.time * 12.0 + e.seed) * 30.0, cos(m.time * 8.0 + e.seed) * 20.0) if e.type == "mosca_varejeira" else Vector2.ZERO
				e.vel = e.vel.lerp((e.goal - e.pos).limit_length(sp) + jit, delta * 2.5)
		"bicho_folha":
			# camuflado: parado no chão como uma folha; se o inseto chega perto, anda
			var near: bool = ship.x != INF and e.pos.distance_to(ship) < 230.0
			var go := 1.0 if near else 0.0
			if not near and fmod(m.time * 0.3 + float(e.seed), 3.0) < 0.4:
				go = 0.5   # de vez em quando muda um pouquinho de lugar
			if absf(e.vel.x) < 1.0 and float(e.get("dx", 0.0)) == 0.0:
				e.dx = 1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0
			if near:
				e.dx = -signf(ship.x - e.pos.x) if absf(ship.x - e.pos.x) > 5.0 else float(e.get("dx", 1.0))   # foge
			e.vel = e.vel.lerp(Vector2(float(e.get("dx", 1.0)) * sp * go + 0.001 * float(e.get("dx", 1.0)), GardenBugs.depth_wander(m, e, sp) * go), minf(1.0, delta * 5.0))
		"percevejo":
			# voa devagar, em curvas largas, meio pesado
			e.goal_t -= delta
			if e.goal_t <= 0.0:
				e.goal_t = m.rng.randf_range(1.5, 3.0)
				e.goal = Vector2(m.rng.randf_range(area.position.x + 60, area.end.x - 60), m.rng.randf_range(area.position.y + 40, area.position.y + area.size.y * 0.6))
			e.vel = e.vel.lerp((e.goal - e.pos).limit_length(sp) + Vector2(0, sin(m.time * 4.0 + e.seed) * 25.0), delta * 1.5)
		"taturana", "opiliao":
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			var pace := 0.6 + 0.4 * absf(sin(m.time * 2.0 + e.seed))
			e.vel = Vector2(signf(e.vel.x) * sp * pace, GardenBugs.depth_wander(m, e, sp))
		"aranhinha":
			# ioiô no fio, balançando
			if not e.has("ax"):
				e.ax = e.pos.x
			e.ay = float(e.get("ay", 0.3)) + delta * 0.3
			var depth := area.size.y * (0.18 + 0.35 * (0.5 + 0.5 * sin(float(e.ay) * 1.8 + e.seed)))
			e.goal = Vector2(float(e.ax) + sin(m.time * 1.1 + e.seed) * 26.0, area.position.y + depth)
			e.vel = (e.goal - e.pos) * 3.0
			e.ax = float(e.ax) + sin(m.time * 0.4 + e.seed) * delta * 50.0
		"mosca_presa":
			# presa na teia: treme no lugar
			if not e.has("hold"):
				e.hold = e.pos
			e.vel = (Vector2(e.hold) + Vector2(sin(m.time * 20.0 + e.seed) * 3.0, 0) - e.pos) * 8.0
		"borboleta":
			# voo leve em oito, subindo e descendo
			var bx := area.get_center().x + sin(m.time * 0.4 + e.seed) * area.size.x * 0.4
			var by := area.position.y + area.size.y * (0.3 + 0.15 * sin(m.time * 0.8 + e.seed * 2.0))
			var flut := Vector2(0, sin(m.time * 8.0 + e.seed) * 26.0)
			e.vel = e.vel.lerp((Vector2(bx, by) - e.pos).limit_length(sp) + flut, delta * 2.0)
		"formigao":
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			e.vel = Vector2(signf(e.vel.x) * sp, GardenBugs.depth_wander(m, e, sp) * 0.6)
		_:
			return false
	if e.type in SPREAD_OUT:
		_keep_apart(m, e, delta)
	return true


## Formigas e baratas não ficam uma dentro da outra: quem chega perto demais
## de outra do mesmo tipo é empurrado para o lado (e a de trás espera).
const SPREAD_OUT := ["formiga_acucar", "formiguinha", "barata", "formigao", "taturana", "opiliao"]
const APART := 1.4   ## distância mínima = (raio de uma + raio da outra) x isso

static func _keep_apart(m, e: Dictionary, _delta: float) -> void:
	var push := Vector2.ZERO
	for o in m.enemies:
		if o == e or o.type != e.type:
			continue
		var d: Vector2 = e.pos - o.pos
		var need: float = (float(e.r) + float(o.r)) * APART
		var dl := d.length()
		if dl < need:
			if dl < 0.5:
				d = Vector2.from_angle(float(e.seed) * 2.0)
				dl = 0.5
			push += d / dl * (need - dl)
			# na fila: a de trás (que vem chegando) diminui o passo
			if e.vel.x != 0.0 and signf(o.pos.x - e.pos.x) == signf(e.vel.x):
				e.vel.x *= 0.6
	if push != Vector2.ZERO:
		e.vel += push * 12.0
static func on_kill(m, e: Dictionary) -> void:
	if e.type == "percevejo":
		GardenBugs.add_slime(m, e.pos, "fedor")
	GardenBugs4.on_kill(m, e)


# ================================================================ chefões

static func update_boss(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2, _rate: float, to_ship: Vector2) -> bool:
	if not BOSSES.has(e.type):
		return false
	var p2: bool = e.phase == 2
	match e.type:
		"baratao":
			# corre pelo chão em disparadas; depois levanta voo desgovernado
			var st := str(e.get("bst", "chao"))
			e.bt = float(e.get("bt", 6.0)) - delta
			if absf(e.vel.x) > 20.0:
				e.face = signf(e.vel.x)
			if st == "chao":
				e.rt = float(e.get("rt", 0.0)) - delta
				if e.rt <= 0.0:
					e.rt = m.rng.randf_range(0.8, 1.4)
					e.rgoal = Vector2(m.rng.randf_range(area.position.x + 100, area.end.x - 100), m.rng.randf_range(area.position.y + area.size.y * 0.62, area.end.y - 70))
				e.goal = e.get("rgoal", e.pos)
				e.max_speed = 420.0 if not p2 else 520.0
				e.accel = 6.0
				if e.bt <= 0.0:
					e.bst = "voo"
					e.bt = 5.0 if not p2 else 6.5
			else:
				e.goal = Vector2(area.get_center().x + sin(m.time * 1.3) * area.size.x * 0.38 + sin(m.time * 4.7) * 60.0,
					area.position.y + area.size.y * 0.3 + sin(m.time * 2.1) * area.size.y * 0.15)
				e.max_speed = 330.0
				e.accel = 2.5
				if e.cool <= 0.0:   # migalhas em leque
					e.cool = 1.6 if not p2 else 1.1
					for k in 5:
						m._shoot(e.pos, to_ship.rotated((k - 2) * 0.2) * 210.0, Color(0.85, 0.65, 0.35), 6.0)
				if e.bt <= 0.0:
					e.bst = "chao"
					e.bt = 6.0 if not p2 else 4.5
			if e.cool2 <= 0.0:   # ooteca no chão
				e.cool2 = 5.0 if not p2 else 3.4
				if m.enemies.size() < PedroMission.MAX_ENEMIES:
					var gpos := Vector2(e.pos.x, clampf(e.pos.y + 40.0, area.position.y + area.size.y * 0.6, area.end.y - 40.0))
					m.spawn_enemy("ooteca", gpos, 0.0).t = 0.3
		"barata_dagua":
			# nada no lago; mergulha (só as ondinhas andando) e sobe de surpresa
			var st := str(e.get("wst", "nada"))
			e.wt = float(e.get("wt", 4.0)) - delta
			if absf(ship.x - e.pos.x) > e.r * 0.5 and st != "bote":
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			match st:
				"nada":
					e.fade = move_toward(float(e.get("fade", 1.0)), 1.0, delta * 3.0)
					e.hide = false
					e.goal = Vector2(area.get_center().x + sin(m.time * 0.5) * area.size.x * 0.36, area.position.y + area.size.y * 0.72 + sin(m.time * 1.3) * 25.0)
					e.max_speed = 200.0
					e.accel = 2.0
					if e.cool <= 0.0:   # bolhas em leque
						e.cool = 2.0 if not p2 else 1.4
						for k in 5:
							m._shoot(e.pos, to_ship.rotated((k - 2) * 0.22) * 190.0, Color(0.6, 0.85, 1.0), 7.0)
					if e.wt <= 0.0:
						e.wst = "mergulho"
						e.wt = 2.2
				"mergulho":   # debaixo d'água: não leva tiro, vai para baixo do inseto
					e.fade = move_toward(float(e.get("fade", 1.0)), 0.0, delta * 3.0)
					e.hide = float(e.fade) < 0.5
					e.goal = Vector2(ship.x, area.position.y + area.size.y * 0.78)
					e.max_speed = 300.0
					e.accel = 3.0
					if e.wt <= 0.0:
						e.wst = "aviso"
						e.wt = 0.6
						e.bto = ship
				"aviso":   # bolhas subindo onde vai sair
					e.goal = e.pos
					e.max_speed = 30.0
					if e.wt <= 0.0:
						e.wst = "bote"
						e.wt = 0.7
						e.hide = false
						var bto: Vector2 = e.get("bto", ship)
						e.bgo = e.pos + (bto - e.pos).normalized() * minf(700.0, e.pos.distance_to(bto) + 160.0)
				"bote":
					e.fade = 1.0
					e.goal = e.get("bgo", e.pos)
					e.max_speed = 720.0
					e.accel = 7.0
					if e.wt <= 0.0:
						e.wst = "nada"
						e.accel = 2.0
						e.wt = m.rng.randf_range(4.0, 5.5) if not p2 else m.rng.randf_range(2.8, 3.8)
						for k in (1 if not p2 else 2):
							if m.enemies.size() < PedroMission.MAX_ENEMIES:
								m.spawn_enemy("pernilongo", e.pos + Vector2(-30 + 60 * k, -30), 0.0).t = 0.2
		"louva_deus":
			# camuflado (quase some no meio das folhas), ergue as garras e dá o bote
			var st := str(e.get("lst", "camuflado"))
			e.lt = float(e.get("lt", 3.0)) - delta
			if absf(ship.x - e.pos.x) > e.r * 0.5 and st != "bote":
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			match st:
				"camuflado":
					e.fade = move_toward(float(e.get("fade", 1.0)), 0.22, delta * 1.5)
					e.goal = e.pos.lerp(ship, 0.012) + Vector2(0, sin(m.time * 0.8) * 20.0)
					e.max_speed = 70.0
					if e.lt <= 0.0:
						e.lst = "mira"
						e.lt = 0.75
						e.lto = ship
				"mira":   # aparece, garras para cima, tremendo
					e.fade = move_toward(float(e.fade), 1.0, delta * 4.0)
					e.goal = e.pos + Vector2(sin(m.time * 60.0) * 5.0, 0)
					e.max_speed = 60.0
					if e.lt <= 0.0:
						e.lst = "bote"
						e.lt = 0.45
						var lto: Vector2 = e.get("lto", ship)
						e.lgo = e.pos + (lto - e.pos).normalized() * minf(760.0, e.pos.distance_to(lto) + 120.0)
				"bote":
					e.fade = 1.0
					e.goal = e.get("lgo", e.pos)
					e.max_speed = 900.0
					e.accel = 9.0
					if e.lt <= 0.0:
						e.lst = "parado"
						e.lt = 2.4 if not p2 else 1.8
						e.accel = 2.0
				"parado":   # cansado: o melhor momento para acertar; joga folhas
					e.fade = 1.0
					e.goal = e.pos
					e.max_speed = 40.0
					if e.cool <= 0.0:
						e.cool = 0.9
						for k in 7:
							m._shoot(e.pos, to_ship.rotated((k - 3) * 0.2) * 200.0, Color(0.95, 0.6, 0.2), 6.0)
					if e.lt <= 0.0:
						e.lst = "camuflado"
						e.lt = m.rng.randf_range(2.5, 3.5) if not p2 else m.rng.randf_range(1.6, 2.4)
						if p2 and m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("bicho_folha", e.pos + Vector2(0, 40), 0.0).t = 0.2
			e.hide = float(e.get("fade", 1.0)) < 0.35   # bem camuflado: o tiro passa
		"aranha_rainha":
			# anda pela teia lá em cima; solta fios grudentos e aranhinhas; se o
			# inseto grudou num fio, sente a vibração e vem correndo
			var stuck: bool = float(m.hazard.get("stuck", 0.0)) > 0.0
			if absf(ship.x - e.pos.x) > e.r * 0.5:
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			if stuck:
				e.goal = ship
				e.max_speed = 520.0
				e.accel = 5.0
			else:
				e.goal = Vector2(area.get_center().x + sin(m.time * 0.45) * area.size.x * 0.38, area.position.y + e.r + 50.0 + sin(m.time * 1.1) * 40.0)
				e.max_speed = 220.0
				e.accel = 2.0
			if e.cool <= 0.0:   # bolinhas de teia em leque
				e.cool = 1.8 if not p2 else 1.3
				for k in 6:
					m._shoot(e.pos, to_ship.rotated((k - 2.5) * 0.2) * 200.0, Color(0.95, 0.95, 1.0), 6.0)
			if e.cool2 <= 0.0:   # fio novo perto do inseto e aranhinhas
				e.cool2 = 5.0 if not p2 else 3.5
				add_strand(m, area, ship)
				for k in (1 if not p2 else 2):
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						m.spawn_enemy("aranhinha", e.pos + Vector2(-40 + 80 * k, 20), 0.0).t = 0.2
		"general_formigao":
			# marcha pelo chão; manda colunas de formigas; joga torrões de açúcar
			if absf(e.vel.x) > 20.0:
				e.face = signf(e.vel.x)
			e.goal = Vector2(area.get_center().x + sin(m.time * 0.4) * area.size.x * 0.38, area.position.y + area.size.y * 0.66 + sin(m.time * 0.9) * area.size.y * 0.1)
			e.max_speed = 160.0 if not p2 else 220.0
			e.accel = 2.0
			if e.cool <= 0.0:   # torrões de açúcar: grandes e lentos, em arco
				e.cool = 2.0 if not p2 else 1.4
				for k in 3:
					m._shoot(e.pos + Vector2(0, -e.r * 0.5), (to_ship + Vector2(0, -0.35)).normalized().rotated((k - 1) * 0.25) * 230.0, Color(1.0, 0.98, 0.92), 10.0)
			if e.cool2 <= 0.0:   # "atenção, tropa!": duas colunas
				e.cool2 = 6.0 if not p2 else 4.2
				march(m, area, 1.0)
				march(m, area, -1.0)
				if p2 and m.enemies.size() < PedroMission.MAX_ENEMIES:
					m.spawn_enemy("formigao", e.pos + Vector2(e.face * 50.0, 10), 0.0).t = 0.2
		_:
			return false
	return true


# ================================================================ perigos

static func update_level(m, delta: float, area: Rect2) -> bool:
	var hz: Dictionary = m.hazard
	match str(m.cur.get("hazard", "")):
		"chinelo":
			_slipper(m, delta, area)
		"peixe":
			_fish(m, delta, area)
			_fireflies(m, delta, area)
		"folhas":
			_gust(m, delta, area)
		"fios":
			_strands(m, delta, area)
		"marcha":
			hz.t = float(hz.get("t", 5.0)) - delta
			if hz.t <= 0.0:
				hz.t = m.rng.randf_range(7.0, 10.0)
				march(m, area, 1.0 if m.rng.randf() < 0.5 else -1.0)
		_:
			return GardenBugs4.update_level(m, delta, area)   # perigos do Grupo 4
	return true


## Quem já foi embora (formiguinha que atravessou, ooteca que chocou) some sem ponto.
static func sweep(m) -> void:
	for i in range(m.enemies.size() - 1, -1, -1):
		if m.enemies[i].get("gone", false):
			m.enemies.remove_at(i)


## Chinelo! Uma sombra cresce no chão onde o inseto está (aviso) e o chinelo
## bate: machuca quem estiver embaixo — e esmaga os bichos também.
const SLIPPER_R := 95.0
const SLIPPER_WARN := 1.14   ## tempo do aviso até bater (1,2 s -> 5% mais rápido)

static func _slipper(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 4.0)) - delta
	match str(hz.get("st", "")):
		"":
			if hz.t <= 0.0:
				hz.st = "aviso"
				hz.t = SLIPPER_WARN
				var ship: Vector2 = m.world.ship_state.get("pos", area.get_center()) if m.world else area.get_center()
				hz.x = clampf(ship.x + m.rng.randf_range(-40.0, 40.0), area.position.x + 80.0, area.end.x - 80.0)
				hz.y = clampf(ship.y + m.rng.randf_range(-30.0, 30.0), area.position.y + area.size.y * 0.25, area.end.y - 60.0)
		"aviso":
			if hz.t <= 0.0:
				hz.st = "bate"
				hz.t = 0.45
				var c := Vector2(float(hz.x), float(hz.y))
				for s in m._all_ships(m.world.ship_state.get("pos", Vector2.INF) if m.world else Vector2.INF):   # quem estiver embaixo leva
					if Vector2(s[1]).distance_to(c) < SLIPPER_R:
						m.damage_player(s[1])
				for i in range(m.enemies.size() - 1, -1, -1):   # e os bichos são esmagados
					var e: Dictionary = m.enemies[i]
					if not e.boss and e.pos.distance_to(c) < SLIPPER_R + e.r * 0.5:
						m._kill(i)
				m._bus_play("explosao", c, 0.6, -4.0)
		"bate":
			if hz.t <= 0.0:
				hz.st = ""
				hz.t = m.rng.randf_range(5.0, 7.5) if m.state == "wave" else m.rng.randf_range(4.0, 6.0)


## Lago à Noite: círculos na água (aviso) e um peixe salta em arco,
## abocanhando quem estiver no caminho (bichos também).
const FISH_SPAN := 200.0
const FISH_H := 190.0

static func _fish(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 5.0)) - delta
	match str(hz.get("st", "")):
		"":
			if hz.t <= 0.0:
				hz.st = "aviso"
				hz.t = 1.1
				var ship: Vector2 = m.world.ship_state.get("pos", area.get_center()) if m.world else area.get_center()
				hz.dir = 1.0 if m.rng.randf() < 0.5 else -1.0
				# sai sempre de dentro de um lago (o mais perto do inseto) e cai nele de novo
				var bg = m._bg()
				var ponds: Array = bg.pond_spots() if bg else []
				var best := -1
				for i in ponds.size():
					if best < 0 or absf(Vector2(ponds[i][0]).x - ship.x) < absf(Vector2(ponds[best][0]).x - ship.x):
						best = i
				if best >= 0:
					var pc: Vector2 = ponds[best][0]
					var half: float = ponds[best][1]
					var span := minf(FISH_SPAN, half * 1.5)
					var room := maxf(0.0, half * 0.85 - span * 0.5)
					hz.span = span
					hz.x = pc.x - span * 0.5 + m.rng.randf_range(-room, room)
					hz.y = pc.y
				else:
					hz.span = FISH_SPAN
					hz.x = clampf(ship.x - float(hz.dir) * FISH_SPAN * 0.5, area.position.x + 40.0, area.end.x - 40.0 - FISH_SPAN)
					hz.y = clampf(ship.y + FISH_H * 0.6, area.position.y + area.size.y * 0.55, area.end.y - 40.0)
		"aviso":
			if hz.t <= 0.0:
				hz.st = "pulo"
				hz.t = 0.95
		"pulo":
			var c := fish_pos(hz)
			for s in m._all_ships(m.world.ship_state.get("pos", Vector2.INF) if m.world else Vector2.INF):
				if Vector2(s[1]).distance_to(c) < 42.0:
					m.damage_player(s[1])
			for i in range(m.enemies.size() - 1, -1, -1):
				var e: Dictionary = m.enemies[i]
				if not e.boss and e.pos.distance_to(c) < 40.0 + e.r * 0.5:
					m._kill(i)
			if hz.t <= 0.0:
				hz.st = ""
				hz.t = m.rng.randf_range(6.0, 9.0) if m.state == "wave" else m.rng.randf_range(5.0, 7.0)


## Onde o peixe está no meio do pulo (k = 0..1 do salto).
static func fish_k(hz: Dictionary) -> float:
	return clampf(1.0 - float(hz.get("t", 0.0)) / 0.95, 0.0, 1.0)


static func fish_pos(hz: Dictionary) -> Vector2:
	var k := fish_k(hz)
	var x0: float = float(hz.get("x", 0.0))
	var d: float = float(hz.get("dir", 1.0))
	var span: float = float(hz.get("span", FISH_SPAN))
	var sx: float = x0 + (span * k if d > 0.0 else span * (1.0 - k))
	return Vector2(sx, float(hz.get("y", 0.0)) - sin(k * PI) * FISH_H)


## Vaga-lumes amigos: 3 voam pela fase; encostar neles dá luz maior por 6 s.
const FF_N := 3
const FF_BOOST := 6.0

static func _fireflies(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	var ff: Array = hz.get("ff", [])
	while ff.size() < FF_N:
		ff.append({"pos": Vector2(m.rng.randf_range(area.position.x + 60, area.end.x - 60), m.rng.randf_range(area.position.y + 60, area.end.y - 80)),
			"seed": m.rng.randf() * 10.0, "cool": 0.0})
	hz.boost = maxf(0.0, float(hz.get("boost", 0.0)) - delta)
	var ship: Vector2 = m.world.ship_state.get("pos", Vector2.INF) if m.world else Vector2.INF
	for f in ff:
		var sd: float = f.seed
		var p: Vector2 = f.pos
		p += Vector2(sin(m.time * 0.7 + sd) * 40.0, cos(m.time * 0.9 + sd * 1.3) * 30.0) * delta
		f.pos = p.clamp(area.position + Vector2(30, 30), area.end - Vector2(30, 30))
		f.cool = maxf(0.0, float(f.cool) - delta)
		if float(f.cool) <= 0.0 and ship != Vector2.INF and p.distance_to(ship) < 46.0:
			hz.boost = FF_BOOST
			f.cool = 8.0   # cansou: brilha fraquinho um tempo
			m._bus_play("luz", p, 1.0, -4.0)
			m.popup(ship + Vector2(0, -40), "LUZ MAIOR!", Color(1.0, 1.0, 0.5), 28)
	hz.ff = ff
	# dica no começo: os vaga-lumes são amigos (uma vez, já com a onda rolando)
	if m.state == "wave" and not hz.get("told", false):
		hz.tell_t = float(hz.get("tell_t", 0.0)) + delta
		if float(hz.tell_t) > 2.5:
			hz.told = true
			m._banner("Vaga-lumes amigos!", "Encoste neles para aumentar a sua luz", 3.2)
			for f in ff:
				m.popup(Vector2(f.pos) + Vector2(0, -30), "luz!", Color(0.95, 1.0, 0.5), 22)
			hz.hint = 6.0
	hz.hint = maxf(0.0, float(hz.get("hint", 0.0)) - delta)


## Outono: o vento traz uma parede de folhas que atravessa a tela, empurra o
## inseto e esconde os bichos por um instante.
const GUST_W := 220.0

static func _gust(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 5.0)) - delta
	match str(hz.get("st", "")):
		"":
			if hz.t <= 0.0:
				hz.st = "aviso"
				hz.t = 1.0
				hz.dir = 1.0 if m.rng.randf() < 0.5 else -1.0
		"aviso":
			if hz.t <= 0.0:
				hz.st = "rajada"
				hz.t = 2.4
		"rajada":
			if hz.t <= 0.0:
				hz.st = ""
				hz.t = m.rng.randf_range(6.0, 9.0) if m.state == "wave" else m.rng.randf_range(5.0, 7.0)


## Onde está a frente da rajada (x do meio da parede de folhas).
static func gust_x(hz: Dictionary, area: Rect2) -> float:
	var k := clampf(1.0 - float(hz.get("t", 0.0)) / 2.4, 0.0, 1.0)
	var d: float = float(hz.get("dir", 1.0))
	var x0 := area.position.x - GUST_W
	var x1 := area.end.x + GUST_W
	return lerpf(x0, x1, k) if d > 0.0 else lerpf(x1, x0, k)


## Empurrão da rajada no meu inseto (cada aparelho empurra o seu).
static func gust_push(m, pos: Vector2, area: Rect2) -> Vector2:
	var hz: Dictionary = m.hazard
	if str(m.cur.get("hazard", "")) != "folhas" or str(hz.get("st", "")) != "rajada":
		return Vector2.ZERO
	var gx := gust_x(hz, area)
	if absf(pos.x - gx) > GUST_W * 0.6:
		return Vector2.ZERO
	return Vector2(float(hz.get("dir", 1.0)) * 260.0, sin(m.time * 8.0) * 40.0)


## Teia Gigante: fios grudentos atravessando a área. Encostar gruda (o inseto
## quase para por um instante); o tiro corta o fio.
const STRAND_MAX := 4
const STRAND_STICK := 0.7

static func _strands(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 3.0)) - delta
	hz.stuck = maxf(0.0, float(hz.get("stuck", 0.0)) - delta)
	var ss: Array = hz.get("strands", [])
	for s in ss:
		s.t += delta
	ss = ss.filter(func(s): return s.t < s.life and not s.get("cut", false))
	# tiros cortam (só o anfitrião decide)
	if m.world and not m.replica:
		for p in m.world._projectiles:
			if p.get("mirror", false) or p.get("local", false) or p.get("remote", false):
				continue
			for s in ss:
				if float(s.t) > 0.8 and Geometry2D.get_closest_point_to_segment(p.pos, s.a, s.b).distance_to(p.pos) < 9.0:
					s.cut = true
		ss = ss.filter(func(s): return not s.get("cut", false))
	hz.strands = ss
	if hz.t <= 0.0 and ss.size() < STRAND_MAX:
		hz.t = m.rng.randf_range(4.0, 6.0) if m.state == "wave" else m.rng.randf_range(3.0, 4.5)
		var ship: Vector2 = m.world.ship_state.get("pos", area.get_center()) if m.world else area.get_center()
		add_strand(m, area, ship)


static func add_strand(m, area: Rect2, near: Vector2) -> void:
	var ss: Array = m.hazard.get("strands", [])
	if ss.size() >= STRAND_MAX:
		ss.pop_front()
	var c := near + Vector2(m.rng.randf_range(-160, 160), m.rng.randf_range(-120, 120))
	c = c.clamp(area.position + Vector2(80, 60), area.end - Vector2(80, 60))
	var ang: float = m.rng.randf_range(-0.9, 0.9) + (PI / 2.0 if m.rng.randf() < 0.3 else 0.0)
	var half: Vector2 = Vector2.from_angle(ang) * area.size.x * m.rng.randf_range(0.18, 0.3)
	ss.append({"a": c - half, "b": c + half, "t": 0.0, "life": 11.0})
	m.hazard.strands = ss


## Meu inseto encostou num fio pronto? (gruda um instante)
static func strand_touch(m, pos: Vector2) -> bool:
	for s in m.hazard.get("strands", []):
		if float(s.t) > 0.8 and Geometry2D.get_closest_point_to_segment(pos, s.a, s.b).distance_to(pos) < 14.0:
			return true
	return false


## Piquenique: uma coluna de formiguinhas atravessa o chão de um lado ao outro.
## Vem como um pelotão: fileiras (uma atrás da outra, na profundidade) com
## espaço entre as formigas, chegando de fora da tela.
const MARCH_GAP_X := 46.0
const MARCH_GAP_Y := 30.0

static func march(m, area: Rect2, dir: float) -> void:
	var rows: int = m.rng.randi_range(2, 3)
	var cols: int = m.rng.randi_range(3, 4)
	var x0 := area.position.x - 50.0 if dir > 0.0 else area.end.x + 50.0
	var base_lane := -1.0
	for r in rows:
		for c in cols:
			if m.enemies.size() >= PedroMission.MAX_ENEMIES:
				return
			var e: Dictionary = m.spawn_enemy("formiguinha", Vector2(x0, area.end.y - 40.0), 0.0)
			if base_lane < 0.0:   # a faixa do chão da primeira; as fileiras vão para trás dela
				base_lane = e.pos.y
			var lane := base_lane - r * MARCH_GAP_Y
			e.pos = Vector2(x0 - dir * (c * MARCH_GAP_X + (r % 2) * MARCH_GAP_X * 0.5), lane)
			e.gpos = e.pos
			e.t = 0.6   # já chegam andando (sem o portal)
			e.march = true
			e.mdir = dir
			e.lane = lane
			e.extra = true


## Escuridão do Lago à Noite.
const LAKE_DARK := 0.62

static func darkness(m) -> float:
	if str(m.cur.get("hazard", "")) == "peixe":
		return LAKE_DARK
	return GardenBugs4.darkness(m)


## Luz extra do vaga-lume amigo (multiplica o tamanho da luz do inseto).
static func light_boost(m) -> float:
	var b: float = float(m.hazard.get("boost", 0.0))
	return 1.0 + 0.8 * clampf(b / 1.0, 0.0, 1.0)


## Pontos de luz dos vaga-lumes amigos [pos, raio, força].
static func extra_lights(m) -> Array:
	var out: Array = []
	for f in m.hazard.get("ff", []):
		out.append([f.pos, 70.0 if float(f.cool) <= 0.0 else 35.0, 0.8 if float(f.cool) <= 0.0 else 0.35])
	return out


# ================================================================ desenho dos perigos
# (poucos desenhos e só enquanto acontecem; folhas, peixe e chinelo são imagens prontas)

static func draw_level(m, ci: CanvasItem, origin: Vector2) -> void:
	var hz: Dictionary = m.hazard
	var area: Rect2 = m.world.play_area() if m.world else Rect2()
	GardenBugs4.draw_level(m, ci, origin)
	match str(m.cur.get("hazard", "")):
		"chinelo":
			var st := str(hz.get("st", ""))
			if st == "":
				return
			var c := Vector2(float(hz.x), float(hz.y)) - origin
			var k: float = 1.0 - float(hz.t) / SLIPPER_WARN if st == "aviso" else 1.0
			# sombra crescendo no chão
			ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
			ci.draw_circle(Vector2.ZERO, SLIPPER_R * (0.4 + 0.6 * k), Color(0.0, 0.0, 0.0, 0.18 + 0.3 * k))
			ci.draw_arc(Vector2.ZERO, SLIPPER_R, 0.0, TAU, 32, Color(1.0, 0.3, 0.2, 0.25 + 0.35 * absf(sin(m.time * 16.0)) * (1.0 - k * 0.3)), 3.0)
			ci.draw_set_transform(Vector2.ZERO)
			# o chinelo descendo
			var tex := GardenFX.tex("chinelo")
			var drop: float = (1.0 - k) * 260.0 if st == "aviso" else 0.0
			var sz := Vector2(SLIPPER_R * 2.1, SLIPPER_R * 1.05)
			var a: float = clampf(k * 2.0, 0.0, 1.0) if st == "aviso" else clampf(float(hz.t) / 0.45, 0.0, 1.0)
			ci.draw_texture_rect(tex, Rect2(c - Vector2(sz.x / 2.0, sz.y * 0.75 + drop), sz), false, Color(1, 1, 1, a))
		"peixe":
			_draw_fireflies(m, ci, origin)
			var st := str(hz.get("st", ""))
			if st == "aviso":
				var c := Vector2(float(hz.x) + (0.0 if float(hz.dir) > 0.0 else float(hz.get("span", FISH_SPAN))), float(hz.y)) - origin
				for q in 3:
					var rr := fmod(m.time * 40.0 + q * 18.0, 54.0)
					ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.35))
					ci.draw_arc(Vector2.ZERO, 10.0 + rr, 0.0, TAU, 24, Color(0.8, 0.95, 1.0, 0.7 * (1.0 - rr / 54.0)), 2.5)
					ci.draw_set_transform(Vector2.ZERO)
			elif st == "pulo":
				var p := fish_pos(hz) - origin
				var k := fish_k(hz)
				var ang := (-PI / 2.0 + k * PI) * float(hz.dir) * 0.6
				var fsz := Vector2(84, 42)
				ci.draw_set_transform(p, ang, Vector2(float(hz.dir), 1.0))
				ci.draw_texture_rect(GardenFX.tex("peixe"), Rect2(-fsz / 2.0, fsz), false)
				ci.draw_set_transform(Vector2.ZERO)
				if k < 0.15 or k > 0.85:   # espirro d'água na saída e na volta
					var wx := Vector2(float(hz.x) + (0.0 if (k < 0.5) == (float(hz.dir) > 0.0) else float(hz.get("span", FISH_SPAN))), float(hz.y)) - origin
					for q in 5:
						PedroDraw.dot(ci, wx + Vector2((q - 2) * 9.0, -absf(sin(q * 1.7)) * 26.0 * (1.0 - absf(k - 0.5) * 1.6)), 3.0, Color(0.85, 0.95, 1.0, 0.8))
		"folhas":
			var st := str(hz.get("st", ""))
			if st == "aviso":   # folhinhas começando a voar na beirada de onde vem o vento
				var ex := area.position.x if float(hz.dir) > 0.0 else area.end.x
				for q in 6:
					var y := area.position.y + area.size.y * (0.15 + q * 0.14)
					var off := fmod(m.time * 120.0 + q * 37.0, 60.0) * float(hz.dir)
					_leaf(ci, Vector2(ex + off, y) - origin, m.time * 6.0 + q, 0.6, 1.0 - float(hz.t))
			elif st == "rajada":
				var gx := gust_x(hz, area)
				for q in 46:
					var fx := fmod(q * 0.6180339 * 7.0, 1.0)
					var fy := fmod(q * 0.7548777, 1.0)
					var p := Vector2(gx + (fx - 0.5) * GUST_W * 1.4 + sin(m.time * 4.0 + q) * 14.0,
						area.position.y + fy * area.size.y + sin(m.time * 3.0 + q * 1.3) * 22.0) - origin
					_leaf(ci, p, m.time * (4.0 + fmod(q, 3.0)) + q, 0.8 + 0.5 * fmod(q * 0.37, 1.0), 1.0)
		"fios":
			for s in hz.get("strands", []):
				var a: float = clampf(float(s.t) / 0.8, 0.0, 1.0) * clampf((float(s.life) - float(s.t)) / 0.8, 0.0, 1.0)
				var ready: bool = float(s.t) > 0.8
				var pa: Vector2 = Vector2(s.a) - origin
				var pb: Vector2 = Vector2(s.b) - origin
				# um fio caído (com barriga) e gotinhas brilhando
				var mid := (pa + pb) / 2.0 + Vector2(0, 14.0 + 4.0 * sin(m.time * 2.0))
				var pts := PackedVector2Array([pa, pa.lerp(mid, 0.5) + Vector2(0, 4.0), mid, mid.lerp(pb, 0.5) + Vector2(0, 4.0), pb])
				ci.draw_polyline(pts, Color(1.0, 1.0, 1.0, (0.35 if not ready else 0.75) * a), 2.5 if ready else 1.5)
				if not ready:   # aparecendo: piscando
					ci.draw_polyline(pts, Color(1.0, 0.9, 0.5, 0.3 * absf(sin(m.time * 14.0))), 5.0)
				for q in 4:
					var dp := pa.lerp(pb, (q + 0.5) / 4.0) + Vector2(0, sin((q + 0.5) / 4.0 * PI) * 14.0)
					PedroDraw.dot(ci, dp, 3.0, Color(0.85, 0.95, 1.0, 0.8 * a))
	# barata-d'água mergulhada: só as ondinhas andando
	for e in m.enemies:
		if e.type == "barata_dagua" and float(e.get("fade", 1.0)) < 0.6:
			var c: Vector2 = e.pos - origin + Vector2(0, e.r * 0.4)
			for q in 3:
				var rr := fmod(m.time * 50.0 + q * 20.0, 60.0)
				ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.32))
				ci.draw_arc(Vector2.ZERO, 14.0 + rr, 0.0, TAU, 24, Color(0.75, 0.9, 1.0, 0.55 * (1.0 - rr / 60.0)), 2.5)
				ci.draw_set_transform(Vector2.ZERO)
			if str(e.get("wst", "")) == "aviso":   # bolhas subindo: vai sair!
				for q in 4:
					PedroDraw.dot(ci, c + Vector2((q - 1.5) * 12.0, -fmod(m.time * 90.0 + q * 15.0, 40.0)), 4.0, Color(0.85, 0.95, 1.0, 0.8))


static func _leaf(ci: CanvasItem, p: Vector2, rot: float, k: float, a: float) -> void:
	var tex := GardenFX.tex("folha")
	var s := 22.0 * k
	ci.draw_set_transform(p, rot, Vector2(1.0, 0.55 + 0.45 * sin(rot * 1.7)))
	ci.draw_texture_rect(tex, Rect2(-s, -s * 0.5, s * 2.0, s), false, Color(1, 1, 1, a))
	ci.draw_set_transform(Vector2.ZERO)


static func _draw_fireflies(m, ci: CanvasItem, origin: Vector2) -> void:
	var disc := GardenFX.tex("flare_disc")
	var hint: float = float(m.hazard.get("hint", 0.0))
	var boost: float = float(m.hazard.get("boost", 0.0))
	if boost > 0.0 and m.world:   # luz maior: anel dourado em volta do inseto, encolhendo até acabar
		var sp: Vector2 = m.world.ship_state.get("pos", Vector2.INF)
		if sp != Vector2.INF:
			var frac := boost / FF_BOOST
			ci.draw_arc(sp - origin, 34.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 32, Color(1.0, 0.95, 0.45, 0.85), 3.0)
			ci.draw_texture_rect(disc, Rect2(sp - origin + Vector2(-12, -58), Vector2(24, 24)), false, Color(1.0, 1.0, 0.5, 0.9))   # "lampadinha" acesa
	for f in m.hazard.get("ff", []):
		var on: bool = float(f.cool) <= 0.0
		var pulse := 0.7 + 0.3 * sin(m.time * 5.0 + float(f.seed))
		var rr := (22.0 if on else 10.0) * pulse
		var p: Vector2 = Vector2(f.pos) - origin
		ci.draw_texture_rect(disc, Rect2(p - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, Color(0.9, 1.0, 0.4, 0.9 if on else 0.4))
		if hint > 0.0 and on:   # dica: anel piscando em volta de cada vaga-lume
			ci.draw_arc(p, 30.0 + 6.0 * sin(m.time * 8.0), 0.0, TAU, 24, Color(1.0, 1.0, 0.5, 0.6 * minf(1.0, hint)), 2.5)
		PedroDraw.dot(ci, p, 3.0, Color(1.0, 1.0, 0.75))


# ================================================================ jogo em grupo
# O estado dos perigos novos vai num pacote só de números (o convidado só desenha).

static func pack(m) -> PackedFloat32Array:
	var hz: Dictionary = m.hazard
	var out := PackedFloat32Array()
	var stn := {"": 0.0, "aviso": 1.0, "bate": 2.0, "pulo": 2.0, "rajada": 2.0}
	out.append_array([float(stn.get(str(hz.get("st", "")), 0.0)), float(hz.get("t", 0.0)), float(hz.get("x", 0.0)), float(hz.get("y", 0.0)),
		float(hz.get("dir", 1.0)), float(hz.get("boost", 0.0)), float(hz.get("stuck", 0.0))])
	var ff: Array = hz.get("ff", [])
	out.append(float(ff.size()))
	for f in ff:
		out.append_array([f.pos.x, f.pos.y, float(f.seed), float(f.cool)])
	var ss: Array = hz.get("strands", [])
	out.append(float(ss.size()))
	for s in ss:
		out.append_array([s.a.x, s.a.y, s.b.x, s.b.y, float(s.t), float(s.life)])
	return out


static func unpack(m, d: PackedFloat32Array, to_guest: Callable) -> void:
	if d.size() < 8:
		return
	var hz: Dictionary = m.hazard
	var names := ["", "aviso", ""]
	match str(m.cur.get("hazard", "")):
		"chinelo": names[2] = "bate"
		"peixe": names[2] = "pulo"
		"folhas": names[2] = "rajada"
	hz.st = names[clampi(int(d[0]), 0, 2)]
	hz.t = d[1]
	var xy: Vector2 = to_guest.call(Vector2(d[2], d[3]))
	hz.x = xy.x
	hz.y = xy.y
	hz.dir = d[4]
	hz.boost = d[5]
	hz.stuck = d[6]
	var i := 7
	var nf := int(d[i])
	i += 1
	var ff: Array = []
	for k in nf:
		if i + 3 >= d.size():
			break
		ff.append({"pos": to_guest.call(Vector2(d[i], d[i + 1])), "seed": d[i + 2], "cool": d[i + 3]})
		i += 4
	hz.ff = ff
	if i >= d.size():
		return
	var ns := int(d[i])
	i += 1
	var ss: Array = []
	for k in ns:
		if i + 5 >= d.size():
			break
		ss.append({"a": to_guest.call(Vector2(d[i], d[i + 1])), "b": to_guest.call(Vector2(d[i + 2], d[i + 3])), "t": d[i + 4], "life": d[i + 5]})
		i += 6
	hz.strands = ss


# ================================================================ desenhos dos bichos (viram imagem pronta)

static func draw(m, ci: CanvasItem, e: Dictionary, c: Vector2, hit: float) -> bool:
	var r: float = e.r
	var t: float = m.time
	var base := str(e.type).get_slice("_costas", 0).get_slice("_frente", 0)
	match base:
		"barata": _roach(ci, c, r, t, hit, false)
		"baratao": _roach(ci, c, r, t, hit, true)
		"mosca_fruta": _fruit_fly(ci, c, r, t, hit)
		"formiga_acucar", "formiguinha": _little_ant(ci, c, r, t, hit, base == "formiguinha")
		"ooteca": _ootheca(ci, c, r, t, hit)
		"pernilongo": _gnat(ci, c, r, t, hit)
		"patinador": _strider(ci, c, r, t, hit)
		"libelula_noite": _dragonfly(ci, c, r, t, hit)
		"barata_dagua": _water_bug(ci, c, r, t, hit)
		"bicho_folha": _leaf_bug(ci, c, r, t, hit)
		"percevejo": _stink_bug(ci, c, r, t, hit)
		"taturana": _hairy_worm(ci, c, r, t, hit)
		"louva_deus": _mantis(ci, c, r, t, hit)
		"aranhinha": _tiny_spider(ci, c, r, t, hit, false)
		"aranha_rainha": _tiny_spider(ci, c, r, t, hit, true)
		"opiliao": _harvestman(ci, c, r, t, hit)
		"mosca_presa": _stuck_fly(ci, c, r, t, hit)
		"mosca_varejeira": _blowfly(ci, c, r, t, hit)
		"borboleta": _butterfly(ci, c, r, t, hit)
		"formigao": _big_ant(ci, c, r, t, hit, false)
		"general_formigao": _big_ant(ci, c, r, t, hit, true)
		_:
			return GardenBugs4.draw(m, ci, e, c, hit)   # bichos do Grupo 4
	return true


static func _c(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r, col)


static func _oval(ci: CanvasItem, c: Vector2, r: float, sx: float, sy: float, rot: float, col: Color) -> void:
	ci.draw_set_transform(c, rot, Vector2(sx, sy))
	ci.draw_circle(Vector2.ZERO, r, col)
	ci.draw_set_transform(Vector2.ZERO)


static func _legs(ci: CanvasItem, c: Vector2, r: float, t: float, col: Color, n: int, spread: float, reach: float, w: float, speed := 12.0) -> void:
	for k in n:
		var x := c.x - spread * 0.5 + k * spread / maxf(1.0, n - 1)
		var sw := sin(t * speed + k * 2.1) * r * 0.14
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y), Vector2(x - r * 0.18 + sw, c.y + reach * 0.55), Vector2(x - r * 0.05 + sw, c.y + reach)]), col, w)


## Barata (e o Baratão voador) de perfil, para a direita: corpo oval marrom
## brilhante, antenas compridas; o Baratão com as asas abertas batendo.
static func _roach(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, big: bool) -> void:
	var body := Color(0.5, 0.28, 0.14).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.55)
	_legs(ci, c + Vector2(0, r * 0.1), r, t, dark, 3, r * 0.9, r * 0.55, 2.5 if not big else 4.0, 16.0)
	if big:   # asas abertas atrás (voa desgovernado)
		var flap := sin(t * 32.0)
		for far in [true, false]:
			var a := -2.2 + flap * 0.5 + (0.2 if far else 0.0)
			_oval(ci, c + Vector2(-r * 0.1, -r * 0.2) + Vector2.from_angle(a) * r * 0.5, r * 0.6, 1.0, 0.42, a, Color(0.75, 0.55, 0.35, 0.45 if far else 0.65))
	_oval(ci, c + Vector2(-r * 0.15, 0), r * 0.62, 1.35, 0.68, 0.0, body)
	_oval(ci, c + Vector2(-r * 0.25, -r * 0.12), r * 0.42, 1.4, 0.35, 0.0, body.lightened(0.18))   # brilho
	ci.draw_line(c + Vector2(-r * 0.95, 0), c + Vector2(r * 0.35, 0), dark, 1.5)   # risco das asas
	var hc := c + Vector2(r * 0.6, r * 0.05)
	_c(ci, hc, r * 0.26, body.darkened(0.25))
	_c(ci, hc + Vector2(r * 0.1, -r * 0.06), r * 0.07, Color(0.08, 0.05, 0.03))
	var sw := sin(t * 8.0) * 0.12
	for k in 2:   # antenas compridas balançando
		var a := -0.45 - k * 0.3 + sw
		ci.draw_polyline(PackedVector2Array([hc + Vector2(r * 0.15, -r * 0.1), hc + Vector2.from_angle(a) * r * 0.7, hc + Vector2.from_angle(a - 0.25) * r * 1.3]), dark, 1.3 if not big else 2.0)


## Mosca-das-frutas: pequenininha, olhos vermelhos, asas batendo.
static func _fruit_fly(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.8, 0.55, 0.28).lerp(Color.WHITE, hit)
	var flap := sin(t * 56.0)
	for far in [true, false]:
		var a := -1.8 + flap * 0.6 + (0.2 if far else 0.0)
		_oval(ci, c + Vector2.from_angle(a) * r * 0.45, r * 0.5, 1.0, 0.4, a, Color(0.9, 0.95, 1.0, 0.4 if far else 0.6))
	_oval(ci, c + Vector2(-r * 0.25, r * 0.05), r * 0.45, 1.3, 0.8, 0.0, body)
	for k in 3:
		ci.draw_line(c + Vector2(-r * (0.15 + k * 0.22), -r * 0.2), c + Vector2(-r * (0.15 + k * 0.22), r * 0.3), body.darkened(0.4), 1.2)
	_c(ci, c + Vector2(r * 0.35, -r * 0.02), r * 0.32, body.darkened(0.15))
	_c(ci, c + Vector2(r * 0.5, -r * 0.08), r * 0.2, Color(0.9, 0.12, 0.1))


## Formiguinha (açúcar / piquenique) de perfil, para a direita: cortadeira
## vermelho-alaranjada, desenhada "exagerada" porque é pequenininha:
## três partes bem separadas (cintura fininha), seis pernas compridas com
## joelho (alternando, como formiga andando), antenas dobradas em cotovelo e
## carregando na boca um pedaço de folha (piquenique) ou um cubinho de açúcar.
static func _little_ant(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, picnic: bool) -> void:
	var body := Color(0.78, 0.26, 0.1).lerp(Color.WHITE, hit)
	var dark := Color(0.32, 0.09, 0.03).lerp(Color.WHITE, hit * 0.5)
	var lw := maxf(1.6, r * 0.13)   # pernas grossas o bastante para aparecer pequenas
	var gaster := c + Vector2(-r * 0.62, r * 0.02)
	var thorax := c + Vector2(-r * 0.02, -r * 0.06)
	var head := c + Vector2(r * 0.5, -r * 0.14)
	# pernas: 3 de cada lado saindo do tórax, bem abertas (da frente para a
	# frente, a do meio para o lado, a de trás para trás), joelho alto, andando
	# em tripé; as do lado de lá mais escuras e um pouquinho para trás
	for side in [1, 0]:
		var col := dark.darkened(0.35) if side == 1 else dark
		var off := Vector2(-r * 0.08, -r * 0.04) if side == 1 else Vector2.ZERO
		for k in 3:
			var root := thorax + off + Vector2((k - 1) * r * 0.16, r * 0.12)
			var ph := t * 16.0 + (0.0 if (k + side) % 2 == 0 else PI)
			var swing := sin(ph) * r * 0.2
			var lift := maxf(0.0, cos(ph)) * r * 0.12
			var dir := float(k - 1)
			var knee := root + Vector2(dir * r * 0.55 + swing * 0.4, -r * 0.3 - lift)
			var foot := root + Vector2(dir * r * 0.95 + swing, r * 0.58 - lift)
			ci.draw_polyline(PackedVector2Array([root, knee, foot]), col, lw)
	# corpo: abdômen grande, cintura (pecíolo) fininha, tórax, cabeça
	_oval(ci, gaster, r * 0.42, 1.25, 0.9, 0.15, body)
	_oval(ci, gaster + Vector2(-r * 0.05, -r * 0.12), r * 0.22, 1.3, 0.6, 0.15, body.lightened(0.25))   # brilho
	ci.draw_line(gaster + Vector2(r * 0.38, -r * 0.05), thorax + Vector2(-r * 0.2, 0), body.darkened(0.25), maxf(1.4, r * 0.1))
	_c(ci, c + Vector2(-r * 0.3, -r * 0.03), r * 0.1, body.darkened(0.15))   # o "nó" da cintura
	_oval(ci, thorax, r * 0.24, 1.35, 0.85, -0.2, body)
	_c(ci, head, r * 0.3, body.darkened(0.08))
	_c(ci, head + Vector2(r * 0.1, -r * 0.06), r * 0.08, Color(0.05, 0.02, 0.01))   # olho
	_c(ci, head + Vector2(r * 0.07, -r * 0.09), r * 0.03, Color(1, 1, 1, 0.8))
	# mandíbulas segurando a carga
	var jaw := head + Vector2(r * 0.3, r * 0.08)
	ci.draw_line(head + Vector2(r * 0.2, r * 0.05), jaw, dark, maxf(1.4, r * 0.1))
	if picnic:   # pedaço de folha verde levantado (como as cortadeiras), um pouco à frente
		var lc := jaw + Vector2(r * 0.3, -r * 0.5)
		var wob := sin(t * 8.0) * 0.08
		ci.draw_set_transform(lc, -0.5 + wob, Vector2.ONE)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.15, r * 0.5), Vector2(-r * 0.45, -r * 0.05), Vector2(-r * 0.1, -r * 0.5), Vector2(r * 0.35, -r * 0.35), Vector2(r * 0.4, r * 0.15)]), Color(0.35, 0.72, 0.25))
		ci.draw_line(Vector2(-r * 0.15, r * 0.5), Vector2(r * 0.1, -r * 0.35), Color(0.22, 0.5, 0.15), maxf(1.0, r * 0.06))
		ci.draw_set_transform(Vector2.ZERO)
	else:   # cubinho de açúcar
		var sc := jaw + Vector2(r * 0.18, -r * 0.12)
		ci.draw_rect(Rect2(sc - Vector2(r * 0.24, r * 0.24), Vector2(r * 0.48, r * 0.48)), Color(1, 1, 1))
		ci.draw_rect(Rect2(sc - Vector2(r * 0.24, r * 0.24), Vector2(r * 0.48, r * 0.14)), Color(0.85, 0.9, 1.0))
		ci.draw_rect(Rect2(sc - Vector2(r * 0.24, r * 0.24), Vector2(r * 0.48, r * 0.48)), Color(0.75, 0.75, 0.8), false, 1.0)
	# antenas em cotovelo (bem visíveis, por cima da carga), balançando
	var sw := sin(t * 8.0) * 0.18
	for k in 2:
		var base := head + Vector2(r * 0.1, -r * 0.24)
		var elbow := base + Vector2.from_angle(-1.5 + k * 0.3 + sw) * r * 0.5
		var tip := elbow + Vector2.from_angle(-0.15 + k * 0.35 - sw) * r * 0.5
		ci.draw_polyline(PackedVector2Array([base, elbow, tip]), dark if k == 0 else dark.lightened(0.2), maxf(1.4, r * 0.1))
		_c(ci, tip, maxf(1.0, r * 0.07), dark)


## Ooteca: a capsulinha de ovos da barata (marrom, com risquinhos), pulsando.
static func _ootheca(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var col := Color(0.48, 0.28, 0.14).lerp(Color.WHITE, hit)
	var pul := 1.0 + 0.06 * sin(t * 8.0)
	_oval(ci, c, r * 0.8 * pul, 1.4, 0.7, 0.0, col)
	for k in 6:
		var x := c.x - r * 0.8 + k * r * 0.32
		ci.draw_line(Vector2(x, c.y - r * 0.4), Vector2(x, c.y + r * 0.4), col.darkened(0.35), 1.5)
	ci.draw_line(c + Vector2(-r * 1.0, -r * 0.45), c + Vector2(r * 1.0, -r * 0.45), col.lightened(0.3), 2.0)   # a "costura" de cima


## Pernilongo: corpo fino, patas compridíssimas penduradas, asas rápidas.
static func _gnat(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.55, 0.55, 0.62).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.45)
	for k in 3:
		var x := c.x - r * 0.3 + k * r * 0.25
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y), Vector2(x - r * 0.3, c.y + r * 0.6), Vector2(x - r * 0.15, c.y + r * 1.2)]), dark, 1.0)
	var flap := sin(t * 60.0)
	for far in [true, false]:
		var a := -1.7 + flap * 0.5 + (0.2 if far else 0.0)
		_oval(ci, c + Vector2.from_angle(a) * r * 0.5, r * 0.55, 1.0, 0.3, a, Color(0.9, 0.95, 1.0, 0.35 if far else 0.55))
	_oval(ci, c + Vector2(-r * 0.4, r * 0.1), r * 0.45, 1.6, 0.4, 0.15, body)
	_c(ci, c + Vector2(r * 0.2, 0), r * 0.22, body.darkened(0.1))
	ci.draw_line(c + Vector2(r * 0.35, r * 0.02), c + Vector2(r * 0.95, r * 0.15), dark, 1.2)   # ferrão
	_c(ci, c + Vector2(r * 0.28, -r * 0.06), r * 0.08, Color(0.85, 0.2, 0.2))


## Patinador-d'água visto meio de cima: corpo fininho e 4 pernas compridas
## abertas tocando a água (com covinha de luz embaixo de cada pé).
static func _strider(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.32, 0.36, 0.42).lerp(Color.WHITE, hit)
	var glide := sin(t * 4.0) * r * 0.08
	for sd in [-1.0, 1.0]:
		for k in 2:
			var root := c + Vector2(r * (0.15 - k * 0.45), r * 0.05)
			var foot := root + Vector2(sd * r * (0.4 + k * 0.5) - k * r * 0.5, r * (0.6 + 0.1 * k)) + Vector2(glide * sd, 0)
			ci.draw_polyline(PackedVector2Array([root, root + Vector2(sd * r * 0.2, -r * 0.3), foot]), body.darkened(0.4), 1.3)
			_oval(ci, foot + Vector2(0, 2), r * 0.18, 1.6, 0.4, 0.0, Color(0.8, 0.95, 1.0, 0.45))
	_oval(ci, c, r * 0.5, 1.8, 0.35, 0.0, body)
	_c(ci, c + Vector2(r * 0.75, -r * 0.02), r * 0.16, body.darkened(0.15))
	ci.draw_line(c + Vector2(r * 0.85, -r * 0.08), c + Vector2(r * 1.15, -r * 0.3), body.darkened(0.4), 1.0)


## Libélula-noturna de perfil: corpo comprido azul-brilhante e 4 asas.
static func _dragonfly(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.25, 0.65, 0.95).lerp(Color.WHITE, hit)
	var flap := sin(t * 44.0)
	for k in 2:
		for far in [true, false]:
			var a := -1.6 + flap * (0.6 if k == 0 else -0.6) + (0.2 if far else 0.0)
			var base := c + Vector2(r * (0.15 - k * 0.3), -r * 0.1)
			_oval(ci, base + Vector2.from_angle(a) * r * 0.6, r * 0.62, 1.0, 0.25, a, Color(0.75, 0.9, 1.0, 0.3 if far else 0.5))
	for k in 7:   # cauda comprida em gomos
		_c(ci, c + Vector2(-r * (0.3 + k * 0.17), r * 0.04 * k), r * (0.14 - k * 0.008), body.lerp(Color(0.1, 0.3, 0.6), float(k % 2) * 0.5))
	_oval(ci, c + Vector2(r * 0.1, 0), r * 0.3, 1.4, 0.8, 0.0, body)
	_c(ci, c + Vector2(r * 0.5, -r * 0.05), r * 0.24, Color(0.15, 0.5, 0.35).lerp(Color.WHITE, hit))   # olhão
	_c(ci, c + Vector2(r * 0.55, -r * 0.12), r * 0.08, Color(1, 1, 1, 0.7))


## Barata-d'água (chefão) de perfil: oval achatado marrom-esverdeado, patas
## da frente em pinça (para agarrar) e patas de trás em remo.
static func _water_bug(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.42, 0.36, 0.24).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.5)
	var row := sin(t * 8.0)
	for k in 2:   # patas de trás: remos
		var root := c + Vector2(-r * (0.1 + k * 0.3), r * 0.25)
		var a := 2.4 + row * 0.35 + k * 0.2
		ci.draw_line(root, root + Vector2.from_angle(a) * r * 0.9, dark, 5.0)
		_oval(ci, root + Vector2.from_angle(a) * r * 0.85, r * 0.2, 1.8, 0.5, a, dark.lightened(0.1))
	_oval(ci, c + Vector2(-r * 0.1, 0), r * 0.75, 1.35, 0.55, 0.0, body)
	_oval(ci, c + Vector2(-r * 0.15, -r * 0.15), r * 0.55, 1.4, 0.3, 0.0, body.lightened(0.2))
	ci.draw_line(c + Vector2(-r * 1.05, 0), c + Vector2(r * 0.4, -r * 0.05), dark, 2.0)
	var hc := c + Vector2(r * 0.75, -r * 0.05)
	_c(ci, hc, r * 0.28, body.darkened(0.15))
	GardenBugs._eye(ci, hc + Vector2(r * 0.08, -r * 0.1), r * 0.11, Vector2.RIGHT)
	var grab := 0.25 * sin(t * 4.0)
	for k in 2:   # pinças da frente
		var root := c + Vector2(r * 0.55, r * 0.2)
		var a := 0.6 - grab - k * 0.25
		var j := root + Vector2.from_angle(a) * r * 0.5
		ci.draw_polyline(PackedVector2Array([root, j, j + Vector2.from_angle(a - 1.6) * r * 0.45]), dark, 4.0)


## Bicho-folha: o corpo É uma folha seca (com nervuras), perninhas finas.
static func _leaf_bug(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var leaf := Color(0.82, 0.52, 0.18).lerp(Color.WHITE, hit)
	_legs(ci, c + Vector2(0, r * 0.15), r, t, leaf.darkened(0.5), 3, r * 0.8, r * 0.45, 1.4, 8.0)
	var pts := PackedVector2Array()
	for k in 14:
		var a := TAU * k / 14.0
		var rr := r * (0.9 if absf(cos(a)) > 0.5 else 0.62) * (1.0 + 0.08 * sin(k * 2.3))
		pts.append(c + Vector2(cos(a) * rr * 1.15, sin(a) * rr * 0.55))
	ci.draw_colored_polygon(pts, leaf)
	ci.draw_line(c + Vector2(-r * 1.0, 0), c + Vector2(r * 1.0, 0), leaf.darkened(0.35), 1.6)   # nervura do meio
	for k in 4:
		var x := c.x - r * 0.6 + k * r * 0.4
		ci.draw_line(Vector2(x, c.y), Vector2(x + r * 0.22, c.y - r * 0.35), leaf.darkened(0.3), 1.0)
		ci.draw_line(Vector2(x, c.y), Vector2(x + r * 0.22, c.y + r * 0.35), leaf.darkened(0.3), 1.0)
	_c(ci, c + Vector2(r * 0.95, -r * 0.05), r * 0.16, leaf.darkened(0.2))   # cabecinha escondida
	_c(ci, c + Vector2(r * 1.0, -r * 0.1), r * 0.05, Color(0.1, 0.06, 0.03))


## Percevejo (fede-fede) de perfil voando: escudo verde em forma de losango.
static func _stink_bug(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.42, 0.55, 0.26).lerp(Color.WHITE, hit)
	var flap := sin(t * 40.0)
	for far in [true, false]:
		var a := -1.9 + flap * 0.55 + (0.2 if far else 0.0)
		_oval(ci, c + Vector2(-r * 0.05, -r * 0.2) + Vector2.from_angle(a) * r * 0.45, r * 0.5, 1.0, 0.35, a, Color(0.85, 0.85, 0.7, 0.35 if far else 0.55))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.45, -r * 0.3), c + Vector2(r * 0.5, r * 0.25), c + Vector2(-r * 0.8, r * 0.3), c + Vector2(-r * 0.95, -r * 0.05), c + Vector2(-r * 0.5, -r * 0.4)]), body)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.4, -r * 0.28), c + Vector2(-r * 0.3, -r * 0.35), c + Vector2(-r * 0.1, r * 0.05)]), body.lightened(0.15))
	for k in 3:
		PedroDraw.dot(ci, c + Vector2(-r * (0.6 - k * 0.3), r * 0.15), r * 0.06, Color(0.95, 0.85, 0.4))
	_c(ci, c + Vector2(r * 0.62, -r * 0.02), r * 0.2, body.darkened(0.2))
	ci.draw_line(c + Vector2(r * 0.7, -r * 0.15), c + Vector2(r * 1.0, -r * 0.5), body.darkened(0.45), 1.3)


## Taturana: lagarta peluda amarela e laranja, cheia de pelinhos.
static func _hairy_worm(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var col := Color(0.95, 0.72, 0.3).lerp(Color.WHITE, hit)
	for k in 7:
		var f := float(k) / 6.0
		var p := c + Vector2(lerpf(-r * 0.95, r * 0.75, f), sin(t * 8.0 + k * 0.9) * r * 0.08)
		var seg := col.lerp(Color(0.85, 0.45, 0.15), float(k % 2))
		for q in 5:   # pelinhos em volta do gomo
			var a := -PI + q * PI / 4.0
			ci.draw_line(p, p + Vector2.from_angle(a) * r * 0.48, seg.lightened(0.35), 1.2)
		_c(ci, p, r * 0.27, seg)
	_c(ci, c + Vector2(r * 0.95, 0), r * 0.24, Color(0.35, 0.2, 0.1).lerp(Color.WHITE, hit))
	_c(ci, c + Vector2(r * 1.02, -r * 0.06), r * 0.06, Color(1, 1, 1, 0.8))


## Louva-a-deus (chefão) de perfil: verde-palha, pescoço comprido, cabeça
## triangular e as garras dobradas (sobem e descem, ameaçando).
static func _mantis(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.68, 0.62, 0.25).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.45)
	for k in 2:   # pernas de trás finas
		var x := c.x - r * (0.4 + k * 0.35)
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y + r * 0.1), Vector2(x - r * 0.25, c.y + r * 0.45), Vector2(x - r * 0.1, c.y + r * 0.85)]), dark, 3.0)
	_oval(ci, c + Vector2(-r * 0.55, r * 0.05), r * 0.55, 1.7, 0.5, 0.15, body)   # abdômen
	_oval(ci, c + Vector2(-r * 0.6, -r * 0.08), r * 0.45, 1.6, 0.28, 0.15, body.lightened(0.15))   # asas fechadas
	var neck := PackedVector2Array([c + Vector2(-r * 0.05, 0), c + Vector2(r * 0.35, -r * 0.45), c + Vector2(r * 0.45, -r * 0.4), c + Vector2(r * 0.05, r * 0.08)])
	ci.draw_colored_polygon(neck, body)
	var hc := c + Vector2(r * 0.5, -r * 0.6)
	ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-r * 0.15, -r * 0.18), hc + Vector2(r * 0.22, -r * 0.16), hc + Vector2(r * 0.12, r * 0.2)]), body.darkened(0.08))
	_c(ci, hc + Vector2(r * 0.12, -r * 0.1), r * 0.09, Color(0.2, 0.35, 0.1))
	for k in 2:   # antenas
		ci.draw_line(hc + Vector2(0, -r * 0.18), hc + Vector2(r * (0.4 + k * 0.15), -r * (0.65 - k * 0.1)), dark, 1.2)
	var raise := 0.35 * sin(t * 4.0)
	for far in [true, false]:   # garras dobradas
		var sh := c + Vector2(r * 0.3, -r * 0.3) + (Vector2(-r * 0.05, 0) if far else Vector2.ZERO)
		var el := sh + Vector2.from_angle(0.9 - raise) * r * 0.55
		var tip := el + Vector2.from_angle(-1.9 - raise) * r * 0.6
		var col := dark if far else body.darkened(0.15)
		ci.draw_line(sh, el, col, 5.0)
		ci.draw_line(el, tip, col, 4.0)
		for q in 3:
			ci.draw_line(el.lerp(tip, 0.3 + q * 0.2), el.lerp(tip, 0.3 + q * 0.2) + Vector2.from_angle(-0.3 - raise) * r * 0.1, col, 1.5)


## Aranhinha (e a Aranha-Rainha): corpo redondo, 8 pernas; a rainha é escura,
## com desenho de coroa vermelha nas costas e muitos olhinhos.
static func _tiny_spider(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, queen: bool) -> void:
	var body := (Color(0.25, 0.18, 0.3) if queen else Color(0.45, 0.38, 0.5)).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.35)
	for sd in [-1.0, 1.0]:
		for k in 4:
			var a: float = (-0.9 + k * 0.5) * sd + (PI if sd < 0.0 else 0.0)
			var wig := sin(t * 12.0 + k * 1.7 + sd) * 0.12
			var root := c + Vector2(sd * r * 0.2, r * 0.05)
			var knee := root + Vector2.from_angle(a - 0.5 * sd + wig) * r * 0.75
			ci.draw_polyline(PackedVector2Array([root, knee, knee + Vector2(sd * r * 0.25, r * 0.55)]), dark, 2.5 if queen else 1.6)
	_c(ci, c + Vector2(0, r * 0.15), r * 0.55, body)
	_c(ci, c + Vector2(0, -r * 0.35), r * 0.32, body.darkened(0.1))
	if queen:
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.25, r * 0.0), c + Vector2(-r * 0.15, r * 0.35), c + Vector2(0, r * 0.1), c + Vector2(r * 0.15, r * 0.35), c + Vector2(r * 0.25, 0)]), Color(0.85, 0.15, 0.2))
		for k in 6:
			_c(ci, c + Vector2(-r * 0.2 + k * r * 0.08, -r * 0.45 + absf(k - 2.5) * r * 0.03), r * 0.04, Color(0.95, 0.3, 0.3))
	else:
		_c(ci, c + Vector2(-r * 0.1, -r * 0.42), r * 0.07, Color(1, 1, 1, 0.9))
		_c(ci, c + Vector2(r * 0.1, -r * 0.42), r * 0.07, Color(1, 1, 1, 0.9))


## Opilião: bolinha de corpo e 8 pernas compridíssimas (vão bem além do corpo).
static func _harvestman(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.55, 0.42, 0.28).lerp(Color.WHITE, hit)
	var leg := body.darkened(0.4)
	for k in 8:
		var sd := -1.0 if k < 4 else 1.0
		var j := k % 4
		var step := sin(t * 8.0 + k * 1.3) * 0.15
		var knee := c + Vector2(sd * r * (0.45 + j * 0.25), -r * (1.0 + 0.15 * j)) + Vector2(step * r, 0)
		var foot := c + Vector2(sd * r * (0.75 + j * 0.3), r * 1.05) + Vector2(step * r * 2.0, 0)
		ci.draw_polyline(PackedVector2Array([c, knee, foot]), leg, 1.4)
	_c(ci, c, r * 0.4, body)
	_c(ci, c + Vector2(r * 0.1, -r * 0.12), r * 0.12, body.lightened(0.25))


## Mosca presa na teia: enrolada em fios, se debatendo.
static func _stuck_fly(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.38, 0.42, 0.48).lerp(Color.WHITE, hit)
	var kick := sin(t * 24.0)
	for k in 3:
		ci.draw_line(c + Vector2(r * (-0.2 + k * 0.2), r * 0.2), c + Vector2(r * (-0.35 + k * 0.2) + kick * r * 0.1, r * 0.7), body.darkened(0.4), 1.5)
	_oval(ci, c + Vector2(-r * 0.15, 0), r * 0.5, 1.3, 0.8, 0.0, body)
	_c(ci, c + Vector2(r * 0.45, -r * 0.05), r * 0.3, body.darkened(0.1))
	_c(ci, c + Vector2(r * 0.55, -r * 0.1), r * 0.18, Color(0.75, 0.15, 0.12))
	_oval(ci, c + Vector2(-r * 0.1, -r * 0.45), r * 0.45, 1.0, 0.3, -0.4 + kick * 0.3, Color(0.85, 0.92, 1.0, 0.5))
	for k in 4:   # voltas de fio em volta
		var y := c.y - r * 0.4 + k * r * 0.27
		ci.draw_line(Vector2(c.x - r * 0.7, y + r * 0.1), Vector2(c.x + r * 0.7, y - r * 0.1), Color(1, 1, 1, 0.75), 1.4)


## Mosca-varejeira: verde-metálico brilhante, olhos grandes vermelhos.
static func _blowfly(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.15, 0.62, 0.35).lerp(Color.WHITE, hit)
	var flap := sin(t * 52.0)
	_legs(ci, c + Vector2(0, r * 0.2), r, t, Color(0.1, 0.1, 0.1), 3, r * 0.6, r * 0.35, 1.5, 16.0)
	for far in [true, false]:
		var a := -1.85 + flap * 0.55 + (0.2 if far else 0.0)
		_oval(ci, c + Vector2(-r * 0.05, -r * 0.15) + Vector2.from_angle(a) * r * 0.5, r * 0.55, 1.0, 0.38, a, Color(0.85, 0.95, 1.0, 0.35 if far else 0.55))
	_oval(ci, c + Vector2(-r * 0.25, r * 0.05), r * 0.55, 1.3, 0.85, 0.0, body)
	_oval(ci, c + Vector2(-r * 0.35, -r * 0.12), r * 0.32, 1.3, 0.5, 0.0, body.lightened(0.35))   # brilho metálico
	_c(ci, c + Vector2(r * 0.42, -r * 0.02), r * 0.34, body.darkened(0.25))
	_c(ci, c + Vector2(r * 0.52, -r * 0.08), r * 0.24, Color(0.8, 0.12, 0.1))
	_c(ci, c + Vector2(r * 0.46, -r * 0.16), r * 0.07, Color(1, 1, 1, 0.6))


## Borboleta de lado: asas laranja com bolinhas, abrindo e fechando.
static func _butterfly(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var wing := Color(1.0, 0.58, 0.18).lerp(Color.WHITE, hit)
	var open := 0.35 + 0.65 * absf(sin(t * 8.0))
	for far in [true, false]:
		var sy := open * (0.85 if far else 1.0)
		var col := wing.darkened(0.25) if far else wing
		var base := c + (Vector2(-r * 0.05, -r * 0.05) if far else Vector2.ZERO)
		_oval(ci, base + Vector2(r * 0.15, -r * 0.45 * sy), r * 0.62, 0.9, sy, 0.3, col)
		_oval(ci, base + Vector2(-r * 0.25, -r * 0.3 * sy), r * 0.45, 0.9, sy, -0.3, col.lerp(Color(0.95, 0.35, 0.1), 0.4))
		if not far:
			PedroDraw.dot(ci, base + Vector2(r * 0.2, -r * 0.55 * sy), r * 0.12 * maxf(0.3, sy), Color(1, 1, 1, 0.9))
			PedroDraw.dot(ci, base + Vector2(-r * 0.25, -r * 0.35 * sy), r * 0.09 * maxf(0.3, sy), Color(0.15, 0.1, 0.05))
	_oval(ci, c + Vector2(-r * 0.05, r * 0.05), r * 0.45, 1.5, 0.22, 0.0, Color(0.2, 0.12, 0.08))
	_c(ci, c + Vector2(r * 0.45, -r * 0.02), r * 0.12, Color(0.2, 0.12, 0.08))
	ci.draw_line(c + Vector2(r * 0.5, -r * 0.1), c + Vector2(r * 0.8, -r * 0.55), Color(0.2, 0.12, 0.08), 1.2)


## Formigão operária de perfil (para a direita), no mesmo estilo da
## formiguinha: três partes com cintura fina, seis pernas abertas com joelho,
## antenas em cotovelo e uma migalha de pão grande presa nas mandíbulas,
## levantada à frente da cabeça (como as formigas carregam).
static func _worker_ant(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.62, 0.2, 0.08).lerp(Color.WHITE, hit)
	var dark := Color(0.25, 0.07, 0.02).lerp(Color.WHITE, hit * 0.5)
	var lw := maxf(2.0, r * 0.12)
	var gaster := c + Vector2(-r * 0.6, r * 0.05)
	var thorax := c + Vector2(-r * 0.02, -r * 0.04)
	var head := c + Vector2(r * 0.46, -r * 0.14)
	for side in [1, 0]:
		var col := dark.darkened(0.35) if side == 1 else dark
		var off := Vector2(-r * 0.08, -r * 0.04) if side == 1 else Vector2.ZERO
		for k in 3:
			var root := thorax + off + Vector2((k - 1) * r * 0.15, r * 0.12)
			var ph := t * 12.0 + (0.0 if (k + side) % 2 == 0 else PI)
			var swing := sin(ph) * r * 0.18
			var lift := maxf(0.0, cos(ph)) * r * 0.1
			var dir := float(k - 1)
			var knee := root + Vector2(dir * r * 0.5 + swing * 0.4, -r * 0.28 - lift)
			var foot := root + Vector2(dir * r * 0.9 + swing, r * 0.55 - lift)
			ci.draw_polyline(PackedVector2Array([root, knee, foot]), col, lw)
	_oval(ci, gaster, r * 0.4, 1.25, 0.9, 0.15, body)
	_oval(ci, gaster + Vector2(-r * 0.05, -r * 0.12), r * 0.2, 1.3, 0.6, 0.15, body.lightened(0.25))
	for k in 3:   # listrinhas do abdômen
		var x := gaster.x - r * 0.25 + k * r * 0.2
		ci.draw_line(Vector2(x, gaster.y - r * 0.28), Vector2(x - r * 0.04, gaster.y + r * 0.3), body.darkened(0.3), maxf(1.0, r * 0.05))
	ci.draw_line(gaster + Vector2(r * 0.36, -r * 0.05), thorax + Vector2(-r * 0.2, 0), body.darkened(0.25), maxf(1.4, r * 0.09))
	_c(ci, c + Vector2(-r * 0.29, -r * 0.02), r * 0.09, body.darkened(0.15))
	_oval(ci, thorax, r * 0.23, 1.35, 0.85, -0.2, body)
	_c(ci, head, r * 0.3, body.darkened(0.08))
	_c(ci, head + Vector2(r * 0.1, -r * 0.06), r * 0.08, Color(0.05, 0.02, 0.01))
	_c(ci, head + Vector2(r * 0.07, -r * 0.09), r * 0.03, Color(1, 1, 1, 0.8))
	var jaw := head + Vector2(r * 0.3, r * 0.06)
	ci.draw_line(head + Vector2(r * 0.18, r * 0.06), jaw, dark, maxf(1.6, r * 0.09))
	# migalha de pão presa nas mandíbulas, levantada à frente
	var bob := sin(t * 12.0) * r * 0.03
	var bc := jaw + Vector2(r * 0.3, -r * 0.3 + bob)
	_oval(ci, bc, r * 0.36, 1.15, 0.85, 0.3, Color(0.82, 0.6, 0.3))
	_oval(ci, bc + Vector2(-r * 0.03, -r * 0.03), r * 0.28, 1.15, 0.8, 0.3, Color(0.97, 0.86, 0.6))
	PedroDraw.dot(ci, bc + Vector2(r * 0.08, -r * 0.05), r * 0.04, Color(0.8, 0.62, 0.35))
	PedroDraw.dot(ci, bc + Vector2(-r * 0.1, r * 0.06), r * 0.035, Color(0.8, 0.62, 0.35))
	var sw := sin(t * 8.0) * 0.15
	for k in 2:
		var base := head + Vector2(r * 0.06, -r * 0.24)
		var elbow := base + Vector2.from_angle(-1.75 + k * 0.3 + sw) * r * 0.5
		var tip := elbow + Vector2.from_angle(-0.3 + k * 0.35 - sw) * r * 0.48
		ci.draw_polyline(PackedVector2Array([base, elbow, tip]), dark if k == 0 else dark.lightened(0.2), maxf(1.4, r * 0.08))
		_c(ci, tip, maxf(1.0, r * 0.06), dark)


## Formigão carregando migalha (e o General Formigão, de capacete e medalha).
static func _big_ant(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, general: bool) -> void:
	if not general:
		_worker_ant(ci, c, r, t, hit)
		return
	var body := (Color(0.55, 0.15, 0.08) if general else Color(0.48, 0.18, 0.1)).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.45)
	_legs(ci, c + Vector2(0, r * 0.1), r, t, dark, 3, r * 0.9, r * 0.55, 3.0 if general else 2.4, 12.0)
	_c(ci, c + Vector2(-r * 0.6, r * 0.05), r * 0.45, body)
	_c(ci, c + Vector2(-r * 0.05, 0), r * 0.25, body)
	var hc := c + Vector2(r * 0.5, -r * 0.08)
	_c(ci, hc, r * 0.38, body.darkened(0.08))
	GardenBugs._eye(ci, hc + Vector2(r * 0.12, -r * 0.1), r * 0.1, Vector2.RIGHT)
	for sd in [-1.0, 1.0]:   # mandíbulas
		ci.draw_line(hc + Vector2(r * 0.3, sd * r * 0.08), hc + Vector2(r * 0.6, sd * r * 0.16), dark, 3.0)
	if general:
		# capacete verde-oliva com estrela e medalha dourada
		ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-r * 0.4, -r * 0.1), hc + Vector2(-r * 0.3, -r * 0.42), hc + Vector2(r * 0.1, -r * 0.52), hc + Vector2(r * 0.4, -r * 0.3), hc + Vector2(r * 0.45, -r * 0.12)]), Color(0.35, 0.42, 0.22))
		PedroDraw.dot(ci, hc + Vector2(0, -r * 0.33), r * 0.08, Color(1.0, 0.85, 0.25))
		PedroDraw.dot(ci, c + Vector2(-r * 0.05, r * 0.1), r * 0.1, Color(1.0, 0.8, 0.2))
		ci.draw_line(c + Vector2(-r * 0.05, -r * 0.15), c + Vector2(-r * 0.05, r * 0.02), Color(0.2, 0.35, 0.8), 3.0)
	else:
		# migalha de pão nas costas (segura com as mandíbulas)
		var bc := c + Vector2(-r * 0.2, -r * 0.6)
		_oval(ci, bc, r * 0.45, 1.3, 0.75, 0.2, Color(0.95, 0.82, 0.55))
		_oval(ci, bc + Vector2(-r * 0.1, -r * 0.1), r * 0.25, 1.3, 0.6, 0.2, Color(1.0, 0.92, 0.72))
	ci.draw_polyline(PackedVector2Array([hc + Vector2(0, -r * 0.35), hc + Vector2(r * 0.25, -r * 0.75), hc + Vector2(r * 0.55, -r * 0.8)]), dark, 1.6)
