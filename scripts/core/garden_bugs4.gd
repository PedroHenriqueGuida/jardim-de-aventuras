class_name GardenBugs4
extends RefCounted
## Bichos, chefões e perigos do Grupo 4 (fases 16 a 20).
##
## Mesmas regras do GardenBugs3: os desenhos daqui só servem para GERAR as
## imagens prontas (folhas de quadros); no jogo cada bicho é uma imagem.
## Animações com frequências múltiplas de 4 (sin(t * 4k)) para o ciclo fechar.
## Os alienígenas são desenhos próprios do jogo (no clima de filme de invasão
## de insetos, sem copiar nenhum bicho de filme).
##
## Fase 16, Geada da Manhã (perigo: gelo escorregadio no chão)
##   pulga_neve      pulguinha que anda aos pulos pelo chão
##   mariposa_inverno mariposa branquinha; solta flocos de gelo
##   besouro_gelo    besourão de casca de gelo, aguenta muito; morto vira gelo
##   Grilo-Toupeira Gigante (chefão): cava por baixo do gelo, sai debaixo do
##   inseto quebrando o chão (estilhaços e gelo novo em volta)
## Fase 17, Ventania na Flor Gigante (perigo: a flor balança com o vento)
##   tripes          enxame miudinho que voa junto
##   vespa_joia      vespinha brilhante: dá arrancadas retas e para
##   besouro_polen   voa devagar; morto, deixa uma poça de pólen (gruda)
##   Besouro-Joia (chefão): fecha a carapaça e vira espelho (o tiro volta);
##   aberto, leva tiro e solta joias em leque
## Fase 18, Invasão! (perigo: cápsulas alienígenas caindo do céu)
##   alien_guerreiro corre pelo chão atrás do inseto, para e corre de novo
##   alien_plasma    anda devagar e joga bolas de plasma para cima (caem no inseto)
##   alien_voador    asas de membrana; paira e dá rasantes
##   Besouro-Canhão (chefão): bombardeio de plasma, chama guerreiros e cápsulas
## Fase 19, Planeta dos Insetos (perigo: feixe de luz dos faróis)
##   alien_farol     o abdômen acende, mira (linha fininha) e solta um feixe de luz
##   alien_cortador  lâminas de louva-a-deus: ergue, salta em linha reta e corta
##   (e guerreiros e voadores)
##   Cortador-Rei (chefão): salta cortando e solta cortes em leque (meias-luas)
## Fase 20, Toca do Cérebro (perigo: o Cérebro dá ordens aos bichos)
##   alien_guarda    guarda de casca grossa; em volta do Cérebro, o protege
##   ovo_alien       ovo grudento no chão; se não destruir, nasce um guerreiro
##   (e farol, cortador, guerreiro)
##   Cérebro-Mestre (chefão): estrategista. Com guardas vivos, nada o machuca;
##   manda ondas da mente (anéis), dá ordens e suga o inseto com a tromba

const TYPES := {
	# Geada da Manhã
	"pulga_neve": {"hp": 2, "r": 15.0, "speed": 120.0, "score": 15, "shoot": 0.0},
	"mariposa_inverno": {"hp": 2, "r": 20.0, "speed": 95.0, "score": 20, "shoot": 3.2},
	"besouro_gelo": {"hp": 7, "r": 23.0, "speed": 45.0, "score": 40, "shoot": 0.0, "big": true},
	# Ventania na Flor Gigante
	"tripes": {"hp": 1, "r": 11.0, "speed": 130.0, "score": 10, "shoot": 0.0},
	"vespa_joia": {"hp": 3, "r": 18.0, "speed": 260.0, "score": 25, "shoot": 0.0},
	"besouro_polen": {"hp": 4, "r": 21.0, "speed": 60.0, "score": 25, "shoot": 0.0},
	# Invasão / Planeta / Toca (alienígenas)
	"alien_guerreiro": {"hp": 4, "r": 21.0, "speed": 165.0, "score": 30, "shoot": 0.0},
	"alien_plasma": {"hp": 4, "r": 22.0, "speed": 45.0, "score": 35, "shoot": 0.0},
	"alien_voador": {"hp": 3, "r": 20.0, "speed": 190.0, "score": 30, "shoot": 0.0},
	"alien_farol": {"hp": 4, "r": 20.0, "speed": 80.0, "score": 40, "shoot": 0.0},
	"alien_cortador": {"hp": 5, "r": 22.0, "speed": 90.0, "score": 45, "shoot": 0.0},
	"alien_guarda": {"hp": 6, "r": 21.0, "speed": 120.0, "score": 40, "shoot": 0.0, "big": true},
	"ovo_alien": {"hp": 3, "r": 16.0, "speed": 0.0, "score": 15, "shoot": 0.0},
}
const BOSSES := {
	"grilo_toupeira": {"name": "Grilo-Toupeira Gigante", "hp": 230, "r": 62.0, "score": 2300},
	"besouro_joia": {"name": "Besouro-Joia", "hp": 240, "r": 60.0, "score": 2400},
	"alien_tanque": {"name": "Besouro-Canhão", "hp": 260, "r": 66.0, "score": 2600},
	"cortador_rei": {"name": "Cortador-Rei", "hp": 270, "r": 64.0, "score": 2800},
	"cerebro": {"name": "Cérebro-Mestre", "hp": 300, "r": 70.0, "score": 3200},
}
const BOSS_SPAWNS := {"grilo_toupeira": ["pulga_neve"], "besouro_joia": ["vespa_joia"], "alien_tanque": ["alien_guerreiro"],
	"cortador_rei": ["alien_cortador"], "cerebro": ["alien_guarda", "alien_guerreiro"]}
const GROUND := ["pulga_neve", "besouro_gelo", "alien_guerreiro", "alien_plasma", "ovo_alien"]
const LOW := {"ovo_alien": 1.0, "besouro_gelo": 0.3}
const COLORS := {
	"pulga_neve": Color(0.75, 0.85, 1.0), "mariposa_inverno": Color(0.92, 0.95, 1.0), "besouro_gelo": Color(0.5, 0.75, 0.95), "grilo_toupeira": Color(0.55, 0.4, 0.3),
	"tripes": Color(0.45, 0.35, 0.25), "vespa_joia": Color(0.2, 0.85, 0.7), "besouro_polen": Color(1.0, 0.8, 0.25), "besouro_joia": Color(0.35, 0.95, 0.6),
	"alien_guerreiro": Color(0.6, 0.45, 0.3), "alien_plasma": Color(0.55, 0.95, 0.35), "alien_voador": Color(0.55, 0.4, 0.6), "alien_tanque": Color(0.45, 0.5, 0.35),
	"alien_farol": Color(0.95, 0.95, 0.5), "alien_cortador": Color(0.6, 0.55, 0.45), "cortador_rei": Color(0.55, 0.35, 0.3),
	"alien_guarda": Color(0.45, 0.4, 0.5), "ovo_alien": Color(0.7, 0.8, 0.45), "cerebro": Color(0.95, 0.6, 0.7),
}
const ROTATE := {"pulga_neve": "side", "mariposa_inverno": "side", "besouro_gelo": "side", "grilo_toupeira": "face_r",
	"tripes": "side", "vespa_joia": "side", "besouro_polen": "side", "besouro_joia": "face_r",
	"alien_guerreiro": "side", "alien_plasma": "side", "alien_voador": "side", "alien_tanque": "face_r",
	"alien_farol": "side", "alien_cortador": "side", "cortador_rei": "face_r", "alien_guarda": "side", "ovo_alien": "side", "cerebro": "face_r"}
const FRAMES_OF := {"tripes": 24, "mariposa_inverno": 24, "vespa_joia": 24, "alien_voador": 24, "besouro_joia": 24, "alien_farol": 24}

## Tiros com cor própria por bicho (o "shoot" do TYPES usa a cor do bicho).
const PLASMA := Color(0.55, 1.0, 0.35)
const ICE_SHARD := Color(0.8, 0.95, 1.0)


static func color_of(type: String):
	return COLORS.get(type.get_slice("_costas", 0).get_slice("_frente", 0), null)


static func is_mine(type: String) -> bool:
	var b := type.get_slice("_costas", 0).get_slice("_frente", 0)
	return TYPES.has(b) or BOSSES.has(b)


# ================================================================ movimento

