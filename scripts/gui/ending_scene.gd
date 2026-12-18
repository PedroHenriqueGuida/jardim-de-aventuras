class_name EndingScene
extends Control
## Final do jogo (depois de vencer o Cérebro-Mestre):
## a nave-mãe dos insetos passa pelo céu do jardim pegando fogo, racha e se
## parte em duas; de dentro dela cai um inseto gigante que bate no chão e
## explode. O jardim está salvo, sobem os créditos e aparece o FIM.
##
## Desempenho: o céu, a nave (inteira e rachada) e a fumaça são imagens prontas,
## feitas uma vez no começo; a cada quadro só se desenham essas imagens.

signal finished
signal album_pressed

const T_SHIP_IN := 0.6      # a nave aparece
const T_CRACK := 2.6        # começa a rachar
const T_BREAK := 4.2        # parte em duas, o inseto cai
const T_HIT := 6.0          # o inseto bate no chão
const T_SAVED := 7.6        # "O jardim está salvo!"
const T_CREDITS := 9.8      # créditos sobem
const CREDITS_DUR := 15.0

var score := 0
var _t := 0.0
var _stage: Node2D
var _sky: Texture2D
var _ship: Texture2D
var _ship_cracked: Texture2D
var _bug: Texture2D
var _dot: Texture2D
var _ring: Texture2D
var _parts: Array = []      # fumaça, fogo e pedaços: {pos, vel, t, life, s, col, g}
var _emit := 0.0
var _boom_done := false
var _credits: VBoxContainer
var _end_box: Control
var _saved: Label
var _ready_to_play := false
var _skipped := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size.x < 2.0:   # em cima de um CanvasLayer: ocupa a tela toda
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_stage = Node2D.new()
	_stage.draw.connect(_draw_stage)
	add_child(_stage)
	_dot = GardenFX.tex("dot")
	_ring = GardenFX.tex("flare_ring")
	_bug = InsectAlbum.icon("cerebro")
	_sky = await _bake(Vector2i(1280, 720), _paint_sky)
	_ship = await _bake(Vector2i(512, 256), _paint_ship.bind(false))
	_ship_cracked = await _bake(Vector2i(512, 256), _paint_ship.bind(true))
	_build_text()
	_ready_to_play = true


## Desenha uma vez numa imagem (SubViewport) e devolve a imagem pronta.
func _bake(sz: Vector2i, paint: Callable) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = sz
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Node2D.new()
	n.draw.connect(func(): paint.call(n, Vector2(sz)))
	vp.add_child(n)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var tex := ImageTexture.create_from_image(vp.get_texture().get_image())
	vp.queue_free()
	return tex


# ---------------------------------------------------------------- imagens prontas

## Céu do amanhecer no jardim: degradê, sol nascendo, morros e flores.
func _paint_sky(ci: CanvasItem, sz: Vector2) -> void:
	var top := Color(0.35, 0.5, 0.85)
	var low := Color(1.0, 0.78, 0.55)
	for i in 36:
		var k := float(i) / 35.0
		ci.draw_rect(Rect2(0, sz.y * 0.72 * k, sz.x, sz.y * 0.72 / 35.0 + 1.0), top.lerp(low, k))
	var sun := Vector2(sz.x * 0.72, sz.y * 0.6)
	for k in 6:
		ci.draw_circle(sun, 160.0 - k * 22.0, Color(1.0, 0.9, 0.6, 0.06 + k * 0.03))
	ci.draw_circle(sun, 52.0, Color(1.0, 0.95, 0.75))
	for layer in 3:   # morros
		var pts := PackedVector2Array()
		var base := sz.y * (0.62 + layer * 0.06)
		pts.append(Vector2(0, sz.y))
		for q in 17:
			var x := sz.x * q / 16.0
			pts.append(Vector2(x, base - 40.0 * absf(sin(q * 0.9 + layer * 1.7)) - 20.0 * sin(q * 2.3)))
		pts.append(Vector2(sz.x, sz.y))
		ci.draw_colored_polygon(pts, [Color(0.45, 0.62, 0.5), Color(0.3, 0.55, 0.32), Color(0.22, 0.45, 0.22)][layer])
	ci.draw_rect(Rect2(0, sz.y * 0.8, sz.x, sz.y * 0.2), Color(0.2, 0.42, 0.18))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for q in 70:   # grama e flores
		var x := rng.randf() * sz.x
		var y := sz.y * (0.78 + rng.randf() * 0.22)
		ci.draw_line(Vector2(x, y), Vector2(x + rng.randf_range(-6, 6), y - rng.randf_range(14, 30)), Color(0.35, 0.65, 0.3), 3.0)
		if q % 3 == 0:
			var fc: Color = [Color(1.0, 0.45, 0.55), Color(1.0, 0.85, 0.3), Color(0.7, 0.55, 1.0), Color(1, 1, 1)][q % 4]
			for p in 5:
				ci.draw_circle(Vector2(x, y - 26) + Vector2.from_angle(TAU * p / 5.0) * 6.0, 5.0, fc)
			ci.draw_circle(Vector2(x, y - 26), 4.0, Color(1.0, 0.8, 0.2))


