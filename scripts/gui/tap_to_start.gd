class_name TapToStart
extends Control
## Tela "Toque para ligar" (só na versão Web): o navegador, principalmente no iPhone,
## só deixa tocar som depois de um toque da pessoa. O toque liga a música e a abertura.

signal started

var _t := 0.0
var message := "Toque para ligar"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		accept_event()
		start()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed:
		start()


func start() -> void:
	if is_queued_for_deletion():
		return
	started.emit()
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.1))
	var font := ThemeDB.fallback_font
	var c := size / 2
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	# botão de ligar
	var r := minf(size.x, size.y) * 0.12
	draw_arc(c - Vector2(0, r * 0.4), r, deg_to_rad(-60), deg_to_rad(240), 48, Color(0.45, 0.85, 1.0, 0.6 + 0.4 * pulse), 6.0)
	draw_line(c - Vector2(0, r * 1.5), c - Vector2(0, r * 0.4), Color(0.45, 0.85, 1.0, 0.6 + 0.4 * pulse), 6.0)
	draw_string(font, Vector2(0, c.y + r * 1.3), "PedroOS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(0.9, 0.93, 1.0))
	draw_string(font, Vector2(0, c.y + r * 1.3 + 34), message, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.6, 0.7, 0.9, 0.5 + 0.5 * pulse))