static func update(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> bool:
	if not TYPES.has(e.type):
		return false
	var sp: float = float(m.types[e.type].speed)
	var has_ship: bool = ship.x != INF
	match e.type:
		"pulga_neve":
			# aos pulinhos: parada, depois um pulo rápido para um lado
			e.bt = float(e.get("bt", m.rng.randf_range(0.2, 0.9))) - delta
			if e.bt <= 0.0:
				e.bt = m.rng.randf_range(0.5, 1.1)
				var dx := 1.0 if m.rng.randf() < 0.5 else -1.0
				if has_ship and m.rng.randf() < 0.5:
					dx = signf(ship.x - e.pos.x)
				e.vel = Vector2(dx * sp * 2.6, m.rng.randf_range(-0.5, 0.5) * sp)
			e.vel = e.vel.lerp(Vector2(0.001 * signf(e.vel.x + 0.0001), 0.0), minf(1.0, delta * 5.0))
		"mariposa_inverno":
			# voo de mariposa: zigue-zague lento, descendo e subindo
			var mx := area.get_center().x + sin(m.time * 0.35 + e.seed) * area.size.x * 0.4
			var my := area.position.y + area.size.y * (0.25 + 0.15 * sin(m.time * 0.7 + e.seed * 2.0))
			e.vel = e.vel.lerp((Vector2(mx, my) - e.pos).limit_length(sp) + Vector2(sin(m.time * 6.0 + e.seed) * 40.0, cos(m.time * 4.0 + e.seed) * 30.0), delta * 2.0)
		"besouro_gelo":
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			e.vel = Vector2(signf(e.vel.x) * sp, GardenBugs.depth_wander(m, e, sp) * 0.5)
		"tripes":
			# enxame: rodam em volta do centro do bando, que segue o vento
			var g := int(float(e.seed) * 5.0) % 2
			var cx := area.get_center().x + sin(m.time * 0.4 + g * 2.0) * area.size.x * 0.35 + push_x(m) * 0.3
			var cy := area.position.y + area.size.y * (0.28 + 0.14 * g) + sin(m.time * 0.6 + g) * area.size.y * 0.12
			var ctr := Vector2(cx, cy).lerp(ship, 0.25) if has_ship else Vector2(cx, cy)
			var a: float = m.time * (2.4 + fmod(float(e.seed), 1.0)) + float(e.seed) * 7.0
			var rad := 36.0 + 30.0 * fmod(float(e.seed) * 3.7, 1.0)
			e.vel = e.vel.lerp((ctr + Vector2(cos(a), sin(a * 1.3) * 0.7) * rad - e.pos) * 3.0, minf(1.0, delta * 6.0)).limit_length(sp * 2.5)
		"vespa_joia":
			# arrancada reta, freia, paira tremendo e escolhe outro rumo
			e.bt = float(e.get("bt", m.rng.randf_range(0.3, 1.0))) - delta
			if e.bt <= 0.0:
				if float(e.get("run", 0.0)) > 0.0:
					e.run = 0.0
					e.bt = m.rng.randf_range(0.5, 1.0)
				else:
					e.run = 1.0
					e.bt = m.rng.randf_range(0.3, 0.5)
					var tgt := Vector2(m.rng.randf_range(area.position.x + 60, area.end.x - 60), m.rng.randf_range(area.position.y + 40, area.position.y + area.size.y * 0.7))
					if has_ship and m.rng.randf() < 0.45:
						tgt = ship
					e.rdir = (tgt - e.pos).normalized()
			var want: Vector2 = Vector2(e.get("rdir", Vector2.RIGHT)) * sp * float(e.get("run", 0.0))
			e.vel = e.vel.lerp(want + Vector2(0, sin(m.time * 24.0 + e.seed) * 12.0), minf(1.0, delta * 8.0))
		"besouro_polen":
			e.goal_t -= delta
			if e.goal_t <= 0.0:
				e.goal_t = m.rng.randf_range(2.0, 3.5)
				e.goal = Vector2(m.rng.randf_range(area.position.x + 60, area.end.x - 60), m.rng.randf_range(area.position.y + 40, area.position.y + area.size.y * 0.6))
			e.vel = e.vel.lerp((e.goal - e.pos).limit_length(sp) + Vector2(0, sin(m.time * 4.0 + e.seed) * 20.0), delta * 1.5)
		"alien_guerreiro":
			# corre atrás do inseto pelo chão; de tempos em tempos para e "grita"
			e.bt = float(e.get("bt", m.rng.randf_range(1.0, 2.0))) - delta
			if e.bt <= 0.0:
				e.run = 0.0 if float(e.get("run", 1.0)) > 0.0 else 1.0
				e.bt = m.rng.randf_range(1.2, 2.2) if float(e.run) > 0.0 else m.rng.randf_range(0.35, 0.7)
			var tx: float = ship.x if has_ship else area.get_center().x + sin(m.time * 0.5 + e.seed) * area.size.x * 0.4
			var dx := signf(tx - e.pos.x) if absf(tx - e.pos.x) > 12.0 else float(e.get("face", 1.0))
			e.face = dx
			e.vel = e.vel.lerp(Vector2(dx * sp * float(e.get("run", 1.0)) + 0.001 * dx, GardenBugs.depth_wander(m, e, sp) * 0.6), minf(1.0, delta * 6.0))
		"alien_plasma":
			# anda devagar; para, o saco de plasma acende e joga uma bola para cima
			e.pt = float(e.get("pt", m.rng.randf_range(1.5, 3.0))) - delta
			var aiming: bool = float(e.pt) < 0.6
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			e.vel = Vector2(signf(e.vel.x) * sp * (0.05 if aiming else 1.0), GardenBugs.depth_wander(m, e, sp) * (0.0 if aiming else 0.5))
			if aiming:
				e.flash = maxf(float(e.flash), 0.04 if fmod(m.time * 10.0, 1.0) < 0.5 else 0.0)
			if e.pt <= 0.0:
				e.pt = m.rng.randf_range(2.4, 3.6)
				if has_ship and m.ship_alive() and e.t > 1.0:
					lob(m, e.pos + Vector2(0, -e.r * 0.8), ship, PLASMA, 9.0)
					m._bus_play("plasma", e.pos, m.rng.randf_range(0.9, 1.1), -6.0)
		"alien_voador":
			# paira lá em cima; de vez em quando dá um rasante no inseto
			var st := str(e.get("vst", "paira"))
			e.vt = float(e.get("vt", m.rng.randf_range(1.5, 3.0))) - delta
			match st:
				"paira":
					var hx := area.get_center().x + sin(m.time * 0.5 + e.seed * 2.0) * area.size.x * 0.4
					var hy := area.position.y + area.size.y * (0.2 + 0.1 * sin(m.time * 1.2 + e.seed))
					e.vel = e.vel.lerp((Vector2(hx, hy) - e.pos).limit_length(sp * 0.7), delta * 2.0)
					if e.vt <= 0.0 and has_ship:
						e.vst = "rasante"
						e.vt = 0.9
						e.rdir = (ship - e.pos).normalized()
				"rasante":
					e.vel = e.vel.lerp(Vector2(e.rdir) * sp * 2.2, minf(1.0, delta * 5.0))
					if e.vt <= 0.0:
						e.vst = "paira"
						e.vt = m.rng.randf_range(2.0, 3.5)
		"alien_farol":
			# paira; o abdômen acende, mira com uma linha fininha e solta o feixe
			var st := str(e.get("fst", "voa"))
			e.ft = float(e.get("ft", m.rng.randf_range(2.0, 3.5))) - delta
			match st:
				"voa":
					var fx := area.get_center().x + sin(m.time * 0.3 + e.seed * 2.0) * area.size.x * 0.42
					var fy := area.position.y + area.size.y * (0.2 + 0.2 * (0.5 + 0.5 * sin(m.time * 0.5 + e.seed)))
					e.vel = e.vel.lerp((Vector2(fx, fy) - e.pos).limit_length(sp), delta * 2.0)
					if e.ft <= 0.0 and has_ship and m.ship_alive() and e.t > 1.0:
						e.fst = "mira"
						e.ft = BEAM_WARN + BEAM_DUR
						var d: Vector2 = (ship - e.pos).normalized()
						e.face = signf(d.x) if absf(d.x) > 0.1 else float(e.get("face", 1.0))
						m.lasers.append({"from": e.pos, "dir": d, "t": 0.0, "warn": BEAM_WARN, "dur": BEAM_DUR, "hit_windows": true,
							"owner": e, "light": true, "len": BEAM_LEN})
						m._bus_play("feixe", e.pos, m.rng.randf_range(0.9, 1.1), -5.0)
				"mira":
					e.vel = e.vel.lerp(Vector2.ZERO, minf(1.0, delta * 6.0))
					if e.ft <= 0.0:
						e.fst = "voa"
						e.ft = m.rng.randf_range(2.6, 4.0)
		"alien_cortador":
			# chega perto, ergue as lâminas (aviso, tremendo) e salta cortando
			var st := str(e.get("cst", "anda"))
			e.ct = float(e.get("ct", m.rng.randf_range(1.5, 2.5))) - delta
			match st:
				"anda":
					var gx: Vector2 = ship + Vector2(sin(e.seed * 3.0) * 200.0, -120.0) if has_ship else area.get_center()
					e.vel = e.vel.lerp((gx - e.pos).limit_length(sp), delta * 2.0)
					if e.ct <= 0.0 and has_ship and e.t > 1.0:
						e.cst = "ergue"
						e.ct = CUT_WARN
						e.cto = ship
				"ergue":
					e.vel = Vector2(sin(m.time * 60.0) * 40.0, 0.0)
					if e.ct <= 0.0:
						e.cst = "salta"
						e.ct = 0.5
						var cto: Vector2 = e.get("cto", ship)
						e.rdir = (cto - e.pos).normalized()
						m._bus_play("corte", e.pos, m.rng.randf_range(0.9, 1.1), -4.0)
				"salta":
					e.vel = Vector2(e.rdir) * 640.0
					if e.ct <= 0.0:
						e.cst = "anda"
						e.ct = m.rng.randf_range(2.2, 3.2)
			if absf(e.vel.x) > 20.0 and str(e.get("cst", "")) != "ergue":
				e.face = signf(e.vel.x)
		"alien_guarda":
			# com o Cérebro vivo: roda em volta dele (escudo vivo); sem ele, patrulha
			var b: Dictionary = m.boss
			if not b.is_empty() and b.type == "cerebro" and m.enemies.has(b):
				var n := 0
				var me := 0
				for o in m.enemies:
					if o.type == "alien_guarda":
						if o == e:
							me = n
						n += 1
				var a2: float = m.time * 0.9 + TAU * me / maxf(1.0, n)
				var tg: Vector2 = Vector2(b.pos) + Vector2(cos(a2), sin(a2) * 0.75) * (float(b.r) + 60.0)
				e.vel = e.vel.lerp((tg - e.pos) * 4.0, minf(1.0, delta * 6.0)).limit_length(sp * 3.0)
			else:
				e.goal_t -= delta
				if e.goal_t <= 0.0:
					e.goal_t = m.rng.randf_range(1.5, 2.5)
					e.goal = Vector2(m.rng.randf_range(area.position.x + 60, area.end.x - 60), m.rng.randf_range(area.position.y + 40, area.position.y + area.size.y * 0.6))
				e.vel = e.vel.lerp((e.goal - e.pos).limit_length(sp), delta * 2.0)
			e.gt = float(e.get("gt", m.rng.randf_range(2.0, 3.5))) - delta
			if e.gt <= 0.0:   # cuspe de plasma no inseto
				e.gt = m.rng.randf_range(2.6, 3.8)
				if has_ship and m.ship_alive() and e.t > 1.0:
					m._shoot(e.pos, (ship - e.pos).normalized() * 220.0, PLASMA, 6.0)
		"ovo_alien":
			# ovo parado, pulsando; depois de um tempo nasce um guerreiro
			e.vel = Vector2.ZERO
			e.hatch = float(e.get("hatch", 6.0)) - delta
			if e.hatch < 1.0:
				e.flash = maxf(float(e.flash), 0.05 if fmod(m.time * 8.0, 1.0) < 0.5 else 0.0)
			if e.hatch <= 0.0:
				if m.enemies.size() < PedroMission.MAX_ENEMIES:
					m.spawn_enemy("alien_guerreiro", e.pos, 0.0).t = 0.35
				e.gone = true
		_:
			return false
	if e.type in ["alien_guerreiro", "besouro_gelo", "pulga_neve"]:
		GardenBugs3._keep_apart(m, e, delta)
	return true


## Bola que sobe em arco e cai em cima de `to` (tiro com gravidade).
const LOB_G := 520.0

static func lob(m, from: Vector2, to: Vector2, col: Color, r: float, spread := 0.0) -> void:
	var tgt := to + Vector2(m.rng.randf_range(-spread, spread), m.rng.randf_range(-spread * 0.3, spread * 0.3))
	var fly: float = m.rng.randf_range(1.15, 1.45)   # tempo no ar
	var vx: float = (tgt.x - from.x) / fly
	var vy: float = (tgt.y - from.y - 0.5 * LOB_G * fly * fly) / fly
	if m.shots.size() > 160:
		return
	m.shots.append({"pos": from, "vel": Vector2(vx, vy), "r": r, "life": fly + 1.5, "color": col, "g": LOB_G})


## Feixe de luz do farol.
const BEAM_WARN := 0.95
const BEAM_DUR := 0.5
const BEAM_LEN := 1100.0
## Cortador: tempo das lâminas erguidas antes do salto.
const CUT_WARN := 0.7


static func on_kill(m, e: Dictionary) -> void:
	match e.type:
		"besouro_polen":
			GardenBugs.add_slime(m, e.pos, "polen")
		"besouro_gelo":
			if str(m.cur.get("hazard", "")) == "gelo":
				add_ice(m, e.pos, 70.0, 22.0)


## Ordens do Cérebro (Toca do Cérebro): mexe em todos os bichos (não chefão).
static func order_tweak(m, e: Dictionary, delta: float, ship: Vector2) -> void:
	var order := str(m.hazard.get("order", ""))
	if order == "" or ship.x == INF or e.type in ["ovo_alien", "alien_guarda"] or e.t < 0.5:
		return
	var sp: float = float(m.types[e.type].speed) if m.types.has(e.type) else 120.0
	var ground: bool = e.has("r0")
	match order:
		"ataque":   # todos vêm para cima, mais rápido
			if ground:
				e.vel.x = lerpf(e.vel.x, signf(ship.x - e.pos.x) * maxf(sp, 90.0) * 1.7, minf(1.0, delta * 5.0))
			else:
				e.vel = e.vel.lerp((ship - e.pos).normalized() * maxf(sp, 100.0) * 1.6, minf(1.0, delta * 4.0))
		"cerco":   # cercam o inseto em roda e depois fecham a roda
			var k: float = float(m.hazard.get("ok", 0.0))   # 0..1 do tempo da ordem
			var rad := lerpf(230.0, 110.0, clampf((k - 0.4) / 0.6, 0.0, 1.0))
			var ang: float = float(e.seed) * 2.39996 + m.time * 0.5
			if ground:
				var gx: float = ship.x + cos(ang) * rad
				e.vel.x = lerpf(e.vel.x, clampf((gx - e.pos.x) * 3.0, -sp * 1.8, sp * 1.8), minf(1.0, delta * 5.0))
			else:
				var tg := ship + Vector2(cos(ang), sin(ang) * 0.8) * rad
				e.vel = e.vel.lerp(((tg - e.pos) * 3.0).limit_length(maxf(sp, 120.0) * 1.8), minf(1.0, delta * 5.0))


# ================================================================ chefões

static func update_boss(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2, _rate: float, to_ship: Vector2) -> bool:
	if not BOSSES.has(e.type):
		return false
	var p2: bool = e.phase == 2
	var hz: Dictionary = m.hazard
	match e.type:
		"grilo_toupeira":
			# cava (some debaixo do gelo, só a rachadura andando), treme o chão
			# embaixo do inseto e sai quebrando tudo; fica em cima um tempinho
			var st := str(e.get("gst", "chao"))
			e.gt = float(e.get("gt", 3.0)) - delta
			if absf(ship.x - e.pos.x) > e.r * 0.5 and st == "chao":
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			var floor_y := clampf(ship.y, area.position.y + area.size.y * 0.55, area.end.y - 50.0)
			match st:
				"chao":   # em cima: anda e pula, cospe pedrinhas de gelo
					e.fade = move_toward(float(e.get("fade", 1.0)), 1.0, delta * 4.0)
					e.hide = false
					e.goal = Vector2(area.get_center().x + sin(m.time * 0.6) * area.size.x * 0.35, area.position.y + area.size.y * 0.68 + sin(m.time * 2.4) * 30.0)
					e.max_speed = 180.0 if not p2 else 240.0
					e.accel = 2.0
					if e.cool <= 0.0:
						e.cool = 1.6 if not p2 else 1.1
						for k in 3:
							m._shoot(e.pos, to_ship.rotated((k - 1) * 0.22) * 230.0, ICE_SHARD, 6.0)
					if e.gt <= 0.0:
						e.gst = "cava"
						e.gt = 2.4 if not p2 else 1.8
						m._bus_play("explosao", e.pos, 0.5, -8.0)
				"cava":   # debaixo do gelo: não leva tiro, vai para baixo do inseto
					e.fade = move_toward(float(e.get("fade", 1.0)), 0.0, delta * 3.0)
					e.hide = float(e.fade) < 0.5
					e.goal = Vector2(ship.x, floor_y)
					e.max_speed = 330.0 if not p2 else 420.0
					e.accel = 3.0
					if e.gt <= 0.0:
						e.gst = "treme"
						e.gt = 0.75
						e.gto = Vector2(ship.x, floor_y)
				"treme":   # o chão treme e racha onde ele vai sair
					e.goal = e.pos
					e.max_speed = 40.0
					if e.gt <= 0.0:
						e.gst = "sai"
						e.gt = 0.45
						e.hide = false
						e.fade = 1.0
						var c: Vector2 = e.get("gto", e.pos)
						for s in m._all_ships(m.world.ship_state.get("pos", Vector2.INF) if m.world else Vector2.INF):
							if Vector2(s[1]).distance_to(c) < 90.0:
								m.damage_player(s[1])
						var n := 8 if not p2 else 12
						for k in n:   # estilhaços de gelo para todo lado
							m._shoot(c, Vector2.from_angle(TAU * k / n + m.rng.randf() * 0.2) * 250.0, ICE_SHARD, 6.0)
						add_ice(m, c, 110.0, 18.0)   # chão quebrado vira gelo novo
						m._bus_play("explosao", c, 0.75, -3.0)
				"sai":
					e.goal = e.pos + Vector2(0, -60)
					e.max_speed = 500.0
					if e.gt <= 0.0:
						e.gst = "chao"
						e.gt = m.rng.randf_range(3.0, 4.0) if not p2 else m.rng.randf_range(2.0, 3.0)
						if m.enemies.size() < PedroMission.MAX_ENEMIES:
							for k in (1 if not p2 else 2):
								m.spawn_enemy("pulga_neve", e.pos + Vector2(-40 + 80 * k, 20), 0.0).t = 0.3
		"besouro_joia":
			# aberto: voa e solta joias; fechado: carapaça de espelho (o tiro volta)
			var st := str(e.get("jst", "aberto"))
			e.jt = float(e.get("jt", 4.0)) - delta
			if absf(ship.x - e.pos.x) > e.r * 0.5:
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			e.goal = Vector2(area.get_center().x + sin(m.time * 0.55) * area.size.x * 0.36 + push_x(m) * 0.4,
				area.position.y + area.size.y * 0.32 + sin(m.time * 1.3) * area.size.y * 0.12)
			e.max_speed = 220.0 if not p2 else 280.0
			e.accel = 2.0
			if st == "aberto":
				e.mirror = false
				if e.cool <= 0.0:   # joias em leque, coloridas
					e.cool = 1.5 if not p2 else 1.0
					var cols := [Color(0.3, 1.0, 0.6), Color(0.4, 0.8, 1.0), Color(1.0, 0.5, 0.9)]
					for k in 5:
						m._shoot(e.pos, to_ship.rotated((k - 2) * 0.2) * 215.0, cols[k % 3], 6.0)
				if e.jt <= 0.0:
					e.jst = "fecha"
					e.jt = 3.0 if not p2 else 3.6
					m._bus_play("bip", e.pos, 0.7, -2.0)
			else:
				e.mirror = true   # _damage_enemy devolve o tiro (ver PedroMission)
				if e.cool2 <= 0.0 and p2:   # fechado, no fim, ainda chama vespinhas
					e.cool2 = 3.0
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						m.spawn_enemy("vespa_joia", e.pos + Vector2(0, 40), 0.0).t = 0.3
				if e.jt <= 0.0:
					e.jst = "aberto"
					e.jt = m.rng.randf_range(3.5, 4.5) if not p2 else m.rng.randf_range(2.8, 3.6)
			hz.mirror = 1.0 if e.get("mirror", false) else 0.0
		"alien_tanque":
			# no chão, devagar; bombardeio de plasma por cima, tiro grande direto
			# e chama guerreiros (e cápsulas, no fim)
			if absf(ship.x - e.pos.x) > e.r * 0.5:
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			e.goal = Vector2(area.get_center().x + sin(m.time * 0.35) * area.size.x * 0.36, area.position.y + area.size.y * 0.66 + sin(m.time * 0.9) * area.size.y * 0.08)
			e.max_speed = 120.0 if not p2 else 170.0
			e.accel = 1.6
			if e.cool <= 0.0:   # bombardeio: bolas para cima que caem em volta do inseto
				e.cool = 2.6 if not p2 else 1.8
				var n := 4 if not p2 else 6
				for k in n:
					lob(m, e.pos + Vector2(e.face * e.r * 0.6, -e.r * 0.7), ship, PLASMA, 10.0, 160.0)
				m._bus_play("plasma", e.pos, 0.7, -2.0)
			if e.cool2 <= 0.0:
				e.cool2 = 5.5 if not p2 else 4.0
				for k in 3:   # tiro grande direto
					m._shoot(e.pos + Vector2(e.face * e.r * 0.8, -e.r * 0.3), to_ship.rotated((k - 1) * 0.12) * 260.0, Color(0.85, 1.0, 0.5), 11.0)
				for k in (1 if not p2 else 2):
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						m.spawn_enemy("alien_guerreiro", e.pos + Vector2(-50 + 100 * k, 20), 0.0).t = 0.3
				if p2:
					drop_pod(m, area, ship)
		"cortador_rei":
			# anda lá em cima; ergue as lâminas (aviso), salta cortando e, parado,
			# solta cortes em meia-lua
			var st := str(e.get("kst", "anda"))
			e.kt = float(e.get("kt", 3.0)) - delta
			if absf(ship.x - e.pos.x) > e.r * 0.5 and st != "salta":
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			match st:
				"anda":
					e.goal = Vector2(area.get_center().x + sin(m.time * 0.5) * area.size.x * 0.36, area.position.y + area.size.y * 0.3 + sin(m.time * 1.1) * 40.0)
					e.max_speed = 200.0
					e.accel = 2.0
					if e.kt <= 0.0:
						e.kst = "ergue"
						e.kt = 0.8 if not p2 else 0.65
						e.kto = ship
				"ergue":
					e.goal = e.pos + Vector2(sin(m.time * 60.0) * 5.0, 0)
					e.max_speed = 50.0
					if e.kt <= 0.0:
						e.kst = "salta"
						e.kt = 0.5
						var kto: Vector2 = e.get("kto", ship)
						e.kgo = e.pos + (kto - e.pos).normalized() * minf(800.0, e.pos.distance_to(kto) + 140.0)
						m._bus_play("corte", e.pos, 0.7, -1.0)
				"salta":
					e.goal = e.get("kgo", e.pos)
					e.max_speed = 950.0
					e.accel = 9.0
					if e.kt <= 0.0:
						e.kst = "corta"
						e.kt = 1.8 if not p2 else 1.3
						e.accel = 2.0
				"corta":   # parado: cortes em leque (o melhor momento para acertar)
					e.goal = e.pos
					e.max_speed = 40.0
					if e.cool <= 0.0:
						e.cool = 0.7
						for k in 5:
							m._shoot(e.pos, to_ship.rotated((k - 2) * 0.26) * 240.0, Color(1.0, 0.75, 0.9), 9.0)
					if e.kt <= 0.0:
						e.kst = "anda"
						e.kt = m.rng.randf_range(2.6, 3.4) if not p2 else m.rng.randf_range(1.8, 2.4)
						if p2 and m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("alien_cortador", e.pos + Vector2(0, 50), 0.0).t = 0.3
		"cerebro":
			# o estrategista: fica lá em cima, protegido por guardas; manda ondas
			# da mente em anel e, de tempos em tempos, suga o inseto com a tromba
			if absf(ship.x - e.pos.x) > e.r * 0.5:
				e.face = -1.0 if ship.x < e.pos.x else 1.0
			e.goal = Vector2(area.get_center().x + sin(m.time * 0.3) * area.size.x * 0.3, area.position.y + area.size.y * 0.3 + sin(m.time * 0.8) * 30.0)
			e.max_speed = 120.0
			e.accel = 1.5
			var guards := 0
			for o in m.enemies:
				if o.type == "alien_guarda":
					guards += 1
			e.armor = guards > 0
			hz.armor = 1.0 if e.armor else 0.0
			e.ct = float(e.get("ct", 2.0)) - delta
			if e.ct <= 0.0 and guards == 0:   # chama guardas de novo
				e.ct = 9.0 if not p2 else 7.0
				for k in (3 if not p2 else 4):
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						m.spawn_enemy("alien_guarda", e.pos + Vector2.from_angle(TAU * k / 4.0) * 90.0, 0.0).t = 0.3
				m.popup(e.pos + Vector2(0, -e.r - 20.0), "GUARDAS!", Color(0.9, 0.7, 1.0), 26)
			elif guards > 0:
				e.ct = maxf(float(e.ct), 4.0)
			if e.cool <= 0.0:   # onda da mente: anel de bolinhas
				e.cool = 2.6 if not p2 else 1.9
				var n := 14 if not p2 else 18
				var off: float = m.rng.randf() * TAU
				for k in n:
					m._shoot(e.pos, Vector2.from_angle(off + TAU * k / n) * 170.0, Color(1.0, 0.55, 0.85), 6.0)
				m._bus_play("ordem", e.pos, 1.4, -6.0)
			# tromba: aviso (brilha) e depois suga quem estiver perto
			var sst := str(e.get("sst", ""))
			e.st2 = float(e.get("st2", 5.0)) - delta
			match sst:
				"":
					hz.suck = 0.0
					if e.st2 <= 0.0:
						e.sst = "aviso"
						e.st2 = 1.0
						m.popup(e.pos + Vector2(0, e.r + 30.0), "CUIDADO COM A TROMBA!", Color(1.0, 0.6, 0.8), 22)
				"aviso":
					hz.suck = 0.5
					if e.st2 <= 0.0:
						e.sst = "suga"
						e.st2 = 2.4 if not p2 else 3.0
						m._bus_play("suga", e.pos, 1.0, -2.0)
				"suga":
					hz.suck = 1.0
					if e.st2 <= 0.0:
						e.sst = ""
						e.st2 = m.rng.randf_range(5.0, 7.0) if not p2 else m.rng.randf_range(4.0, 5.5)
			hz.bx = e.pos.x
			hz.by = e.pos.y
		_:
			return false
	return true


# ================================================================ perigos

const TIPS := {"gelo": "No gelo você escorrega!", "balanco": "O vento balança a flor: segure firme!",
	"meteoro": "Cápsulas caindo: saia do círculo vermelho!", "feixe": "Farol mirando: saia da linha amarela!",
	"ordens": "O Cérebro dá ordens aos bichos!"}

static func update_level(m, delta: float, area: Rect2) -> bool:
	var hz: Dictionary = m.hazard
	var hk := str(m.cur.get("hazard", ""))
	if TIPS.has(hk) and not hz.has("tip"):   # dica no começo da fase (uma vez)
		hz.tip_t = float(hz.get("tip_t", 1.5)) - delta
		if hz.tip_t <= 0.0:
			hz.tip = true
			m.popup(area.get_center() + Vector2(0, -area.size.y * 0.18), TIPS[hk], Color(1.0, 0.95, 0.6), 28)
	match hk:
		"gelo":
			_ice(m, delta, area)
		"balanco":
			_sway(m, delta, area)
		"meteoro":
			_pods(m, delta, area)
		"feixe":
			pass   # o perigo são os faróis (ver update)
		"ordens":
			_orders(m, delta, area)
		_:
			return false
	if hz.has("pods") and str(m.cur.get("hazard", "")) != "meteoro":
		_pods_tick(m, delta, area)   # cápsula chamada pelo Besouro-Canhão
	return true


## Gelo no chão: placas de gelo presas no chão (andam com o cenário). Em cima
## delas o inseto escorrega (ver PedroWorld: inércia).
const ICE_R := 95.0
const ICE_N := 5

static func add_ice(m, pos: Vector2, r := ICE_R, life := 40.0) -> void:
	var ice: Array = m.hazard.get("ice", [])
	if ice.size() >= 9:
		ice.pop_front()
	var q := {"pos": pos, "t": 0.0, "life": life, "r": r, "seed": m.rng.randf() * 10.0}
	var bg = m._bg()
	if bg and bg.ground_active():
		q.g = bg.screen_to_ground(pos, pos)
	ice.append(q)
	m.hazard.ice = ice


static func _ice(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	var ice: Array = hz.get("ice", [])
	var bg = m._bg()
	var view := area.grow(250.0)
	var seen := 0
	for q in ice:
		q.t += delta
		if bg and q.has("g"):
			q.pos = bg.ground_to_screen(q.g)
		if view.has_point(q.pos) and q.t < q.life:
			seen += 1
	hz.ice = ice.filter(func(q): return q.t < q.life + 1.0)
	hz.it = float(hz.get("it", 0.0)) - delta
	if seen < ICE_N and hz.it <= 0.0:   # sempre umas placas à vista
		hz.it = 1.5 if seen < 2 else 4.0
		var p := Vector2(m.rng.randf_range(area.position.x + 90.0, area.end.x - 90.0), m.rng.randf_range(area.position.y + area.size.y * 0.58, area.end.y - 45.0))
		add_ice(m, p, m.rng.randf_range(80.0, 115.0), m.rng.randf_range(30.0, 45.0))


static func on_ice(m, pos: Vector2) -> bool:
	for q in m.hazard.get("ice", []):
		var d: Vector2 = pos - Vector2(q.pos)
		if float(q.t) > 0.4 and float(q.t) < float(q.life) and Vector2(d.x, d.y * 2.2).length() < float(q.r):
			return true
	return false


## Ventania na Flor Gigante: o vento balança a flor; aviso (pólen voando na
## beirada) e depois o balanço empurra o inseto (e os bichos leves) de lado.
const SWAY_T := 2.8

static func _sway(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.t = float(hz.get("t", 5.0)) - delta
	match str(hz.get("st", "")):
		"":
			if hz.t <= 0.0:
				hz.st = "aviso"
				hz.t = 1.1
				hz.dir = 1.0 if m.rng.randf() < 0.5 else -1.0
				m._bus_play("voar", area.get_center(), 0.35, -6.0)
		"aviso":
			if hz.t <= 0.0:
				hz.st = "balanco"
				hz.t = SWAY_T
		"balanco":
			if hz.t <= 0.0:
				hz.st = ""
				hz.t = m.rng.randf_range(5.5, 8.0) if m.state == "wave" else m.rng.randf_range(4.5, 6.5)


## Força do balanço agora (-1..1, para o lado do vento).
static func sway_k(m) -> float:
	var hz: Dictionary = m.hazard
	if str(m.cur.get("hazard", "")) != "balanco" or str(hz.get("st", "")) != "balanco":
		return 0.0
	var k := clampf(1.0 - float(hz.get("t", 0.0)) / SWAY_T, 0.0, 1.0)
	return sin(k * PI) * float(hz.get("dir", 1.0))


static func push_x(m) -> float:
	return sway_k(m) * 220.0


## Empurrões no MEU inseto (cada aparelho empurra o seu): balanço da flor e a
## tromba do Cérebro sugando.
static func push(m, pos: Vector2, _area: Rect2) -> Vector2:
	var out := Vector2(sway_k(m) * 250.0, 0.0)
	var hz: Dictionary = m.hazard
	if float(hz.get("suck", 0.0)) >= 1.0:
		var b := Vector2(float(hz.get("bx", pos.x)), float(hz.get("by", pos.y)))
		var d := b - pos
		var dl := d.length()
		if dl > 40.0 and dl < SUCK_R:
			out += d / dl * lerpf(330.0, 120.0, dl / SUCK_R)
	return out


const SUCK_R := 420.0


## Invasão: cápsulas alienígenas caem do céu. Um círculo no chão avisa onde;
## quem estiver embaixo leva, e saem bichos de dentro.
const POD_R := 85.0
const POD_FALL := 1.5

static func drop_pod(m, area: Rect2, ship: Vector2) -> void:
	var pods: Array = m.hazard.get("pods", [])
	if pods.size() >= 3:
		return
	var near: bool = ship.x != INF and m.rng.randf() < 0.6
	var x := clampf((ship.x if near else m.rng.randf_range(area.position.x, area.end.x)) + m.rng.randf_range(-90.0, 90.0), area.position.x + 70.0, area.end.x - 70.0)
	var y := clampf((ship.y if near else area.end.y - 80.0) + m.rng.randf_range(-40.0, 40.0), area.position.y + area.size.y * 0.58, area.end.y - 50.0)
	pods.append({"x": x, "y": y, "t": 0.0, "st": "cai", "side": 1.0 if m.rng.randf() < 0.5 else -1.0})
	m.hazard.pods = pods
	m._bus_play("meteoro", Vector2(x, area.position.y), 1.0, -4.0)


static func _pods(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.pt = float(hz.get("pt", 4.0)) - delta
	if hz.pt <= 0.0:
		hz.pt = m.rng.randf_range(6.0, 9.0) if m.state == "wave" else m.rng.randf_range(7.0, 10.0)
		drop_pod(m, area, m.world.ship_state.get("pos", Vector2.INF) if m.world else Vector2.INF)
	_pods_tick(m, delta, area)


static func _pods_tick(m, delta: float, _area: Rect2) -> void:
	var pods: Array = m.hazard.get("pods", [])
	for p in pods:
		p.t += delta
		if p.st == "cai" and p.t >= POD_FALL:
			p.st = "aberta"
			p.t = 0.0
			var c := Vector2(float(p.x), float(p.y))
			for s in m._all_ships(m.world.ship_state.get("pos", Vector2.INF) if m.world else Vector2.INF):
				if Vector2(s[1]).distance_to(c) < POD_R:
					m.damage_player(s[1])
			m._bus_play("explosao", c, 0.6, -2.0)
			var kinds := ["alien_guerreiro", "alien_guerreiro", "alien_plasma"]
			for k in 2:
				if m.enemies.size() < PedroMission.MAX_ENEMIES:
					var e: Dictionary = m.spawn_enemy(kinds[m.rng.randi() % kinds.size()], c + Vector2(-26 + 52 * k, 6), 0.0)
					e.t = 0.4
					if e.has("gpos"):
						e.pos = c + Vector2(-26 + 52 * k, 6)
						e.gpos = e.pos
	m.hazard.pods = pods.filter(func(p): return not (p.st == "aberta" and p.t > 3.0))


## Onde a cápsula está agora (caindo inclinada do céu).
static func pod_pos(p: Dictionary, area: Rect2) -> Vector2:
	var land := Vector2(float(p.x), float(p.y))
	if p.st != "cai":
		return land
	var k := clampf(float(p.t) / POD_FALL, 0.0, 1.0)
	var start := land + Vector2(float(p.side) * 420.0, area.position.y - 120.0 - land.y)
	return start.lerp(land, k * k)


## Toca do Cérebro: de tempos em tempos o Cérebro dá uma ordem a todos os
## bichos ("ATAQUE!": vêm para cima; "CERCO!": cercam o inseto e fecham a roda).
const ORDER_T := 4.0

static func _orders(m, delta: float, area: Rect2) -> void:
	var hz: Dictionary = m.hazard
	hz.ot = float(hz.get("ot", 6.0)) - delta
	if str(hz.get("order", "")) != "":
		hz.ok = clampf(1.0 - float(hz.ot) / ORDER_T, 0.0, 1.0)
		if hz.ot <= 0.0:
			hz.order = ""
			hz.ot = m.rng.randf_range(7.0, 10.0) if m.state == "wave" else m.rng.randf_range(6.0, 8.0)
		return
	if hz.ot <= 0.0 and m.enemies.size() >= 2:
		hz.order = "ataque" if m.rng.randf() < 0.5 else "cerco"
		hz.ot = ORDER_T
		hz.ok = 0.0
		if hz.order == "ataque":
			m._banner("ATAQUE!", "O Cérebro mandou todos virem para cima!", 1.6)
		else:
			m._banner("CERCO!", "Eles vão te cercar: saia da roda!", 1.6)
		m._bus_play("ordem", area.get_center(), 1.0, -2.0)


## Escuridão (planeta e toca são escuros, com bichos que brilham).
static func darkness(m) -> float:
	match str(m.cur.get("hazard", "")):
		"feixe":
			return 0.38
		"ordens":
			return 0.5
	return -1.0


# ================================================================ desenho dos perigos

static func draw_level(m, ci: CanvasItem, origin: Vector2) -> void:
	var hz: Dictionary = m.hazard
	var area: Rect2 = m.world.play_area() if m.world else Rect2()
	for q in hz.get("ice", []):   # placas de gelo (imagem pronta, achatada no chão)
		var a: float = clampf(float(q.t) / 0.4, 0.0, 1.0) * clampf((float(q.life) + 1.0 - float(q.t)) / 1.0, 0.0, 1.0)
		var sz := Vector2(float(q.r) * 2.2, float(q.r) * 1.0)
		ci.draw_texture_rect(GardenFX.tex("gelo"), Rect2(Vector2(q.pos) - origin - sz / 2.0, sz), false, Color(1, 1, 1, 0.9 * a))
	match str(m.cur.get("hazard", "")):
		"balanco":
			var st := str(hz.get("st", ""))
			if st == "aviso":   # pólen começando a voar na beirada do vento
				var ex := area.position.x if float(hz.dir) > 0.0 else area.end.x
				for q in 8:
					var y := area.position.y + area.size.y * (0.1 + q * 0.11)
					var off := fmod(m.time * 140.0 + q * 31.0, 70.0) * float(hz.dir)
					PedroDraw.dot(ci, Vector2(ex + off, y) - origin, 3.0, Color(1.0, 0.9, 0.4, 0.8 * (1.1 - float(hz.t))))
			elif st == "balanco":   # riscos de vento e pólen atravessando
				var k: float = absf(sway_k(m))
				for q in 30:
					var fx := fmod(q * 0.6180339 + m.time * 0.9 * float(hz.dir), 1.0)
					var fy := fmod(q * 0.7548777, 1.0)
					var p := Vector2(area.position.x + fposmod(fx, 1.0) * area.size.x, area.position.y + fy * area.size.y) - origin
					ci.draw_line(p, p - Vector2(float(hz.dir) * 34.0 * k, 0), Color(1, 1, 1, 0.35 * k), 2.0)
					PedroDraw.dot(ci, p, 2.5, Color(1.0, 0.88, 0.35, 0.8 * k))
		"ordens":
			var o := str(hz.get("order", ""))
			if o != "":   # anel da ordem saindo lá de cima (onde mora o Cérebro)
				var c := Vector2(area.get_center().x, area.position.y + 10.0) - origin
				var col := Color(1.0, 0.35, 0.35) if o == "ataque" else Color(0.85, 0.5, 1.0)
				for q in 3:
					var rr := fmod(m.time * 260.0 + q * 120.0, 360.0)
					ci.draw_arc(c, 20.0 + rr, 0.0, PI, 32, Color(col, 0.45 * (1.0 - rr / 360.0)), 4.0)
	for p in hz.get("pods", []):   # cápsulas
		var land := Vector2(float(p.x), float(p.y)) - origin
		if p.st == "cai":
			var k := clampf(float(p.t) / POD_FALL, 0.0, 1.0)
			ci.draw_set_transform(land, 0.0, Vector2(1.0, 0.45))   # alvo no chão
			ci.draw_circle(Vector2.ZERO, POD_R * (0.3 + 0.7 * k), Color(0.0, 0.0, 0.0, 0.15 + 0.25 * k))
			ci.draw_arc(Vector2.ZERO, POD_R, 0.0, TAU, 32, Color(1.0, 0.35, 0.2, 0.3 + 0.4 * absf(sin(m.time * 14.0))), 3.0)
			ci.draw_set_transform(Vector2.ZERO)
			var pp := pod_pos(p, area) - origin
			var dirv := (land - pp).normalized() if land.distance_to(pp) > 1.0 else Vector2.DOWN
			for q in 6:   # rastro de fogo
				PedroDraw.dot(ci, pp - dirv * (14.0 + q * 16.0), 12.0 - q * 1.6, Color(1.0, 0.55 - q * 0.06, 0.15, 0.7 - q * 0.1))
			var psz := Vector2(56, 56)
			ci.draw_set_transform(pp, dirv.angle() - PI / 2.0, Vector2.ONE)
			ci.draw_texture_rect(GardenFX.tex("capsula"), Rect2(-psz / 2.0, psz), false)
			ci.draw_set_transform(Vector2.ZERO)
		else:   # aberta no chão, fumegando
			var a := clampf(1.0 - (float(p.t) - 2.0), 0.0, 1.0)
			var psz := Vector2(60, 46)
			ci.draw_texture_rect(GardenFX.tex("capsula_aberta"), Rect2(land - Vector2(psz.x / 2.0, psz.y * 0.8), psz), false, Color(1, 1, 1, a))
			for q in 3:
				PedroDraw.dot(ci, land + Vector2((q - 1) * 12.0, -30.0 - fmod(m.time * 40.0 + q * 17.0, 50.0)), 6.0, Color(0.6, 0.6, 0.6, 0.35 * a))
	# chefões: o que a imagem pronta não mostra
	for e in m.enemies:
		match str(e.type):
			"grilo_toupeira":
				var st := str(e.get("gst", ""))
				if st in ["cava", "treme"]:   # rachadura andando no gelo
					var c: Vector2 = e.pos - origin + Vector2(0, e.r * 0.3)
					var sh := 5.0 if st == "treme" else 0.0
					for q in 5:
						var a2: float = q * 1.25 + m.time * 2.0
						var p0 := c + Vector2(sin(m.time * 50.0) * sh, 0)
						ci.draw_polyline(PackedVector2Array([p0, p0 + Vector2.from_angle(a2) * 22.0 * Vector2(1, 0.45), p0 + Vector2.from_angle(a2 + 0.4) * 46.0 * Vector2(1, 0.45)]), Color(0.85, 0.95, 1.0, 0.8), 2.5)
					if st == "treme":
						ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.45))
						ci.draw_arc(Vector2.ZERO, 90.0, 0.0, TAU, 32, Color(1.0, 0.4, 0.3, 0.4 + 0.4 * absf(sin(m.time * 16.0))), 3.0)
						ci.draw_set_transform(Vector2.ZERO)
			"besouro_joia":
				if float(hz.get("mirror", 0.0)) > 0.5:   # carapaça de espelho: brilho girando
					var c2: Vector2 = e.pos - origin
					var disc := GardenFX.tex("flare_disc")
					ci.draw_arc(c2, e.r * 1.15, 0.0, TAU, 40, Color(0.8, 1.0, 1.0, 0.5 + 0.3 * sin(m.time * 8.0)), 4.0)
					for q in 3:
						var gp: Vector2 = c2 + Vector2.from_angle(m.time * 2.5 + q * TAU / 3.0) * e.r * 0.7
						ci.draw_texture_rect(disc, Rect2(gp - Vector2(14, 14), Vector2(28, 28)), false, Color(1, 1, 1, 0.8))
			"cerebro":
				var c3: Vector2 = e.pos - origin
				if float(hz.get("armor", 0.0)) > 0.5:   # escudo da mente enquanto houver guardas
					ci.draw_arc(c3, e.r * 1.25, 0.0, TAU, 48, Color(0.85, 0.55, 1.0, 0.35 + 0.2 * sin(m.time * 5.0)), 6.0)
				var suck := float(hz.get("suck", 0.0))
				if suck > 0.0 and m.world:   # tromba: aviso piscando / sugando (riscos indo para a boca)
					var mouth := c3 + Vector2(0, e.r * 0.9)
					if suck < 1.0:
						ci.draw_arc(mouth, 26.0 + 6.0 * sin(m.time * 20.0), 0.0, TAU, 24, Color(1.0, 0.4, 0.7, 0.8), 3.0)
					else:
						ci.draw_arc(c3, SUCK_R, 0.0, TAU, 64, Color(1.0, 0.5, 0.8, 0.18), 3.0)
						for q in 14:
							var ang: float = TAU * q / 14.0 + m.time * 0.7
							var rr := fmod(SUCK_R - m.time * 300.0 - q * 37.0, SUCK_R)
							rr = fposmod(rr, SUCK_R)
							var p2 := mouth + Vector2.from_angle(ang) * rr
							ci.draw_line(p2, p2 + (mouth - p2).normalized() * 18.0, Color(1.0, 0.7, 0.9, 0.55 * (rr / SUCK_R)), 2.5)


# ================================================================ jogo em grupo

static func pack(m) -> PackedFloat32Array:
	var hz: Dictionary = m.hazard
	var out := PackedFloat32Array()
	var stn := {"": 0.0, "aviso": 1.0, "balanco": 2.0}
	var orn := {"": 0.0, "ataque": 1.0, "cerco": 2.0}
	out.append_array([float(stn.get(str(hz.get("st", "")), 0.0)), float(hz.get("t", 0.0)), float(hz.get("dir", 1.0)),
		float(orn.get(str(hz.get("order", "")), 0.0)), float(hz.get("ok", 0.0)), float(hz.get("mirror", 0.0)), float(hz.get("armor", 0.0)),
		float(hz.get("suck", 0.0)), float(hz.get("bx", 0.0)), float(hz.get("by", 0.0))])
	var ice: Array = hz.get("ice", [])
	out.append(float(ice.size()))
	for q in ice:
		out.append_array([q.pos.x, q.pos.y, float(q.t), float(q.life), float(q.r)])
	var pods: Array = hz.get("pods", [])
	out.append(float(pods.size()))
	for p in pods:
		out.append_array([float(p.x), float(p.y), float(p.t), 0.0 if p.st == "cai" else 1.0, float(p.side)])
	return out


static func unpack(m, d: PackedFloat32Array, to_guest: Callable) -> void:
	if d.size() < 12:
		return
	var hz: Dictionary = m.hazard
	hz.st = ["", "aviso", "balanco"][clampi(int(d[0]), 0, 2)]
	hz.t = d[1]
	hz.dir = d[2]
	hz.order = ["", "ataque", "cerco"][clampi(int(d[3]), 0, 2)]
	hz.ok = d[4]
	hz.mirror = d[5]
	hz.armor = d[6]
	hz.suck = d[7]
	var bp: Vector2 = to_guest.call(Vector2(d[8], d[9]))
	hz.bx = bp.x
	hz.by = bp.y
	var i := 10
	var ni := int(d[i])
	i += 1
	var ice: Array = []
	for k in ni:
		if i + 4 >= d.size():
			break
		ice.append({"pos": to_guest.call(Vector2(d[i], d[i + 1])), "t": d[i + 2], "life": d[i + 3], "r": d[i + 4]})
		i += 5
	hz.ice = ice
	if i >= d.size():
		return
	var np := int(d[i])
	i += 1
	var pods: Array = []
	for k in np:
		if i + 4 >= d.size():
			break
		var lp: Vector2 = to_guest.call(Vector2(d[i], d[i + 1]))
		pods.append({"x": lp.x, "y": lp.y, "t": d[i + 2], "st": "cai" if d[i + 3] < 0.5 else "aberta", "side": d[i + 4]})
		i += 5
	hz.pods = pods


# ================================================================ desenhos dos bichos (viram imagem pronta)

static func draw(m, ci: CanvasItem, e: Dictionary, c: Vector2, hit: float) -> bool:
	var r: float = e.r
	var t: float = m.time
	var base := str(e.type).get_slice("_costas", 0).get_slice("_frente", 0)
	match base:
		"pulga_neve": _snow_flea(ci, c, r, t, hit)
		"mariposa_inverno": _winter_moth(ci, c, r, t, hit)
		"besouro_gelo": _ice_beetle(ci, c, r, t, hit)
		"grilo_toupeira": _mole_cricket(ci, c, r, t, hit)
		"tripes": _thrips(ci, c, r, t, hit)
		"vespa_joia": _jewel_wasp(ci, c, r, t, hit)
		"besouro_polen": _pollen_beetle(ci, c, r, t, hit)
		"besouro_joia": _jewel_beetle(ci, c, r, t, hit)
		"alien_guerreiro": _warrior(ci, c, r, t, hit, false)
		"alien_tanque": _cannon_bug(ci, c, r, t, hit)
		"alien_plasma": _plasma_bug(ci, c, r, t, hit)
		"alien_voador": _alien_flyer(ci, c, r, t, hit)
		"alien_farol": _beacon_bug(ci, c, r, t, hit)
		"alien_cortador": _cutter(ci, c, r, t, hit, false)
		"cortador_rei": _cutter(ci, c, r, t, hit, true)
		"alien_guarda": _warrior(ci, c, r, t, hit, true)
		"ovo_alien": _alien_egg(ci, c, r, t, hit)
		"cerebro": _brain(ci, c, r, t, hit)
		_:
			return false
	return true


static func _c(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r, col)


static func _oval(ci: CanvasItem, c: Vector2, r: float, sx: float, sy: float, rot: float, col: Color) -> void:
	GardenBugs3._oval(ci, c, r, sx, sy, rot, col)


## Perna articulada de inseto: quadril -> joelho -> pé.
static func _leg(ci: CanvasItem, hip: Vector2, knee: Vector2, foot: Vector2, col: Color, w: float) -> void:
	ci.draw_polyline(PackedVector2Array([hip, knee, foot]), col, w)


static func _eye(ci: CanvasItem, p: Vector2, r: float, iris: Color) -> void:
	_c(ci, p, r, iris)
	_c(ci, p + Vector2(-r * 0.3, -r * 0.3), r * 0.35, Color(1, 1, 1, 0.85))


## Pulga-da-neve: pulguinha azul-acinzentada, corpo de gota, pernas de trás de
## pular dobradas, anteninhas.
static func _snow_flea(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.5, 0.6, 0.85).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.5)
	var hop := absf(sin(t * 8.0)) * r * 0.12
	var cc := c + Vector2(0, -hop)
	for k in 2:   # pernas de pular (grandes, dobradas)
		var hip := cc + Vector2(-r * 0.15 - k * r * 0.1, r * 0.1)
		_leg(ci, hip, hip + Vector2(-r * 0.45, -r * 0.35), hip + Vector2(-r * 0.2, r * 0.6 + hop), dark.lightened(0.1 * k), maxf(2.0, r * 0.13))
	_leg(ci, cc + Vector2(r * 0.25, r * 0.2), cc + Vector2(r * 0.45, r * 0.35), cc + Vector2(r * 0.4, r * 0.6 + hop), dark, maxf(1.6, r * 0.1))
	_oval(ci, cc, r * 0.6, 1.2, 0.85, -0.25, body)
	_oval(ci, cc + Vector2(-r * 0.1, -r * 0.2), r * 0.3, 1.3, 0.55, -0.25, body.lightened(0.35))
	var hc := cc + Vector2(r * 0.55, -r * 0.2)
	_c(ci, hc, r * 0.28, body.darkened(0.1))
	_eye(ci, hc + Vector2(r * 0.1, -r * 0.05), r * 0.1, Color(0.05, 0.05, 0.15))
	for k in 2:
		ci.draw_polyline(PackedVector2Array([hc + Vector2(r * 0.1, -r * 0.2), hc + Vector2(r * (0.35 + k * 0.1), -r * 0.6), hc + Vector2(r * (0.6 + k * 0.1), -r * 0.7)]), dark, maxf(1.2, r * 0.07))
	for q in 3:   # cristaizinhos de gelo nas costas
		PedroDraw.dot(ci, cc + Vector2(-r * 0.35 + q * r * 0.25, -r * 0.45), r * 0.06, Color(0.9, 0.97, 1.0))


## Mariposa-de-inverno: branquinha e peluda, asas largas batendo devagar com
## desenho de flocos.
static func _winter_moth(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var wing := Color(0.9, 0.93, 1.0).lerp(Color.WHITE, hit)
	var body := Color(0.75, 0.78, 0.88).lerp(Color.WHITE, hit)
	var flap := sin(t * 16.0)
	for far in [true, false]:
		var a := -1.6 + flap * 0.55 + (0.15 if far else 0.0)
		var wc := c + Vector2(-r * 0.05, -r * 0.1) + Vector2.from_angle(a) * r * 0.55
		_oval(ci, wc, r * 0.62, 1.0, 0.65, a, Color(wing.darkened(0.15) if far else wing, 0.95))
		_c(ci, wc + Vector2.from_angle(a) * r * 0.15, r * 0.12, Color(0.6, 0.75, 1.0, 0.8))   # pinta azul
		for q in 3:
			PedroDraw.dot(ci, wc + Vector2.from_angle(a + 0.8 + q * 0.5) * r * 0.35, r * 0.05, Color(0.65, 0.8, 1.0))
	_oval(ci, c + Vector2(-r * 0.1, 0), r * 0.45, 1.5, 0.55, 0.0, body)
	for q in 4:   # pelinhos
		PedroDraw.dot(ci, c + Vector2(-r * 0.55 + q * r * 0.25, r * 0.15), r * 0.08, body.lightened(0.3))
	var hc := c + Vector2(r * 0.55, -r * 0.05)
	_c(ci, hc, r * 0.22, body.lightened(0.2))
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.02), r * 0.09, Color(0.1, 0.1, 0.25))
	for k in 2:   # antenas de pena
		var tip := hc + Vector2(r * (0.4 + k * 0.15), -r * (0.6 - k * 0.1))
		ci.draw_line(hc + Vector2(0, -r * 0.15), tip, body.darkened(0.3), maxf(1.2, r * 0.06))
		for q in 3:
			var p := hc.lerp(tip, 0.4 + q * 0.2)
			ci.draw_line(p, p + Vector2(-r * 0.08, -r * 0.08), body.darkened(0.2), 1.0)


