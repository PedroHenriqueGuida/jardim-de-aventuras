extends VBoxContainer
## App "Gerador de Imagens" (pacote da PedroStore).
## Gera imagens alienígenas por procedimento (ruído, campos de distância):
## planeta, nebulosa, paisagem, fluido, mandala e criatura. A imagem aparece
## linha por linha (rápido no PC, um pouquinho mais lento no celular).
## Salvar grava em /Imagens (o Quebra-cabeça e o Imagens enxergam).
## World: um tiro na imagem causa uma mutação naquele ponto; desfazer volta.

signal pedro_changed

const W := 400
const H := 300
const DIR := "/Imagens"
const BUDGET_MS := 10
const MAX_UNDO := 8

const STYLES := [
	["planeta", "Planeta"], ["nebulosa", "Nebulosa"], ["paisagem", "Paisagem"],
	["fluido", "Fluido"], ["mandala", "Mandala"], ["criatura", "Criatura"],
]
const PALETTES := [
	["Neon", ["05010f", "2a0a4a", "7b1fa2", "00e5a0", "d4ff3a"]],
	["Ácido", ["020a04", "0b3d1a", "2fbf3a", "c8ff3a", "fff9b0"]],
	["Gelo", ["020611", "0b2447", "19376d", "57c5f7", "e8fbff"]],
	["Fogo", ["0a0202", "4a0b0b", "c2410c", "f59e0b", "fff1b8"]],
	["Oceano", ["01060a", "003049", "0a7e8c", "48cae4", "caf0f8"]],
	["Rosa", ["0d0210", "3c0a3a", "b5179e", "f72585", "ffd6ff"]],
]

var world
var window
var desktop
var fs

var style_i := 0
var palette_i := 0
var seed := 1
var image: Image
var texture: ImageTexture
var row := H                 ## próxima linha a desenhar (H = pronta)
var last_saved := ""
var _undo: Array = []
var _pal: Array[Color] = []
var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _p := {}                 ## parâmetros sorteados da imagem atual
var _view: View
var _style_btn: Button
var _pal_btn: Button
var _info: Label


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "gerador", "title": "Gerador de Imagens", "icon_label": "Gerador",
		"size": Vector2(560, 500), "interaction": 2, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c - Vector2(24, 24), Vector2(48, 48)), Color(0.06, 0.02, 0.14))
	for k in 7:
		ci.draw_circle(c + Vector2(-19 + k * 6.3, -18 + (k * 37 % 11) * 3.3), 1.0, Color(1, 1, 1, 0.8))
	ci.draw_circle(c + Vector2(-3, 3), 13, Color(0.45, 0.2, 0.75))
	ci.draw_circle(c + Vector2(-7, -1), 7, Color(0.0, 0.9, 0.63, 0.75))
	ci.draw_arc(c + Vector2(-3, 3), 13, 0, TAU, 24, Color(0.83, 1.0, 0.23), 1.5)
	var ring := PackedVector2Array()
	for k in 25:
		var a := TAU * k / 24.0
		ring.append(c + Vector2(-3, 3) + Vector2(cos(a) * 21, sin(a) * 5).rotated(-0.35))
	ci.draw_polyline(ring, Color(0.83, 1.0, 0.23), 2.0)
	# brilho mágico
	var s := c + Vector2(15, -14)
	ci.draw_line(s - Vector2(6, 0), s + Vector2(6, 0), Color.WHITE, 2.0)
	ci.draw_line(s - Vector2(0, 6), s + Vector2(0, 6), Color.WHITE, 2.0)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop
	fs = p_desktop.fs if p_desktop and p_desktop.get("fs") else null


# ---------------------------------------------------------------- interface

func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	add_child(top)
	_style_btn = _button(top, "", next_style)
	_pal_btn = _button(top, "", next_palette)
	_button(top, "Gerar", func(): generate())
	_button(top, "Salvar", save_image)

	_view = View.new()
	_view.app = self
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_view)

	_info = Label.new()
	_info.clip_text = true
	_info.add_theme_font_size_override("font_size", 13)
	add_child(_info)

	image = Image.create(W, H, false, Image.FORMAT_RGB8)
	texture = ImageTexture.create_from_image(image)
	style_i = randi() % STYLES.size()
	generate(randi() % 100000, false)


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh_labels() -> void:
	_style_btn.text = "Estilo: " + STYLES[style_i][1]
	_pal_btn.text = "Cores: " + PALETTES[palette_i][0]
	if row < H:
		_info.text = "Gerando... %d%%" % int(100.0 * row / H)
	elif last_saved != "":
		_info.text = "Salvo em " + last_saved
	else:
		_info.text = "%s  •  %s  •  semente %d" % [STYLES[style_i][1], PALETTES[palette_i][0], seed]