## Nave-mãe dos insetos: casca orgânica em forma de besouro achatado, com
## placas, janelas verdes e espinhos. Rachada: fendas com fogo e um rasgo no meio.
func _paint_ship(ci: CanvasItem, sz: Vector2, cracked: bool) -> void:
	var c := sz / 2.0
	var shell := Color(0.38, 0.28, 0.36)
	ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.38))
	ci.draw_circle(Vector2.ZERO, sz.x * 0.47, shell.darkened(0.3))
	ci.draw_circle(Vector2(0, -12), sz.x * 0.44, shell)
	ci.draw_set_transform(c + Vector2(0, -sz.y * 0.12), 0.0, Vector2(1.0, 0.55))
	ci.draw_circle(Vector2.ZERO, sz.x * 0.22, shell.lightened(0.12))   # cúpula
	ci.draw_circle(Vector2(-20, -18), sz.x * 0.08, Color(0.6, 0.5, 0.58, 0.8))
	ci.draw_set_transform(Vector2.ZERO)
	for q in 7:   # placas
		var x := c.x - sz.x * 0.36 + q * sz.x * 0.12
		ci.draw_line(Vector2(x, c.y - sz.y * 0.1), Vector2(x - 10, c.y + sz.y * 0.14), shell.darkened(0.35), 4.0)
	for q in 6:   # janelas verdes
		var p := Vector2(c.x - sz.x * 0.3 + q * sz.x * 0.12, c.y + sz.y * 0.02)
		ci.draw_circle(p, 10.0, Color(0.3, 0.6, 0.25))
		ci.draw_circle(p, 6.0, Color(0.6, 1.0, 0.45))
	for q in 5:   # espinhos embaixo
		var b := Vector2(c.x - sz.x * 0.3 + q * sz.x * 0.15, c.y + sz.y * 0.15)
		ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-10, 0), b + Vector2(0, 34), b + Vector2(10, 0)]), shell.darkened(0.45))
	if cracked:
		var cr := PackedVector2Array([Vector2(c.x - 6, c.y - sz.y * 0.32), Vector2(c.x + 10, c.y - sz.y * 0.15), Vector2(c.x - 8, c.y), Vector2(c.x + 6, c.y + sz.y * 0.18)])
		ci.draw_polyline(cr, Color(1.0, 0.55, 0.15), 9.0)
		ci.draw_polyline(cr, Color(1.0, 0.95, 0.6), 3.0)
		for q in 4:   # rachaduras menores pegando fogo
			var p0 := Vector2(c.x + (q - 1.5) * sz.x * 0.2, c.y + sz.y * (0.05 - 0.04 * (q % 2)))
			var p1 := p0 + Vector2(18, -16 if q % 2 == 0 else 14)
			ci.draw_line(p0, p1, Color(1.0, 0.5, 0.1), 5.0)
			ci.draw_circle(p0, 9.0, Color(1.0, 0.6, 0.2, 0.6))


# ---------------------------------------------------------------- textos