## Besouro-de-gelo: carapaça redonda de gelo azul transparente, com
## rachaduras brancas e pontas de cristal; patinhas escuras.
static func _ice_beetle(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var shell := Color(0.55, 0.78, 0.98).lerp(Color.WHITE, hit)
	var dark := Color(0.15, 0.2, 0.35)
	for side in [1, 0]:
		var col := dark.darkened(0.3) if side == 1 else dark
		for k in 3:
			var hip := c + Vector2((k - 1) * r * 0.4 - (r * 0.08 if side == 1 else 0.0), r * 0.25)
			var sw := sin(t * 8.0 + k * 2.1 + side * PI) * r * 0.1
			_leg(ci, hip, hip + Vector2((k - 1) * r * 0.25 + sw, r * 0.2), hip + Vector2((k - 1) * r * 0.4 + sw, r * 0.5), col, maxf(2.0, r * 0.1))
	_oval(ci, c + Vector2(-r * 0.05, -r * 0.05), r * 0.72, 1.3, 0.8, 0.0, shell)
	_oval(ci, c + Vector2(-r * 0.2, -r * 0.28), r * 0.4, 1.4, 0.4, 0.0, shell.lightened(0.35))
	ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.2), c + Vector2(-r * 0.3, -r * 0.05), c + Vector2(-r * 0.1, -r * 0.35), c + Vector2(r * 0.2, -r * 0.1)]), Color(1, 1, 1, 0.8), maxf(1.2, r * 0.05))
	for q in 3:   # pontas de cristal nas costas
		var b := c + Vector2(-r * 0.45 + q * r * 0.35, -r * 0.55)
		ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-r * 0.1, 0), b + Vector2(0, -r * 0.35), b + Vector2(r * 0.1, 0)]), Color(0.85, 0.95, 1.0))
	var hc := c + Vector2(r * 0.78, r * 0.05)
	_c(ci, hc, r * 0.26, dark.lightened(0.15))
	_eye(ci, hc + Vector2(r * 0.1, -r * 0.06), r * 0.08, Color(0.5, 0.9, 1.0))
	for k in 2:
		ci.draw_line(hc + Vector2(r * 0.1, -r * 0.15), hc + Vector2(r * (0.45 + k * 0.1), -r * (0.45 - k * 0.15)), dark, maxf(1.2, r * 0.06))