func next_style() -> void:
	if row >= H:
		_push_undo()
	style_i = (style_i + 1) % STYLES.size()
	generate(-1, false)


func next_palette() -> void:
	if row >= H:
		_push_undo()
	palette_i = (palette_i + 1) % PALETTES.size()
	generate(seed, false)   # mesma imagem, cores novas


func style_id() -> String:
	return STYLES[style_i][0]


func is_ready() -> bool:
	return row >= H


# ---------------------------------------------------------------- geração

## Começa uma imagem nova (semente nova se não for dada). A anterior vai para o desfazer.
func generate(new_seed := -1, keep_undo := true) -> void:
	if keep_undo and image and row >= H:
		_push_undo()
	seed = new_seed if new_seed >= 0 else randi() % 100000
	last_saved = ""
	_pal.clear()
	for h in PALETTES[palette_i][1]:
		_pal.append(Color.html(h))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + style_i
	for n in [_n1, _n2]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		n.frequency = 1.0
	_n1.seed = seed
	_n2.seed = seed + 101
	_p = _params(rng)
	image = Image.create(W, H, false, Image.FORMAT_RGB8)
	image.fill(_pal[0])
	row = 0
	_refresh_labels()
	emit_signal("pedro_changed")


## Termina a imagem agora (testes e quando a janela fecha no meio).
func finish_now() -> void:
	while row < H:
		_render_row(row)
		row += 1
	texture = ImageTexture.create_from_image(image)
	_refresh_labels()
	_view.queue_redraw()


func _process(_delta: float) -> void:
	if row >= H:
		return
	var t0 := Time.get_ticks_msec()
	while row < H and Time.get_ticks_msec() - t0 < BUDGET_MS:
		_render_row(row)
		row += 1
	texture = ImageTexture.create_from_image(image)
	_refresh_labels()
	_view.queue_redraw()
	if row >= H and desktop and desktop.get("audio"):
		desktop.audio.play("bip", Vector2.INF, "App:gerador", 1.6, -12.0)


