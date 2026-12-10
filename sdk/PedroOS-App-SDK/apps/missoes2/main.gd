extends VBoxContainer
## Pacote "Missões: Grupo 2" (PedroStore).
## Um PACOTE DE MISSÕES: a Nave procura apps com `static func mission_pack()`
## e junta as fases deles às de fábrica (PedroMission.levels()). O pacote traz:
##   - a fase bônus "Doces no Espaço" (entre o Grupo 1 e o Grupo 2): doces que
##     não atacam; cada um que explode solta docinhos para pegar; 40 s.
##   - 5 fases do Grupo 2, com mais inimigos que o Grupo 1;
##   - 6 alienígenas novos (espinho, bombinha, faísca, ninho, larva, verme),
##     5 doces e 5 chefões;
##   - 6 cenários em parallax (doces, vulcão, neon, selva, tempestade, vírus).
## A janela deste app só explica e abre a Nave no menu de missões.

static var _pack


static func app_info() -> Dictionary:
	return {"id": "missoes2", "title": "Missões: Grupo 2", "icon_label": "Missões 2",
		"size": Vector2(460, 420), "interaction": 1, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c - Vector2(24, 24), Vector2(48, 48)), Color(0.12, 0.03, 0.12))
	# donut + nave
	ci.draw_circle(c + Vector2(-6, 6), 13, Color(0.85, 0.55, 0.3))
	ci.draw_circle(c + Vector2(-6, 5), 11, Color(1.0, 0.5, 0.75))
	ci.draw_circle(c + Vector2(-6, 6), 4.5, Color(0.12, 0.03, 0.12))
	for k in 5:
		var a := TAU * k / 5.0
		ci.draw_rect(Rect2(c + Vector2(-6, 5) + Vector2.from_angle(a) * 8.0, Vector2(2, 2)), [Color.YELLOW, Color.CYAN, Color.WHITE][k % 3])
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(16, -16), c + Vector2(4, -4), c + Vector2(10, -2), c + Vector2(14, -10)]), Color(0.6, 0.9, 1.0))
	ci.draw_string(ThemeDB.fallback_font, c + Vector2(6, 20), "2", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.85, 0.3))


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
	t.text = "Missões: Grupo 2"
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color(1.0, 0.6, 0.85))
	add_child(t)
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = "Este pacote junta à Nave:\n\n• Fase bônus: Doces no Espaço\n• Vulcões de Plasma\n• Cidade Neon\n• Selva de Esporos\n• Tempestade Elétrica\n• Núcleo do Vírus\n\nAparecem no botão Missão da Nave, depois das 5 fases do Grupo 1. Power-ups caem dos inimigos grandes, dos chefões e de um ícone que leva muitos tiros seguidos."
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
	const LEVELS := [
		{"id": "g2_b", "group": "Bônus", "titulo": "Fase Bônus", "name": "Doces no Espaço", "theme": "doces",
			"color": Color(1.0, 0.6, 0.85), "bonus": true, "duration": 40.0, "rate": 0.55, "premio": 40,
			"spawn": ["donut", "cupcake", "pirulito", "jujuba", "bala"], "waves": [], "boss": ""},
		{"id": "g2_1", "group": "Grupo 2", "titulo": "Grupo 2 • Fase 1", "name": "Vulcões de Plasma", "theme": "vulcao",
			"color": Color(1.0, 0.55, 0.25), "boss": "verme_colossal",
			"waves": [["espinho", 4, "gosma", 4], ["espinho", 4, "bombinha", 4, "olhudo", 2], ["bombinha", 5, "espinho", 4, "mastigador", 3]]},
		{"id": "g2_2", "group": "Grupo 2", "titulo": "Grupo 2 • Fase 2", "name": "Cidade Neon", "theme": "neon",
			"color": Color(0.3, 1.0, 0.95), "boss": "rei_faisca",
			"waves": [["faisca", 4, "disquinho", 4], ["faisca", 4, "bombinha", 4, "disquinho", 3], ["faisca", 5, "espinho", 4, "mastigador", 3, "disquinho", 2]]},
		{"id": "g2_3", "group": "Grupo 2", "titulo": "Grupo 2 • Fase 3", "name": "Selva de Esporos", "theme": "selva",
			"color": Color(0.6, 1.0, 0.4), "boss": "mae_ninho",
			"waves": [["ninho", 2, "larva", 6, "gosma", 3], ["ninho", 2, "polvo", 2, "verme", 2, "larva", 4], ["ninho", 3, "verme", 3, "polvo", 2, "mastigador", 2, "larva", 4]]},
		{"id": "g2_4", "group": "Grupo 2", "titulo": "Grupo 2 • Fase 4", "name": "Tempestade Elétrica", "theme": "tempestade",
			"color": Color(0.95, 0.9, 0.35), "boss": "fortaleza_bomba",
			"waves": [["faisca", 4, "espinho", 4, "cristal", 2], ["verme", 3, "faisca", 4, "bombinha", 4], ["cristal", 4, "verme", 3, "espinho", 4, "faisca", 3]]},
		{"id": "g2_5", "group": "Grupo 2", "titulo": "Grupo 2 • Fase 5", "name": "Núcleo do Vírus", "theme": "virus",
			"color": Color(1.0, 0.3, 0.35), "boss": "pedrovirus",
			"waves": [["bombinha", 5, "faisca", 4, "larva", 6], ["verme", 3, "ninho", 2, "espinho", 5, "olhudo", 3], ["verme", 3, "faisca", 4, "bombinha", 5, "polvo", 2, "mastigador", 3]]},
	]

	const TYPES := {
		"espinho": {"hp": 3, "r": 15.0, "speed": 170.0, "score": 20, "shoot": 0.0},
		"bombinha": {"hp": 2, "r": 13.0, "speed": 115.0, "score": 15, "shoot": 0.0},
		"faisca": {"hp": 2, "r": 12.0, "speed": 0.0, "score": 25, "shoot": 0.0},
		"ninho": {"hp": 7, "r": 22.0, "speed": 30.0, "score": 40, "shoot": 0.0, "big": true},
		"larva": {"hp": 1, "r": 8.0, "speed": 150.0, "score": 5, "shoot": 0.0},
		"verme": {"hp": 6, "r": 14.0, "speed": 125.0, "score": 35, "shoot": 0.0, "big": true},
		"donut": {"hp": 2, "r": 20.0, "speed": 55.0, "score": 5, "shoot": 0.0, "harmless": true},
		"cupcake": {"hp": 2, "r": 18.0, "speed": 60.0, "score": 5, "shoot": 0.0, "harmless": true},
		"pirulito": {"hp": 1, "r": 17.0, "speed": 70.0, "score": 5, "shoot": 0.0, "harmless": true},
		"jujuba": {"hp": 1, "r": 14.0, "speed": 90.0, "score": 5, "shoot": 0.0, "harmless": true},
		"bala": {"hp": 1, "r": 13.0, "speed": 110.0, "score": 5, "shoot": 0.0, "harmless": true},
	}

	const BOSSES := {
		"verme_colossal": {"name": "Verme Colossal", "hp": 80, "r": 40.0, "score": 1200},
		"rei_faisca": {"name": "Rei Faísca", "hp": 90, "r": 40.0, "score": 1300},
		"mae_ninho": {"name": "Mãe Ninho", "hp": 100, "r": 50.0, "score": 1400},
		"fortaleza_bomba": {"name": "Fortaleza Bomba", "hp": 110, "r": 54.0, "score": 1500},
		"pedrovirus": {"name": "PedroVírus", "hp": 130, "r": 44.0, "score": 2000},
	}

	const COLORS := {
		"espinho": Color(1.0, 0.35, 0.25), "bombinha": Color(1.0, 0.6, 0.2), "faisca": Color(1.0, 0.95, 0.3),
		"ninho": Color(0.75, 0.55, 0.3), "larva": Color(0.75, 1.0, 0.6), "verme": Color(0.95, 0.5, 0.7),
		"donut": Color(1.0, 0.5, 0.75), "cupcake": Color(1.0, 0.75, 0.85), "pirulito": Color(0.6, 0.9, 1.0),
		"jujuba": Color(0.5, 1.0, 0.5), "bala": Color(1.0, 0.85, 0.3),
		"verme_colossal": Color(0.95, 0.45, 0.65), "rei_faisca": Color(1.0, 0.95, 0.3), "mae_ninho": Color(0.8, 0.6, 0.35),
		"fortaleza_bomba": Color(1.0, 0.55, 0.2), "pedrovirus": Color(1.0, 0.25, 0.3),
	}

	const THEMES := ["doces", "vulcao", "neon", "selva", "tempestade", "virus"]

	var _it := {}   ## formas sorteadas por cenário
	var _lib = null   ## PedroDraw do sistema (bolinha e lote de triângulos), se existir

	## Desenho em lote do PedroOS 1.32+. Em versões antigas cai no desenho direto.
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

	## Várias linhas numa chamada só: cada item é [a, b, cor, largura].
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
		return {"id": "missoes2", "nome": "Missões: Grupo 2", "ordem": 2}

	func levels() -> Array:
		return LEVELS

	func enemy_types() -> Dictionary:
		return TYPES

	func bosses() -> Dictionary:
		return BOSSES

	func themes() -> Array:
		return THEMES

	func color_of(type: String):
		return COLORS.get(type, null)

	# ------------------------------------------------------------ comportamento

	func update_enemy(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> void:
		var info: Dictionary = TYPES[e.type]
		var sp: float = info.speed
		var to_ship: Vector2 = ship - e.pos
		e.cool -= delta
		match e.type:
			"espinho":
				e.spin += delta * 5.0
				if e.vel.length() < 1.0:
					e.vel = Vector2.from_angle(e.seed) * sp
				e.vel = e.vel.normalized() * sp
				var a := area.grow(-e.r - 2.0)
				if (e.pos.x <= a.position.x or e.pos.x >= a.end.x or e.pos.y <= a.position.y or e.pos.y >= a.end.y) and e.cool <= 0.0 and e.t > 1.0:
					e.cool = 0.7   # quicou na borda: espeta para 4 lados
					for k in 4:
						m._shoot(e.pos, Vector2.from_angle(PI / 4.0 + k * PI / 2.0) * 190.0, Color(1.0, 0.45, 0.3), 5.0)
			"bombinha":
				e.vel = e.vel.lerp(to_ship.normalized() * sp, minf(1.0, delta * 2.0))
				if to_ship.length() < 46.0 and e.t > 1.0 and m.ship_alive():
					var i: int = m.enemies.find(e)
					if i >= 0:
						m._kill(i)   # chegou perto: explode
			"faisca":
				e.vel = Vector2.ZERO
				e.goal_t -= delta
				if e.goal_t <= 0.0 and e.t > 0.6:
					e.goal_t = 1.8
					m.world.spawn_explosion(e.pos, 0.4)
					e.pos = Vector2(m.rng.randf_range(area.position.x + 40, area.end.x - 40), m.rng.randf_range(area.position.y + 40, area.end.y - 40))
					e.cool = 0.35
					e.fired = false
				if not e.get("fired", true) and e.cool <= 0.0 and m.ship_alive():
					e.fired = true
					m._shoot(e.pos, to_ship.normalized() * 300.0, Color(1.0, 1.0, 0.5), 4.0)
			"ninho":
				e.vel = e.vel.lerp(Vector2.from_angle(m.time * 0.4 + e.seed) * sp, delta)
				if e.cool <= 0.0 and e.t > 1.5:
					e.cool = 3.5
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						var l: Dictionary = m.spawn_enemy("larva", e.pos + Vector2(0, e.r), 0.0)
						l.t = 0.5
			"larva":
				var dir := to_ship.normalized()
				e.vel = e.vel.lerp((dir + dir.orthogonal() * sin(m.time * 8.0 + e.seed) * 0.6) * sp, minf(1.0, delta * 3.0))
			"verme":
				var dir := to_ship.normalized()
				e.vel = e.vel.lerp((dir + dir.orthogonal() * sin(m.time * 2.5 + e.seed) * 0.9).normalized() * sp, minf(1.0, delta * 2.0))
				_trail(e, 8, 9.0)
			_:   # doces: flutuam e giram devagar
				e.spin += delta * 1.5
				e.vel = e.vel.rotated(sin(m.time + e.seed) * delta * 0.8)
				e.vel = e.vel.normalized() * sp

	## Guarda posições passadas para desenhar o corpo em gomos.
	func _trail(e: Dictionary, n: int, gap: float) -> void:
		var tr: Array = e.trail
		if tr.is_empty() or tr[0].distance_to(e.pos) > gap:
			tr.push_front(e.pos)
			if tr.size() > n:
				tr.pop_back()

	func on_kill(m, e: Dictionary) -> void:
		match e.type:
			"bombinha":
				for k in 8:
					m._shoot(e.pos, Vector2.from_angle(TAU * k / 8.0) * 170.0, Color(1.0, 0.6, 0.2), 5.0)
			"ninho":
				for k in 3:
					if m.enemies.size() < PedroMission.MAX_ENEMIES:
						var l: Dictionary = m.spawn_enemy("larva", e.pos, 0.0)
						l.t = 0.5
			"donut", "cupcake", "pirulito", "jujuba", "bala":
				var n: int = {"donut": 10, "cupcake": 9, "pirulito": 7, "jujuba": 6, "bala": 6}[e.type]
				for k in n:
					m.spawn_pickup("doce", e.pos, 10, Vector2.from_angle(m.rng.randf() * TAU) * m.rng.randf_range(80.0, 200.0))

	func update_boss(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2, rate: float, to_ship: Vector2) -> void:
		var c := area.get_center()
		match e.type:
			"verme_colossal":
				e.goal = c + Vector2(sin(m.time * 0.7) * area.size.x * 0.35, sin(m.time * 1.3) * area.size.y * 0.25)
				_trail(e, 12, 22.0)
				if e.cool <= 0.0:
					e.cool = 2.2
					for k in 10:
						m._shoot(e.pos, Vector2.from_angle(TAU * k / 10.0 + e.spin) * 170.0, Color(0.95, 0.5, 0.7), 6.0)
				if e.cool2 <= 0.0:
					e.cool2 = 6.0
					for k in 2:
						if m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("bombinha", e.pos, 0.0).t = 0.4
			"rei_faisca":
				e.goal_t = e.get("goal_t", 0.0) - delta
				if e.goal_t <= 0.0:
					m.world.spawn_explosion(e.pos, 1.2)
					e.pos = Vector2(m.rng.randf_range(area.position.x + 90, area.end.x - 90), m.rng.randf_range(area.position.y + 70, c.y))
					e.goal = e.pos
					e.goal_t = 3.5
					e.flash = 0.2
				if e.cool <= 0.0:
					e.cool = 3.2
					m.lasers.append({"from": e.pos, "dir": to_ship, "t": 0.0, "warn": 0.8, "dur": 0.5, "hit_windows": false, "owner": e})
					if e.phase == 2:
						m.lasers.append({"from": e.pos, "dir": to_ship.rotated(-0.5), "t": 0.0, "warn": 0.8, "dur": 0.5, "hit_windows": false, "owner": e})
						m.lasers.append({"from": e.pos, "dir": to_ship.rotated(0.5), "t": 0.0, "warn": 0.8, "dur": 0.5, "hit_windows": false, "owner": e})
				if e.cool2 <= 0.0:
					e.cool2 = 1.3
					for a in [-0.15, 0.0, 0.15]:
						m._shoot(e.pos, to_ship.rotated(a) * 280.0, Color(1.0, 1.0, 0.5), 4.0)
			"mae_ninho":
				e.goal = Vector2(c.x + sin(m.time * 0.35) * area.size.x * 0.3, area.position.y + e.r + 40.0)
				if e.cool <= 0.0:
					e.cool = 2.0
					for k in range(-3, 4):
						m._shoot(e.pos, to_ship.rotated(k * 0.16) * 190.0, Color(0.8, 0.65, 0.35), 6.0)
				if e.cool2 <= 0.0:
					e.cool2 = 3.0
					for k in 3:
						if m.enemies.size() < PedroMission.MAX_ENEMIES:
							m.spawn_enemy("larva", e.pos + Vector2(-30 + 30 * k, e.r), 0.0).t = 0.5
			"fortaleza_bomba":
				e.goal = Vector2(c.x + sin(m.time * 0.45) * area.size.x * 0.38, area.position.y + e.r + 30.0)
				if e.cool <= 0.0:
					e.cool = 1.6
					for k in 12:
						m._shoot(e.pos, Vector2.from_angle(TAU * k / 12.0 + e.spin * 2.0) * 160.0, Color(1.0, 0.6, 0.25), 6.0)
				if e.cool2 <= 0.0:
					e.cool2 = 4.0
					for k in (3 if e.phase == 2 else 2):
						if m.enemies.size() < PedroMission.MAX_ENEMIES:
							var b: Dictionary = m.spawn_enemy("bombinha", e.pos + Vector2(-40 + 40 * k, 20), 0.0)
							b.t = 0.4
			"pedrovirus":
				e.goal_t = e.get("goal_t", 0.0) - delta
				if e.goal_t <= 0.0:
					m.world.spawn_explosion(e.pos, 1.0)
					e.pos = Vector2(m.rng.randf_range(area.position.x + 90, area.end.x - 90), m.rng.randf_range(area.position.y + 70, area.end.y - 120))
					e.goal = e.pos
					e.goal_t = 3.0
					e.flash = 0.2
				if e.cool <= 0.0:   # espiral sem parar
					e.cool = 0.14
					var a: float = m.time * 2.4
					m._shoot(e.pos, Vector2.from_angle(a) * 170.0, Color(1.0, 0.3, 0.35), 5.0)
					if e.phase == 2:
						m._shoot(e.pos, Vector2.from_angle(a + PI) * 170.0, Color(1.0, 0.3, 0.35), 5.0)
				if e.cool2 <= 0.0:
					e.cool2 = 3.5
					if e.phase == 2:
						for k in 2:
							if m.enemies.size() < PedroMission.MAX_ENEMIES:
								m.spawn_enemy("faisca", e.pos, 0.0).t = 0.4
					for k in 4:
						m.lasers.append({"from": e.pos, "dir": Vector2.from_angle(k * PI / 2.0 + PI / 4.0), "t": 0.0, "warn": 0.9, "dur": 0.4, "hit_windows": false, "owner": e})

	# ------------------------------------------------------------ desenho

	func draw_enemy(ci: CanvasItem, e: Dictionary, c: Vector2, ship: Vector2, m) -> void:
		var hit: float = clampf(e.flash / 0.12, 0.0, 1.0)
		var r: float = e.r
		var t: float = m.time
		var look: Vector2 = (ship - c).normalized() if ship.distance_to(c) > 1.0 else Vector2.DOWN
		var col: Color = (COLORS.get(e.type, Color.WHITE) as Color).lerp(Color.WHITE, hit)
		match e.type:
			"espinho":
				_spiky(ci, c, r, e.spin, col, 12)
				_eyes(ci, c + Vector2(0, -2), r * 0.32, r * 0.2, look, true)
			"bombinha":
				var near: bool = ship.distance_to(c) < 120.0 and int(t * 10.0) % 2 == 0
				ci.draw_circle(c, r, Color(0.15, 0.12, 0.18).lerp(Color(1, 0.2, 0.2), 0.6 if near else 0.0).lerp(Color.WHITE, hit))
				ci.draw_circle(c + Vector2(-r * 0.35, -r * 0.35), r * 0.25, Color(1, 1, 1, 0.25))
				ci.draw_line(c + Vector2(r * 0.5, -r * 0.7), c + Vector2(r * 0.9, -r * 1.2), Color(0.8, 0.7, 0.5), 2.0)
				ci.draw_circle(c + Vector2(r * 0.9, -r * 1.2), 3.0 + sin(t * 20.0) * 1.5, Color(1.0, 0.8, 0.2))
				_eyes(ci, c, r * 0.3, r * 0.18, look, true)
			"faisca":
				for k in 6:
					var a: float = TAU * k / 6.0 + t * 4.0
					var p0 := c + Vector2.from_angle(a) * r * 0.4
					var p1 := c + Vector2.from_angle(a + 0.3) * r * 0.9
					var p2 := c + Vector2.from_angle(a - 0.1) * r * 1.4
					ci.draw_polyline(PackedVector2Array([p0, p1, p2]), Color(col, 0.9), 2.0)
				ci.draw_circle(c, r * 0.55, col)
				ci.draw_circle(c, r * 0.3, Color.WHITE)
			"ninho":
				ci.draw_colored_polygon(_blob(c, r, t, e.seed, 0.08), col.darkened(0.3))
				for k in 4:
					var hp := c + Vector2.from_angle(e.seed + k * 1.6) * r * 0.5
					ci.draw_circle(hp, r * 0.18, Color(0.15, 0.08, 0.05))
					if int(t * 2.0 + k) % 3 == 0:
						ci.draw_circle(hp, r * 0.08, Color(1.0, 0.9, 0.4))
			"larva":
				for k in 3:
					ci.draw_circle(c - e.vel.normalized() * k * r * 0.8, r * (1.0 - k * 0.2), col.darkened(k * 0.15))
				ci.draw_circle(c + e.vel.normalized() * r * 0.4, r * 0.25, Color.BLACK)
			"verme", "verme_colossal":
				var tr: Array = e.trail
				for k in range(tr.size() - 1, -1, -1):
					var seg: Vector2 = tr[k] - (m.world.fx_layer.get_global_rect().position if m.world else Vector2.ZERO)
					var sr: float = r * (1.0 - float(k) / (tr.size() + 2) * 0.6)
					ci.draw_circle(seg, sr, col.darkened(0.1 + 0.03 * k))
					ci.draw_circle(seg, sr * 0.6, col.lightened(0.15))
				ci.draw_circle(c, r, col)
				var d: Vector2 = e.vel.normalized() if e.vel.length() > 1.0 else look
				for side in [-1.0, 1.0]:   # mandíbulas
					var b: Vector2 = c + d * r * 0.7 + d.orthogonal() * side * r * 0.5
					ci.draw_line(b, b + d * r * 0.6 - d.orthogonal() * side * r * (0.3 + 0.2 * sin(t * 8.0)), Color(0.3, 0.1, 0.2), 3.0)
				_eyes(ci, c - d * r * 0.1, r * 0.35, r * 0.22, look, e.boss)
				if e.boss:
					for k in 5:
						var a: float = d.angle() + PI + (k - 2) * 0.4
						ci.draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a - 0.12) * r, c + Vector2.from_angle(a) * r * 1.5, c + Vector2.from_angle(a + 0.12) * r]), Color(1.0, 0.85, 0.3))
			"rei_faisca":
				for k in 10:
					var a: float = TAU * k / 10.0 + t * 2.0
					ci.draw_polyline(PackedVector2Array([c + Vector2.from_angle(a) * r * 0.5, c + Vector2.from_angle(a + 0.2) * r * 1.0, c + Vector2.from_angle(a - 0.1) * r * 1.5]), Color(col, 0.85), 3.0)
				ci.draw_circle(c, r * 0.65, col)
				ci.draw_circle(c, r * 0.4, Color.WHITE)
				_eyes(ci, c, r * 0.3, r * 0.15, look, true)
				var crown := PackedVector2Array()
				for k in 7:
					crown.append(c + Vector2(-r * 0.5 + r * k / 6.0, -r * 0.7 - (r * 0.35 if k % 2 == 0 else 0.1)))
				crown.append(c + Vector2(r * 0.5, -r * 0.55))
				crown.append(c + Vector2(-r * 0.5, -r * 0.55))
				ci.draw_colored_polygon(crown, Color(1.0, 0.7, 0.2))
			"mae_ninho":
				ci.draw_colored_polygon(_blob(c, r, t, e.seed, 0.06), col.darkened(0.25))
				for k in 7:
					var ep := c + Vector2.from_angle(e.seed + k * 0.9) * r * (0.35 + 0.3 * (k % 2))
					ci.draw_circle(ep, r * 0.13, Color.WHITE)
					ci.draw_circle(ep + look * r * 0.04, r * 0.07, Color.BLACK)
			"fortaleza_bomba":
				ci.draw_circle(c, r, Color(0.18, 0.14, 0.2).lerp(Color.WHITE, hit))
				for k in 6:   # canhões
					var a: float = TAU * k / 6.0 + e.spin
					ci.draw_line(c + Vector2.from_angle(a) * r * 0.8, c + Vector2.from_angle(a) * r * 1.25, Color(0.4, 0.35, 0.45), 8.0)
				ci.draw_circle(c + Vector2(-r * 0.35, -r * 0.35), r * 0.25, Color(1, 1, 1, 0.2))
				ci.draw_line(c + Vector2(0, -r), c + Vector2(r * 0.3, -r * 1.4), Color(0.8, 0.7, 0.5), 3.0)
				ci.draw_circle(c + Vector2(r * 0.3, -r * 1.4), 5.0 + sin(t * 18.0) * 2.0, Color(1.0, 0.8, 0.2))
				_eyes(ci, c, r * 0.3, r * 0.15, look, true)
			"pedrovirus":
				var g := 4.0 if int(t * 12.0) % 5 == 0 else 0.0   # glitch
				ci.draw_rect(Rect2(c - Vector2(r, r) * 0.8 + Vector2(g, 0), Vector2(r, r) * 1.6), col.darkened(0.5))
				ci.draw_rect(Rect2(c - Vector2(r, r) * 0.8 - Vector2(g, 0), Vector2(r, r) * 1.6), Color(col, 0.6), false, 3.0)
				for k in 6:
					var y := c.y - r * 0.7 + k * r * 0.28
					ci.draw_line(Vector2(c.x - r * 0.7, y), Vector2(c.x - r * 0.7 + fmod(k * 37.0 + t * 90.0, r * 1.4), y), Color(1, 0.6, 0.6, 0.5), 2.0)
				ci.draw_string(ThemeDB.fallback_font, c + Vector2(-r * 0.5, r * 0.15), ":(", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.8), Color.WHITE)
			"donut":
				ci.draw_circle(c, r, Color(0.85, 0.55, 0.3).lerp(Color.WHITE, hit))
				ci.draw_colored_polygon(_blob(c, r * 0.88, t, e.seed, 0.06), col)
				ci.draw_circle(c, r * 0.32, Color(0.1, 0.05, 0.12))
				for k in 8:
					var a: float = e.spin + k * 0.8
					ci.draw_rect(Rect2(c + Vector2.from_angle(a) * r * 0.62, Vector2(3, 3)), [Color.YELLOW, Color.CYAN, Color.WHITE, Color(0.5, 1, 0.5)][k % 4])
				_smile(ci, c + Vector2(0, r * 0.45), r)
			"cupcake":
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, 0), c + Vector2(r * 0.7, 0), c + Vector2(r * 0.5, r * 0.9), c + Vector2(-r * 0.5, r * 0.9)]), Color(0.5, 0.75, 1.0).lerp(Color.WHITE, hit))
				for k in 3:
					ci.draw_circle(c + Vector2(0, -r * 0.2 * k), r * (0.75 - k * 0.2), col.lightened(k * 0.1))
				ci.draw_circle(c + Vector2(0, -r * 0.85), r * 0.18, Color(0.9, 0.1, 0.2))
				_eyes(ci, c + Vector2(0, -r * 0.05), r * 0.25, r * 0.12, look, false)
			"pirulito":
				ci.draw_line(c, c + Vector2(0, r * 1.8), Color(0.95, 0.95, 0.95), 3.0)
				ci.draw_circle(c, r, Color.WHITE.lerp(col, 0.2))
				var pts := PackedVector2Array()
				for k in 30:
					pts.append(c + Vector2.from_angle(e.spin + k * 0.55) * r * (k / 30.0))
				ci.draw_polyline(pts, Color(1.0, 0.35, 0.55), 3.0)
			"jujuba":
				var g2 := Color(col, 0.75)
				ci.draw_circle(c + Vector2(0, r * 0.25), r * 0.7, g2)
				ci.draw_circle(c + Vector2(0, -r * 0.45), r * 0.5, g2)
				ci.draw_circle(c + Vector2(-r * 0.4, -r * 0.85), r * 0.2, g2)
				ci.draw_circle(c + Vector2(r * 0.4, -r * 0.85), r * 0.2, g2)
				ci.draw_circle(c + Vector2(-r * 0.6, r * 0.05), r * 0.22, g2)
				ci.draw_circle(c + Vector2(r * 0.6, r * 0.05), r * 0.22, g2)
				_eyes(ci, c + Vector2(0, -r * 0.5), r * 0.18, r * 0.09, look, false)
			"bala":
				var d := Vector2.from_angle(e.spin)
				var n := d.orthogonal()
				ci.draw_colored_polygon(PackedVector2Array([c + d * r * 0.5, c + d * r * 1.1 + n * r * 0.5, c + d * r * 1.1 - n * r * 0.5]), col.lightened(0.3))
				ci.draw_colored_polygon(PackedVector2Array([c - d * r * 0.5, c - d * r * 1.1 + n * r * 0.5, c - d * r * 1.1 - n * r * 0.5]), col.lightened(0.3))
				ci.draw_circle(c, r * 0.6, col)
				ci.draw_line(c - n * r * 0.5, c + n * r * 0.5, Color(1, 1, 1, 0.6), 2.0)

	func _eyes(ci: CanvasItem, c: Vector2, gap: float, er: float, look: Vector2, angry: bool) -> void:
		for sx in [-1.0, 1.0]:
			var p := c + Vector2(sx * gap, 0)
			ci.draw_circle(p, er, Color.WHITE)
			ci.draw_circle(p + look * er * 0.4, er * 0.5, Color.BLACK)
			if angry:
				ci.draw_line(p + Vector2(-er * sx, -er * 1.3), p + Vector2(er * sx, -er * 0.8), Color.BLACK, 2.0)

	func _smile(ci: CanvasItem, c: Vector2, r: float) -> void:
		ci.draw_arc(c - Vector2(0, r * 0.2), r * 0.2, 0.3, PI - 0.3, 8, Color(0.3, 0.1, 0.15), 2.0)

	func _spiky(ci: CanvasItem, c: Vector2, r: float, spin: float, col: Color, n: int) -> void:
		var pts := PackedVector2Array()
		for k in n * 2:
			pts.append(c + Vector2.from_angle(spin + k * PI / n) * (r * 1.3 if k % 2 == 0 else r * 0.8))
		ci.draw_colored_polygon(pts, col)
		ci.draw_circle(c, r * 0.75, col.darkened(0.2))

	func _blob(c: Vector2, r: float, t: float, seed: float, wob: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 16:
			var a := TAU * k / 16.0
			pts.append(c + Vector2.from_angle(a) * r * (1.0 + wob * sin(t * 3.0 + k * 1.3 + seed)))
		return pts

	# ------------------------------------------------------------ cenários (Parallax2D da Nave)

	func build_parallax(par, th: String) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(th)
		var it := {}
		match th:
			"doces":
				it.sprinkles = _pts(rng, 120)
				it.clouds = [_blobs(rng, 9, 0.7, 60.0, 110.0), _blobs(rng, 12, 0.82, 50.0, 90.0)]
				it.confetti = _pts(rng, 50)
				_it[th] = it
				par._layer(_sky.bind(Color(0.35, 0.12, 0.35), Color(0.95, 0.55, 0.75), "doces"))
				par._layer(_sprinkles.bind(th), 0.08, 6.0)
				it.obj = [_objs(rng, 6, 0.08, 0.45, 26.0, 44.0), _objs(rng, 4, 0.15, 0.5, 48.0, 76.0)]
				_obj_layer(par, _candy_planets.bind(th, 0, par), 0.12, 10.0, it.obj[0], 0.16)
				_obj_layer(par, _candy_planets.bind(th, 1, par), 0.3, 10.0, it.obj[1], 0.16)
				par._layer(_clouds.bind(th, 0, Color(1.0, 0.75, 0.9)), 0.3, 10.0, 0, true)
				par._layer(_clouds.bind(th, 1, Color(0.75, 0.85, 1.0)), 0.75, 10.0, 0, true)
				par._layer(_confetti.bind(th, par), 0.6, 0.0, 2)
			"vulcao":
				it.peaks = [_peaks(rng, 6, 0.45, 0.6), _peaks(rng, 9, 0.6, 0.35)]
				it.embers = _pts(rng, 50)
				_it[th] = it
				par._layer(_sky.bind(Color(0.1, 0.02, 0.02), Color(0.45, 0.1, 0.05), "vulcao"))
				par._layer(par._stars.bind(Color(1.0, 0.7, 0.5)), 0.08, 5.0)
				it.obj = [_objs(rng, 8, 0.06, 0.4, 16.0, 30.0), _objs(rng, 5, 0.1, 0.45, 34.0, 58.0)]
				_obj_layer(par, _magma_rocks.bind(th, 0, par), 0.15, 12.0)
				_obj_layer(par, _magma_rocks.bind(th, 1, par), 0.4, 12.0)
				par._layer(_volcanoes.bind(th, 0, Color(0.2, 0.05, 0.05)), 0.3, 12.0, 0, true)
				par._layer(_volcanoes.bind(th, 1, Color(0.08, 0.02, 0.03)), 0.8, 12.0, 0, true)
				par._layer(_embers.bind(th, par), 0.6, 0.0, 2)
			"neon":
				it.city = [_buildings(rng, 18, 0.35), _buildings(rng, 14, 0.5), _buildings(rng, 10, 0.65)]
				it.cars = _pts(rng, 14)
				_it[th] = it
				par._layer(_sky.bind(Color(0.06, 0.02, 0.15), Color(0.35, 0.05, 0.35), "neon"))
				par._layer(par._stars.bind(Color(0.8, 0.9, 1.0)), 0.08, 6.0)
				it.obj = [_objs(rng, 6, 0.06, 0.3, 32.0, 46.0), _objs(rng, 4, 0.08, 0.32, 36.0, 54.0)]
				_obj_layer(par, _neon_signs.bind(th, 0, par), 0.15, 16.0)
				par._layer(_city.bind(th, 0, Color(0.12, 0.05, 0.25)), 0.25, 16.0, 0, true)
				par._layer(_cars.bind(th, par), 0.45, 0.0, 2)
				par._layer(_city.bind(th, 1, Color(0.08, 0.03, 0.18)), 0.55, 16.0, 0, true)
				par._layer(_city.bind(th, 2, Color(0.04, 0.01, 0.1)), 0.9, 16.0, 0, true)
			"selva":
				it.trees = [_pts(rng, 10), _pts(rng, 5)]
				it.spores = _pts(rng, 60)
				_it[th] = it
				par._layer(_sky.bind(Color(0.0, 0.08, 0.1), Color(0.05, 0.25, 0.2), "selva"))
				par._layer(par._stars.bind(Color(0.7, 1.0, 0.8)), 0.08, 4.0)
				it.obj = [_objs(rng, 8, 0.06, 0.4, 14.0, 26.0), _objs(rng, 5, 0.1, 0.42, 30.0, 50.0)]
				_obj_layer(par, _spore_pods.bind(th, 0, par), 0.15, 9.0)
				_obj_layer(par, _spore_pods.bind(th, 1, par), 0.4, 9.0)
				par._layer(_shroom_trees.bind(th, 0, Color(0.1, 0.3, 0.25), 0.55), 0.3, 9.0, 0, true)
				par._layer(_shroom_trees.bind(th, 1, Color(0.05, 0.18, 0.15), 0.45), 0.75, 9.0, 0, true)
				par._layer(_spores.bind(th, par), 0.6, 0.0, 2)
			"tempestade":
				it.clouds = [_blobs(rng, 10, 0.2, 80.0, 140.0), _blobs(rng, 12, 0.35, 60.0, 110.0)]
				it.rain = _pts(rng, 70)
				it.hills = _peaks(rng, 12, 0.8, 0.15)
				_it[th] = it
				par._layer(_sky.bind(Color(0.04, 0.03, 0.12), Color(0.15, 0.12, 0.3), "tempestade"))
				par._layer(_lightning.bind(th, par), 0.0, 0.0, 2)
				par._layer(_clouds.bind(th, 0, Color(0.18, 0.16, 0.32)), 0.2, 14.0)
				par._layer(_clouds.bind(th, 1, Color(0.12, 0.1, 0.24)), 0.45, 14.0)
				it.obj = [_objs(rng, 5, 0.2, 0.5, 30.0, 46.0), _objs(rng, 3, 0.25, 0.55, 55.0, 85.0)]
				_obj_layer(par, _sky_islands.bind(th, 0, par), 0.25, 14.0, it.obj[0], 0.06)
				_obj_layer(par, _sky_islands.bind(th, 1, par), 0.5, 14.0, it.obj[1], 0.06)
				par._layer(_volcanoes.bind(th, -1, Color(0.06, 0.05, 0.12)), 0.85, 14.0, 0, true)
				par._layer(_rain.bind(th, par), 0.6, 0.0, 2)
			"virus":
				it.towers = [_buildings(rng, 16, 0.4), _buildings(rng, 11, 0.6)]
				it.bits = _pts(rng, 70)
				_it[th] = it
				par._layer(_sky.bind(Color(0.05, 0.0, 0.0), Color(0.25, 0.02, 0.05), "virus"))
				par._layer(_grid, 0.0, 0.0)
				it.obj = [_objs(rng, 8, 0.06, 0.45, 16.0, 28.0), _objs(rng, 5, 0.1, 0.5, 32.0, 54.0)]
				_obj_layer(par, _cells.bind(th, 0, par), 0.15, 12.0, it.obj[0], 0.3)
				_obj_layer(par, _cells.bind(th, 1, par), 0.4, 12.0, it.obj[1], 0.3)
				par._layer(_city.bind(th, 0, Color(0.2, 0.02, 0.05), true), 0.3, 12.0, 0, true)
				par._layer(_city.bind(th, 1, Color(0.1, 0.0, 0.02), true), 0.8, 12.0, 0, true)
				par._layer(_bits.bind(th, par), 0.6, 0.0, 2)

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

	func _buildings(rng: RandomNumberGenerator, n: int, hmax: float) -> Array:
		var a := []
		var x := 0.0
		for i in n:
			var w := rng.randf_range(0.6, 1.4) / n
			a.append([x, w * 0.85, rng.randf_range(hmax * 0.4, hmax), rng.randi()])
			x += w
		return a

	# desenhos de cada camada
	func _sky(ci: CanvasItem, w: float, h: float, top: Color, bottom: Color, th: String) -> void:
		ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h + 420), Vector2(0, h + 420)]), PackedColorArray([top, top, bottom, bottom]))
		match th:
			"doces":   # planeta donut e lua pirulito
				var p := Vector2(w * 0.75, h * 0.25)
				ci.draw_circle(p, 70, Color(0.85, 0.55, 0.3))
				ci.draw_circle(p + Vector2(0, -6), 62, Color(1.0, 0.6, 0.85))
				ci.draw_circle(p, 22, top.lerp(bottom, 0.25))
				var q := Vector2(w * 0.2, h * 0.18)
				ci.draw_circle(q, 26, Color(1, 1, 1, 0.9))
				for k in 4:
					ci.draw_arc(q, 6.0 + k * 5.0, k, k + PI * 1.4, 12, Color(1.0, 0.35, 0.55), 3.0)
			"vulcao":
				ci.draw_circle(Vector2(w * 0.7, h * 0.2), 40, Color(1.0, 0.45, 0.15, 0.5))
				ci.draw_circle(Vector2(w * 0.7, h * 0.2), 28, Color(1.0, 0.7, 0.3))
			"neon":
				ci.draw_circle(Vector2(w * 0.5, h * 0.55), 160, Color(1.0, 0.3, 0.7, 0.18))
				for k in 6:   # sol riscado
					ci.draw_rect(Rect2(w * 0.5 - 150, h * 0.42 + k * 14.0, 300, 6), Color(1.0, 0.45, 0.6, 0.25))
			"virus":
				ci.draw_circle(Vector2(w * 0.3, h * 0.25), 50, Color(1.0, 0.15, 0.2, 0.25))

	func _sprinkles(ci: CanvasItem, w: float, h: float, th: String) -> void:
		var cols := [Color.YELLOW, Color(0.5, 1, 1), Color.WHITE, Color(0.6, 1, 0.5), Color(1, 0.6, 0.9)]
		for p in _it[th].sprinkles:
			var pos: Vector2 = Vector2(p[0].x * w, p[0].y * h * 1.4 - h * 0.2)
			var d: Vector2 = Vector2.from_angle(p[2]) * 4.0
			ci.draw_line(pos - d, pos + d, Color(cols[p[3]], 0.7), 2.0)

	func _clouds(ci: CanvasItem, w: float, h: float, th: String, layer: int, col: Color) -> void:
		for b in _it[th].clouds[layer]:
			var p: Vector2 = Vector2(b[0] * w, b[1] * h)
			ci.draw_circle(p, b[2], col)
			ci.draw_circle(p + Vector2(b[2] * 0.8, b[2] * 0.2), b[2] * 0.7, col)
			ci.draw_circle(p + Vector2(-b[2] * 0.8, b[2] * 0.25), b[2] * 0.65, col)
			if th == "doces":
				ci.draw_rect(Rect2(p.x - b[2] * 1.4, p.y + b[2] * 0.3, b[2] * 2.8, h + 420), col)

	func _confetti(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var cols := [Color.YELLOW, Color(0.5, 1, 1), Color.WHITE, Color(0.6, 1, 0.5), Color(1, 0.6, 0.9)]
		for p in _it[th].confetti:
			var y: float = fposmod(p[0].y * (h + 400) + par.time * 40.0 * p[1], h + 400) - 200
			var x: float = p[0].x * w + sin(par.time * 2.0 + p[2]) * 10.0
			ci.draw_rect(Rect2(x, y, 4, 7), Color(cols[p[3]], 0.8))

	func _volcanoes(ci: CanvasItem, w: float, h: float, th: String, layer: int, col: Color) -> void:
		var list: Array = _it[th].hills if layer < 0 else _it[th].peaks[layer]
		for v in list:
			var x: float = v[0] * w
			var base: float = h * v[1]
			var top: float = base - v[2] * h
			var hw: float = v[3] * w
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - hw * 1.6, h + 420), Vector2(x - hw * 0.2, top), Vector2(x + hw * 0.2, top), Vector2(x + hw * 1.6, h + 420)]), col)
			if th == "vulcao":
				ci.draw_line(Vector2(x, top), Vector2(x + hw * 0.4, top + v[2] * h * 0.5), Color(1.0, 0.45, 0.1, 0.8), 3.0)
				ci.draw_circle(Vector2(x, top), hw * 0.25, Color(1.0, 0.55, 0.15, 0.6))

	func _embers(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		for p in _it[th].embers:
			var y: float = fposmod(p[0].y * (h + 400) - par.time * 50.0 * p[1], h + 400) - 200
			_dot(ci, Vector2(p[0].x * w + sin(par.time + p[2]) * 12.0, y), 1.5 + p[1] * 2.0, Color(1.0, 0.6, 0.2, 0.4 + p[1] * 0.4))

	func _city(ci: CanvasItem, w: float, h: float, th: String, layer: int, col: Color, glitch := false) -> void:
		var list: Array = _it[th].towers[layer] if glitch else _it[th].city[layer]
		var lit: Color = Color(1.0, 0.2, 0.3, 0.6) if glitch else [Color(0.3, 1.0, 0.95, 0.5), Color(1.0, 0.4, 0.8, 0.55), Color(1.0, 0.9, 0.4, 0.6)][layer % 3]
		for b in list:
			var x: float = b[0] * w
			var bw: float = b[1] * w
			var top: float = h - b[2] * h
			ci.draw_rect(Rect2(x, top, bw, h + 420 - top), col)
			var seed: int = b[3]
			var rows := int((h - top) / 16.0)
			for ry in rows:
				for rx in int(bw / 12.0):
					if (seed >> ((ry * 3 + rx) % 28)) & 1 == 1:
						ci.draw_rect(Rect2(x + 4 + rx * 12, top + 6 + ry * 16, 5, 7), lit)

	func _cars(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var trails := []
		var lights := []
		for p in _it[th].cars:
			var x: float = fposmod(p[0].x * w + par.time * (80.0 + p[1] * 120.0) * (1 if p[3] % 2 == 0 else -1), w)
			var y: float = h * (0.25 + p[0].y * 0.35)
			trails.append([Vector2(x - 14, y), Vector2(x, y), Color(1.0, 0.3, 0.6, 0.5), 3.0])
			lights.append(Vector2(x, y))
		_lines(ci, trails)
		for l in lights:
			_dot(ci, l, 2.5, Color(0.6, 1.0, 1.0))

	func _shroom_trees(ci: CanvasItem, w: float, h: float, th: String, layer: int, col: Color, hk: float) -> void:
		for p in _it[th].trees[layer]:
			var x: float = p[0].x * w
			var top: float = h - h * hk * (0.5 + p[1] * 0.5)
			ci.draw_rect(Rect2(x - 6 - layer * 4, top, 12 + layer * 8, h + 420 - top), col.darkened(0.2))
			var cr: float = 40.0 + p[1] * 40.0 + layer * 8.0
			var cap := PackedVector2Array()
			for k in 13:
				var a := PI + PI * k / 12.0
				cap.append(Vector2(x, top) + Vector2(cos(a) * cr, sin(a) * cr * 0.55))
			ci.draw_colored_polygon(cap, col)
			for k in 4:
				ci.draw_circle(Vector2(x - cr * 0.5 + k * cr * 0.33, top - cr * 0.2), 4.0 + layer, Color(0.8, 1.0, 0.5, 0.5))

	func _spores(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		for p in _it[th].spores:
			var y: float = fposmod(p[0].y * (h + 400) - par.time * 18.0 * p[1], h + 400) - 200
			_dot(ci, Vector2(p[0].x * w + sin(par.time * 0.8 + p[2]) * 18.0, y), 2.0 + p[1] * 2.5, Color(0.8, 1.0, 0.5, 0.35 + p[1] * 0.3))

	func _lightning(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var cyc: float = fmod(par.time, 4.3)
		if cyc > 0.25:
			return
		ci.draw_rect(Rect2(0, 0, w, h + 420), Color(0.8, 0.8, 1.0, 0.12 * (1.0 - cyc / 0.25)))
		var x: float = w * fposmod(floor(par.time / 4.3) * 0.37, 1.0)
		var pts := PackedVector2Array([Vector2(x, 0)])
		for k in 7:
			pts.append(Vector2(x + sin(k * 7.3 + floor(par.time / 4.3)) * 40.0, h * 0.12 * (k + 1)))
		ci.draw_polyline(pts, Color(0.9, 0.9, 1.0, 0.9), 3.0)

	func _rain(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var drops := []
		for p in _it[th].rain:
			var y: float = fposmod(p[0].y * (h + 400) + par.time * 400.0 * (0.6 + p[1] * 0.4), h + 400) - 200
			var x: float = p[0].x * w
			drops.append([Vector2(x, y), Vector2(x - 4, y + 14), Color(0.6, 0.7, 1.0, 0.35), 1.5])
		_lines(ci, drops)

	func _grid(ci: CanvasItem, w: float, h: float) -> void:
		var hz := h * 0.62
		for k in 12:   # linhas que fogem para o horizonte
			var x := w * k / 11.0
			ci.draw_line(Vector2(w * 0.5 + (x - w * 0.5) * 0.15, hz), Vector2(x * 1.6 - w * 0.3, h + 420), Color(1.0, 0.2, 0.3, 0.25), 1.5)
		for k in 8:
			var y := hz + pow(k / 7.0, 2.0) * (h - hz + 200)
			ci.draw_line(Vector2(0, y), Vector2(w, y), Color(1.0, 0.2, 0.3, 0.2), 1.5)

	func _bits(ci: CanvasItem, w: float, h: float, th: String, par) -> void:
		var L = _draw_lib()
		var zeros := []
		for p in _it[th].bits:   # primeiro todos os "1" (retângulos), depois os "0": cada grupo vai em lote
			var y: float = fposmod(p[0].y * (h + 400) + par.time * 70.0 * p[1], h + 400) - 200
			var x: float = p[0].x * w
			if p[3] % 2 == 0:
				ci.draw_rect(Rect2(x, y, 3, 9), Color(1.0, 0.3, 0.35, 0.5))
			else:
				zeros.append(Vector2(x, y + 4))
		for z in zeros:
			if L:
				L.ring(ci, z, 4.2, Color(1.0, 0.3, 0.35, 0.5))
			else:
				ci.draw_arc(z, 3.5, 0, TAU, 8, Color(1.0, 0.3, 0.35, 0.5), 1.5)

	# ------------------------------------------------------------ objetos de fundo (camadas com volume)
	# Objetos poligonais em 2 profundidades, balançando e girando devagar; com o
	# PedroOS 1.64+ ganham o reflexo branco passando (_shine_layer). Cores fortes,
	# mas mais escuras que os inimigos, para não misturar.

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

	## Começa um objeto: posição, balanço e giro (o desenho usa c = 0).
	func _begin(ci: CanvasItem, g: Array, w: float, h: float, t: float, rot_amp := 0.16) -> void:
		var c := Vector2(g[0] * w, g[1] * h + sin(t * 0.7 + g[3]) * 0.12 * g[2])
		ci.draw_set_transform(c, sin(t * 0.5 + g[3]) * rot_amp, Vector2.ONE)

	# --- Doces: planetinhas de rosquinha e biscoito
	func _candy_planets(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		var a0: float = [0.7, 0.85][layer]
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time)
			var r: float = g[2]
			if int(g[3] * 10.0) % 2 == 0:   # rosquinha com cobertura
				ci.draw_circle(Vector2.ZERO, r, Color(0.4, 0.25, 0.22, a0))
				ci.draw_colored_polygon(_lumpy(Vector2.ZERO, r * 0.85, g[3], 16, 0.06), Color(0.58, 0.3, 0.5, a0))
				ci.draw_circle(Vector2.ZERO, r * 0.32, Color(0.35, 0.12, 0.35, 1.0))
				for k in 7:
					var p := Vector2.from_angle(g[3] + k * 0.9) * r * 0.6
					ci.draw_line(p, p + Vector2.from_angle(k * 1.7) * r * 0.12, Color([Color(1, 1, 0.6), Color(0.6, 0.9, 1), Color(1, 1, 1)][k % 3], 0.55), 2.5)
			else:   # biscoito com gotas de chocolate
				var body := _lumpy(Vector2.ZERO, r, g[3], 14, 0.07)
				ci.draw_colored_polygon(body, Color(0.5, 0.34, 0.28, a0))
				_outline(ci, body, Color(0.66, 0.48, 0.4, a0))
				for k in 5:
					ci.draw_circle(Vector2.from_angle(g[3] + k * 1.3) * r * (0.25 + 0.12 * k), r * 0.1, Color(0.3, 0.17, 0.1, a0))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Vulcões: rochas de magma flutuando, com rachaduras brilhando
	func _magma_rocks(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time)
			var r: float = g[2]
			var body := _lumpy(Vector2.ZERO, r, g[3], 9, 0.2)
			ci.draw_colored_polygon(body, Color(0.28, 0.1, 0.08) if layer == 0 else Color(0.22, 0.07, 0.06))
			_outline(ci, body, Color(0.5, 0.2, 0.12))
			var glow := 0.6 + 0.4 * sin(par.time * 2.0 + g[3])
			for k in 3:   # rachaduras de lava
				var a: float = g[3] + k * 2.1
				var p0 := Vector2.from_angle(a) * r * 0.1
				var p1 := Vector2.from_angle(a + 0.4) * r * 0.5
				var p2 := Vector2.from_angle(a + 0.1) * r * 0.8
				ci.draw_polyline(PackedVector2Array([p0, p1, p2]), Color(1.0, 0.5 + 0.2 * glow, 0.1, 0.9 * glow), 2.5)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Cidade Neon: placas de néon flutuando (presas em balões-dirigíveis)
	func _neon_signs(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		var cols := [Color(1.0, 0.3, 0.8), Color(0.3, 0.9, 1.0), Color(1.0, 0.85, 0.3), Color(0.5, 1.0, 0.5)]
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time, 0.08)
			var r: float = g[2]
			var col: Color = cols[int(g[3] * 3.0) % 4]
			var on: bool = fmod(par.time + g[3], 5.0) > 0.25   # pisca às vezes
			ci.draw_colored_polygon(_lumpy(Vector2(0, -r * 0.7), r * 0.9, g[3], 16, 0.0, 0.38), Color(0.16, 0.12, 0.26))   # dirigível
			ci.draw_line(Vector2(-r * 0.4, -r * 0.45), Vector2(-r * 0.4, -r * 0.1), Color(0.3, 0.3, 0.4), 2.0)
			ci.draw_line(Vector2(r * 0.4, -r * 0.45), Vector2(r * 0.4, -r * 0.1), Color(0.3, 0.3, 0.4), 2.0)
			var box := Rect2(-r * 0.9, -r * 0.1, r * 1.8, r * 0.75)
			ci.draw_rect(box, Color(0.06, 0.03, 0.12))
			ci.draw_rect(box, Color(col, 0.95 if on else 0.25), false, 3.0)
			if on:   # desenho da placa
				match int(g[3] * 7.0) % 3:
					0: ci.draw_arc(box.get_center(), r * 0.22, 0.0, TAU, 16, col, 3.0)
					1: ci.draw_polyline(PackedVector2Array([box.get_center() + Vector2(-r * 0.4, r * 0.15), box.get_center() + Vector2(-r * 0.1, -r * 0.15), box.get_center() + Vector2(r * 0.15, r * 0.1), box.get_center() + Vector2(r * 0.45, -r * 0.15)]), col, 3.0)
					2:
						for k in 3:
							ci.draw_line(box.position + Vector2(r * 0.2, r * (0.18 + k * 0.18)), box.position + Vector2(r * (1.0 + 0.3 * (k % 2)), r * (0.18 + k * 0.18)), col, 2.5)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Selva: cápsulas de esporos flutuando
	func _spore_pods(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		var a0: float = [0.85, 1.0][layer]
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time)
			var r: float = g[2]
			var body := _lumpy(Vector2.ZERO, r, g[3], 14, 0.1, 1.25)
			ci.draw_colored_polygon(body, Color(0.2, 0.5, 0.42, a0))
			_outline(ci, body, Color(0.45, 0.8, 0.6, a0))
			for k in 6:   # bolinhas de esporo na casca
				ci.draw_circle(Vector2.from_angle(g[3] + k * 1.05) * r * 0.55, r * 0.13, Color(0.75, 1.0, 0.45, a0 * (0.6 + 0.4 * sin(par.time * 2.0 + k))))
			ci.draw_line(Vector2(0, -r * 1.2), Vector2(0, -r * 1.6), Color(0.3, 0.6, 0.45, a0), 3.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Tempestade: ilhas de rocha voando, com grama em cima
	func _sky_islands(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time, 0.06)
			var r: float = g[2]
			var rock := PackedVector2Array([Vector2(-r, 0), Vector2(r, 0)])
			for k in 6:   # parte de baixo em ponta
				var x := r - 2.0 * r * (k + 1) / 7.0
				rock.append(Vector2(x, r * (0.35 + 0.5 * (1.0 - absf(x) / r)) + sin(k * 2.1 + g[3]) * r * 0.1))
			ci.draw_colored_polygon(rock, Color(0.26, 0.22, 0.36) if layer == 0 else Color(0.22, 0.18, 0.3))
			_outline(ci, rock, Color(0.45, 0.42, 0.6))
			ci.draw_rect(Rect2(-r, -r * 0.12, r * 2.0, r * 0.14), Color(0.25, 0.55, 0.4))   # grama
			for k in 2:   # arvorezinha
				var x: float = -r * 0.4 + k * r * 0.7
				ci.draw_line(Vector2(x, -r * 0.1), Vector2(x, -r * 0.4), Color(0.3, 0.22, 0.2), 3.0)
				ci.draw_circle(Vector2(x, -r * 0.5), r * 0.16, Color(0.22, 0.5, 0.38))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Vírus: glóbulos vermelhos (discos) e células com núcleo
	func _cells(ci: CanvasItem, w: float, h: float, th: String, layer: int, par) -> void:
		var a0: float = [0.8, 0.95][layer]
		for g in _it[th].obj[layer]:
			_begin(ci, g, w, h, par.time, 0.3)
			var r: float = g[2]
			if int(g[3] * 10.0) % 3 != 0:   # glóbulo vermelho visto meio de lado
				var disc := _lumpy(Vector2.ZERO, r, g[3], 20, 0.02, 0.6)
				ci.draw_colored_polygon(disc, Color(0.55, 0.1, 0.12, a0))
				ci.draw_colored_polygon(_lumpy(Vector2(0, r * 0.03), r * 0.55, g[3], 16, 0.02, 0.45), Color(0.38, 0.05, 0.08, a0))
				_outline(ci, disc, Color(0.8, 0.25, 0.25, a0))
			else:   # célula com núcleo
				var body := _lumpy(Vector2.ZERO, r, g[3], 16, 0.08)
				ci.draw_colored_polygon(body, Color(0.4, 0.15, 0.3, a0 * 0.85))
				_outline(ci, body, Color(0.75, 0.35, 0.55, a0))
				ci.draw_circle(Vector2(r * 0.2, -r * 0.1), r * 0.35, Color(0.6, 0.25, 0.5, a0))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