## Grilo-Toupeira Gigante (chefão), de frente para a direita: corpo marrom
## aveludado, patas da frente enormes de cavar (pás com dentes), olhinhos
## pequenos, antenas curtas; neve grudada nas costas.
static func _mole_cricket(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.52, 0.38, 0.26).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.45)
	for k in 2:   # pernas de trás
		var hip := c + Vector2(-r * 0.35 - k * r * 0.25, r * 0.25)
		var sw := sin(t * 8.0 + k * PI) * r * 0.08
		_leg(ci, hip, hip + Vector2(-r * 0.4 + sw, -r * 0.1), hip + Vector2(-r * 0.3 + sw, r * 0.5), dark, r * 0.1)
	_oval(ci, c + Vector2(-r * 0.4, r * 0.05), r * 0.55, 1.5, 0.75, 0.05, body)   # abdômen
	for q in 4:
		ci.draw_arc(c + Vector2(-r * 0.4, r * 0.05), r * (0.25 + q * 0.12), PI * 0.6, PI * 1.4, 12, body.darkened(0.2), maxf(1.5, r * 0.04))
	_oval(ci, c + Vector2(r * 0.15, -r * 0.05), r * 0.45, 1.15, 0.95, 0.0, body.lightened(0.08))   # tórax (escudo)
	_oval(ci, c + Vector2(r * 0.05, -r * 0.25), r * 0.25, 1.4, 0.5, 0.0, body.lightened(0.25))
	for q in 5:   # neve nas costas
		PedroDraw.dot(ci, c + Vector2(-r * 0.75 + q * r * 0.25, -r * 0.35 - absf(sin(q * 1.7)) * r * 0.08), r * 0.09, Color(0.95, 0.97, 1.0))
	var hc := c + Vector2(r * 0.55, -r * 0.05)
	_c(ci, hc, r * 0.3, body.darkened(0.1))
	_eye(ci, hc + Vector2(r * 0.12, -r * 0.1), r * 0.07, Color(0.05, 0.03, 0.02))
	for k in 2:   # antenas curtas
		ci.draw_line(hc + Vector2(r * 0.15, -r * 0.2), hc + Vector2(r * (0.5 + 0.1 * k), -r * (0.5 - 0.1 * k)), dark, r * 0.04)
	var dig := sin(t * 8.0) * 0.25
	for far in [true, false]:   # patas de cavar: pá larga com dentes
		var sh := c + Vector2(r * 0.45, r * 0.2) + (Vector2(-r * 0.08, -r * 0.03) if far else Vector2.ZERO)
		var el := sh + Vector2.from_angle(0.9 + dig) * r * 0.3
		var col := dark if far else body.darkened(0.2)
		ci.draw_line(sh, el, col, r * 0.14)
		var pa := el + Vector2.from_angle(-0.2 + dig) * r * 0.1
		ci.draw_colored_polygon(PackedVector2Array([pa + Vector2(-r * 0.05, -r * 0.15), pa + Vector2(r * 0.35, -r * 0.1), pa + Vector2(r * 0.4, r * 0.15), pa + Vector2(0, r * 0.18)]), col)
		for q in 4:   # dentes da pá
			var d0 := pa + Vector2(r * 0.4, -r * 0.08 + q * r * 0.07)
			ci.draw_line(d0, d0 + Vector2(r * 0.12, 0), col.darkened(0.2), r * 0.035)