func _lbl(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", ShipTitle.bold_font())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.05, 0.95))
	return l


func _build_text() -> void:
	_saved = _lbl("O jardim está salvo!", 52, Color(1.0, 0.95, 0.55))
	_saved.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_saved.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_saved.position.y = 70
	_saved.modulate.a = 0.0
	add_child(_saved)
	_credits = VBoxContainer.new()
	_credits.add_theme_constant_override("separation", 6)
	_credits.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_credits.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_credits.visible = false
	add_child(_credits)
	var lines := [
		["JARDIM DE AVENTURAS", 54, Color(1.0, 0.92, 0.45)], ["", 30, Color.WHITE],
		["Criado por", 26, Color(0.8, 1.0, 0.8)], ["Pedro Henrique Guida", 44, Color.WHITE], ["", 26, Color.WHITE],
		["Ideias, fases e testes", 26, Color(0.8, 1.0, 0.8)], ["Pedro Henrique Guida", 40, Color.WHITE], ["", 26, Color.WHITE],
		["Feito com", 24, Color(0.8, 1.0, 0.8)], ["Godot Engine", 34, Color.WHITE], ["", 30, Color.WHITE],
		["Obrigado por jogar!", 40, Color(1.0, 0.75, 0.85)],
	]
	for ln in lines:
		_credits.add_child(_lbl(ln[0], ln[1], ln[2]))
	# FIM + pontos + botões (aparecem no fim)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.visible = false
	add_child(box)
	_end_box = box
	box.add_child(_lbl("FIM", 96, Color(1.0, 0.92, 0.45)))
	box.add_child(_lbl("Pontos: %d" % score, 34, Color.WHITE))
	box.add_child(_lbl("Insetos no álbum: %d de %d" % [InsectAlbum.count(), InsectAlbum.DATA.size()], 24, Color(0.8, 1.0, 0.8)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var ab := Button.new()
	ab.text = "Álbum dos Insetos"
	ShipTitle.style_button(ab, Color(0.45, 0.95, 0.45))
	ab.custom_minimum_size = Vector2(250, 60)
	ab.add_theme_font_size_override("font_size", 24)
	ab.pressed.connect(func(): album_pressed.emit())
	row.add_child(ab)
	var go := Button.new()
	go.text = "Continuar"
	ShipTitle.style_button(go, Color(1.0, 0.75, 0.4))
	go.custom_minimum_size = Vector2(200, 60)
	go.add_theme_font_size_override("font_size", 24)
	go.pressed.connect(_finish)
	row.add_child(go)
	var skip := Button.new()   # pular a cena
	skip.text = "Pular"
	ShipTitle.style_button(skip, Color(0.8, 0.8, 0.8))
	skip.custom_minimum_size = Vector2(110, 48)
	skip.add_theme_font_size_override("font_size", 20)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.position = Vector2(-126, 14)
	skip.pressed.connect(func():
		_skipped = true
		_t = T_CREDITS + CREDITS_DUR
		skip.queue_free())
	add_child(skip)


func _finish() -> void:
	finished.emit()
	queue_free()


# ---------------------------------------------------------------- animação

func _process(delta: float) -> void:
	if not _ready_to_play:
		return
	_t += delta
	var sz := size
	# fumaça e fogo saindo da nave enquanto ela cai
	if _t > T_HIT and _t < T_HIT + 3.0:   # coluna de fumaça subindo de onde caiu
		_emit += delta * 22.0
		while _emit >= 1.0:
			_emit -= 1.0
			_parts.append({"pos": Vector2(sz.x * 0.45 + randf_range(-50, 50), sz.y * 0.8), "vel": Vector2(randf_range(-25, 25), randf_range(-170, -90)),
				"t": 0.0, "life": randf_range(1.6, 2.6), "s": randf_range(30, 55), "col": Color(0.32, 0.3, 0.3), "g": 0.0})
	elif _t > T_SHIP_IN and _t < T_BREAK + 2.0:
		_emit += delta * (14.0 if _t < T_CRACK else 30.0)
		while _emit >= 1.0:
			_emit -= 1.0
			var src: Vector2 = _ship_pos(sz) if _t < T_BREAK else _bug_pos(sz)
			var fire := randf() < (0.35 if _t > T_CRACK else 0.15)
			_parts.append({"pos": src + Vector2(randf_range(-60, 60), randf_range(-10, 20)), "vel": Vector2(randf_range(-20, 20), randf_range(-40, -10)),
				"t": 0.0, "life": randf_range(1.0, 2.0), "s": randf_range(18, 34) if not fire else randf_range(10, 18),
				"col": Color(1.0, 0.55, 0.15) if fire else Color(0.3, 0.28, 0.3), "g": 0.0})
	if _t >= T_HIT and not _boom_done:   # o inseto bateu no chão: explosão
		_boom_done = true
		var c := Vector2(sz.x * 0.45, sz.y * 0.8)
		for k in 90:
			var a := randf_range(PI * 1.05, PI * 1.95) if k < 60 else randf() * TAU
			var sp := randf_range(150, 650)
			var col: Color = [Color(1.0, 0.85, 0.4), Color(1.0, 0.5, 0.15), Color(0.35, 0.3, 0.3), Color(0.55, 1.0, 0.4)][k % 4]
			_parts.append({"pos": c, "vel": Vector2.from_angle(a) * sp, "t": 0.0, "life": randf_range(1.0, 2.4), "s": randf_range(18, 55), "col": col, "g": 380.0})
		PedroAudio.play("explosao", Vector2.INF, PedroAudio.SYSTEM_BUS, 0.45, 2.0)
		PedroAudio.play("explosao", Vector2.INF, PedroAudio.SYSTEM_BUS, 0.7, 0.0)
	for i in range(_parts.size() - 1, -1, -1):
		var p: Dictionary = _parts[i]
		p.t += delta
		p.vel.y += float(p.g) * delta
		p.vel *= 1.0 - 0.8 * delta
		p.pos += p.vel * delta
		if p.t >= p.life:
			_parts.remove_at(i)
	# sons da cena
	if _t - delta < T_SHIP_IN and _t >= T_SHIP_IN:
		PedroAudio.play("meteoro", Vector2.INF, PedroAudio.SYSTEM_BUS, 0.6, 0.0)
	if _t - delta < T_CRACK and _t >= T_CRACK:
		PedroAudio.play("explosao", Vector2.INF, PedroAudio.SYSTEM_BUS, 1.2, -6.0)
	if _t - delta < T_BREAK and _t >= T_BREAK:
		PedroAudio.play("explosao", Vector2.INF, PedroAudio.SYSTEM_BUS, 0.8, -2.0)
		PedroAudio.play("meteoro", Vector2.INF, PedroAudio.SYSTEM_BUS, 0.9, -2.0)
	# textos
	_saved.modulate.a = clampf((_t - T_SAVED) / 0.8, 0.0, 1.0) * clampf((T_CREDITS + 1.5 - _t) / 1.0, 0.0, 1.0)
	if _t >= T_CREDITS:
		_credits.visible = true
		var k := clampf((_t - T_CREDITS) / CREDITS_DUR, 0.0, 1.0)
		_credits.position.y = lerpf(sz.y + 20.0, -_credits.size.y - 40.0, k)
		_credits.position.x = (sz.x - _credits.size.x) / 2.0
		if k >= 1.0:
			_credits.visible = false
			_end_box.visible = true
	_stage.position = Vector2.ZERO
	if _t > T_HIT and _t < T_HIT + 0.9:   # tremida
		var sh := (1.0 - (_t - T_HIT) / 0.9) * 14.0
		_stage.position = Vector2(randf_range(-sh, sh), randf_range(-sh, sh))
	_stage.queue_redraw()


## Onde está a nave: entra pelo alto à direita, cruzando o céu e descendo.
func _ship_pos(sz: Vector2) -> Vector2:
	var k := clampf((_t - T_SHIP_IN) / (T_BREAK - T_SHIP_IN), 0.0, 1.0)
	var p := Vector2(sz.x * 1.2, sz.y * 0.05).lerp(Vector2(sz.x * 0.45, sz.y * 0.32), 1.0 - pow(1.0 - k, 2.0))
	return p + Vector2(0, sin(_t * 9.0) * 6.0 * k)


## O inseto gigante caindo depois que a nave se parte.
func _bug_pos(sz: Vector2) -> Vector2:
	var k := clampf((_t - T_BREAK) / (T_HIT - T_BREAK), 0.0, 1.0)
	var from := Vector2(sz.x * 0.45, sz.y * 0.32)
	return from.lerp(Vector2(sz.x * 0.45, sz.y * 0.8), k * k)


func _draw_stage() -> void:
	if not _ready_to_play:
		return
	var ci := _stage
	var sz := size
	var fade := clampf(_t / 0.8, 0.0, 1.0)
	ci.draw_texture_rect(_sky, Rect2(Vector2(-20, -20), sz + Vector2(40, 40)), false, Color(fade, fade, fade))
	# fumaça atrás
	for p in _parts:
		if p.col.r < 0.5:
			_draw_part(ci, p)
	var shw := minf(sz.x * 0.42, 520.0)
	var ship_sz := Vector2(shw, shw * 0.5)
	if _t >= T_SHIP_IN and _t < T_BREAK:   # nave inteira (rachada depois de T_CRACK)
		var pos := _ship_pos(sz)
		var tex := _ship_cracked if _t >= T_CRACK else _ship
		var tilt := -0.18 + sin(_t * 5.0) * 0.06 + (sin(_t * 40.0) * 0.03 if _t >= T_CRACK else 0.0)
		ci.draw_set_transform(pos, tilt, Vector2.ONE)
		ci.draw_texture_rect(tex, Rect2(-ship_sz / 2.0, ship_sz), false)
		ci.draw_set_transform(Vector2.ZERO)
	elif _t >= T_BREAK and _t < T_BREAK + 3.0:   # duas metades caindo para os lados
		var k := _t - T_BREAK
		var c0 := Vector2(sz.x * 0.45, sz.y * 0.32)
		for side in [-1.0, 1.0]:
			var p := c0 + Vector2(side * (ship_sz.x * 0.25 + 160.0 * k), 160.0 * k * k)
			ci.draw_set_transform(p, side * 0.6 * k, Vector2.ONE)
			var half := Rect2(Vector2(-ship_sz.x * 0.25, -ship_sz.y / 2.0), Vector2(ship_sz.x * 0.5, ship_sz.y))
			var src := Rect2(0 if side < 0 else 256, 0, 256, 256)
			ci.draw_texture_rect_region(_ship_cracked, half, src)
			ci.draw_set_transform(Vector2.ZERO)
		if k < 0.5:   # clarão do rompimento
			ci.draw_texture_rect(_dot, Rect2(c0 - Vector2(220, 220) * (0.5 + k), Vector2(440, 440) * (0.5 + k)), false, Color(1.0, 0.95, 0.7, 1.0 - k * 2.0))
	if _t >= T_BREAK and _t < T_HIT and _bug:   # o inseto gigante caindo, girando
		var k2 := clampf((_t - T_BREAK) / (T_HIT - T_BREAK), 0.0, 1.0)
		var bs := lerpf(260.0, 560.0, k2)
		ci.draw_set_transform(_bug_pos(sz), (_t - T_BREAK) * 3.2, Vector2.ONE)
		ci.draw_texture_rect(_bug, Rect2(-Vector2(bs, bs) / 2.0, Vector2(bs, bs)), false)
		ci.draw_set_transform(Vector2.ZERO)
	# fogo e pedaços na frente
	for p in _parts:
		if p.col.r >= 0.5:
			_draw_part(ci, p)
	if _t >= T_HIT and _t < T_HIT + 1.6:   # onda de choque e clarão
		var k3 := (_t - T_HIT) / 1.6
		var c := Vector2(sz.x * 0.45, sz.y * 0.8)
		var rr := lerpf(60.0, sz.x * 0.9, k3)
		ci.draw_texture_rect(_ring, Rect2(c - Vector2(rr, rr * 0.5), Vector2(rr * 2.0, rr)), false, Color(1, 0.95, 0.8, 1.0 - k3))
		var fb := lerpf(120.0, 340.0, sqrt(k3))   # bola de fogo
		ci.draw_texture_rect(_dot, Rect2(c - Vector2(fb, fb), Vector2(fb, fb) * 2.0), false, Color(1.0, 0.5, 0.15, 1.0 - k3))
		ci.draw_texture_rect(_dot, Rect2(c - Vector2(fb, fb) * 0.6, Vector2(fb, fb) * 1.2), false, Color(1.0, 0.85, 0.4, 1.0 - k3))
		ci.draw_texture_rect(_dot, Rect2(c - Vector2(fb, fb) * 0.3, Vector2(fb, fb) * 0.6), false, Color(1.0, 1.0, 0.85, 1.0 - k3))
	if _t >= T_HIT and _t < T_HIT + 0.6:   # tela branca
		ci.draw_rect(Rect2(Vector2(-30, -30), sz + Vector2(60, 60)), Color(1, 1, 1, 1.0 - (_t - T_HIT) / 0.6))
	if _t >= T_CREDITS:   # escurece um pouco para os créditos
		ci.draw_rect(Rect2(Vector2(-30, -30), sz + Vector2(60, 60)), Color(0, 0.05, 0, 0.45 * clampf((_t - T_CREDITS) / 1.5, 0.0, 1.0)))


func _draw_part(ci: CanvasItem, p: Dictionary) -> void:
	var k: float = p.t / p.life
	var s: float = p.s * (1.0 + k * (1.5 if p.col.r < 0.5 else 0.3))
	ci.draw_texture_rect(_dot, Rect2(p.pos - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(p.col, (1.0 - k * k) * 0.95))


func _gui_input(ev: InputEvent) -> void:
	# toque no fim dos créditos: pula para o FIM
	if ev is InputEventMouseButton and ev.pressed and _t > T_CREDITS + 2.0 and not _end_box.visible:
		_t = T_CREDITS + CREDITS_DUR