func _params(rng: RandomNumberGenerator) -> Dictionary:
	var p := {}
	match style_id():
		"planeta":
			p.c = Vector2(rng.randf_range(0.35, 0.65) * W, rng.randf_range(0.4, 0.6) * H)
			p.r = rng.randf_range(0.22, 0.32) * H * 1.3
			p.light = Vector3(rng.randf_range(-0.8, -0.2), rng.randf_range(-0.7, -0.2), 0.7).normalized()
			p.ring = rng.randf() < 0.7
			p.tilt = rng.randf_range(-0.45, 0.45)
			p.moon = p.c + Vector2.from_angle(rng.randf() * TAU) * p.r * rng.randf_range(1.5, 1.9)
			p.moon_r = p.r * rng.randf_range(0.12, 0.2)
			p.bands = rng.randf_range(4.0, 10.0)
		"nebulosa":
			p.scale = rng.randf_range(0.004, 0.008)
			p.warp = rng.randf_range(2.0, 4.5)
		"paisagem":
			p.suns = []
			for k in rng.randi_range(1, 3):
				p.suns.append([Vector2(rng.randf_range(0.15, 0.85) * W, rng.randf_range(0.12, 0.4) * H), rng.randf_range(10, 26), rng.randf_range(0.6, 1.0)])
			p.horizon = rng.randf_range(0.66, 0.76) * H
			p.trees = []
			for k in rng.randi_range(3, 7):
				p.trees.append([rng.randf() * W, rng.randf_range(0.15, 0.35) * H, rng.randf_range(8, 16)])
		"fluido":
			p.f = rng.randf_range(0.01, 0.03)
			p.k = rng.randf_range(3.0, 8.0)
			p.ang = rng.randf() * TAU
		"mandala":
			p.n = rng.randi_range(5, 12)
			p.scale = rng.randf_range(0.01, 0.025)
			p.rings = rng.randf_range(0.04, 0.09)
		"criatura":
			p.c = Vector2(W * 0.5, H * rng.randf_range(0.42, 0.5))
			p.blobs = []
			for k in rng.randi_range(3, 5):
				p.blobs.append([p.c + Vector2(rng.randf_range(-40, 40), rng.randf_range(-30, 25)), rng.randf_range(30, 52)])
			p.eyes = []
			for k in rng.randi_range(1, 5):
				p.eyes.append([p.c + Vector2(rng.randf_range(-45, 45), rng.randf_range(-45, -5)), rng.randf_range(8, 16)])
			p.legs = []
			var nl := rng.randi_range(3, 6)
			for k in nl:
				var x0: float = p.c.x - 55 + 110.0 * k / maxf(1.0, nl - 1)
				var pts: Array = [Vector2(x0, p.c.y + 25)]
				var amp := rng.randf_range(8, 20)
				var ph := rng.randf() * TAU
				for s in 4:
					pts.append(Vector2(x0 + (x0 - p.c.x) * 0.25 * (s + 1) + sin(ph + s * 1.3) * amp, p.c.y + 25 + (s + 1) * 22))
				p.legs.append(pts)
			p.antennae = [[p.c + Vector2(-18, -40), p.c + Vector2(-38, -95)], [p.c + Vector2(18, -40), p.c + Vector2(40, -92)]]
			p.mouth = rng.randf_range(14, 30)
			var box := Rect2(p.c, Vector2.ZERO)
			for bl in p.blobs:
				box = box.merge(Rect2(bl[0] - Vector2(bl[1], bl[1]), Vector2(bl[1], bl[1]) * 2.0))
			for pts in p.legs:
				for q in pts:
					box = box.expand(q)
			for an in p.antennae:
				box = box.expand(an[1])
			p.box = box.grow(22.0)
	return p


func _grad(t: float) -> Color:
	t = clampf(t, 0.0, 1.0) * (_pal.size() - 1)
	var i := mini(int(t), _pal.size() - 2)
	return _pal[i].lerp(_pal[i + 1], t - i)


func _fbm(x: float, y: float) -> float:
	return _n1.get_noise_2d(x, y) * 0.5 + 0.5


static func _hash(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h) / 2147483647.0


func _stars(x: int, y: int, base: Color, density := 0.996) -> Color:
	var h := _hash(x, y)
	if h > density:
		var b := (h - density) / (1.0 - density)
		return base.lerp(Color(1, 1, 1), 0.4 + 0.6 * b)
	return base


func _render_row(y: int) -> void:
	for x in W:
		image.set_pixel(x, y, _pixel(x, y))


func _pixel(x: int, y: int) -> Color:
	match style_id():
		"planeta":
			return _px_planet(x, y)
		"nebulosa":
			return _px_nebula(x, y)
		"paisagem":
			return _px_landscape(x, y)
		"fluido":
			return _px_fluid(x, y)
		"mandala":
			return _px_mandala(x, y)
		"criatura":
			return _px_creature(x, y)
	return Color.BLACK


