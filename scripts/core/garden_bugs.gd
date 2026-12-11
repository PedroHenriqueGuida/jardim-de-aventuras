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
	"lagarta": {"hp": 4, "r": 22.0, "speed": 42.0, "score": 25, "shoot": 0.0, "big": true},
	"lesminha": {"hp": 3, "r": 18.0, "speed": 26.0, "score": 20, "shoot": 0.0},
	"minhoca": {"hp": 2, "r": 16.0, "speed": 0.0, "score": 15, "shoot": 0.0},
}
const BOSSES := {
	"lagarta_gigante": {"name": "Lagarta Gigante", "hp": 60, "r": 40.0, "score": 700},
}
const GROUND := ["lagarta", "lesminha", "minhoca"]
## Parte de cada tipo que é "rasteira" (sempre na base da tela).
const LOW := {"lesminha": 1.0, "minhoca": 1.0}
const COLORS := {
	"lagarta": Color(0.5, 0.85, 0.3), "lesminha": Color(0.85, 0.6, 0.35), "minhoca": Color(1.0, 0.6, 0.65),
	"lagarta_gigante": Color(0.45, 0.8, 0.28),
}


static func color_of(type: String):
	return COLORS.get(type.get_slice("_costas", 0).get_slice("_frente", 0), null)


# ================================================================ movimento

static func update(m, e: Dictionary, delta: float, area: Rect2, ship: Vector2) -> bool:
	var sp: float = float(m.types[e.type].speed)
	match e.type:
		"lagarta":
			# anda num zigue-zague preguiçoso, parando de vez em quando
			e.vel = e.vel.rotated(sin(m.time * 0.9 + e.seed) * delta * 1.2)
			var go := 0.35 + 0.65 * maxf(0.0, sin(m.time * 1.6 + e.seed))
			e.vel = e.vel.normalized() * sp * go if e.vel.length() > 0.1 else Vector2.RIGHT * sp
		"lesminha":
			# quase só de lado, bem devagar
			if absf(e.vel.x) < 1.0:
				e.vel.x = sp * (1.0 if fmod(e.seed, 2.0) < 1.0 else -1.0)
			e.vel = Vector2(signf(e.vel.x) * sp * (0.7 + 0.3 * sin(m.time * 2.0 + e.seed)), sin(m.time * 0.7 + e.seed) * 6.0)
		"minhoca":
			_worm(m, e, delta, area)
		_:
			return false
	return true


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
	if str(m.cur.get("hazard", "")) != "regador" or not m.state in ["wave", "boss"]:
		return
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
	var st := str(hz.get("st", ""))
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
	var tip := 0.0 if st == "aviso" else 0.5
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
		"lagarta_gigante":
			_giant_head(ci, c, r, t, hit)
		_:
			return false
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
		var tip := head + Vector2(r * (0.18 + 0.22 * s), -r * (0.7 - 0.08 * s) + wave * r * 0.04)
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
			var tip := c + Vector2(s * r * 0.3, -r * 0.55)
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
		var tip := c + Vector2(r * 1.05, s * r * (0.55 + 0.08 * sin(t * 4.0 + s)))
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
