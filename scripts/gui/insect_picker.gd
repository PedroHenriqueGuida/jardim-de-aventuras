class_name InsectPicker
extends Control
## Tela de escolha do inseto (antes de começar a aventura).
##
## Os 4 insetos lado a lado. O escolhido fica grande, pulsando (cresce e
## diminui) e faz a sua animação: a libélula voa em "8", a joaninha dá voltas,
## a abelha zumbe em zigue-zague e o vaga-lume flutua piscando com faíscas.
## Escolher: toque / clique, setas ← → (ou A / D). Confirmar: botão "VOAR!" ou
## Enter (tocar no inseto só escolhe, para não começar sem querer). Esc = voltar.

signal chosen(id: String)
signal back

var selected := 0
var _t := 0.0
var _scales: Array = []    ## escala atual de cada inseto (vai suavemente até a do alvo)
var _pop: Array = []       ## "pulinho" quando acabou de ser escolhido (1 -> 0)
var _sparks: Array = []    ## faíscas do vaga-lume / pólen da abelha
var _last_tap := -1.0
var go_button: Button
var back_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# fundo parado num filho próprio: desenhado uma vez (só redesenha se mudar de tamanho)
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	bg.draw.connect(func(): _draw_bg(bg))
	bg.resized.connect(bg.queue_redraw)
	add_child(bg)
	selected = InsectArt.index_of(InsectArt.current())
	for i in InsectArt.LIST.size():
		_scales.append(1.0)
		_pop.append(0.0)
	go_button = Button.new()
	go_button.text = "VOAR!"
	go_button.custom_minimum_size = Vector2(180, 50)
	ShipTitle.style_button(go_button, Color(0.35, 0.95, 0.5), true)
	go_button.pressed.connect(_confirm)
	add_child(go_button)
	back_button = Button.new()
	back_button.text = "Voltar"
	back_button.custom_minimum_size = Vector2(90, 38)
	ShipTitle.style_button(back_button, Color(1.0, 0.7, 0.5))
	back_button.pressed.connect(func(): back.emit())
	add_child(back_button)
	resized.connect(_place_buttons)
	visibility_changed.connect(func():
		if visible:
			selected = InsectArt.index_of(InsectArt.current())
			_pop[selected] = 1.0)
	_place_buttons.call_deferred()


func _place_buttons() -> void:
	var k := _ui_scale()
	go_button.size = Vector2(180, 50) * Vector2(1, k).max(Vector2(1, 0.8))
	go_button.position = Vector2((size.x - go_button.size.x) / 2.0, size.y - go_button.size.y - 14.0)
	back_button.position = Vector2(14, size.y - back_button.size.y - 20.0)


## Telas baixas (celular deitado no navegador): tudo um pouco menor.
func _ui_scale() -> float:
	return clampf(size.y / 560.0, 0.6, 1.3)


func _slot_center(i: int) -> Vector2:
	var n := InsectArt.LIST.size()
	return Vector2(size.x * (i + 0.5) / n, size.y * 0.46)


func select(i: int) -> void:
	i = posmod(i, InsectArt.LIST.size())
	if i == selected:
		return
	selected = i
	_pop[i] = 1.0
	InsectArt.set_current(InsectArt.LIST[i].id)
	PedroAudio.play("bip", global_position + _slot_center(i), PedroAudio.SYSTEM_BUS, 1.3, -8.0)


## Ligado entre o VOAR! e a tela de carregar o jardim: o aviso aparece na hora.
var loading := false


## Sem o aviso "Carregando" (só trocar de inseto, sem começar a fase).
var quick := false


func _confirm() -> void:
	if loading:
		return
	InsectArt.set_current(InsectArt.LIST[selected].id)
	if quick:
		chosen.emit(InsectArt.LIST[selected].id)
		return
	# Preparar a fase trava o jogo por um instante. Antes disso, o aviso
	# "Carregando..." já precisa estar desenhado na tela (espera 2 quadros).
	loading = true
	go_button.visible = false   # os botões ficariam por cima do aviso
	back_button.visible = false
	queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	chosen.emit(InsectArt.LIST[selected].id)
	loading = false
	go_button.visible = true
	back_button.visible = true