func _px_planet(x: int, y: int) -> Color:
	var p := Vector2(x, y)
	var bg := _grad(_fbm(x * 0.006, y * 0.006) * 0.4)
	var col := _stars(x, y, bg)
	var d: Vector2 = (p - _p.c) / _p.r
	var dist := d.length()
	# anel atrás do planeta
	var ring_v := d.rotated(-_p.tilt)
	var ring_d := Vector2(ring_v.x, ring_v.y * 4.0).length()
	var on_ring: bool = _p.ring and ring_d > 1.35 and ring_d < 2.1
	if on_ring and ring_v.y < 0.0:
		col = col.lerp(_grad(0.55 + 0.35 * sin(ring_d * 18.0)), 0.75)
	if dist < 1.0:
		var nz := sqrt(1.0 - dist * dist)
		var n := Vector3(d.x, d.y, nz)
		var lit := clampf(n.dot(_p.light), 0.0, 1.0) * 0.95 + 0.05
		var u := d.x / (nz + 0.6)
		var v := d.y / (nz + 0.6)
		var band := sin(v * _p.bands + _n2.get_noise_2d(u * 3.0, v * 3.0) * 4.0) * 0.5 + 0.5
		var surf := _grad(0.35 + 0.6 * band)
		col = surf * lit
		col = col.lerp(_pal[4], pow(1.0 - nz, 3.0) * 0.6 * lit)   # atmosfera na borda
	elif dist < 1.12:
		var g := 1.0 - (dist - 1.0) / 0.12
		col = col.lerp(_pal[3], g * g * 0.6)
	if on_ring and ring_v.y >= 0.0:
		col = col.lerp(_grad(0.55 + 0.35 * sin(ring_d * 18.0)), 0.8)
	# lua
	var md: float = p.distance_to(_p.moon) / _p.moon_r
	if md < 1.0:
		var mz := sqrt(1.0 - md * md)
		var mv: Vector2 = (p - _p.moon) / _p.moon_r
		var ml := clampf(Vector3(mv.x, mv.y, mz).dot(_p.light), 0.0, 1.0) * 0.9 + 0.08
		var crater := _fbm(x * 0.15, y * 0.15)
		col = Color(0.75, 0.72, 0.8).lerp(_pal[1], crater * 0.6) * ml
	return col


func _px_nebula(x: int, y: int) -> Color:
	var s: float = _p.scale
	var px := x * s
	var py := y * s
	var qx := _fbm(px, py)
	var qy := _fbm(px + 5.2, py + 1.3)
	var r := _fbm(px + _p.warp * qx, py + _p.warp * qy)
	var glow := _n2.get_noise_2d(px * 2.0, py * 2.0) * 0.5 + 0.5
	var col := _grad(pow(r, 1.6) * 1.25)
	col = col.lerp(_pal[4], pow(glow * r, 3.0) * 0.8)
	return _stars(x, y, col, 0.993)


func _px_landscape(x: int, y: int) -> Color:
	var hz: float = _p.horizon
	var yy := float(y)
	var reflect := yy > hz
	if reflect:   # lago: espelha o céu e as montanhas, com ondinhas
		yy = hz - (yy - hz) * 1.6 + sin(x * 0.15 + y * 0.9) * 1.5
	var col: Color
	var sky_t := clampf(yy / hz, 0.0, 1.0)
	col = _pal[0].lerp(_pal[2], sky_t * 0.9)
	col = _stars(x, int(yy), col, 0.997 - sky_t * 0.01)
	for s in _p.suns:
		var dd: float = Vector2(x, yy).distance_to(s[0])
		if dd < s[1]:
			col = _pal[4].lerp(_pal[3], dd / s[1] * 0.5)
		else:
			col = col.lerp(_pal[3], clampf(1.0 - (dd - s[1]) / (s[1] * 3.0), 0.0, 1.0) * 0.45 * s[2])
	# montanhas em camadas
	for layer in 3:
		var base := hz - (2 - layer) * 26.0 - 10.0
		var hgt := base - (_n1.get_noise_2d(x * 0.008 * (layer + 1) + layer * 40.0, layer * 13.0) * 0.5 + 0.5) * (70.0 - layer * 16.0)
		if yy > hgt and yy <= hz:
			col = _pal[1].lerp(_pal[0], layer * 0.35).lerp(_pal[2], (yy - hgt) / 260.0)
	# árvores alienígenas (tronco + chapéu que brilha)
	for t in _p.trees:
		var tx: float = t[0]
		var top: float = hz - t[1]
		if absf(x - tx) < 2.0 and yy > top and yy <= hz:
			col = _pal[0]
		var cap := Vector2((x - tx) / t[2], (yy - top) / (t[2] * 0.55))
		if cap.length() < 1.0 and yy < top + 2:
			col = _pal[3].lerp(_pal[4], 1.0 - cap.length())
	if reflect:
		col = col.darkened(0.35).lerp(_pal[2], 0.15)
	return col


