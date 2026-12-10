class_name CalculatorApp
extends VBoxContainer
## App "Calculadora". Prova da etapa 3: um app novo reage ao World só implementando
## on_world_hit nos próprios controles, sem nenhuma mudança no World ou no Desktop.
##
## Reações:
##  - tecla atingida: balança, é "apertada" pelo tiro (digita!) e solta o próprio
##    valor em binário, que cai em partículas pelo desktop
##  - visor atingido: mostra ERRO, treme e perde o que estava digitado

const KEYS := [
	"7", "8", "9", "/",
	"4", "5", "6", "*",
	"1", "2", "3", "-",
	"C", "0", "=", "+",
]

signal pedro_changed

var display: CalcDisplay
var expr := ""
var _history: Array[String] = []   ## valores anteriores do visor (para desfazer)
var world: PedroWorld


# ---------------------------------------------------------------- contrato de app

static func app_info() -> Dictionary:
	return {"id": "calc", "title": "Calculadora", "icon_label": "Calculadora",
		"size": Vector2(300, 340), "interaction": PedroWorld.Interaction.WORLD}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c - Vector2(18, 24), Vector2(36, 48)), Color(0.22, 0.24, 0.3))
	ci.draw_rect(Rect2(c + Vector2(-13, -19), Vector2(26, 10)), Color(0.6, 0.85, 0.6))
	for row in 3:
		for col in 3:
			ci.draw_rect(Rect2(c + Vector2(-13 + col * 9, -4 + row * 9), Vector2(7, 7)), Color(0.85, 0.85, 0.9))

func pedro_init(p_world: PedroWorld, _window, _desktop) -> void:
	world = p_world

# ----------------------------------------------------------------


## Binário da tecla: números pelo valor (7 -> 111), símbolos pelo código ASCII (+ -> 101011).
static func key_binary(k: String) -> String:
	var n := int(k) if k.is_valid_int() else k.unicode_at(0)
	return String.num_int64(n, 2)


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	display = CalcDisplay.new()
	display.calc = self
	add_child(display)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	add_child(grid)
	for k in KEYS:
		var b := CalcKey.new()
		b.calc = self
		b.text = k
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(press_key.bind(k))
		grid.add_child(b)
	_refresh()


## Guarda o valor atual antes de mudar (entra no desfazer).
func _remember() -> void:
	_history.append(expr)
	if _history.size() > 200:
		_history.pop_front()
	pedro_changed.emit()


func pedro_save_state() -> Dictionary:
	return {"expr": expr}


func pedro_load_state(s: Dictionary) -> void:
	expr = s.get("expr", "")
	_history.clear()
	_refresh()


func pedro_undo() -> void:
	if _history.is_empty():
		return
	expr = _history.pop_back()
	_refresh()


func pedro_can_undo() -> bool:
	return not _history.is_empty()


func press_key(k: String) -> void:
	_remember()
	match k:
		"C":
			expr = ""
		"=":
			expr = evaluate(expr)
			if expr == "ERRO":
				PedroAudio.play_event("erro")
		_:
			if expr == "ERRO":
				expr = ""
			expr += k
	_refresh()


## Avalia a expressão com o Expression do Godot. Números viram float para que
## 7/2 dê 3.5 e não 3.
static func evaluate(e: String) -> String:
	if e.is_empty():
		return ""
	var re := RegEx.new()
	re.compile("(?<![\\d.])\\d+(?![\\d.])")   # só inteiros: 12 -> 12.0
	var as_float := re.sub(e, "$0.0", true)
	var ex := Expression.new()
	if ex.parse(as_float) != OK:
		return "ERRO"
	var r = ex.execute()
	if ex.has_execute_failed() or not (r is float or r is int) or is_inf(float(r)) or is_nan(float(r)):
		return "ERRO"
	var f := float(r)
	if is_equal_approx(f, roundf(f)) and absf(f) < 1e15:
		return str(int(roundf(f)))
	return str(snappedf(f, 0.000001))


func _refresh() -> void:
	display.text = expr if expr != "" else "0"


## Visor: reage quebrando a conta.
class CalcDisplay extends Label:
	var calc: CalculatorApp
	var _tw: Tween

	func _ready() -> void:
		horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		custom_minimum_size = Vector2(0, 56)
		clip_text = true
		add_theme_font_size_override("font_size", 28)
		add_theme_color_override("font_color", Color(0.1, 0.25, 0.1))
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.6, 0.85, 0.6)
		bg.set_content_margin_all(8)
		add_theme_stylebox_override("normal", bg)

	func on_world_hit(_pt: Vector2, dir: Vector2) -> void:
		calc._remember()
		calc.expr = "ERRO"
		calc._refresh()
		if _tw:
			_tw.kill()
		modulate = Color(1.0, 0.4, 0.3)
		_tw = create_tween()
		_tw.tween_property(self, "modulate", Color.WHITE, 0.5)


## Tecla: balança, é "apertada" pelo tiro e solta o próprio binário.
class CalcKey extends Button:
	var calc: CalculatorApp
	var _tw: Tween

	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE

	func on_world_hit(_pt: Vector2, _dir: Vector2) -> void:
		if calc.world:
			calc.world.spawn_glyphs(get_global_rect().get_center(), CalculatorApp.key_binary(text), Color(0.45, 1.0, 0.55), 22, PedroAudio.app_bus("calc"))
		pressed.emit()
		if _tw:
			_tw.kill()
		pivot_offset = size / 2
		modulate = Color(0.5, 1.0, 0.6)
		_tw = create_tween()
		_tw.tween_property(self, "rotation", randf_range(-0.4, 0.4), 0.06)
		_tw.tween_property(self, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_tw.parallel().tween_property(self, "modulate", Color.WHITE, 0.6)
