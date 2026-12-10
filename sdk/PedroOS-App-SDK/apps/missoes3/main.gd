extends VBoxContainer
## Pacote "Missões: Grupo 3" (PedroStore).
## Um PACOTE DE MISSÕES (veja o Grupo 2): a Nave junta estas fases às outras.
##   - fase bônus "Ferro-velho Espacial": sucata que não ataca; cada peça que
##     explode solta parafusos e engrenagens para pegar; 40 s.
##   - 5 fases: Cometa, Buraco Negro, Planeta de Amônia, Cinturão de Kuiper e a
##     Nave-mãe Suprema (a última: a fase inteira é a nave gigante).
##   - cada fase mexe no cenário (update_level): gelo cruzando a tela, gravidade
##     que puxa a nave e entorta os tiros, chuva de amônia, asteroides, lasers
##     do casco da nave-mãe.
##   - 9 alienígenas novos, 5 de sucata, 2 peças da nave-mãe e 5 chefões. Os
##     inimigos das fases passadas voltam; os do Grupo 2 só se ele estiver
##     instalado (sem ele, entram os parecidos do Grupo 1).
##   - 6 cenários em parallax (a Nave-mãe com o casco em camadas).
## Os inimigos são desenhados UMA vez e viram imagem pronta (EnemySprites).

static var _pack


static func app_info() -> Dictionary:
	return {"id": "missoes3", "title": "Missões: Grupo 3", "icon_label": "Missões 3",
		"size": Vector2(460, 440), "interaction": 1, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c - Vector2(24, 24), Vector2(48, 48)), Color(0.03, 0.02, 0.08))
	# buraco negro com disco + cometa
	ci.draw_circle(c + Vector2(-4, 4), 15, Color(1.0, 0.55, 0.2, 0.55))
	ci.draw_circle(c + Vector2(-4, 4), 11, Color(1.0, 0.8, 0.4, 0.6))
	ci.draw_circle(c + Vector2(-4, 4), 8, Color(0, 0, 0))
	ci.draw_line(c + Vector2(20, -20), c + Vector2(6, -8), Color(0.6, 0.9, 1.0, 0.6), 3.0)
	ci.draw_circle(c + Vector2(6, -8), 4, Color(0.85, 0.95, 1.0))
	ci.draw_string(ThemeDB.fallback_font, c + Vector2(8, 21), "3", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.5, 0.9, 1.0))


static func mission_pack():
	if _pack == null:
		_pack = Pack.new()
	return _pack


var desktop


func pedro_init(_world, _window, p_desktop) -> void:
	desktop = p_desktop


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var t := Label.new()
	t.text = "Missões: Grupo 3"
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
	add_child(t)
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = "Este pacote junta à Nave:\n\n• Fase bônus: Ferro-velho Espacial\n• Cometa (gelo cruzando a tela)\n• Buraco Negro (a gravidade entorta os tiros)\n• Planeta de Amônia (chuva ácida)\n• Cinturão de Kuiper (asteroides gelados)\n• Nave-mãe Suprema (destrua canhões e hangares para abrir o núcleo)\n\nAparecem no botão Missão da Nave, depois do Grupo 2."
	add_child(info)
	var b := Button.new()
	b.text = "Jogar (abre a Nave)"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		if desktop:
			var w = desktop.open_app("nave")
			if w and w.content.has_method("open_mission_menu"):
				w.content.open_mission_menu())
	add_child(b)


# ====================================================================== o pacote