func _px_fluid(x: int, y: int) -> Color:
	var p := Vector2(x, y).rotated(_p.ang)
	var w1 := _fbm(p.x * 0.006, p.y * 0.006)
	var w2 := _n2.get_noise_2d(p.x * 0.004, p.y * 0.004)
	var v := sin(p.x * _p.f + w1 * _p.k + w2 * 3.0) * 0.5 + 0.5
	v = pow(v, 1.3)
	var col := _grad(v)
	return col.lerp(_pal[4], pow(maxf(0.0, sin(p.y * _p.f * 0.7 + w1 * _p.k * 1.3)), 24.0) * 0.6)


func _px_mandala(x: int, y: int) -> Color:
	var d := Vector2(x - W * 0.5, y - H * 0.5)
	var r := d.length()
	var seg: float = TAU / _p.n
	var a := absf(fposmod(d.angle(), seg) - seg * 0.5)
	var q := Vector2(cos(a), sin(a)) * r
	var v := _fbm(q.x * _p.scale, q.y * _p.scale)
	var rings := sin(r * _p.rings * TAU * 0.5) * 0.5 + 0.5
	var t := v * 0.75 + rings * 0.25
	var col := _grad(t)
	var vign := clampf(1.2 - r / (H * 0.62), 0.0, 1.0)
	return col * vign + _pal[0] * (1.0 - vign)


func _px_creature(x: int, y: int) -> Color:
	var p := Vector2(x, y)
	var bgd := p.distance_to(Vector2(W * 0.5, H * 0.45)) / (W * 0.6)
	var col := _pal[1].lerp(_pal[0], clampf(bgd, 0.0, 1.0))
	if _hash(x, y) > 0.994:   # esporos
		col = col.lerp(_pal[3], 0.7)
	if not _p.box.has_point(p):
		return col   # longe do bicho: só o fundo (bem mais rápido)
	# corpo: união suave de bolhas
	var body := 1e9
	for b in _p.blobs:
		body = _smin(body, p.distance_to(b[0]) - b[1], 18.0)
	# pernas/tentáculos
	var legs := 1e9
	for pts in _p.legs:
		for s in pts.size() - 1:
			var rr: float = 9.0 - s * 1.6
			legs = minf(legs, _seg(p, pts[s], pts[s + 1]) - rr)
	var ant := 1e9
	for a in _p.antennae:
		ant = minf(ant, _seg(p, a[0], a[1]) - 2.5)
		var bulb: float = p.distance_to(a[1])
		if bulb < 16.0:
			col = col.lerp(_pal[4], (1.0 - bulb / 16.0) * 0.8)
		if bulb < 6.0:
			col = _pal[4]
	var shape := _smin(body, legs, 10.0)
	if ant < 0.0:
		col = _pal[2].darkened(0.2)
	if shape < 0.0:
		var spots := _fbm(x * 0.06, y * 0.06)
		var skin := _grad(0.5 + 0.3 * spots)
		var shade := clampf(-shape / 30.0, 0.0, 1.0)
		col = skin.darkened(0.35 * (1.0 - shade)).lerp(_pal[4], pow(spots, 6.0) * 0.6)
		if shape > -2.5:
			col = _pal[0]   # contorno
		# boca
		var md: Vector2 = p - (_p.c + Vector2(0, 12))
		if md.y > 0 and absf(md.length() - _p.mouth) < 2.5 and absf(md.x) < _p.mouth * 0.85:
			col = _pal[0]
	elif shape < 3.0:
		col = col.lerp(_pal[0], 0.7)
	# olhos
	for e in _p.eyes:
		var ed: float = p.distance_to(e[0])
		if ed < e[1]:
			col = Color(0.97, 0.97, 0.9)
			var look: Vector2 = e[0] + Vector2(2, 3)
			var id := p.distance_to(look)
			if id < e[1] * 0.55:
				col = _pal[3].darkened(0.2)
			if id < e[1] * 0.25:
				col = Color(0.02, 0.02, 0.04)
			if p.distance_to(look + Vector2(-e[1] * 0.2, -e[1] * 0.25)) < e[1] * 0.12:
				col = Color.WHITE
		elif ed < e[1] + 2.0:
			col = _pal[0]
	return col