## Tripes: risquinho escuro, asinhas de franja.
static func _thrips(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.3, 0.22, 0.15).lerp(Color.WHITE, hit)
	var flap := sin(t * 40.0)
	for far in [true, false]:
		var a := -1.9 + flap * 0.5 + (0.2 if far else 0.0)
		var wb := c + Vector2(-r * 0.1, -r * 0.1)
		var wt := wb + Vector2.from_angle(a) * r * 0.9
		ci.draw_line(wb, wt, Color(0.85, 0.8, 0.7, 0.6), maxf(1.0, r * 0.08))
		for q in 4:   # franjinha
			var p := wb.lerp(wt, 0.3 + q * 0.2)
			ci.draw_line(p, p + Vector2.from_angle(a - PI / 2.0) * r * 0.25, Color(0.9, 0.85, 0.75, 0.5), 1.0)
	_oval(ci, c, r * 0.55, 1.9, 0.5, 0.0, body)
	_c(ci, c + Vector2(r * 0.65, 0), r * 0.22, body.darkened(0.2))
	_c(ci, c + Vector2(r * 0.72, -r * 0.05), r * 0.08, Color(0.9, 0.2, 0.1))
	ci.draw_line(c + Vector2(r * 0.75, -r * 0.15), c + Vector2(r * 1.1, -r * 0.4), body, 1.2)


