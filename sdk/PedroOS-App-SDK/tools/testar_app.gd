extends Control
## Roda o app dentro de uma "janela" de teste, sem o PedroOS (F5 no SDK).
## Clique com o botão direito para simular um tiro do World.

const APP_ID := "tinta"

var app: Control


func _ready() -> void:
	var m = JSON.parse_string(FileAccess.get_file_as_string("res://apps/%s/app.json" % APP_ID))
	var s: Script = load(m.principal)
	var info: Dictionary = s.app_info()
	app = s.new()
	if app.has_method("pedro_init"):
		app.pedro_init(null, null, FakeDesktop.new())
	app.position = Vector2(40, 60)
	app.size = info.get("size", Vector2(400, 300))
	app.clip_contents = true
	add_child(app)
	var l := Label.new()
	l.text = "%s %s  —  botão direito = tiro do World  |  Ctrl+Z = desfazer" % [m.nome, m.versao]
	l.position = Vector2(40, 20)
	add_child(l)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if app.has_method("on_world_hit"):
			app.on_world_hit(event.global_position, Vector2.RIGHT)
	if event is InputEventKey and event.pressed and event.keycode == KEY_Z and event.ctrl_pressed:
		if app.has_method("pedro_undo"):
			app.pedro_undo()


func _draw() -> void:
	draw_rect(Rect2(Vector2(36, 56), app.size + Vector2(8, 8)), Color(0.25, 0.45, 0.85))


## Imitação mínima do Desktop do PedroOS para testar apps fora dele:
## desktop.fs funciona (arquivos em user://pedrofs deste projeto); sem som.
class FakeDesktop extends RefCounted:
	var fs = load("res://tools/pedro_fs_sdk.gd")
	var audio = null

	func _init() -> void:
		fs.ensure()

	func open_file(_path: String) -> bool:
		return false