func _gui_input(ev: InputEvent) -> void:
	if loading:
		return
	var p := Vector2.INF
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		p = ev.position
	elif ev is InputEventScreenTouch and ev.pressed:
		p = ev.position
	if p == Vector2.INF:
		return
	accept_event()
	if _t - _last_tap < 0.12:   # toque que também virou clique: conta uma vez só
		return
	_last_tap = _t
	var slot_w := size.x / InsectArt.LIST.size()
	for i in InsectArt.LIST.size():
		var c := _slot_center(i)
		if absf(p.x - c.x) < slot_w / 2.0 and absf(p.y - c.y) < size.y * 0.3:
			select(i)   # tocar só escolhe; quem começa é o botão VOAR!
			return


func _input(ev: InputEvent) -> void:
	if loading or not is_visible_in_tree() or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	match ev.keycode:
		KEY_LEFT, KEY_A:
			select(selected - 1)
		KEY_RIGHT, KEY_D:
			select(selected + 1)
		KEY_ENTER, KEY_KP_ENTER:
			_confirm()
		KEY_ESCAPE:
			back.emit()
		_:
			return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	for i in _scales.size():
		var target := 1.0 if i == selected else 0.0
		_scales[i] = lerpf(_scales[i], target, 1.0 - exp(-delta * 8.0))
		_pop[i] = maxf(0.0, _pop[i] - delta * 2.5)
	# partículas do escolhido
	var id: String = InsectArt.LIST[selected].id
	if id in ["vagalume", "abelha"] and randf() < delta * (14.0 if id == "vagalume" else 9.0):
		var c: Vector2 = _slot_center(selected) + _path(id, _t)[0] * _ui_scale()
		_sparks.append({"pos": c + Vector2(randf_range(-6, 6), randf_range(-4, 10)),
			"vel": Vector2(randf_range(-18, 18), randf_range(-30, -8) if id == "vagalume" else randf_range(5, 25)),
			"life": 1.0, "col": Color(0.9, 1.0, 0.45) if id == "vagalume" else Color(1.0, 0.85, 0.3)})
	for s in _sparks:
		s.pos += s.vel * delta
		s.life -= delta * 1.2
	_sparks = _sparks.filter(func(s): return s.life > 0.0)
	queue_redraw()


## Animação própria de cada inseto: [deslocamento, direção da cabeça].
func _path(id: String, t: float) -> Array:
	match id:
		"libelula":   # voa em "8", com a cabeça para onde vai
			var p := Vector2(sin(t * 1.4) * 46.0, sin(t * 2.8) * 16.0)
			var v := Vector2(cos(t * 1.4) * 1.4 * 46.0, cos(t * 2.8) * 2.8 * 16.0)
			return [p, v.normalized()]
		"joaninha":   # dá voltinhas
			var a := t * 1.8
			return [Vector2(cos(a), sin(a) * 0.6) * 22.0, Vector2(-sin(a), cos(a) * 0.6).normalized()]
		"abelha":     # zigue-zague zumbindo, sempre de frente
			var x := sin(t * 2.2) * 34.0
			return [Vector2(x, sin(t * 9.0) * 4.0), Vector2(sin(t * 2.2 + PI / 2.0) * 0.35, -1.0).normalized()]
		_:            # vaga-lume: flutua devagar
			return [Vector2(sin(t * 0.9) * 14.0, sin(t * 1.3) * 10.0), Vector2(sin(t * 0.9) * 0.3, -1.0).normalized()]