## Vespa-joia: vespinha verde-azulada metálica brilhante, cintura fina,
## asas rápidas.
static func _jewel_wasp(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.1, 0.75, 0.6).lerp(Color.WHITE, hit)
	var shine := Color(0.5, 1.0, 0.9)
	var flap := sin(t * 40.0)
	for far in [true, false]:
		var a := -2.0 + flap * 0.45 + (0.25 if far else 0.0)
		_oval(ci, c + Vector2(-r * 0.05, -r * 0.2) + Vector2.from_angle(a) * r * 0.45, r * 0.5, 1.0, 0.32, a, Color(0.8, 0.95, 1.0, 0.45 if far else 0.6))
	_oval(ci, c + Vector2(-r * 0.55, r * 0.05), r * 0.42, 1.3, 0.85, 0.2, Color(0.15, 0.35, 0.85).lerp(Color.WHITE, hit))   # abdômen azul
	_oval(ci, c + Vector2(-r * 0.6, -r * 0.08), r * 0.18, 1.4, 0.5, 0.2, Color(0.6, 0.8, 1.0))
	ci.draw_line(c + Vector2(-r * 0.2, 0), c + Vector2(r * 0.05, 0), body.darkened(0.3), maxf(1.5, r * 0.1))
	_oval(ci, c + Vector2(r * 0.2, -r * 0.03), r * 0.28, 1.2, 0.9, 0.0, body)
	_c(ci, c + Vector2(r * 0.15, -r * 0.12), r * 0.08, shine)
	var hc := c + Vector2(r * 0.55, -r * 0.05)
	_c(ci, hc, r * 0.22, body)
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.02), r * 0.1, Color(0.05, 0.2, 0.15))
	for k in 2:
		ci.draw_line(hc + Vector2(r * 0.1, -r * 0.15), hc + Vector2(r * (0.4 + k * 0.12), -r * 0.55), body.darkened(0.4), 1.4)
	_legs_s(ci, c + Vector2(r * 0.15, r * 0.15), r, t, body.darkened(0.5), 3)


## Patinhas simples de perfil (penduradas, mexendo um pouquinho).
static func _legs_s(ci: CanvasItem, c: Vector2, r: float, t: float, col: Color, n: int) -> void:
	for k in n:
		var x := c.x - r * 0.3 + k * r * 0.25
		var sw := sin(t * 12.0 + k * 2.1) * r * 0.06
		_leg(ci, Vector2(x, c.y), Vector2(x - r * 0.08 + sw, c.y + r * 0.25), Vector2(x - r * 0.02 + sw, c.y + r * 0.45), col, maxf(1.3, r * 0.07))


## Besourinho-do-pólen: redondinho amarelo, coberto de pólen, voando com as
## asas de baixo para fora.
static func _pollen_beetle(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var shell := Color(0.95, 0.72, 0.15).lerp(Color.WHITE, hit)
	var flap := sin(t * 28.0)
	for far in [true, false]:
		var a := -2.3 + flap * 0.4 + (0.2 if far else 0.0)
		_oval(ci, c + Vector2(-r * 0.1, -r * 0.3) + Vector2.from_angle(a) * r * 0.4, r * 0.5, 1.0, 0.35, a, Color(0.95, 0.9, 0.8, 0.5))
	_legs_s(ci, c + Vector2(0, r * 0.3), r, t, Color(0.3, 0.2, 0.05), 3)
	_oval(ci, c, r * 0.68, 1.25, 0.9, 0.0, shell)
	ci.draw_line(c + Vector2(-r * 0.8, -r * 0.1), c + Vector2(r * 0.35, -r * 0.1), shell.darkened(0.3), maxf(1.2, r * 0.05))
	_oval(ci, c + Vector2(-r * 0.2, -r * 0.3), r * 0.3, 1.4, 0.45, 0.0, shell.lightened(0.35))
	for q in 7:   # pólen grudado
		PedroDraw.dot(ci, c + Vector2(sin(q * 2.3) * r * 0.55, cos(q * 1.7) * r * 0.35), r * 0.07, Color(1.0, 0.95, 0.55))
	var hc := c + Vector2(r * 0.75, r * 0.05)
	_c(ci, hc, r * 0.24, Color(0.35, 0.22, 0.05))
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.05), r * 0.08, Color(0.0, 0.0, 0.0))
	ci.draw_line(hc + Vector2(r * 0.1, -r * 0.15), hc + Vector2(r * 0.45, -r * 0.45), Color(0.3, 0.2, 0.05), 1.4)