static func _smin(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


# ---------------------------------------------------------------- salvar

func save_image() -> String:
	finish_now()
	if fs == null:
		return ""
	if not fs.exists(DIR):
		fs.make_dir(DIR)
	var name: String = fs.unique_name(DIR, "Alien %s %d" % [STYLES[style_i][1], seed], ".png")
	var path: String = fs.join(DIR, name)
	var ok := image.save_png(fs.real(path)) == OK
	last_saved = path if ok else ""
	_refresh_labels()
	if desktop and desktop.get("audio"):
		desktop.audio.play_event("aviso" if ok else "erro")
	return path if ok else ""


# ---------------------------------------------------------------- World e desfazer

func accepts_world_hit(global_pt: Vector2) -> bool:
	return _view.image_rect_global().has_point(global_pt)


## Mutação alienígena: o ponto atingido troca de cor, se retorce e ganha anéis.
func on_world_hit(global_pt: Vector2, dir: Vector2) -> void:
	finish_now()
	var ip := _view.to_image(global_pt)
	if ip.x < 0 or ip.y < 0 or ip.x >= W or ip.y >= H:
		return
	_push_undo()
	var src := image.duplicate()
	var rad := 34.0
	for yy in range(maxi(0, int(ip.y - rad)), mini(H, int(ip.y + rad) + 1)):
		for xx in range(maxi(0, int(ip.x - rad)), mini(W, int(ip.x + rad) + 1)):
			var d := Vector2(xx, yy).distance_to(ip)
			if d > rad:
				continue
			var k := 1.0 - d / rad
			# redemoinho: lê o pixel de um ponto girado
			var off := (Vector2(xx, yy) - ip).rotated(k * k * 2.5)
			var sp := (ip + off).clamp(Vector2.ZERO, Vector2(W - 1, H - 1))
			var c: Color = src.get_pixelv(Vector2i(sp))
			c.h = fposmod(c.h + 0.5 * k, 1.0)
			c.s = clampf(c.s + 0.3 * k, 0.0, 1.0)
			if absf(sin(d * 0.6)) > 0.93:
				c = c.lerp(_pal[4], 0.5 * k)
			image.set_pixel(xx, yy, c)
	texture = ImageTexture.create_from_image(image)
	_view.queue_redraw()
	if desktop and desktop.get("audio"):
		desktop.audio.play("impacto", global_pt, "App:gerador", 1.7, -4.0)
	if world and world.has_method("spawn_glyphs"):
		world.spawn_glyphs(global_pt, "*", _pal[4], 20, "App:gerador")
	emit_signal("pedro_changed")


func _push_undo() -> void:
	_undo.append({"image": image.duplicate(), "seed": seed, "style": style_i, "pal": palette_i})
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	var u: Dictionary = _undo.pop_back()
	style_i = u.style
	palette_i = u.pal
	seed = u.seed
	_pal.clear()
	for h in PALETTES[palette_i][1]:
		_pal.append(Color.html(h))
	image = u.image
	row = H
	last_saved = ""
	texture = ImageTexture.create_from_image(image)
	_refresh_labels()
	_view.queue_redraw()
	emit_signal("pedro_changed")


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


func pedro_save_state() -> Dictionary:
	return {"style": style_i, "palette": palette_i, "seed": seed}


func pedro_load_state(st: Dictionary) -> void:
	style_i = clampi(int(st.get("style", 0)), 0, STYLES.size() - 1)
	palette_i = clampi(int(st.get("palette", 0)), 0, PALETTES.size() - 1)
	_undo.clear()
	generate(int(st.get("seed", 1)), false)


# ---------------------------------------------------------------- visor

class View extends Control:
	var app

	func _ready() -> void:
		clip_contents = true

	func image_rect() -> Rect2:
		var k := minf(size.x / W, size.y / H)
		var s := Vector2(W, H) * k
		return Rect2((size - s) / 2.0, s)

	func image_rect_global() -> Rect2:
		var r := image_rect()
		r.position += get_global_rect().position
		return r

	func to_image(global_pt: Vector2) -> Vector2:
		var r := image_rect_global()
		return (global_pt - r.position) / r.size * Vector2(W, H)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05))
		if app.texture:
			var r := image_rect()
			draw_texture_rect(app.texture, r, false)
			if app.row < H:   # linha de varredura enquanto gera
				var y: float = r.position.y + r.size.y * app.row / H
				draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.5, 1.0, 0.6, 0.9), 2.0)