func _draw() -> void:
	var k := _ui_scale()
	var font := ThemeDB.fallback_font
	_text(font, "Escolha seu inseto", Vector2(0, 46.0 * k), size.x, int(30 * k), Color(1.0, 0.95, 0.7))

	var n := InsectArt.LIST.size()
	for i in n:
		var info: Dictionary = InsectArt.LIST[i]
		var c := _slot_center(i)
		var s: float = _scales[i]
		var is_sel := i == selected
		# pedestal: uma folha
		var leaf_col := Color(0.35, 0.7, 0.3, 0.35 + 0.35 * s)
		_leaf(c + Vector2(0, 58.0 * k), (44.0 + 18.0 * s) * k, leaf_col)
		if is_sel:   # luz por trás do escolhido
			draw_circle(c, (72.0 + 6.0 * sin(_t * 3.0)) * k, Color(info.color, 0.16))
			draw_arc(c, (76.0 + 6.0 * sin(_t * 3.0)) * k, 0.0, TAU, 48, Color(info.color, 0.6), 2.5)
		# cresce e diminui (o escolhido), com um pulinho quando é escolhido
		var pulse := 1.0 + 0.14 * sin(_t * 4.0) * s
		var pop := 1.0 + 0.35 * sin(_pop[i] * PI) if _pop[i] > 0.0 else 1.0
		var scale: float = (1.6 + 1.5 * s) * pulse * pop * k
		var off := Vector2.ZERO
		var face := Vector2.UP
		if s > 0.02:
			var pth := _path(info.id, _t)
			off = pth[0] * s * k
			face = Vector2.UP.lerp(pth[1], s).normalized()
		var flap := 0.25 + 1.2 * s   # os outros batem as asas devagarzinho
		var alpha := 0.55 + 0.45 * s
		InsectArt.draw(self, info.id, c + off, face, _t, scale, alpha, Color(0, 0, 0, 0), flap)
		_text(font, info.name, Vector2(c.x - size.x / n / 2.0, c.y + 92.0 * k), size.x / n,
			int((15.0 + 6.0 * s) * k), Color(1, 1, 1, 0.55 + 0.45 * s))
	for sp in _sparks:
		draw_circle(sp.pos, 2.2 * k, Color(sp.col, sp.life))
	# setinhas e descrição do escolhido
	var sel: Dictionary = InsectArt.LIST[selected]
	_text(font, sel.desc, Vector2(0, size.y * 0.46 + 128.0 * k), size.x, int(15 * k), Color(1, 1, 1, 0.85))
	var hint := "Toque num inseto para escolher e depois em VOAR!" if DisplayServer.is_touchscreen_available() \
		else "Setas para escolher  •  Enter para voar"
	_text(font, hint, Vector2(0, 46.0 * k + 26.0 * k), size.x, int(12 * k), Color(1, 1, 1, 0.5))
	if loading:   # aviso por cima de tudo
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.03, 0.72))
		var bw := minf(size.x * 0.8, 420.0 * k)
		var box := Rect2((size.x - bw) / 2.0, size.y * 0.5 - 44.0 * k, bw, 88.0 * k)
		draw_rect(box, Color(0.1, 0.22, 0.12, 0.95))
		draw_rect(box, Color(sel.color, 0.8), false, 2.5)
		_text(font, "Carregando o jardim...", Vector2(0, box.get_center().y + 9.0 * k), size.x, int(24 * k), Color(1.0, 0.95, 0.7))


func _draw_bg(ci: Control) -> void:
	# fundo fosco, liso, com um degradê bem fraquinho (verde-acinzentado):
	# nada atrás disputa com o inseto que está sendo escolhido
	var sz := ci.size
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(sz.x, 0), sz, Vector2(0, sz.y)]),
		PackedColorArray([Color(0.2, 0.27, 0.25), Color(0.22, 0.28, 0.24), Color(0.14, 0.2, 0.16), Color(0.13, 0.19, 0.17)]))


func _text(font: Font, s: String, pos: Vector2, w: float, fs: int, col: Color) -> void:
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 5, Color(0.02, 0.08, 0.03, 0.75))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, col)


func _leaf(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.28 * (1.0 - 0.5 * absf(cos(a)))))
	draw_colored_polygon(pts, col)
	draw_line(c - Vector2(r * 0.9, 0), c + Vector2(r * 0.9, 0), Color(col.lightened(0.3), col.a), 1.5)