## Besouro-Joia (chefão): besouro grande de carapaça verde-esmeralda
## brilhante, faixas douradas e furta-cor; chifrinho; patas douradas.
static func _jewel_beetle(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var shell := Color(0.12, 0.7, 0.45).lerp(Color.WHITE, hit)
	var gold := Color(1.0, 0.82, 0.3)
	for side in [1, 0]:
		var col := gold.darkened(0.45 if side == 1 else 0.25)
		for k in 3:
			var hip := c + Vector2((k - 1) * r * 0.38 - (r * 0.08 if side == 1 else 0.0), r * 0.3)
			var sw := sin(t * 8.0 + k * 2.1 + side * PI) * r * 0.08
			_leg(ci, hip, hip + Vector2((k - 1) * r * 0.22 + sw, r * 0.15), hip + Vector2((k - 1) * r * 0.35 + sw, r * 0.45), col, r * 0.08)
	_oval(ci, c + Vector2(-r * 0.1, 0), r * 0.75, 1.35, 0.78, 0.0, shell)
	for q in 3:   # faixas furta-cor
		var col2: Color = [Color(0.3, 0.6, 1.0), gold, Color(0.9, 0.3, 0.8)][q]
		ci.draw_arc(c + Vector2(-r * 0.1, 0), r * (0.35 + q * 0.13), PI * 1.1, PI * 1.9, 20, Color(col2, 0.75), r * 0.06)
	ci.draw_line(c + Vector2(-r * 1.05, 0), c + Vector2(r * 0.4, 0), shell.darkened(0.4), r * 0.04)
	_oval(ci, c + Vector2(-r * 0.3, -r * 0.32), r * 0.35, 1.5, 0.35, 0.0, Color(0.8, 1.0, 0.95, 0.8))   # brilho
	var hc := c + Vector2(r * 0.78, r * 0.0)
	_c(ci, hc, r * 0.3, shell.darkened(0.25))
	ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(r * 0.1, -r * 0.2), hc + Vector2(r * 0.55, -r * 0.55), hc + Vector2(r * 0.25, -r * 0.05)]), gold)   # chifrinho
	_eye(ci, hc + Vector2(r * 0.12, r * 0.02), r * 0.09, Color(0.8, 0.1, 0.2))
	for k in 2:
		ci.draw_line(hc + Vector2(r * 0.15, -r * 0.1), hc + Vector2(r * (0.55 + 0.1 * k), -r * (0.25 + 0.15 * k)), gold.darkened(0.3), r * 0.04)


## Guerreiro alienígena (e o Guarda): bicho de 4 pernas pontudas como
## lanças, casca marrom-avermelhada em placas, cabeça baixa com pinças
## grandes. O Guarda é mais escuro, roxo, com placas grossas e espinhos.
static func _warrior(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, guard: bool) -> void:
	var shell := (Color(0.42, 0.36, 0.5) if guard else Color(0.62, 0.42, 0.28)).lerp(Color.WHITE, hit)
	var dark := shell.darkened(0.5)
	var under := (Color(0.75, 0.6, 0.85) if guard else Color(0.9, 0.75, 0.5)).lerp(Color.WHITE, hit)
	# 4 pernas de lança (as de lá mais escuras), andando
	for side in [1, 0]:
		var col := dark.darkened(0.3) if side == 1 else dark
		for k in 2:
			var hip := c + Vector2((-0.35 + k * 0.55) * r - (r * 0.1 if side == 1 else 0.0), r * 0.05)
			var ph: float = t * 12.0 + k * PI + side * PI * 0.5
			var sw := sin(ph) * r * 0.22
			var lift := maxf(0.0, cos(ph)) * r * 0.12
			var dir := -1.0 if k == 0 else 1.0
			var knee := hip + Vector2(dir * r * 0.35 + sw * 0.4, -r * 0.55 - lift)
			var foot := hip + Vector2(dir * r * 0.55 + sw, r * 0.75 - lift)
			_leg(ci, hip, knee, foot, col, r * 0.14)
			ci.draw_line(knee, foot, col.lightened(0.15), r * 0.06)
	# corpo: abdômen de placas atrás, tórax, cabeça baixa na frente
	_oval(ci, c + Vector2(-r * 0.55, -r * 0.05), r * 0.5, 1.4, 0.8, -0.2, shell)
	for q in 4:   # placas
		ci.draw_arc(c + Vector2(-r * 0.55, -r * 0.05), r * (0.2 + q * 0.1), PI * 1.15, PI * 1.85, 10, shell.darkened(0.25), maxf(1.5, r * 0.05))
	_oval(ci, c + Vector2(-r * 0.6, r * 0.15), r * 0.3, 1.5, 0.5, -0.2, under)
	_oval(ci, c + Vector2(r * 0.05, -r * 0.12), r * 0.38, 1.3, 0.75, 0.1, shell.lightened(0.08))
	if guard:   # espinhos nas costas
		for q in 4:
			var b := c + Vector2(-r * 0.75 + q * r * 0.3, -r * 0.45)
			ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-r * 0.08, 0), b + Vector2(-r * 0.02, -r * 0.3), b + Vector2(r * 0.08, 0)]), shell.lightened(0.3))
	var hc := c + Vector2(r * 0.5, r * 0.02)
	_oval(ci, hc, r * 0.26, 1.3, 0.85, 0.3, shell.darkened(0.15))
	# pinças grandes, abrindo e fechando
	var snap := sin(t * 8.0) * 0.2
	for k in 2:
		var a0 := (0.35 if k == 0 else -0.35) + snap * (1.0 if k == 0 else -1.0)
		var b0 := hc + Vector2(r * 0.2, (r * 0.08 if k == 0 else -r * 0.08))
		var mid := b0 + Vector2.from_angle(a0) * r * 0.3
		var tip := mid + Vector2.from_angle(a0 + (-1.0 if k == 0 else 1.0)) * r * 0.25
		ci.draw_line(b0, mid, under.darkened(0.25), r * 0.16)
		ci.draw_line(mid, tip, under.darkened(0.1), r * 0.11)
	_eye(ci, hc + Vector2(r * 0.05, -r * 0.12), r * 0.07, Color(0.95, 0.85, 0.1) if not guard else Color(0.9, 0.2, 0.9))


## Cuspidor de plasma: barrigão verde que brilha (saco de plasma), patas
## curtas, cano de cuspir apontado para cima nas costas.
static func _plasma_bug(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var shell := Color(0.35, 0.4, 0.3).lerp(Color.WHITE, hit)
	var glow := Color(0.5, 1.0, 0.35)
	_legs_s(ci, c + Vector2(r * 0.1, r * 0.35), r * 1.2, t, shell.darkened(0.5), 3)
	var pulse := 0.5 + 0.5 * sin(t * 8.0)
	_oval(ci, c + Vector2(-r * 0.3, 0), r * 0.62, 1.3, 0.9, 0.0, glow.darkened(0.35))   # saco
	_oval(ci, c + Vector2(-r * 0.3, 0), r * (0.42 + 0.06 * pulse), 1.3, 0.85, 0.0, glow.lerp(Color.WHITE, 0.2 * pulse))
	_c(ci, c + Vector2(-r * 0.45, -r * 0.2), r * 0.13, Color(1, 1, 1, 0.7))
	for q in 3:   # veias
		ci.draw_arc(c + Vector2(-r * 0.3, 0), r * (0.3 + q * 0.12), PI * 0.2, PI * 0.8, 8, glow.darkened(0.5), 1.5)
	_oval(ci, c + Vector2(r * 0.25, -r * 0.1), r * 0.36, 1.2, 0.85, 0.0, shell)   # tórax de casca
	# cano nas costas, para cima
	ci.draw_line(c + Vector2(r * 0.1, -r * 0.35), c + Vector2(r * 0.05, -r * 0.95), shell.darkened(0.2), r * 0.22)
	_c(ci, c + Vector2(r * 0.05, -r * 0.95), r * 0.13, glow.lerp(Color.WHITE, 0.3 * pulse))
	var hc := c + Vector2(r * 0.65, -r * 0.05)
	_c(ci, hc, r * 0.22, shell.darkened(0.1))
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.05), r * 0.08, Color(0.9, 1.0, 0.3))
	ci.draw_line(hc + Vector2(r * 0.15, r * 0.08), hc + Vector2(r * 0.35, r * 0.15), shell.darkened(0.4), r * 0.06)


## Voador alienígena: corpo comprido segmentado, asas de membrana (de
## morcego-inseto) batendo, rabo com ferrão, cabeça com chifres curvos.
static func _alien_flyer(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.45, 0.32, 0.5).lerp(Color.WHITE, hit)
	var mem := Color(0.75, 0.5, 0.7, 0.65)
	var flap := sin(t * 20.0)
	for far in [true, false]:
		var a := -1.7 + flap * 0.7 + (0.2 if far else 0.0)
		var root := c + Vector2(-r * 0.05, -r * 0.1)
		var tip := root + Vector2.from_angle(a) * r * 1.05
		var back := root + Vector2.from_angle(a - 0.8) * r * 0.85
		var col := mem.darkened(0.2) if far else mem
		ci.draw_colored_polygon(PackedVector2Array([root, tip, tip.lerp(back, 0.5) + Vector2.from_angle(a - 0.4) * r * 0.1, back]), col)
		ci.draw_line(root, tip, body.darkened(0.3), 2.0)
		ci.draw_line(root, back, body.darkened(0.3), 1.5)
	for q in 4:   # corpo segmentado até o ferrão
		_c(ci, c + Vector2(-r * 0.2 - q * r * 0.22, r * 0.05 + q * r * 0.05), r * (0.28 - q * 0.04), body.lerp(body.darkened(0.3), q * 0.2))
	ci.draw_line(c + Vector2(-r * 0.9, r * 0.25), c + Vector2(-r * 1.15, r * 0.15), Color(0.9, 0.85, 0.7), maxf(1.5, r * 0.06))
	_oval(ci, c + Vector2(r * 0.2, 0), r * 0.32, 1.3, 0.85, 0.0, body.lightened(0.05))
	var hc := c + Vector2(r * 0.55, -r * 0.05)
	_c(ci, hc, r * 0.22, body.darkened(0.1))
	for k in 2:   # chifres curvos
		ci.draw_polyline(PackedVector2Array([hc + Vector2(-r * 0.05, -r * 0.15), hc + Vector2(-r * (0.1 + k * 0.1), -r * 0.45), hc + Vector2(r * (0.05 - k * 0.05), -r * 0.6)]), Color(0.85, 0.8, 0.65), maxf(1.4, r * 0.07))
	_eye(ci, hc + Vector2(r * 0.1, -r * 0.02), r * 0.08, Color(1.0, 0.3, 0.2))


## Farol: inseto de corpo escuro e abdômen ENORME que acende (como um
## vaga-lume gigante alienígena), asas finas; o feixe sai da bunda.
static func _beacon_bug(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var body := Color(0.22, 0.2, 0.3).lerp(Color.WHITE, hit)
	var lamp := Color(0.95, 1.0, 0.55)
	var flap := sin(t * 32.0)
	for far in [true, false]:
		var a := -2.0 + flap * 0.5 + (0.25 if far else 0.0)
		_oval(ci, c + Vector2(r * 0.1, -r * 0.2) + Vector2.from_angle(a) * r * 0.45, r * 0.5, 1.0, 0.3, a, Color(0.75, 0.85, 1.0, 0.45 if far else 0.6))
	_legs_s(ci, c + Vector2(r * 0.25, r * 0.2), r, t, body.darkened(0.3), 3)
	var pulse := 0.5 + 0.5 * sin(t * 12.0)
	_c(ci, c + Vector2(-r * 0.45, r * 0.05), r * (0.65 + 0.08 * pulse), Color(lamp, 0.22))   # brilho em volta
	_oval(ci, c + Vector2(-r * 0.45, r * 0.05), r * 0.5, 1.25, 0.95, 0.15, lamp.lerp(Color(1.0, 0.85, 0.3), 0.3 * (1.0 - pulse)))
	for q in 3:   # anéis do abdômen
		ci.draw_arc(c + Vector2(-r * 0.45, r * 0.05), r * (0.2 + q * 0.13), PI * 1.2, PI * 1.8, 10, Color(0.7, 0.7, 0.3, 0.6), 1.5)
	_c(ci, c + Vector2(-r * 0.6, -r * 0.1), r * 0.12, Color(1, 1, 1, 0.9))
	_oval(ci, c + Vector2(r * 0.2, -r * 0.08), r * 0.3, 1.2, 0.85, 0.0, body)
	var hc := c + Vector2(r * 0.55, -r * 0.1)
	_c(ci, hc, r * 0.2, body.lightened(0.1))
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.02), r * 0.09, Color(0.4, 1.0, 0.9))
	for k in 2:
		ci.draw_line(hc + Vector2(r * 0.05, -r * 0.15), hc + Vector2(r * (0.3 + k * 0.15), -r * (0.6 - k * 0.1)), body.lightened(0.3), 1.4)
		_c(ci, hc + Vector2(r * (0.3 + k * 0.15), -r * (0.6 - k * 0.1)), r * 0.06, lamp)


