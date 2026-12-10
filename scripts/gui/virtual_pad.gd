class_name VirtualPad
extends Control
## Controle na tela para celular: direcional (como WASD) à esquerda e botão de
## tiro (como Espaço) à direita. Suporta multitoque: dá para mover e atirar ao
## mesmo tempo. Escreve em PedroInput.move / PedroInput.fire.
##
## No PC também funciona com o mouse (para testar).

const STICK_R := 62.0     ## raio da base do direcional
const KNOB_R := 26.0
const FIRE_R := 46.0
const MARGIN := 18.0

var bottom_margin := 36.0   ## espaço da barra de tarefas
var _stick_touch := -2      ## índice do toque no direcional (-1 = mouse, -2 = nenhum)
var _fire_touches := {}     ## índices de toque segurando o tiro
var _knob := Vector2.ZERO   ## deslocamento do pino em relação ao centro
var _stick_area: Control
var _fire_area: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Áreas que "engolem" o mouse emulado do toque, para não clicar no que está atrás.
	_stick_area = _make_area(STICK_R * 2 + 20)
	_fire_area = _make_area(FIRE_R * 2 + 20)
	visibility_changed.connect(_release_all)


func _make_area(d: float) -> Control:
	var a := Control.new()
	a.size = Vector2(d, d)
	a.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(a)
	return a


func stick_center() -> Vector2:
	return Vector2(MARGIN + STICK_R + 10, size.y - bottom_margin - MARGIN - STICK_R - 10)


func fire_center() -> Vector2:
	return Vector2(size.x - MARGIN - FIRE_R - 10, size.y - bottom_margin - MARGIN - FIRE_R - 10)


## Área do direcional (coordenadas locais), com folga. Os ícones do desktop
## são organizados para nunca ficar embaixo dela.
func stick_rect() -> Rect2:
	var r := STICK_R + 16
	return Rect2(stick_center() - Vector2(r, r), Vector2(r, r) * 2)


func fire_rect() -> Rect2:
	var r := FIRE_R + 16
	return Rect2(fire_center() - Vector2(r, r), Vector2(r, r) * 2)


## Ponto (coordenadas do desktop) cai em alguma parte do controle?
func covers(global_pt: Vector2) -> bool:
	if not is_visible_in_tree():
		return false
	var p := global_pt - get_global_rect().position
	return p.distance_to(stick_center()) <= STICK_R + 10 or p.distance_to(fire_center()) <= FIRE_R + 10


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return   # escondido: não redesenha (deixa o modo econômico agir)
	_stick_area.position = stick_center() - _stick_area.size / 2
	_fire_area.position = fire_center() - _fire_area.size / 2
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_touch(event.index, _to_local(event.position), event.pressed)
	elif event is InputEventScreenDrag:
		if event.index == _stick_touch:
			_drag_stick(_to_local(event.position))
	elif not DisplayServer.is_touchscreen_available():
		# PC: o mouse imita um dedo (índice -1)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_touch(-1, _to_local(event.position), event.pressed)
		elif event is InputEventMouseMotion and _stick_touch == -1:
			_drag_stick(_to_local(event.position))


func _to_local(p: Vector2) -> Vector2:
	return p - get_global_rect().position


func _touch(index: int, p: Vector2, pressed: bool) -> void:
	if pressed:
		if _stick_touch == -2 and p.distance_to(stick_center()) <= STICK_R + 10:
			_stick_touch = index
			_drag_stick(p)
		elif p.distance_to(fire_center()) <= FIRE_R + 10:
			_fire_touches[index] = true
			PedroInput.fire = true
	else:
		if index == _stick_touch:
			_stick_touch = -2
			_knob = Vector2.ZERO
			PedroInput.move = Vector2.ZERO
		if _fire_touches.erase(index):
			PedroInput.fire = not _fire_touches.is_empty()


func _drag_stick(p: Vector2) -> void:
	_knob = (p - stick_center()).limit_length(STICK_R)
	var v := _knob / STICK_R
	PedroInput.move = v if v.length() > 0.15 else Vector2.ZERO   # zona morta


func _release_all() -> void:
	_stick_touch = -2
	_fire_touches.clear()
	_knob = Vector2.ZERO
	PedroInput.reset()


func _draw() -> void:
	var sc := stick_center()
	PedroDraw.dot(self, sc, STICK_R, Color(1, 1, 1, 0.10))
	draw_arc(sc, STICK_R, 0, TAU, 48, Color(1, 1, 1, 0.45), 2.0, true)
	for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var tip: Vector2 = sc + d * (STICK_R - 10)
		var side := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([tip, tip - d * 10 + side * 7, tip - d * 10 - side * 7]), Color(1, 1, 1, 0.35))
	PedroDraw.dot(self, sc + _knob, KNOB_R, Color(0.6, 0.9, 1.0, 0.55 if _stick_touch != -2 else 0.35))

	var fc := fire_center()
	var on := PedroInput.fire
	PedroDraw.dot(self, fc, FIRE_R, Color(1.0, 0.45, 0.3, 0.55 if on else 0.28))
	draw_arc(fc, FIRE_R, 0, TAU, 48, Color(1, 0.8, 0.7, 0.7), 2.0, true)
	draw_string(ThemeDB.fallback_font, fc + Vector2(-FIRE_R, 6), "FOGO", HORIZONTAL_ALIGNMENT_CENTER, FIRE_R * 2, 16, Color.WHITE)