class Pack extends RefCounted:
	## Inimigos do Grupo 2 e quem entra no lugar deles se o Grupo 2 não estiver instalado.
	const G2_FALLBACK := {"espinho": "cristal", "bombinha": "gosma", "faisca": "disquinho",
		"verme": "mastigador", "ninho": "polvo", "larva": "lasca"}

	const LEVELS := [
		{"id": "g3_b", "group": "Bônus", "titulo": "Fase Bônus", "name": "Ferro-velho Espacial", "theme": "ferro_velho",
			"color": Color(1.0, 0.7, 0.35), "bonus": true, "duration": 40.0, "rate": 0.5, "premio": 40, "coleta": "peças", "dica": "Exploda a sucata e pegue as peças",
			"spawn": ["engrenagem", "parafusao", "lata", "mola", "chip_velho"], "waves": [], "boss": ""},
		{"id": "g3_1", "group": "Grupo 3", "titulo": "Grupo 3 • Fase 1", "name": "Cometa", "theme": "cometa",
			"color": Color(0.6, 0.9, 1.0), "boss": "nucleo_gelado",
			"waves": [["floco", 4, "gosma", 4], ["floco", 4, "espinho", 3, "olhudo", 2], ["floco", 5, "cristal", 3, "mastigador", 2, "espinho", 2]]},
		{"id": "g3_2", "group": "Grupo 3", "titulo": "Grupo 3 • Fase 2", "name": "Buraco Negro", "theme": "buraco_negro",
			"color": Color(1.0, 0.6, 0.25), "boss": "devorador",
			"waves": [["sombra", 4, "disquinho", 3], ["sombra", 4, "faisca", 3, "olhudo", 2], ["sombra", 5, "faisca", 3, "polvo", 2, "disquinho", 3]]},
		{"id": "g3_3", "group": "Grupo 3", "titulo": "Grupo 3 • Fase 3", "name": "Planeta de Amônia", "theme": "amonia",
			"color": Color(0.85, 1.0, 0.35), "boss": "rainha_nevoa",
			"waves": [["borbulha", 4, "lesma", 2, "larva", 4], ["borbulha", 4, "lesma", 2, "ninho", 2, "gosma", 3], ["borbulha", 5, "lesma", 3, "verme", 2, "larva", 4]]},
		{"id": "g3_4", "group": "Grupo 3", "titulo": "Grupo 3 • Fase 4", "name": "Cinturão de Kuiper", "theme": "kuiper",
			"color": Color(0.55, 0.75, 1.0), "boss": "arrokoth",
			"waves": [["minerador", 3, "asteroide", 3, "floco", 3], ["minerador", 4, "asteroide", 3, "espinho", 3, "cristal", 2], ["minerador", 4, "asteroide", 4, "bombinha", 3, "mastigador", 3]]},
		{"id": "g3_5", "group": "Grupo 3", "titulo": "Grupo 3 • Fase 5", "name": "Nave-mãe Suprema", "theme": "nave_mae",
			"color": Color(1.0, 0.35, 0.4), "boss": "mae_suprema",
			"waves": [["disquinho", 4, "faisca", 3, "floco", 3, "sombra", 2], ["olhudo", 3, "bombinha", 4, "borbulha", 3, "minerador", 2],
				["verme", 2, "mastigador", 3, "lesma", 2, "sombra", 3, "espinho", 3], ["polvo", 2, "cristal", 3, "ninho", 2, "floco", 3, "minerador", 3]]},
	]

	const TYPES := {
		"floco": {"hp": 3, "r": 15.0, "speed": 120.0, "score": 25, "shoot": 0.0},
		"floquinho": {"hp": 1, "r": 9.0, "speed": 190.0, "score": 5, "shoot": 0.0},
		"bloco_gelo": {"hp": 3, "r": 18.0, "speed": 150.0, "score": 10, "shoot": 0.0},
		"sombra": {"hp": 3, "r": 16.0, "speed": 85.0, "score": 30, "shoot": 0.0},
		"borbulha": {"hp": 2, "r": 16.0, "speed": 60.0, "score": 20, "shoot": 0.0},
		"lesma": {"hp": 5, "r": 17.0, "speed": 45.0, "score": 35, "shoot": 0.0, "big": true},
		"minerador": {"hp": 4, "r": 16.0, "speed": 70.0, "score": 30, "shoot": 0.0},
		"asteroide": {"hp": 4, "r": 22.0, "speed": 55.0, "score": 20, "shoot": 0.0, "big": true},
		"pedrisco": {"hp": 1, "r": 10.0, "speed": 130.0, "score": 5, "shoot": 0.0},
		"torreta": {"hp": 14, "r": 20.0, "speed": 0.0, "score": 150, "shoot": 0.0, "big": true},
		"hangar": {"hp": 18, "r": 24.0, "speed": 0.0, "score": 200, "shoot": 0.0, "big": true},
		"engrenagem": {"hp": 2, "r": 19.0, "speed": 55.0, "score": 5, "shoot": 0.0, "harmless": true},
		"parafusao": {"hp": 1, "r": 15.0, "speed": 75.0, "score": 5, "shoot": 0.0, "harmless": true},
		"lata": {"hp": 2, "r": 17.0, "speed": 60.0, "score": 5, "shoot": 0.0, "harmless": true},
		"mola": {"hp": 1, "r": 14.0, "speed": 95.0, "score": 5, "shoot": 0.0, "harmless": true},
		"chip_velho": {"hp": 1, "r": 14.0, "speed": 105.0, "score": 5, "shoot": 0.0, "harmless": true},
	}

	const BOSSES := {
		"nucleo_gelado": {"name": "Núcleo Gelado", "hp": 100, "r": 46.0, "score": 1600},
		"devorador": {"name": "Devorador", "hp": 115, "r": 50.0, "score": 1700},
		"rainha_nevoa": {"name": "Rainha da Névoa", "hp": 120, "r": 46.0, "score": 1800},
		"arrokoth": {"name": "Arrokoth", "hp": 130, "r": 48.0, "score": 1900},
		"mae_suprema": {"name": "Nave-mãe Suprema", "hp": 240, "r": 90.0, "score": 3500},
	}

	const COLORS := {
		"floco": Color(0.7, 0.95, 1.0), "floquinho": Color(0.8, 0.97, 1.0), "bloco_gelo": Color(0.75, 0.9, 1.0),
		"sombra": Color(0.55, 0.3, 0.85), "borbulha": Color(0.85, 1.0, 0.35), "lesma": Color(0.7, 0.9, 0.25),
		"minerador": Color(1.0, 0.75, 0.3), "asteroide": Color(0.6, 0.65, 0.75), "pedrisco": Color(0.65, 0.7, 0.8),
		"torreta": Color(0.85, 0.3, 0.35), "hangar": Color(0.95, 0.55, 0.25),
		"engrenagem": Color(0.75, 0.75, 0.8), "parafusao": Color(0.8, 0.8, 0.7), "lata": Color(0.95, 0.4, 0.35),
		"mola": Color(0.6, 0.85, 1.0), "chip_velho": Color(0.35, 0.85, 0.5),
		"nucleo_gelado": Color(0.6, 0.9, 1.0), "devorador": Color(0.6, 0.25, 0.9), "rainha_nevoa": Color(0.85, 1.0, 0.4),
		"arrokoth": Color(0.85, 0.6, 0.45), "mae_suprema": Color(1.0, 0.35, 0.4),
	}

	const THEMES := ["ferro_velho", "cometa", "buraco_negro", "amonia", "kuiper", "nave_mae"]
	const PICKUPS := ["peca"]
	## Onde fica o buraco negro na tela (o mesmo ponto no cenário e na gravidade).
	const HOLE := Vector2(0.5, 0.34)

	var _it := {}   ## formas sorteadas por cenário
	var _lib = null
	var _hazard_t := 0.0   ## relógio dos perigos da fase (gelo, chuva, asteroides, lasers)

	func _draw_lib():
		if _lib == null:
			var path := "res://scripts/core/pedro_draw.gd"
			_lib = load(path) if ResourceLoader.exists(path) else false
		return _lib

	func _dot(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
		var L = _draw_lib()
		if L:
			L.dot(ci, c, r, col)
		else:
			ci.draw_circle(c, r, col)

	func _lines(ci: CanvasItem, list: Array) -> void:
		var L = _draw_lib()
		if L:
			var t = L.Tris.new()
			for l in list:
				t.line(l[0], l[1], l[2], l[3])
			t.flush(ci)
		else:
			for l in list:
				ci.draw_line(l[0], l[1], l[2], l[3])

	func pack_info() -> Dictionary:
		return {"id": "missoes3", "nome": "Missões: Grupo 3", "ordem": 3}

	## As fases. Sem o Grupo 2 instalado, os inimigos dele viram os parecidos do Grupo 1.
	func levels() -> Array:
		var g2 := _has_g2()
		var out := []
		for lv in LEVELS:
			var d: Dictionary = lv.duplicate(true)
			if not g2:
				var ws := []
				for w in d.waves:
					var nw := []
					for i in range(0, w.size(), 2):
						nw.append(G2_FALLBACK.get(w[i], w[i]))
						nw.append(w[i + 1])
					ws.append(nw)
				d.waves = ws
			out.append(d)
		return out

	func _has_g2() -> bool:
		var ar = load("res://scripts/core/app_registry.gd") if ResourceLoader.exists("res://scripts/core/app_registry.gd") else null
		return ar != null and ar.find("missoes2") != null

	func enemy_types() -> Dictionary:
		return TYPES

	func bosses() -> Dictionary:
		return BOSSES

	func themes() -> Array:
		return THEMES

	func pickup_kinds() -> Array:
		return PICKUPS

	func color_of(type: String):
		return COLORS.get(type, null)

	## Como a imagem pronta é usada: girando (spin), virada para onde anda (dir),
	## e se os olhos seguem a nave (looks).
	func sprite_hint(type: String) -> Dictionary:
		match type:
			"floco", "floquinho", "bloco_gelo", "pedrisco", "engrenagem", "parafusao", "mola", "arrokoth", "asteroide":
				return {"rotate": "spin"}
			"lesma":
				return {"rotate": "dir"}
			"sombra", "minerador", "devorador":
				return {"looks": true}
		return {}

	# ------------------------------------------------------------ o cenário mexe

	func update_level(m, delta: float, area: Rect2, ship: Vector2) -> void:
		_hazard_t -= delta
		var th: String = str(m.cur.get("theme", ""))
		var busy: bool = m.state in ["wave", "boss"]
		match th:
			"cometa":   # pedaços de gelo da cauda cruzando a tela
				if busy and _hazard_t <= 0.0:
					_hazard_t = 2.6 if m.state == "wave" else 1.8
					if _count(m, "bloco_gelo") < 3 and m.enemies.size() < PedroMission.MAX_ENEMIES:
						var left: bool = m.rng.randf() < 0.5
						var p := Vector2(area.position.x + 20.0 if left else area.end.x - 20.0, area.position.y + 20.0)
						var e: Dictionary = m.spawn_enemy("bloco_gelo", p, 0.0)
						e.t = 0.35
						e.vel = Vector2(1.0 if left else -1.0, 0.9).normalized() * 160.0
						e["life"] = 5.0
			"buraco_negro":   # a gravidade puxa a nave e entorta os tiros
				var hc := area.position + area.size * HOLE
				if m.ship_alive() and not m.is_ghost():
					var d: Vector2 = hc - m.world.ship_state.pos
					var k := clampf(1.0 - d.length() / 700.0, 0.0, 1.0)
					m.world.ship_state.pos += d.normalized() * 55.0 * k * delta
				for p in m.world._projectiles:
					var dp: Vector2 = hc - p.pos
					if dp.length() < 520.0:
						p.vel += dp.normalized() * 380.0 * (1.0 - dp.length() / 520.0) * delta
				for s in m.shots:
					if s.get("nograv", false):
						continue   # tiro rápido do Devorador: escapa da gravidade
					var ds: Vector2 = hc - s.pos
					if ds.length() < 520.0:
						s.vel += ds.normalized() * 220.0 * (1.0 - ds.length() / 520.0) * delta
			"amonia":   # chuva ácida (mais forte no chefão)
				if busy and _hazard_t <= 0.0:
					_hazard_t = 0.55 if m.state == "wave" else 0.35
					var x: float = m.rng.randf_range(area.position.x + 10.0, area.end.x - 10.0)
					m._shoot(Vector2(x, area.position.y + 4.0), Vector2(m.rng.randf_range(-25.0, 25.0), 175.0), Color(0.85, 1.0, 0.3), 5.0)
			"kuiper":   # asteroides gelados vagando
				if busy and _hazard_t <= 0.0:
					_hazard_t = 4.0
					if _count(m, "asteroide") < 2 and m.enemies.size() < PedroMission.MAX_ENEMIES:
						var p := Vector2(m.rng.randf_range(area.position.x + 40.0, area.end.x - 40.0), area.position.y + 30.0)
						m.spawn_enemy("asteroide", p, 0.4)
			"nave_mae":   # os canhões do casco varrem a tela com lasers
				if m.state == "wave" and _hazard_t <= 0.0:
					_hazard_t = 5.5
					var x: float = m.rng.randf_range(area.position.x + 60.0, area.end.x - 60.0)
					m.lasers.append({"from": Vector2(x, area.position.y + 2.0), "dir": Vector2(m.rng.randf_range(-0.35, 0.35), 1.0).normalized(),
						"t": 0.0, "warn": 1.0, "dur": 0.5, "hit_windows": false, "owner": {}})

	func _count(m, type: String) -> int:
		var n := 0
		for e in m.enemies:
			if e.type == type:
				n += 1
		return n

	# ------------------------------------------------------------ comportamento

	func update_enemy(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> void:
		var info: Dictionary = TYPES[e.type]
		var sp: float = info.speed
		var to_ship: Vector2 = ship - e.pos
		e.cool -= delta
		match e.type:
			"floco", "floquinho":
				e.spin += delta * (4.0 if e.type == "floco" else 7.0)
				if e.vel.length() < 1.0:
					e.vel = Vector2.from_angle(e.seed) * sp
				e.vel = e.vel.rotated(sin(m.time * 1.7 + e.seed) * delta).normalized() * sp
			"bloco_gelo":
				e.spin += delta * 2.0
				e.life = float(e.get("life", 5.0)) - delta
				var out: bool = not area.grow(-e.r - 4.0).has_point(e.pos + e.vel * delta) and e.t > 1.0
				if e.life <= 0.0 or out:
					m.enemies.erase(e)   # saiu da tela: some sem explodir
			"sombra":
				e.goal_t -= delta
				if e.goal_t <= 0.0:
					e.goal_t = 3.2
					e["dash"] = 0.5
				var dash: float = float(e.get("dash", 0.0)) - delta
				e["dash"] = dash
				if dash > 0.0 and e.t > 1.0:
					e.vel = e.vel.lerp(to_ship.normalized() * 380.0, minf(1.0, delta * 8.0))
				else:
					e.vel = e.vel.lerp(to_ship.normalized() * sp, minf(1.0, delta * 1.5))
			"borbulha":
				e.vel = e.vel.lerp((to_ship.normalized() + Vector2(0, -0.3) * sin(m.time + e.seed)) * sp, minf(1.0, delta))
				if to_ship.length() < 70.0 and e.t > 1.0 and m.ship_alive():
					m.enemies.erase(e)   # estoura sozinha em respingos ácidos (sem pontos)
					m.world.spawn_explosion(e.pos, 0.8)
					on_kill(m, e)
			"lesma":
				e.vel = e.vel.lerp(to_ship.normalized() * sp, minf(1.0, delta))
				if e.cool <= 0.0 and e.t > 1.0:
					e.cool = 0.5
					m._shoot(e.pos - e.vel.normalized() * e.r, Vector2.ZERO, Color(0.75, 0.95, 0.3, 0.85), 6.0)
					if not m.shots.is_empty():
						m.shots[-1].life = 2.2   # poça de ácido: some sozinha
			"minerador":
				var want: Vector2 = to_ship.normalized() * (sp if to_ship.length() > 240.0 else -sp * 0.6)
				e.vel = e.vel.lerp(want + to_ship.orthogonal().normalized() * 40.0 * sin(m.time + e.seed), minf(1.0, delta * 1.5))
				if e.cool <= 0.0 and e.t > 1.0 and m.ship_alive():
					e.cool = 2.4
					m._shoot(e.pos, to_ship.normalized() * 175.0, Color(0.7, 0.65, 0.6), 9.0)   # pedra
			"asteroide", "pedrisco":
				e.spin += delta * (0.8 if e.type == "asteroide" else 3.0)
				if e.vel.length() < 1.0:
					e.vel = Vector2.from_angle(e.seed) * sp
				e.vel = e.vel.normalized() * sp
			"torreta", "hangar":
				var off: Vector2 = e.get("off", Vector2.ZERO)
				if e.has("off"):
					if m.boss.is_empty() or not m.enemies.has(m.boss):
						m.enemies.erase(e)   # a nave-mãe caiu: as peças vão junto
						m.world.spawn_explosion(e.pos, 1.2)
						return
					e.pos = m.boss.pos + off
				e.vel = Vector2.ZERO
				if e.type == "torreta" and e.cool <= 0.0 and e.t > 1.0 and m.ship_alive():
					e.cool = 1.6
					for a in [-0.18, 0.0, 0.18]:
						m._shoot(e.pos, to_ship.normalized().rotated(a) * 230.0, Color(1.0, 0.4, 0.4), 5.0)
				if e.type == "hangar" and e.cool <= 0.0 and e.t > 1.0:
					e.cool = 5.0
					if m.enemies.size() < PedroMission.MAX_ENEMIES - 1:
						var pool := ["disquinho", "gosma", "olhudo", "floco", "sombra", "minerador"]
						if _has_g2():
							pool.append_array(["faisca", "bombinha", "espinho"])
						m.spawn_enemy(pool[m.rng.randi() % pool.size()], e.pos + Vector2(0, e.r), 0.0).t = 0.4
			_:   # sucata: flutua e gira devagar
				e.spin += delta * 1.2
				if e.vel.length() < 1.0:
					e.vel = Vector2.from_angle(e.seed) * sp
				e.vel = e.vel.rotated(sin(m.time + e.seed) * delta * 0.7).normalized() * sp

	func on_kill(m, e: Dictionary) -> void:
		match e.type:
			"floco":
				for k in 2:
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						var f: Dictionary = m.spawn_enemy("floquinho", e.pos, 0.0)
						f.t = 0.5
						f.vel = Vector2.from_angle(m.rng.randf() * TAU) * 190.0
			"bloco_gelo":
				for k in 6:
					m.world.spawn_explosion(e.pos + Vector2.from_angle(TAU * k / 6.0) * 10.0, 0.25)
			"borbulha":
				for k in 8:
					m._shoot(e.pos, Vector2.from_angle(TAU * k / 8.0) * 150.0, Color(0.85, 1.0, 0.3), 5.0)
			"asteroide":
				for k in 2:
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						var p: Dictionary = m.spawn_enemy("pedrisco", e.pos, 0.0)
						p.t = 0.5
						p.vel = Vector2.from_angle(m.rng.randf() * TAU) * 130.0
			"engrenagem", "parafusao", "lata", "mola", "chip_velho":
				var n: int = {"engrenagem": 10, "parafusao": 7, "lata": 9, "mola": 6, "chip_velho": 6}[e.type]
				for k in n:
					m.spawn_pickup("peca", e.pos, 10, Vector2.from_angle(m.rng.randf() * TAU) * m.rng.randf_range(80.0, 200.0))

	# ------------------------------------------------------------ chefões

	func update_boss(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2, rate: float, to_ship: Vector2) -> void:
		var c := area.get_center()
		match e.type:
			"nucleo_gelado":   # dentro da casca: anel de lascas; rachou (fase 2): rajadas na nave
				e.goal = Vector2(c.x + sin(m.time * 0.5) * area.size.x * 0.33, area.position.y + e.r + 50.0 + sin(m.time * 1.1) * 30.0)
				if e.cool <= 0.0:
					e.cool = 2.2
					for k in (10 if e.phase == 1 else 14):
						m._shoot(e.pos, Vector2.from_angle(TAU * k / (10 if e.phase == 1 else 14) + e.spin) * 165.0, Color(0.7, 0.95, 1.0), 6.0)
				if e.cool2 <= 0.0:
					e.cool2 = 4.0 if e.phase == 1 else 1.4
					if e.phase == 1:
						if m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("floco", e.pos, 0.0).t = 0.4
					else:
						for a in [-0.2, 0.0, 0.2]:
							m._shoot(e.pos, to_ship.rotated(a) * 260.0, Color(0.9, 1.0, 1.0), 5.0)
			"devorador":   # mora no buraco negro: puxa e come os próprios alienígenas
				var hc := area.position + area.size * HOLE
				var home := hc + Vector2(sin(m.time * 0.6) * 120.0, cos(m.time * 0.6) * 50.0)
				# investida ("peitada"): treme, avança onde a nave está e volta
				e["dash_cd"] = float(e.get("dash_cd", 5.0)) - delta * rate
				var ds: String = str(e.get("dash", ""))
				match ds:
					"":
						e.goal = home
						e["max_speed"] = 220.0
						e["accel"] = 2.0
						if e.dash_cd <= 0.0 and m.ship_alive():
							e["dash"] = "wind"
							e["dash_t"] = 0.7
							m.popup(e.pos + Vector2(0, -e.r - 10), "!", Color(1.0, 0.5, 0.3), 30)
					"wind":
						e.dash_t -= delta
						e.goal = e.pos + Vector2(sin(m.time * 60.0) * 6.0, 0)   # treme
						e.flash = 0.06
						if e.dash_t <= 0.0:
							e["dash"] = "go"
							e["dash_t"] = 1.3
							e["dash_to"] = ship + (ship - e.pos).normalized() * 60.0
					"go":
						e.dash_t -= delta
						e.goal = e.dash_to
						e["max_speed"] = 560.0
						e["accel"] = 6.0
						if e.dash_t <= 0.0 or e.pos.distance_to(e.dash_to) < 40.0:
							e["dash"] = "back"
							e["dash_t"] = 2.0
					"back":
						e.dash_t -= delta
						e.goal = home
						e["max_speed"] = 300.0
						e["accel"] = 3.0
						if e.dash_t <= 0.0 or e.pos.distance_to(home) < 50.0:
							e["dash"] = ""
							e["dash_cd"] = 6.0 if e.phase == 1 else 4.0
				if ds == "":
					for i in range(m.enemies.size() - 1, -1, -1):
						var o: Dictionary = m.enemies[i]
						if o.boss:
							continue
						var d: Vector2 = e.pos - o.pos
						if d.length() < e.r + o.r * 0.5:
							m.enemies.remove_at(i)   # nhac! fica mais forte
							e.hp = mini(e.maxhp, e.hp + 6)
							e.flash = 0.15
							m.world.spawn_explosion(o.pos, 0.4)
							m.popup(e.pos + Vector2(0, -e.r), "nhac! +6", Color(0.8, 0.5, 1.0), 18)
						elif d.length() < 220.0:
							o.vel = o.vel.lerp(d.normalized() * 150.0, minf(1.0, delta * 1.5))
				if e.cool <= 0.0:   # espiral: a gravidade entorta (é o charme da fase)
					e.cool = 0.16
					var a: float = m.time * 2.0
					m._shoot(e.pos, Vector2.from_angle(a) * 150.0, Color(0.75, 0.45, 1.0), 5.0)
					m._shoot(e.pos, Vector2.from_angle(a + PI) * 150.0, Color(1.0, 0.6, 0.25), 5.0)
				e["aim_cd"] = float(e.get("aim_cd", 2.0)) - delta * rate
				if e.aim_cd <= 0.0 and m.ship_alive():   # rajada rápida que escapa da gravidade
					e.aim_cd = 1.8
					for k in [-0.15, 0.0, 0.15]:
						m._shoot(e.pos, (ship - e.pos).normalized().rotated(k) * 260.0, Color(1.0, 0.95, 0.7), 6.0)
						if not m.shots.is_empty():
							m.shots[-1]["nograv"] = true
				if e.cool2 <= 0.0:
					e.cool2 = 4.5
					for k in (2 if e.phase == 1 else 3):
						if m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("sombra", e.pos + Vector2(-40 + 40 * k, e.r), 0.0).t = 0.4
			"rainha_nevoa":   # some na névoa e reaparece; leque de ácido; solta borbulhas
				e.goal_t = e.get("goal_t", 0.0) - delta
				if e.goal_t <= 0.0:
					for k in 5:
						m.world.spawn_explosion(e.pos + Vector2.from_angle(TAU * k / 5.0) * 30.0, 0.6)
					e.pos = Vector2(m.rng.randf_range(area.position.x + 90, area.end.x - 90), m.rng.randf_range(area.position.y + 70, c.y))
					e.goal = e.pos
					e.goal_t = 4.0 if e.phase == 1 else 2.8
					e.flash = 0.2
				if e.cool <= 0.0:
					e.cool = 1.8
					for k in range(-3, 4):
						m._shoot(e.pos, to_ship.rotated(k * 0.15) * 200.0, Color(0.85, 1.0, 0.3), 6.0)
				if e.cool2 <= 0.0:
					e.cool2 = 4.0
					for k in 2:
						if m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("borbulha", e.pos + Vector2(-30 + 60 * k, e.r), 0.0).t = 0.4
			"arrokoth":   # boneco de neve de duas bolas girando; joga pedras dos dois lados
				e.goal = Vector2(c.x + sin(m.time * 0.4) * area.size.x * 0.34, area.position.y + e.r + 60.0)
				var lobe: Vector2 = Vector2.from_angle(e.spin) * e.r * 0.55
				if e.cool <= 0.0:
					e.cool = 1.5
					for side in [-1.0, 1.0]:
						var from: Vector2 = e.pos + lobe * side
						m._shoot(from, (ship - from).normalized() * 200.0, Color(0.75, 0.6, 0.5), 9.0)
				if e.cool2 <= 0.0:
					e.cool2 = 3.0
					for k in 12:
						m._shoot(e.pos, Vector2.from_angle(TAU * k / 12.0 + e.spin) * 150.0, Color(0.75, 0.9, 1.0), 5.0)
					if e.phase == 2 and m.enemies.size() < PedroMission.MAX_ENEMIES:
						m.spawn_enemy("minerador", e.pos, 0.0).t = 0.4
				e.spin += delta * (0.6 if e.phase == 1 else 1.4)
			"mae_suprema":
				_mother(m, e, delta, area, to_ship)

	## A Nave-mãe Suprema: fica no alto; enquanto tiver canhões (torretas) e
	## hangares, o núcleo está fechado (os tiros nele não tiram vida). Sem as
	## peças, o núcleo abre: lasers girando, espirais e reforços de todas as fases.
	func _mother(m, e: Dictionary, delta: float, area: Rect2, to_ship: Vector2) -> void:
		e.goal = Vector2(area.get_center().x + sin(m.time * 0.25) * area.size.x * 0.12, area.position.y + e.r * 0.75 + 10.0)
		if not e.has("parts"):   # monta as peças na primeira vez
			e["parts"] = true
			var offs := [Vector2(-1.55, 0.1), Vector2(1.55, 0.1), Vector2(-0.75, 0.5), Vector2(0.75, 0.5)]
			var kinds := ["torreta", "torreta", "hangar", "hangar"]
			for i in 4:
				var p: Dictionary = m.spawn_enemy(kinds[i], e.pos + offs[i] * e.r, 0.0)
				p["off"] = offs[i] * e.r
				p.t = 0.3
				p.cool = 1.5 + i * 0.5
			m._banner("Nave-mãe Suprema", "Destrua os canhões e os hangares para abrir o núcleo!", 2.5)
		var parts := 0
		for o in m.enemies:
			if o.type in ["torreta", "hangar"]:
				parts += 1
		e["closed"] = parts > 0
		if parts > 0:
			if e.hp < e.maxhp:   # núcleo fechado: o tiro bate no escudo
				e.hp = e.maxhp
				if m.time - float(e.get("shield_msg", -9.0)) > 1.2:
					e["shield_msg"] = m.time
					m.popup(e.pos + Vector2(0, e.r * 0.3), "escudo!", Color(0.6, 0.9, 1.0), 18)
			if e.cool <= 0.0:
				e.cool = 2.6
				for k in range(-4, 5):
					m._shoot(e.pos + Vector2(0, e.r * 0.3), Vector2(0, 1).rotated(k * 0.2) * 170.0, Color(1.0, 0.5, 0.5), 5.0)
			return
		if not e.get("opened", false):
			e["opened"] = true
			m._banner("Núcleo aberto!", "Agora é a hora: acerte o núcleo!", 2.0)
			m.world.spawn_explosion(e.pos, 2.5)
		if e.cool <= 0.0:   # espiral dupla
			e.cool = 0.12
			var a: float = m.time * 2.6
			for k in (2 if e.phase == 1 else 3):
				m._shoot(e.pos + Vector2(0, e.r * 0.3), Vector2.from_angle(a + TAU * k / (2 if e.phase == 1 else 3)) * 165.0, Color(1.0, 0.35, 0.4), 5.0)
		if e.cool2 <= 0.0:   # lasers em leque + reforços
			e.cool2 = 3.6
			for k in (3 if e.phase == 1 else 5):
				var dir := to_ship.rotated((k - (1 if e.phase == 1 else 2)) * 0.45)
				m.lasers.append({"from": e.pos, "dir": dir, "t": 0.0, "warn": 0.9, "dur": 0.45, "hit_windows": false, "owner": e})
			var pool := ["disquinho", "olhudo", "floco", "sombra", "borbulha", "minerador", "mastigador"]
			if _has_g2():
				pool.append_array(["faisca", "bombinha", "verme"])
			for k in 2:
				if m.enemies.size() < PedroMission.MAX_ENEMIES:
					m.spawn_enemy(pool[m.rng.randi() % pool.size()], e.pos + Vector2(-60 + 120 * k, e.r * 0.5), 0.0).t = 0.4

	# ------------------------------------------------------------ desenho (vira imagem pronta)

	func draw_enemy(ci: CanvasItem, e: Dictionary, c: Vector2, ship: Vector2, m) -> void:
		var hit: float = clampf(e.flash / 0.12, 0.0, 1.0)
		var r: float = e.r
		var t: float = m.time
		var look: Vector2 = (ship - c).normalized() if ship.distance_to(c) > 1.0 else Vector2.DOWN
		var col: Color = (COLORS.get(e.type, Color.WHITE) as Color).lerp(Color.WHITE, hit)
		match e.type:
			"floco", "floquinho":
				for k in 6:   # cristal de gelo de 6 pontas
					var a: float = TAU * k / 6.0
					var d := Vector2.from_angle(a)
					ci.draw_line(c, c + d * r * 1.25, col, 3.0 if e.type == "floco" else 2.0)
					ci.draw_line(c + d * r * 0.7, c + d * r * 0.7 + d.rotated(0.7) * r * 0.35, col, 2.0)
					ci.draw_line(c + d * r * 0.7, c + d * r * 0.7 + d.rotated(-0.7) * r * 0.35, col, 2.0)
				ci.draw_circle(c, r * 0.45, col.darkened(0.15))
				ci.draw_circle(c, r * 0.25, Color(1, 1, 1, 0.9))
				if e.type == "floco":
					_eyes(ci, c, r * 0.22, r * 0.13, look, true)
			"bloco_gelo":
				var pts := PackedVector2Array()
				for k in 7:
					pts.append(c + Vector2.from_angle(TAU * k / 7.0) * r * (0.8 + 0.25 * sin(k * 2.3)))
				ci.draw_colored_polygon(pts, col.darkened(0.1))
				pts.append(pts[0])
				ci.draw_polyline(pts, Color(1, 1, 1, 0.8), 2.0)
				ci.draw_line(c + Vector2(-r * 0.4, -r * 0.2), c + Vector2(r * 0.1, -r * 0.5), Color(1, 1, 1, 0.7), 2.0)
				ci.draw_line(c + Vector2(-r * 0.1, r * 0.3), c + Vector2(r * 0.4, 0), Color(0.5, 0.7, 0.9), 1.5)
			"sombra":
				var body := Color(0.12, 0.05, 0.2, 0.85).lerp(Color.WHITE, hit)
				ci.draw_colored_polygon(_blob(c, r, t, e.seed, 0.12), body)
				for k in 5:   # fiapos de fumaça
					var a: float = PI * 0.15 + k * PI * 0.17
					ci.draw_line(c + Vector2.from_angle(a) * r * 0.8, c + Vector2.from_angle(a) * r * 1.4 + Vector2(sin(t * 4.0 + k) * 4.0, 0), Color(0.35, 0.15, 0.55, 0.6), 3.0)
				for sx in [-1.0, 1.0]:   # olhos que brilham
					var p := c + Vector2(sx * r * 0.32, -r * 0.1) + look * r * 0.08
					ci.draw_circle(p, r * 0.2, Color(0.8, 0.5, 1.0, 0.35))
					ci.draw_circle(p, r * 0.12, Color(1.0, 0.85, 1.0))
			"borbulha":
				ci.draw_circle(c, r, Color(col, 0.55))
				ci.draw_arc(c, r, 0.0, TAU, 24, col.lightened(0.2), 2.0)
				ci.draw_circle(c + Vector2(-r * 0.35, -r * 0.4), r * 0.22, Color(1, 1, 1, 0.55))
				for k in 3:   # bolhinhas dentro
					ci.draw_arc(c + Vector2.from_angle(e.seed + k * 2.1 + t) * r * 0.45, r * 0.13, 0, TAU, 8, Color(1, 1, 0.8, 0.6), 1.5)
				_eyes(ci, c + Vector2(0, r * 0.1), r * 0.28, r * 0.15, look, false)
			"lesma":
				ci.draw_circle(c - Vector2(r * 0.7, 0), r * 0.75, col.darkened(0.2))
				ci.draw_circle(c, r * 0.85, col)
				ci.draw_circle(c + Vector2(r * 0.15, -r * 0.1), r * 0.55, Color(0.55, 0.45, 0.2))   # casco
				ci.draw_arc(c + Vector2(r * 0.15, -r * 0.1), r * 0.3, 0.0, PI * 1.6, 10, Color(0.8, 0.7, 0.4), 2.0)
				for k in 2:   # anteninhas com olhos
					var b := c + Vector2(r * 0.75, -r * 0.2)
					var tip := b + Vector2(r * 0.4, -r * (0.6 + 0.25 * k) + sin(t * 4.0 + k) * 2.0)
					ci.draw_line(b, tip, col.darkened(0.3), 2.0)
					ci.draw_circle(tip, r * 0.14, Color.WHITE)
					ci.draw_circle(tip + Vector2(r * 0.04, 0), r * 0.07, Color.BLACK)
			"minerador":
				ci.draw_rect(Rect2(c - Vector2(r, r * 0.75), Vector2(r * 2.0, r * 1.5)), Color(0.35, 0.33, 0.38).lerp(Color.WHITE, hit))
				ci.draw_rect(Rect2(c - Vector2(r, r * 0.75), Vector2(r * 2.0, r * 0.35)), col)   # faixa amarela
				for k in 4:
					ci.draw_line(c + Vector2(-r + k * r * 0.6, -r * 0.75), c + Vector2(-r + k * r * 0.6 + r * 0.2, -r * 0.4), Color(0.15, 0.12, 0.1), 2.5)
				ci.draw_circle(c + Vector2(0, r * 0.1), r * 0.38, Color(0.1, 0.1, 0.15))   # visor
				ci.draw_circle(c + Vector2(0, r * 0.1) + look * r * 0.15, r * 0.17, Color(1.0, 0.4, 0.2))
				ci.draw_line(c + Vector2(r * 0.9, r * 0.2), c + Vector2(r * 1.4, r * 0.9), Color(0.6, 0.6, 0.65), 3.0)   # braço com picareta
				ci.draw_line(c + Vector2(r * 1.15, r * 1.05), c + Vector2(r * 1.65, r * 0.75), Color(0.8, 0.8, 0.85), 3.0)
				ci.draw_line(c + Vector2(-r * 0.3, -r * 0.75), c + Vector2(-r * 0.4, -r * 1.2), Color(0.6, 0.6, 0.65), 2.0)
				ci.draw_circle(c + Vector2(-r * 0.4, -r * 1.25), 3.0, Color(1.0, 0.3, 0.2) if int(t * 4.0) % 2 == 0 else Color(0.4, 0.1, 0.1))
			"asteroide", "pedrisco":
				var pts := PackedVector2Array()
				for k in 9:
					pts.append(c + Vector2.from_angle(TAU * k / 9.0) * r * (0.82 + 0.2 * sin(k * 3.7 + 1.0)))
				ci.draw_colored_polygon(pts, col.darkened(0.2))
				for k in 3:   # crateras
					var cp := c + Vector2.from_angle(1.3 + k * 2.2) * r * 0.42
					ci.draw_circle(cp, r * 0.17, col.darkened(0.45))
					ci.draw_arc(cp, r * 0.17, PI, TAU, 6, col.lightened(0.15), 1.5)
				ci.draw_arc(c, r * 0.9, -2.3, -0.9, 10, Color(0.85, 0.95, 1.0, 0.7), 2.0)   # brilho de gelo
			"torreta":
				ci.draw_circle(c, r, Color(0.25, 0.24, 0.3).lerp(Color.WHITE, hit))
				ci.draw_arc(c, r, 0.0, TAU, 20, Color(0.5, 0.5, 0.55), 2.0)
				ci.draw_line(c, c + look * r * 1.5, Color(0.4, 0.4, 0.45), 9.0)   # cano mira na nave
				ci.draw_line(c, c + look * r * 1.5, Color(0.6, 0.6, 0.65), 4.0)
				ci.draw_circle(c, r * 0.45, col)
				ci.draw_circle(c, r * 0.2, Color(1.0, 0.85, 0.85))
			"hangar":
				ci.draw_rect(Rect2(c - Vector2(r, r * 0.7), Vector2(r * 2.0, r * 1.4)), Color(0.22, 0.2, 0.26).lerp(Color.WHITE, hit))
				ci.draw_rect(Rect2(c - Vector2(r * 0.7, r * 0.2), Vector2(r * 1.4, r * 0.9)), Color(0.05, 0.04, 0.08))   # porta
				for k in 4:
					ci.draw_line(c + Vector2(-r * 0.7, -r * 0.2 + k * r * 0.22), c + Vector2(r * 0.7, -r * 0.2 + k * r * 0.22), Color(col, 0.6 if k % 2 == 0 else 0.3), 2.0)
				for sx in [-1.0, 1.0]:
					ci.draw_circle(c + Vector2(sx * r * 0.85, -r * 0.5), 3.5, col if int(t * 3.0) % 2 == 0 else col.darkened(0.6))
			"engrenagem":
				_gear(ci, c, r, e.spin, col, 10)
				ci.draw_circle(c, r * 0.3, Color(0.2, 0.2, 0.25))
				_smile(ci, c + Vector2(0, r * 0.45), r * 0.6)
			"parafusao":
				ci.draw_rect(Rect2(c - Vector2(r * 0.25, r * 0.1), Vector2(r * 0.5, r * 1.1)), col.darkened(0.1))
				for k in 4:
					ci.draw_line(c + Vector2(-r * 0.25, r * 0.15 + k * r * 0.22), c + Vector2(r * 0.25, r * 0.05 + k * r * 0.22), col.darkened(0.4), 2.0)
				var hx := PackedVector2Array()
				for k in 6:
					hx.append(c + Vector2(0, -r * 0.35) + Vector2.from_angle(TAU * k / 6.0) * r * 0.65)
				ci.draw_colored_polygon(hx, col)
				_eyes(ci, c + Vector2(0, -r * 0.35), r * 0.22, r * 0.12, look, false)
			"lata":
				ci.draw_rect(Rect2(c - Vector2(r * 0.6, r * 0.8), Vector2(r * 1.2, r * 1.6)), col)
				ci.draw_rect(Rect2(c - Vector2(r * 0.6, r * 0.25), Vector2(r * 1.2, r * 0.5)), Color(1.0, 0.95, 0.85))
				ci.draw_line(c + Vector2(-r * 0.6, -r * 0.8), c + Vector2(r * 0.6, -r * 0.8), Color(0.8, 0.8, 0.8), 3.0)
				_eyes(ci, c + Vector2(0, -r * 0.5), r * 0.22, r * 0.12, look, false)
			"mola":
				var pts := PackedVector2Array()
				for k in 25:
					var y := -r + 2.0 * r * k / 24.0
					pts.append(c + Vector2(sin(k * 1.2 + t * 6.0) * r * 0.55, y))
				ci.draw_polyline(pts, col, 3.0)
				ci.draw_circle(c + Vector2(0, -r), r * 0.3, col.lightened(0.3))
			"chip_velho":
				ci.draw_rect(Rect2(c - Vector2(r * 0.75, r * 0.75), Vector2(r * 1.5, r * 1.5)), Color(0.1, 0.15, 0.12))
				for k in 4:
					for side in [-1.0, 1.0]:
						ci.draw_line(c + Vector2(side * r * 0.75, -r * 0.5 + k * r * 0.33), c + Vector2(side * r * 1.05, -r * 0.5 + k * r * 0.33), Color(0.85, 0.8, 0.5), 2.0)
				ci.draw_rect(Rect2(c - Vector2(r * 0.4, r * 0.4), Vector2(r * 0.8, r * 0.8)), col)
				_smile(ci, c + Vector2(0, r * 0.25), r * 0.5)
			# --- chefões
			"nucleo_gelado":
				var shell: bool = e.phase == 1
				ci.draw_circle(c, r * 0.6, Color(0.4, 0.85, 1.0).lerp(Color.WHITE, hit))   # núcleo
				ci.draw_circle(c, r * 0.35, Color(0.9, 1.0, 1.0))
				_eyes(ci, c, r * 0.22, r * 0.12, look, true)
				for k in 12:   # casca de gelo em placas (some na fase 2)
					var a: float = TAU * k / 12.0 + t * 0.4
					if not shell and k % 3 != 0:
						continue
					var p0 := c + Vector2.from_angle(a) * r * 0.7
					var p1 := c + Vector2.from_angle(a + 0.42) * r * 0.7
					var p2 := c + Vector2.from_angle(a + 0.21) * r * 1.15
					ci.draw_colored_polygon(PackedVector2Array([p0, p2, p1]), Color(0.75, 0.92, 1.0, 0.85))
					ci.draw_line(p0, p2, Color(1, 1, 1, 0.8), 1.5)
			"devorador":
				for k in 3:   # disco de matéria girando em volta
					ci.draw_arc(c, r * (1.05 + k * 0.15), t * (1.5 + k * 0.4), t * (1.5 + k * 0.4) + PI * 1.3, 20, Color(1.0, 0.55 + k * 0.1, 0.2, 0.7 - k * 0.15), 4.0)
				ci.draw_circle(c, r * 0.85, Color(0.08, 0.02, 0.12).lerp(Color.WHITE, hit))
				var mouth := PackedVector2Array()
				for k in 16:   # bocarra cheia de dentes
					var a: float = PI * 0.15 + PI * 0.7 * k / 15.0
					mouth.append(c + Vector2.from_angle(a) * r * (0.6 if k % 2 == 0 else 0.45))
				ci.draw_colored_polygon(mouth, Color(0.9, 0.9, 0.85))
				for sx in [-1.0, 1.0]:
					var p := c + Vector2(sx * r * 0.32, -r * 0.25)
					ci.draw_circle(p, r * 0.17, Color(1.0, 0.7, 0.2))
					ci.draw_circle(p + look * r * 0.06, r * 0.08, Color.BLACK)
			"rainha_nevoa":
				for k in 6:   # véu de névoa
					ci.draw_circle(c + Vector2.from_angle(TAU * k / 6.0 + t * 0.5) * r * 0.55, r * 0.55, Color(col, 0.18))
				ci.draw_colored_polygon(_blob(c, r * 0.75, t, e.seed, 0.08), col.darkened(0.25))
				var crown := PackedVector2Array()
				for k in 7:
					crown.append(c + Vector2(-r * 0.45 + r * 0.9 * k / 6.0, -r * 0.7 - (r * 0.35 if k % 2 == 0 else 0.1)))
				crown.append(c + Vector2(r * 0.45, -r * 0.55))
				crown.append(c + Vector2(-r * 0.45, -r * 0.55))
				ci.draw_colored_polygon(crown, Color(0.95, 1.0, 0.5))
				_eyes(ci, c, r * 0.28, r * 0.15, look, true)
			"arrokoth":   # duas bolas grudadas (como o objeto de verdade do cinturão)
				var d := Vector2(r * 0.55, 0)
				ci.draw_circle(c - d, r * 0.62, col.darkened(0.1).lerp(Color.WHITE, hit))
				ci.draw_circle(c + d * 1.1, r * 0.5, col.lerp(Color.WHITE, hit))
				ci.draw_circle(c - d + Vector2(-r * 0.15, -r * 0.2), r * 0.15, col.darkened(0.35))
				ci.draw_circle(c + d * 1.1 + Vector2(r * 0.1, r * 0.15), r * 0.12, col.darkened(0.35))
				_eyes(ci, c - d, r * 0.2, r * 0.12, Vector2.ZERO, true)
				_eyes(ci, c + d * 1.1, r * 0.16, r * 0.1, Vector2.ZERO, true)
			"mae_suprema":
				_draw_mother(ci, c, r, t, hit, col)

	## A Nave-mãe Suprema: casco largo em gomos, ponte com janelas, luzes e o
	## núcleo vermelho no meio (as torretas e hangares são inimigos à parte).
	func _draw_mother(ci: CanvasItem, c: Vector2, r: float, t: float, hit: float, col: Color) -> void:
		var hull := Color(0.3, 0.3, 0.38).lerp(Color.WHITE, hit)
		var poly := PackedVector2Array()
		for k in 33:   # casco: um "pão" largo e achatado
			var a: float = TAU * k / 32.0
			poly.append(c + Vector2(cos(a) * r * 1.9, sin(a) * r * (0.55 if sin(a) < 0.0 else 0.75)))
		ci.draw_colored_polygon(poly, hull)
		ci.draw_polyline(poly, hull.lightened(0.25), 2.0)
		for k in 7:   # gomos do casco
			var x: float = -r * 1.5 + k * r * 0.5
			ci.draw_line(c + Vector2(x, -r * 0.4), c + Vector2(x * 1.05, r * 0.6), hull.darkened(0.35), 2.0)
		var bridge := PackedVector2Array()
		for k in 13:   # ponte de comando em cima
			var a: float = PI + PI * k / 12.0
			bridge.append(c + Vector2(cos(a) * r * 0.55, sin(a) * r * 0.55 - r * 0.35))
		ci.draw_colored_polygon(bridge, hull.lightened(0.1))
		for k in 5:
			ci.draw_rect(Rect2(c + Vector2(-r * 0.38 + k * r * 0.17, -r * 0.62), Vector2(r * 0.1, r * 0.08)), Color(0.6, 0.9, 1.0, 0.9))
		for k in 12:   # luzinhas na borda
			var x: float = -r * 1.7 + k * r * 0.31
			ci.draw_circle(c + Vector2(x, r * 0.25 + absf(x) * 0.12), 3.0, Color(1.0, 0.85, 0.3) if (k + int(t * 4.0)) % 3 == 0 else Color(0.5, 0.45, 0.2))
		ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.34, Color(0.15, 0.03, 0.05))   # núcleo
		ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.25, col)
		ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.12, Color(1.0, 0.9, 0.85))

	func _gear(ci: CanvasItem, c: Vector2, r: float, spin: float, col: Color, n: int) -> void:
		var pts := PackedVector2Array()
		for k in n * 4:
			var a := spin + TAU * k / (n * 4.0)
			pts.append(c + Vector2.from_angle(a) * (r * 1.15 if (k % 4) in [1, 2] else r * 0.85))
		ci.draw_colored_polygon(pts, col)

	func _eyes(ci: CanvasItem, c: Vector2, gap: float, er: float, look: Vector2, angry: bool) -> void:
		for sx in [-1.0, 1.0]:
			var p := c + Vector2(sx * gap, 0)
			ci.draw_circle(p, er, Color.WHITE)
			ci.draw_circle(p + look * er * 0.4, er * 0.5, Color.BLACK)
			if angry:
				ci.draw_line(p + Vector2(-er * sx, -er * 1.3), p + Vector2(er * sx, -er * 0.8), Color.BLACK, 2.0)

	func _smile(ci: CanvasItem, c: Vector2, r: float) -> void:
		ci.draw_arc(c - Vector2(0, r * 0.2), r * 0.2, 0.3, PI - 0.3, 8, Color(0.2, 0.15, 0.1), 2.0)

	func _blob(c: Vector2, r: float, t: float, seed: float, wob: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 16:
			var a := TAU * k / 16.0
			pts.append(c + Vector2.from_angle(a) * r * (1.0 + wob * sin(t * 3.0 + k * 1.3 + seed)))
		return pts

	## Peça do Ferro-velho (o coletável da fase bônus): engrenagenzinha ou parafuso.
	func draw_pickup(ci: CanvasItem, c: Vector2, p: Dictionary, m) -> void:
		var a: float = p.t * 3.0 + p.seed
		if int(p.seed * 10.0) % 2 == 0:
			_gear(ci, c, 6.0, a, Color(0.85, 0.85, 0.9), 6)
			ci.draw_circle(c, 2.0, Color(0.3, 0.3, 0.35))
		else:
			var d := Vector2.from_angle(a)
			ci.draw_line(c - d * 6.0, c + d * 6.0, Color(1.0, 0.75, 0.35), 3.0)
			ci.draw_circle(c - d * 6.0, 3.5, Color(1.0, 0.85, 0.5))
		_dot(ci, c, 9.0, Color(1.0, 0.8, 0.4, 0.15))

	# ------------------------------------------------------------ cenários (Parallax2D da Nave)

	func build_parallax(par, th: String) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(th)
		var it := {}
		match th:
			"ferro_velho":
				it.piles = [_peaks(rng, 7, 0.95, 0.4), _peaks(rng, 10, 1.0, 0.25)]
				it.junk = _pts(rng, 26)
				it.sparks = _pts(rng, 30)
				_it[th] = it
				par._layer(_sky.bind(Color(0.08, 0.04, 0.03), Color(0.35, 0.18, 0.1), th))
				par._layer(par._stars.bind(Color(1.0, 0.8, 0.6)), 0.06, 5.0)
				it.obj = [_objs(rng, 6, 0.08, 0.4, 22.0, 36.0), _objs(rng, 4, 0.12, 0.45, 42.0, 66.0)]
				_obj_layer(par, _wrecks.bind(th, 0, par), 0.15, 10.0, it.obj[0], 0.3)
				_obj_layer(par, _wrecks.bind(th, 1, par), 0.4, 10.0, it.obj[1], 0.3)
				par._layer(_scrap_piles.bind(th, 0, Color(0.2, 0.12, 0.08)), 0.3, 10.0, 0, true)
				par._layer(_junk.bind(th, par), 0.5, 0.0, 2)
				par._layer(_scrap_piles.bind(th, 1, Color(0.1, 0.06, 0.04)), 0.8, 10.0, 0, true)
				par._layer(_sparks.bind(th, par), 0.7, 0.0, 2)
			"cometa":
				it.tail = _pts(rng, 70)
				it.crystals = _pts(rng, 40)
				it.ridge = _peaks(rng, 14, 0.97, 0.22)
				_it[th] = it
				par._layer(_sky.bind(Color(0.01, 0.03, 0.1), Color(0.08, 0.2, 0.4), th))
				par._layer(par._stars.bind(Color(0.8, 0.95, 1.0)), 0.06, 8.0)
				it.obj = [_objs(rng, 7, 0.06, 0.4, 18.0, 30.0), _objs(rng, 4, 0.1, 0.45, 36.0, 60.0)]
				_obj_layer(par, _icebergs.bind(th, 0, par), 0.12, 8.0, it.obj[0], 0.25)
				_obj_layer(par, _icebergs.bind(th, 1, par), 0.35, 8.0, it.obj[1], 0.25)
				par._layer(_tail.bind(th, par), 0.2, 0.0, 2)
				par._layer(_comet_ground.bind(th), 0.6, 14.0, 0, true)
				par._layer(_crystals.bind(th, par), 0.85, 0.0, 3)
			"buraco_negro":
				it.stream = _pts(rng, 80)
				it.far = _pts(rng, 30)
				_it[th] = it
				par._layer(_sky.bind(Color(0.0, 0.0, 0.02), Color(0.06, 0.02, 0.1), th))
				par._layer(par._stars.bind(Color(1.0, 0.9, 0.8)), 0.05, 4.0)
				par._layer(_hole.bind(th, par), 0.0, 0.0, 2)
				par._layer(_far_debris.bind(th, par), 0.4, 0.0, 3)
			"amonia":
				it.bands = [_blobs(rng, 9, 0.3, 40.0, 75.0), _blobs(rng, 11, 0.55, 35.0, 65.0)]
				it.sea = _peaks(rng, 16, 0.92, 0.06)
				it.rain = _pts(rng, 60)
				_it[th] = it
				par._layer(_sky.bind(Color(0.08, 0.1, 0.02), Color(0.35, 0.4, 0.1), th))
				par._layer(_bands.bind(th, 0, Color(0.6, 0.65, 0.25, 0.3)), 0.15, 12.0)
				par._layer(_bands.bind(th, 1, Color(0.42, 0.48, 0.15, 0.35)), 0.35, 12.0)
				it.obj = [_objs(rng, 6, 0.08, 0.45, 18.0, 30.0), _objs(rng, 4, 0.12, 0.5, 34.0, 56.0)]
				_obj_layer(par, _gas_jellies.bind(th, 0, par), 0.15, 12.0)
				_obj_layer(par, _gas_jellies.bind(th, 1, par), 0.4, 12.0)
				par._layer(_sea.bind(th, par), 0.7, 0.0, 2, true)
				par._layer(_acid_rain.bind(th, par), 0.6, 0.0, 2)
			"kuiper":
				it.small = _pts(rng, 40)
				it.mid = _pts(rng, 12)
				it.big = _pts(rng, 5)
				_it[th] = it
				par._layer(_sky.bind(Color(0.0, 0.01, 0.05), Color(0.02, 0.05, 0.14), th))
				par._layer(par._stars.bind(Color(0.85, 0.9, 1.0)), 0.04, 3.0)
				par._layer(_rocks.bind(th, "small", 2.0, 5.0, Color(0.45, 0.5, 0.6)), 0.15, 16.0)
				par._layer(_dwarf, 0.25, 6.0)
				par._layer(_rocks.bind(th, "mid", 8.0, 16.0, Color(0.38, 0.42, 0.52)), 0.45, 16.0)
				par._layer(_rocks.bind(th, "big", 28.0, 60.0, Color(0.18, 0.2, 0.28)), 0.9, 16.0)
			"nave_mae":
				it.far = _modules(rng, 9, 0.38)
				it.mid = _modules(rng, 7, 0.22)
				it.ships = _pts(rng, 10)
				it.girders = _pts(rng, 8)
				_it[th] = it
				par._layer(_sky.bind(Color(0.02, 0.0, 0.03), Color(0.12, 0.02, 0.05), th))
				par._layer(par._stars.bind(Color(1.0, 0.8, 0.85)), 0.04, 4.0)
				par._layer(_hull.bind(th, "far", Color(0.12, 0.11, 0.16), 0.6), 0.15, 8.0)
				par._layer(_fighters.bind(th, par), 0.3, 0.0, 2)
				par._layer(_hull.bind(th, "mid", Color(0.19, 0.18, 0.24), 1.0), 0.45, 8.0)
				par._layer(_hull_lights.bind(th, par), 0.45, 8.0, 4)
				par._layer(_girders.bind(th), 0.9, 8.0)

	# formas sorteadas
	func _pts(rng: RandomNumberGenerator, n: int) -> Array:
		var a := []
		for i in n:
			a.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.3, 1.0), rng.randf() * TAU, rng.randi() % 5])
		return a

	func _blobs(rng: RandomNumberGenerator, n: int, y: float, r0: float, r1: float) -> Array:
		var a := []
		for i in n:
			a.append([float(i) / n + rng.randf() * 0.05, y + rng.randf_range(-0.06, 0.06), rng.randf_range(r0, r1)])
		return a

	func _peaks(rng: RandomNumberGenerator, n: int, base: float, hmax: float) -> Array:
		var a := []
		for i in n:
			a.append([(i + rng.randf_range(0.2, 0.8)) / n, base, rng.randf_range(hmax * 0.4, hmax), rng.randf_range(0.06, 0.12)])
		return a

	## Módulos do casco da nave-mãe: [x, largura, altura (fração da tela), semente].
	func _modules(rng: RandomNumberGenerator, n: int, hmax: float) -> Array:
		var a := []
		var x := 0.0
		for i in n:
			var w := rng.randf_range(0.7, 1.3) / n
			a.append([x, w, rng.randf_range(hmax * 0.5, hmax), rng.randi()])
			x += w
		return a

	# desenhos de cada camada
	func _sky(ci: CanvasItem, w: float, h: float, top: Color, bottom: Color, th: String) -> void:
		ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h + 420), Vector2(0, h + 420)]), PackedColorArray([top, top, bottom, bottom]))
		match th:
			"cometa":   # Sol longe, com brilho
				ci.draw_circle(Vector2(w * 0.85, h * 0.15), 60, Color(1.0, 0.95, 0.7, 0.12))
				ci.draw_circle(Vector2(w * 0.85, h * 0.15), 14, Color(1.0, 0.97, 0.85))
			"amonia":   # sol amarelado na névoa
				ci.draw_circle(Vector2(w * 0.25, h * 0.2), 90, Color(1.0, 1.0, 0.6, 0.12))
				ci.draw_circle(Vector2(w * 0.25, h * 0.2), 40, Color(1.0, 1.0, 0.7, 0.5))
			"kuiper":   # o Sol virou uma estrela forte; Netuno ao longe
				ci.draw_circle(Vector2(w * 0.12, h * 0.18), 4, Color(1.0, 1.0, 0.9))
				ci.draw_circle(Vector2(w * 0.12, h * 0.18), 12, Color(1.0, 1.0, 0.8, 0.2))
				ci.draw_circle(Vector2(w * 0.78, h * 0.22), 34, Color(0.25, 0.45, 0.95))
				ci.draw_arc(Vector2(w * 0.78, h * 0.22), 34, -1.2, 1.2, 16, Color(0.5, 0.7, 1.0, 0.6), 4.0)
			"nave_mae":
				ci.draw_circle(Vector2(w * 0.7, h * 0.8), 260, Color(1.0, 0.25, 0.35, 0.04))
			"ferro_velho":
				ci.draw_circle(Vector2(w * 0.3, h * 0.25), 50, Color(1.0, 0.55, 0.25, 0.3))

	func _scrap_piles(ci: CanvasItem, w: float, h: float, th: String, layer: int, col: Color) -> void:
		for v in _it[th].piles[layer]:
			var x: float = v[0] * w
			var base: float = h * v[1]
			var top: float = base - v[2] * h
			var hw: float = v[3] * w
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - hw * 1.7, h + 420), Vector2(x - hw * 0.6, top + 12), Vector2(x - hw * 0.1, top), Vector2(x + hw * 0.5, top + 20), Vector2(x + hw * 1.7, h + 420)]), col)
			ci.draw_line(Vector2(x - hw * 0.3, top + 4), Vector2(x + hw * 0.6, top - 26), col.lightened(0.15), 4.0)   # cano espetado
			ci.draw_circle(Vector2(x + hw * 0.2, top + 30), hw * 0.18, col.lightened(0.08))   # roda velha

	func _junk(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		for p in _it[th].junk:
			var c := Vector2(fposmod(p[0].x * w + par.time * 12.0 * p[1], w), p[0].y * h * 0.8)
			var a: float = p[2] + par.time * 0.5 * p[1]
			var s: float = 6.0 + p[1] * 10.0
			var d := Vector2.from_angle(a) * s
			ci.draw_line(c - d, c + d, Color(0.55, 0.4, 0.3, 0.6), 3.0)
			ci.draw_line(c - d.orthogonal() * 0.5, c + d.orthogonal() * 0.5, Color(0.55, 0.4, 0.3, 0.6), 3.0)

	func _sparks(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		for p in _it[th].sparks:
			var cyc: float = fmod(par.time * (0.5 + p[1]) + p[2], 3.0)
			if cyc < 0.5:
				_dot(ci, Vector2(p[0].x * w, h * (0.55 + p[0].y * 0.4) - cyc * 40.0), 2.0, Color(1.0, 0.8, 0.3, 1.0 - cyc * 2.0))

	func _tail(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		# a cauda do cometa: poeira e gás voando da esquerda para a direita
		var lines := []
		for p in _it[th].tail:
			var x: float = fposmod(p[0].x * w + par.time * 160.0 * p[1], w + 200.0) - 100.0
			var y: float = h * (0.15 + p[0].y * 0.55)
			lines.append([Vector2(x, y), Vector2(x - 30.0 * p[1], y + 3.0), Color(0.7, 0.9, 1.0, 0.18 + 0.25 * p[1]), 2.0])
		_lines(ci, lines)

	func _comet_ground(ci: CanvasItem, w: float, h: float, th: String) -> void:
		var pts := PackedVector2Array()
		for v in _it[th].ridge:
			pts.append(Vector2(v[0] * w, h * (v[1] - v[2])))
		pts.append(Vector2(w, h + 420))
		pts.append(Vector2(0, h + 420))
		ci.draw_colored_polygon(pts, Color(0.32, 0.38, 0.5))
		for k in pts.size() - 3:   # neve brilhando na crista
			ci.draw_line(pts[k], pts[k + 1], Color(0.85, 0.95, 1.0, 0.8), 3.0)
		for v in _it[th].ridge:   # jatos de gás saindo do chão
			if int(v[0] * 100.0) % 3 == 0:
				var b := Vector2(v[0] * w, h * (v[1] - v[2]))
				ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-6, 0), b + Vector2(6, 0), b + Vector2(18, -90), b + Vector2(-18, -90)]), Color(0.8, 0.95, 1.0, 0.18))

	func _crystals(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		for p in _it[th].crystals:
			var y: float = fposmod(p[0].y * (h + 300) + par.time * 30.0 * p[1], h + 300) - 150
			var c := Vector2(p[0].x * w + sin(par.time + p[2]) * 10.0, y)
			var s: float = 2.0 + p[1] * 3.0
			ci.draw_line(c - Vector2(s, 0), c + Vector2(s, 0), Color(0.9, 1.0, 1.0, 0.6), 1.5)
			ci.draw_line(c - Vector2(0, s), c + Vector2(0, s), Color(0.9, 1.0, 1.0, 0.6), 1.5)

	func _hole(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var c := Vector2(w, h) * HOLE
		var t: float = par.time
		ci.draw_circle(c, 210, Color(1.0, 0.5, 0.2, 0.05))
		for k in 7:   # disco de acreção (elipses), girando
			var rr: float = 90.0 + k * 18.0
			var pts := PackedVector2Array()
			for j in 41:
				var a: float = TAU * j / 40.0
				pts.append(c + Vector2(cos(a) * rr * 1.6, sin(a) * rr * 0.35))
			ci.draw_polyline(pts, Color(1.0, 0.45 + k * 0.06, 0.15 + k * 0.05, 0.55 - k * 0.06), 5.0 - k * 0.5)
		for k in 10:   # bolhas quentes andando no disco
			var a: float = t * (1.2 - k * 0.05) + k * 0.63
			var rr: float = 95.0 + (k % 6) * 18.0
			_dot(ci, c + Vector2(cos(a) * rr * 1.6, sin(a) * rr * 0.35), 4.0, Color(1.0, 0.9, 0.6, 0.8))
		ci.draw_arc(c, 82, 0.0, TAU, 48, Color(1.0, 0.85, 0.55, 0.85), 3.0)   # anel de luz (lente)
		ci.draw_circle(c, 78, Color(0, 0, 0))   # o horizonte de eventos
		var front := PackedVector2Array()   # a frente do disco passa por cima do buraco
		for j in 21:
			var a: float = PI * j / 20.0
			front.append(c + Vector2(cos(a) * 150.0, sin(a) * 36.0))
		ci.draw_polyline(front, Color(1.0, 0.7, 0.3, 0.75), 5.0)

	func _far_debris(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var c := Vector2(w, h) * HOLE
		for p in _it[th].far:   # poeira caindo em espiral para dentro
			var k: float = fposmod(p[1] - par.time * 0.08, 1.0)
			var a: float = p[2] + (1.0 - k) * 6.0
			var rr: float = 120.0 + k * 520.0
			_dot(ci, c + Vector2(cos(a) * rr, sin(a) * rr * 0.55), 1.5 + k * 2.0, Color(1.0, 0.7, 0.4, 0.15 + k * 0.4))

	func _bands(ci: CanvasItem, w: float, h: float, th: String, layer: int, col: Color) -> void:
		for b in _it[th].bands[layer]:
			var p: Vector2 = Vector2(b[0] * w, b[1] * h)
			ci.draw_circle(p, b[2], col)
			ci.draw_circle(p + Vector2(b[2] * 0.9, b[2] * 0.15), b[2] * 0.75, col)
			ci.draw_circle(p + Vector2(-b[2] * 0.9, b[2] * 0.2), b[2] * 0.7, col)

	func _sea(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var pts := PackedVector2Array()
		var n := 40
		for k in n + 1:   # mar de amônia com ondas
			var x := w * k / n
			pts.append(Vector2(x, h * 0.84 + sin(x * 0.02 + par.time * 1.5) * 8.0 + sin(x * 0.05 - par.time) * 4.0))
		var poly := pts.duplicate()
		poly.append(Vector2(w, h + 420))
		poly.append(Vector2(0, h + 420))
		ci.draw_colored_polygon(poly, Color(0.55, 0.65, 0.12, 0.85))
		ci.draw_polyline(pts, Color(0.9, 1.0, 0.5, 0.8), 3.0)
		for k in 6:   # bolhas estourando
			var x: float = fposmod(k * 173.0 + par.time * 20.0, w)
			var cyc: float = fmod(par.time + k * 0.7, 2.0)
			ci.draw_arc(Vector2(x, h * 0.86 - cyc * 6.0), 3.0 + cyc * 3.0, 0, TAU, 8, Color(1, 1, 0.7, 0.6 - cyc * 0.3), 1.5)

	func _acid_rain(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var drops := []
		for p in _it[th].rain:
			var y: float = fposmod(p[0].y * (h + 400) + par.time * 300.0 * (0.6 + p[1] * 0.4), h + 400) - 200
			var x: float = p[0].x * w
			drops.append([Vector2(x, y), Vector2(x - 3, y + 12), Color(0.85, 1.0, 0.4, 0.3), 1.5])
		_lines(ci, drops)

	func _rocks(ci: CanvasItem, w: float, h: float, th: String, key: String, r0: float, r1: float, col: Color) -> void:
		for p in _it[th][key]:
			var c := Vector2(p[0].x * w, p[0].y * h)
			var r: float = lerpf(r0, r1, p[1])
			var pts := PackedVector2Array()
			for k in 8:
				pts.append(c + Vector2.from_angle(p[2] + TAU * k / 8.0) * r * (0.8 + 0.25 * sin(k * 2.7 + p[2])))
			ci.draw_colored_polygon(pts, col)
			if r > 10.0:
				ci.draw_arc(c, r * 0.85, p[2] - 2.4, p[2] - 1.0, 8, Color(0.85, 0.95, 1.0, 0.35), 2.0)

	func _dwarf(ci: CanvasItem, w: float, h: float) -> void:
		# planeta-anão (com um "coração" claro, como Plutão)
		var c := Vector2(w * 0.35, h * 0.3)
		ci.draw_circle(c, 46, Color(0.72, 0.6, 0.5))
		ci.draw_circle(c + Vector2(10, 8), 18, Color(0.92, 0.88, 0.8))
		ci.draw_circle(c + Vector2(24, 8), 15, Color(0.92, 0.88, 0.8))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 14), c + Vector2(38, 14), c + Vector2(18, 34)]), Color(0.92, 0.88, 0.8))
		ci.draw_arc(c, 46, 2.0, 4.6, 16, Color(0, 0, 0, 0.35), 10.0)

	## O casco da nave-mãe por cima da tela: módulos pendurados com janelas.
	func _hull(ci: CanvasItem, w: float, h: float, th: String, key: String, col: Color, win_k: float) -> void:
		for b in _it[th][key]:
			var x: float = b[0] * w
			var bw: float = b[1] * w
			var bottom: float = b[2] * h
			ci.draw_rect(Rect2(x, -10, bw + 1.0, bottom + 10), col)
			ci.draw_rect(Rect2(x + bw * 0.15, bottom - 6, bw * 0.7, 14), col.darkened(0.25))   # beirada
			ci.draw_line(Vector2(x, bottom), Vector2(x + bw, bottom), col.lightened(0.2), 2.0)
			var seed: int = b[3]
			for ry in int(bottom / 22.0):
				for rx in int(bw / 16.0):
					if (seed >> ((ry * 5 + rx) % 29)) & 1 == 1:
						ci.draw_rect(Rect2(x + 6 + rx * 16, 8 + ry * 22, 6, 4), Color(1.0, 0.75, 0.4, 0.35 * win_k))

	func _hull_lights(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		for b in _it[th].mid:   # luzes de posição piscando na beirada
			var x: float = b[0] * w + b[1] * w * 0.5
			var y: float = b[2] * h + 4.0
			var on: bool = int(par.time * 2.0 + float(b[3] % 7)) % 2 == 0
			_dot(ci, Vector2(x, y), 4.0 if on else 2.5, Color(1.0, 0.3, 0.3, 0.9 if on else 0.3))

	func _fighters(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		# naves pequenas saindo e entrando nos hangares lá longe
		var lines := []
		for p in _it[th].ships:
			var x: float = fposmod(p[0].x * w + par.time * (60.0 + p[1] * 90.0) * (1 if p[3] % 2 == 0 else -1), w)
			var y: float = h * (0.3 + p[0].y * 0.35)
			var dx := 12.0 if p[3] % 2 == 0 else -12.0
			lines.append([Vector2(x - dx * 1.5, y), Vector2(x, y), Color(1.0, 0.5, 0.4, 0.35), 2.0])
			_dot(ci, Vector2(x, y), 2.5, Color(1.0, 0.85, 0.8))
		_lines(ci, lines)

	func _girders(ci: CanvasItem, w: float, h: float, th: String) -> void:
		# vigas e antenas penduradas bem na frente (andam mais rápido)
		var col := Color(0.07, 0.06, 0.09)
		for p in _it[th].girders:
			var x: float = p[0].x * w
			var len: float = h * (0.08 + p[1] * 0.18)
			ci.draw_rect(Rect2(x - 7, -10, 14, len + 10), col)
			for k in int(len / 18.0):   # treliça
				ci.draw_line(Vector2(x - 7, k * 18.0), Vector2(x + 7, k * 18.0 + 18.0), col.lightened(0.08), 2.0)
			ci.draw_circle(Vector2(x, len), 6.0, col)
			ci.draw_circle(Vector2(x, len), 2.5, Color(1.0, 0.3, 0.3, 0.7))
		ci.draw_rect(Rect2(0, -10, w, 22), col)   # a viga mestra no topo

	# ------------------------------------------------------------ objetos de fundo (camadas com volume)
	# Objetos poligonais em 2 profundidades, balançando e girando devagar, com o
	# reflexo branco passando (_shine_layer). Mais escuros que os inimigos.

	func _objs(rng: RandomNumberGenerator, n: int, y0: float, y1: float, r0: float, r1: float) -> Array:
		var a := []
		for i in n:
			a.append([(i + rng.randf_range(0.15, 0.85)) / n, rng.randf_range(y0, y1), rng.randf_range(r0, r1), rng.randf() * TAU])
		return a

	## items/amp: com o PedroOS 1.65+, o objeto vira imagem pronta e só ela gira
	## e balança (bem mais leve). Sem items: redesenha (objetos com animação por dentro).
	func _obj_layer(par, drawer: Callable, depth: float, speed: float, items := [], amp := 0.16) -> void:
		if not items.is_empty() and par.has_method("_obj_layer"):
			par._obj_layer(drawer, items, depth, speed, amp, 0.12)
		elif par.has_method("_shine_layer"):
			par._shine_layer(drawer, depth, speed, 3)
		else:
			par._layer(drawer, depth, speed, 3)

	func _lumpy(c: Vector2, r: float, seed: float, n: int, wob: float, squash := 1.0) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in n:
			var a := TAU * k / n
			var rr := r * (1.0 + wob * sin(k * 2.3 + seed) + wob * 0.5 * sin(k * 5.1 + seed * 2.0))
			pts.append(c + Vector2(cos(a) * rr, sin(a) * rr * squash))
		return pts

	func _outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := 2.0) -> void:
		var p2 := pts.duplicate()
		p2.append(pts[0])
		ci.draw_polyline(p2, col, w)

	func _begin(ci: CanvasItem, g: Array, w: float, h: float, t: float, rot_amp := 0.16) -> void:
		var c := Vector2(g[0] * w, g[1] * h + sin(t * 0.7 + g[3]) * 0.12 * g[2])
		ci.draw_set_transform(c, sin(t * 0.5 + g[3]) * rot_amp, Vector2.ONE)

	# --- Ferro-velho: destroços de naves e satélites (casco com ferrugem)
	func _wrecks(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time, 0.3)
			var r: float = g[2]
			var metal := Color(0.32, 0.3, 0.33) if layer == 0 else Color(0.27, 0.25, 0.28)
			if int(g[3] * 10.0) % 2 == 0:   # pedaço de casco rasgado
				var hull := PackedVector2Array([Vector2(-r, -r * 0.4), Vector2(r * 0.6, -r * 0.5), Vector2(r, -r * 0.1), Vector2(r * 0.5, r * 0.1), Vector2(r * 0.8, r * 0.4), Vector2(-r * 0.3, r * 0.5), Vector2(-r * 0.6, r * 0.2)])
				ci.draw_colored_polygon(hull, metal)
				_outline(ci, hull, metal.lightened(0.3))
				for k in 4:   # rebites
					ci.draw_circle(Vector2(-r * 0.6 + k * r * 0.4, -r * 0.25), 2.5, metal.lightened(0.4))
				ci.draw_colored_polygon(_lumpy(Vector2(r * 0.1, r * 0.15), r * 0.25, g[3], 7, 0.2), Color(0.55, 0.28, 0.15))   # ferrugem
			else:   # satélite velho com painel solar quebrado
				ci.draw_rect(Rect2(-r * 0.3, -r * 0.3, r * 0.6, r * 0.6), metal)
				ci.draw_rect(Rect2(-r * 0.3, -r * 0.3, r * 0.6, r * 0.6), metal.lightened(0.3), false, 2.0)
				ci.draw_rect(Rect2(-r * 1.1, -r * 0.18, r * 0.75, r * 0.36), Color(0.15, 0.22, 0.4))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(r * 0.35, -r * 0.18), Vector2(r * 1.0, -r * 0.25), Vector2(r * 0.8, r * 0.2), Vector2(r * 0.35, r * 0.18)]), Color(0.15, 0.22, 0.4))
				for k in 3:
					ci.draw_line(Vector2(-r * 1.1 + k * r * 0.25, -r * 0.18), Vector2(-r * 1.1 + k * r * 0.25, r * 0.18), Color(0.35, 0.45, 0.7), 1.5)
				ci.draw_line(Vector2(0, -r * 0.3), Vector2(r * 0.1, -r * 0.8), metal.lightened(0.3), 2.0)
				ci.draw_circle(Vector2(r * 0.1, -r * 0.8), 3.0, Color(1.0, 0.4, 0.3) if int(par.time * 2.0 + g[3]) % 2 == 0 else Color(0.4, 0.15, 0.1))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Cometa: blocos de gelo sujo flutuando (mais escuros que os blocos que atacam)
	func _icebergs(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time, 0.25)
			var r: float = g[2]
			var pts := _lumpy(Vector2.ZERO, r, g[3], 7, 0.18)
			ci.draw_colored_polygon(pts, Color(0.2, 0.3, 0.42) if layer == 0 else Color(0.17, 0.26, 0.38))
			ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[2], Vector2.ZERO]), Color(0.3, 0.42, 0.56))   # face iluminada
			ci.draw_colored_polygon(PackedVector2Array([pts[4], pts[5], Vector2.ZERO]), Color(0.12, 0.18, 0.28))   # face na sombra
			_outline(ci, pts, Color(0.5, 0.65, 0.8))
			for k in 2:   # poeira escura do cometa
				ci.draw_circle(Vector2.from_angle(g[3] + k * 2.5) * r * 0.45, r * 0.12, Color(0.1, 0.12, 0.16))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Amônia: criaturas de gás (balões com fiapos) boiando na névoa
	func _gas_jellies(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time, 0.1)
			var r: float = g[2]
			var col := Color(0.45, 0.5, 0.15) if layer == 0 else Color(0.38, 0.42, 0.12)
			var dome := PackedVector2Array()
			for k in 13:
				var a := PI + PI * k / 12.0
				dome.append(Vector2(cos(a) * r, sin(a) * r * 0.8))
			ci.draw_colored_polygon(dome, col)
			_outline(ci, dome, col.lightened(0.35))
			for k in 5:   # fiapos ondulando
				var x: float = -r * 0.7 + k * r * 0.35
				var pts := PackedVector2Array()
				for j in 6:
					pts.append(Vector2(x + sin(par.time * 2.0 + j * 0.8 + k) * r * 0.08, j * r * 0.22))
				ci.draw_polyline(pts, Color(col.lightened(0.2), 0.8), 2.0)
			ci.draw_circle(Vector2(-r * 0.3, -r * 0.4), r * 0.14, Color(0.9, 1.0, 0.6, 0.5 + 0.3 * sin(par.time * 3.0 + g[3])))   # luzinha
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