## Cortador (e o Cortador-Rei): de pé, como um louva-a-deus alienígena:
## corpo fino e alto, cabeça triangular com mandíbulas, duas lâminas
## compridas de foice dobradas na frente; o Rei é maior, vermelho-escuro,
## com coroa de espinhos e quatro lâminas.
static func _cutter(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, king: bool) -> void:
	var body := (Color(0.5, 0.26, 0.22) if king else Color(0.58, 0.55, 0.42)).lerp(Color.WHITE, hit)
	var dark := body.darkened(0.5)
	var blade := Color(0.92, 0.9, 0.85) if not king else Color(1.0, 0.85, 0.85)
	for k in 2:   # pernas de trás compridas
		var hip := c + Vector2(-r * 0.25 - k * r * 0.25, r * 0.15)
		var sw := sin(t * 8.0 + k * PI) * r * 0.08
		_leg(ci, hip, hip + Vector2(-r * 0.3 + sw, -r * 0.2), hip + Vector2(-r * 0.2 + sw, r * 0.7), dark, r * 0.08)
	_oval(ci, c + Vector2(-r * 0.55, r * 0.1), r * 0.45, 1.6, 0.55, 0.25, body)   # abdômen
	for q in 3:
		ci.draw_arc(c + Vector2(-r * 0.55, r * 0.1), r * (0.15 + q * 0.12), PI * 0.2, PI * 0.8, 8, body.darkened(0.25), 1.5)
	ci.draw_line(c + Vector2(-r * 0.1, r * 0.05), c + Vector2(r * 0.25, -r * 0.5), body, r * 0.2)   # pescoço alto
	var hc := c + Vector2(r * 0.35, -r * 0.65)
	ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-r * 0.2, -r * 0.2), hc + Vector2(r * 0.3, -r * 0.1), hc + Vector2(r * 0.15, r * 0.22)]), body.darkened(0.1))
	_eye(ci, hc + Vector2(r * 0.05, -r * 0.1), r * 0.09, Color(1.0, 0.25, 0.2) if king else Color(0.3, 1.0, 0.5))
	ci.draw_line(hc + Vector2(r * 0.2, r * 0.05), hc + Vector2(r * 0.35, r * 0.2), dark, r * 0.05)   # mandíbulas
	ci.draw_line(hc + Vector2(r * 0.15, r * 0.12), hc + Vector2(r * 0.25, r * 0.3), dark, r * 0.05)
	if king:   # coroa de espinhos
		for q in 4:
			var b := hc + Vector2(-r * 0.2 + q * r * 0.12, -r * 0.18)
			ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-r * 0.04, 0), b + Vector2(0, -r * 0.22), b + Vector2(r * 0.04, 0)]), Color(0.95, 0.75, 0.3))
	for k in 2:   # antenas
		ci.draw_line(hc + Vector2(0, -r * 0.18), hc + Vector2(r * (0.4 + k * 0.15), -r * (0.6 - k * 0.1)), dark, maxf(1.2, r * 0.03))
	var raise := 0.3 * sin(t * 4.0)
	var n := 2 if king else 1
	for pair in n:
		for far in [true, false]:   # lâminas de foice
			var sh := c + Vector2(r * 0.15, -r * 0.3 + pair * r * 0.25) + (Vector2(-r * 0.05, 0) if far else Vector2.ZERO)
			var el := sh + Vector2.from_angle(0.6 - raise - pair * 0.3) * r * 0.5
			var tip := el + Vector2.from_angle(-2.2 - raise) * r * 0.75
			var col := dark if far else body.darkened(0.1)
			ci.draw_line(sh, el, col, r * 0.14)
			# lâmina de foice: grossa na base, fina na ponta, com serrinha
			var bc2 := blade.darkened(0.3 if far else 0.0)
			ci.draw_line(el, el.lerp(tip, 0.55), bc2, r * 0.2)
			ci.draw_line(el.lerp(tip, 0.5), tip, bc2, r * 0.11)
			ci.draw_line(el, tip, Color(1, 1, 1, 0.7), maxf(1.0, r * 0.04))
			for q in 3:
				var sp2 := el.lerp(tip, 0.25 + q * 0.22)
				ci.draw_line(sp2, sp2 + Vector2.from_angle(-2.2 - raise - PI / 2.0) * r * 0.14, bc2.darkened(0.2), maxf(1.0, r * 0.05))


## Ovo alienígena: casulo verde-amarelado grudento, com veias e algo se
## mexendo dentro.
static func _alien_egg(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var shell := Color(0.6, 0.72, 0.38).lerp(Color.WHITE, hit)
	var pulse := 0.5 + 0.5 * sin(t * 8.0)
	_oval(ci, c + Vector2(0, r * 0.35), r * 0.7, 1.3, 0.35, 0.0, Color(0.35, 0.45, 0.2, 0.6))   # gosma no chão
	_oval(ci, c, r * (0.75 + 0.04 * pulse), 0.85, 1.1, 0.0, shell)
	_oval(ci, c + Vector2(0, r * 0.05), r * 0.45, 0.8, 1.0, 0.0, Color(0.95, 0.9, 0.4, 0.4 + 0.3 * pulse))   # brilho de dentro
	for q in 3:   # veias
		ci.draw_polyline(PackedVector2Array([c + Vector2((q - 1) * r * 0.25, r * 0.7), c + Vector2((q - 1) * r * 0.35, 0), c + Vector2((q - 1) * r * 0.15, -r * 0.7)]), shell.darkened(0.35), 1.5)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.25, -r * 0.75), c + Vector2(0, -r * 0.6), c + Vector2(r * 0.25, -r * 0.75)]), shell.darkened(0.4), 2.0)   # boca do ovo


## Besouro-Canhão (chefão): besourão blindado alienígena, cinza-esverdeado,
## com placas grossas, pernas curtas e grossas e um canhão de carne nas
## costas, com plasma verde brilhando na boca.
static func _cannon_bug(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var shell := Color(0.42, 0.48, 0.36).lerp(Color.WHITE, hit)
	var dark := shell.darkened(0.5)
	var glow := Color(0.55, 1.0, 0.35)
	for side in [1, 0]:
		var col := dark.darkened(0.3) if side == 1 else dark
		for k in 3:
			var hip := c + Vector2((k - 1) * r * 0.45 - (r * 0.1 if side == 1 else 0.0), r * 0.3)
			var sw := sin(t * 8.0 + k * 2.1 + side * PI) * r * 0.08
			_leg(ci, hip, hip + Vector2((k - 1) * r * 0.2 + sw, r * 0.2), hip + Vector2((k - 1) * r * 0.3 + sw, r * 0.5), col, r * 0.14)
	_oval(ci, c + Vector2(-r * 0.1, 0), r * 0.78, 1.35, 0.75, 0.0, shell)
	for q in 4:   # placas grossas
		var x := c.x - r * 0.75 + q * r * 0.38
		ci.draw_line(Vector2(x, c.y - r * 0.5), Vector2(x - r * 0.08, c.y + r * 0.45), shell.darkened(0.3), r * 0.05)
	_oval(ci, c + Vector2(-r * 0.3, -r * 0.35), r * 0.4, 1.6, 0.3, 0.0, shell.lightened(0.2))
	# canhão nas costas (inclinado para a frente e para cima)
	var base := c + Vector2(-r * 0.1, -r * 0.45)
	var mouth := base + Vector2.from_angle(-0.9) * r * 0.75
	ci.draw_line(base, mouth, shell.darkened(0.15), r * 0.36)
	for q in 3:   # anéis do cano
		var p := base.lerp(mouth, 0.3 + q * 0.25)
		ci.draw_line(p + Vector2.from_angle(-0.9 + PI / 2.0) * r * 0.2, p - Vector2.from_angle(-0.9 + PI / 2.0) * r * 0.2, shell.darkened(0.35), r * 0.05)
	var pulse := 0.5 + 0.5 * sin(t * 8.0)
	_c(ci, mouth, r * (0.2 + 0.04 * pulse), glow.darkened(0.3))
	_c(ci, mouth, r * (0.13 + 0.03 * pulse), glow.lerp(Color.WHITE, 0.4 * pulse))
	var hc := c + Vector2(r * 0.85, r * 0.12)
	_oval(ci, hc, r * 0.3, 1.2, 0.85, 0.2, shell.darkened(0.2))
	for k in 2:   # presas
		ci.draw_line(hc + Vector2(r * 0.2, (k - 0.5) * r * 0.2), hc + Vector2(r * 0.45, (k - 0.5) * r * 0.32 + r * 0.1), Color(0.9, 0.85, 0.7), r * 0.07)
	_eye(ci, hc + Vector2(r * 0.08, -r * 0.12), r * 0.07, Color(1.0, 0.6, 0.1))
	_eye(ci, hc + Vector2(-r * 0.08, -r * 0.14), r * 0.05, Color(1.0, 0.6, 0.1))


## Cérebro-Mestre (chefão): um cérebro enorme cor-de-rosa, pulsando, em cima
## de um corpo de inseto baixinho com perninhas; muitos olhinhos em fila e
## uma tromba comprida pendurada; veias brilhando.
static func _brain(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float) -> void:
	var pink := Color(0.92, 0.55, 0.65).lerp(Color.WHITE, hit)
	var body := Color(0.45, 0.32, 0.38).lerp(Color.WHITE, hit)
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	for k in 4:   # perninhas embaixo
		var hip := c + Vector2(-r * 0.45 + k * r * 0.3, r * 0.45)
		var sw := sin(t * 8.0 + k * 1.7) * r * 0.05
		_leg(ci, hip, hip + Vector2(sw - r * 0.1, r * 0.18), hip + Vector2(sw, r * 0.38), body.darkened(0.4), r * 0.07)
	_oval(ci, c + Vector2(0, r * 0.35), r * 0.55, 1.4, 0.45, 0.0, body)   # corpinho
	# tromba pendurada balançando
	var sway := sin(t * 4.0) * r * 0.12
	var tp := PackedVector2Array([c + Vector2(r * 0.25, r * 0.4), c + Vector2(r * 0.4 + sway * 0.5, r * 0.75), c + Vector2(r * 0.3 + sway, r * 1.05), c + Vector2(r * 0.42 + sway, r * 1.2)])
	ci.draw_polyline(tp, body.lightened(0.1), r * 0.12)
	_c(ci, tp[3], r * 0.08, Color(0.9, 0.4, 0.6))
	# o cérebro: dobras (círculos sobrepostos) e o vinco do meio
	var bc := c + Vector2(0, -r * 0.2)
	var sz := 1.0 + 0.03 * pulse
	_oval(ci, bc, r * 0.72 * sz, 1.25, 0.9, 0.0, pink.darkened(0.15))
	for q in 9:
		var a := -PI + q * PI / 8.0
		_c(ci, bc + Vector2(cos(a) * r * 0.55, sin(a) * r * 0.35 - r * 0.05) * sz, r * 0.26, pink.lerp(pink.lightened(0.15), fmod(q * 0.37, 1.0)))
	_oval(ci, bc + Vector2(0, -r * 0.05), r * 0.5 * sz, 1.3, 0.75, 0.0, pink)
	for q in 6:   # dobrinhas
		var p := bc + Vector2(-r * 0.6 + q * r * 0.24, -r * 0.15 + sin(q * 1.9) * r * 0.15)
		ci.draw_arc(p, r * 0.14, PI * 0.1, PI * 1.3, 8, pink.darkened(0.3), maxf(1.5, r * 0.035))
	ci.draw_line(bc + Vector2(0, -r * 0.65), bc + Vector2(r * 0.05, r * 0.2), pink.darkened(0.35), r * 0.04)
	for q in 3:   # veias brilhando
		var v0 := bc + Vector2(-r * 0.5 + q * r * 0.4, -r * 0.4)
		ci.draw_polyline(PackedVector2Array([v0, v0 + Vector2(r * 0.1, r * 0.2), v0 + Vector2(-r * 0.05, r * 0.4)]), Color(0.75, 0.5, 1.0, 0.5 + 0.4 * pulse), maxf(1.5, r * 0.03))
	for k in 5:   # fila de olhinhos
		var ep := c + Vector2(-r * 0.4 + k * r * 0.2, r * 0.22)
		_eye(ci, ep, r * 0.07, Color(0.95, 0.85, 0.15))
