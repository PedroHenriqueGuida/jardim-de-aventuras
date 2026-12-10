extends Control
## App de exemplo do PedroOS: "Tinta".
## Desenhe com o dedo/mouse. Tiros do World deixam manchas de tinta.
##
## Regras para apps de pacote (veja LEIA-ME.md):
## - Sem class_name (o PedroOS carrega o script pelo caminho do manifesto).
## - Tudo dentro de res://apps/<id>/.
## - Use world/desktop recebidos em pedro_init (podem ser null fora do PedroOS).

signal pedro_changed   ## avisa o PedroOS que algo mudou (desfazer geral)

const COLORS := [Color(0.1, 0.1, 0.1), Color(0.9, 0.2, 0.2), Color(0.2, 0.5, 0.95),
	Color(0.2, 0.75, 0.3), Color(1.0, 0.75, 0.1), Color(0.75, 0.3, 0.9)]
const PALETTE_H := 36.0

var world
var window
var desktop
var strokes: Array = []   ## {"pts": PackedVector2Array, "color": Color, "w": float} ou mancha {"splat": true, ...}
var color_i := 0
var _drawing := false


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	# interaction: 0 = NONE, 1 = LOCAL, 2 = WORLD
	return {"id": "tinta", "title": "Tinta", "icon_label": "Tinta",
		"size": Vector2(440, 340), "interaction": 2}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_circle(c, 22, Color(0.95, 0.93, 0.85))
	var spots := [[Vector2(-9, -8), Color(0.9, 0.2, 0.2)], [Vector2(8, -9), Color(0.2, 0.5, 0.95)],
		[Vector2(10, 7), Color(0.2, 0.75, 0.3)], [Vector2(-8, 9), Color(1.0, 0.75, 0.1)]]
	for s in spots:
		ci.draw_circle(c + s[0], 5, s[1])


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop


# ---------------------------------------------------------------- interface

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bar := HBoxContainer.new()
	bar.position = Vector2(4, 4)
	add_child(bar)
	for i in COLORS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(28, 28)
		b.focus_mode = Control.FOCUS_NONE
		var sb := StyleBoxFlat.new()
		sb.bg_color = COLORS[i]
		sb.set_corner_radius_all(14)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): color_i = i; queue_redraw())
		bar.add_child(b)
	var clear := Button.new()
	clear.text = "Limpar"
	clear.focus_mode = Control.FOCUS_NONE
	clear.pressed.connect(func():
		strokes.append({"clear": true, "before": strokes.duplicate()})
		_changed())
	bar.add_child(clear)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.y > PALETTE_H:
			_drawing = true
			strokes.append({"pts": PackedVector2Array([event.position]), "color": COLORS[color_i], "w": 5.0})
		elif not event.pressed and _drawing:
			_drawing = false
			_changed()
	elif event is InputEventMouseMotion and _drawing:
		strokes[-1].pts.append(event.position)
		queue_redraw()


# ---------------------------------------------------------------- World

## Tiro acertou: mancha de tinta onde bateu, numa cor aleatória.
func on_world_hit(global_pt: Vector2, dir: Vector2) -> void:
	var p := get_global_transform().affine_inverse() * global_pt
	var drops := PackedVector2Array()
	for i in 7:
		drops.append(dir.rotated(randf_range(-0.8, 0.8)) * randf_range(10, 34) + Vector2(randf_range(-6, 6), randf_range(-6, 6)))
	strokes.append({"splat": true, "at": p, "r": randf_range(9, 16), "color": COLORS[randi() % COLORS.size()], "drops": drops})
	if desktop and desktop.get("audio"):
		desktop.audio.play("bip", global_pt, "App:tinta", 0.6, -6.0)
	_changed()


# ---------------------------------------------------------------- desfazer e sessão

func _changed() -> void:
	queue_redraw()
	pedro_changed.emit()


func pedro_undo() -> void:
	if strokes.is_empty():
		return
	var last = strokes.pop_back()
	if last.has("clear"):
		strokes = last.before
	queue_redraw()


func pedro_can_undo() -> bool:
	return not strokes.is_empty()


func pedro_save_state() -> Dictionary:
	var out := []
	for s in _visible_strokes().slice(-200):
		if s.has("splat"):
			out.append({"splat": true, "at": [s.at.x, s.at.y], "r": s.r, "c": s.color.to_html(), "d": Array(s.drops).map(func(v): return [v.x, v.y])})
		else:
			out.append({"c": s.color.to_html(), "w": s.w, "p": Array(s.pts).map(func(v): return [v.x, v.y])})
	return {"tracos": out}


func pedro_load_state(st: Dictionary) -> void:
	strokes = []
	for s in st.get("tracos", []):
		if s.get("splat", false):
			var d := PackedVector2Array()
			for v in s.d:
				d.append(Vector2(v[0], v[1]))
			strokes.append({"splat": true, "at": Vector2(s.at[0], s.at[1]), "r": s.r, "color": Color(s.c), "drops": d})
		else:
			var pts := PackedVector2Array()
			for v in s.p:
				pts.append(Vector2(v[0], v[1]))
			strokes.append({"pts": pts, "color": Color(s.c), "w": s.w})
	queue_redraw()


# ---------------------------------------------------------------- desenho

## O que aparece: tudo depois do último "Limpar".
func _visible_strokes() -> Array:
	var out := []
	for s in strokes:
		if s.has("clear"):
			out.clear()
		else:
			out.append(s)
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.97, 0.96, 0.92))
	draw_rect(Rect2(0, 0, size.x, PALETTE_H + 4), Color(0.88, 0.86, 0.8))
	for s in _visible_strokes():
		if s.has("splat"):
			draw_circle(s.at, s.r, s.color)
			for d in s.drops:
				draw_circle(s.at + d, s.r * 0.3, s.color)
		elif s.pts.size() > 1:
			draw_polyline(s.pts, s.color, s.w, true)
		elif s.pts.size() == 1:
			draw_circle(s.pts[0], s.w / 2, s.color)
	# cor atual
	draw_circle(Vector2(size.x - 18, 20), 9, COLORS[color_i])
	draw_arc(Vector2(size.x - 18, 20), 10, 0, TAU, 24, Color(0, 0, 0, 0.5), 1.5)
