class_name FilesApp
extends VBoxContainer
## App "Arquivos": navega no sistema de arquivos do PedroOS (PedroFS).
## Tocar numa pasta entra nela; tocar num .txt abre no Editor.
## Quando um tiro acerta um item, o nome dele cai em letras pelo desktop.

var world: PedroWorld
var desktop
var cwd := "/Documentos"
var list: FileList
var _path_label: Label
var _delete_btn: Button
var _confirm_delete := false
var _rename_box: HBoxContainer
var _rename_edit: LineEdit
var _rename_path := ""
var _message: Label


static func app_info() -> Dictionary:
	return {"id": "arquivos", "title": "Arquivos", "icon_label": "Arquivos",
		"size": Vector2(420, 330), "interaction": PedroWorld.Interaction.WORLD}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c + Vector2(-22, -18), Vector2(18, 8)), Color(0.95, 0.75, 0.25))
	ci.draw_rect(Rect2(c + Vector2(-22, -12), Vector2(44, 34)), Color(1.0, 0.82, 0.35))
	ci.draw_rect(Rect2(c + Vector2(-22, -12), Vector2(44, 34)), Color(0.7, 0.5, 0.1), false, 1.5)


func pedro_init(p_world: PedroWorld, _window, p_desktop) -> void:
	world = p_world
	desktop = p_desktop


func _ready() -> void:
	PedroFS.ensure()
	var bar := HBoxContainer.new()
	add_child(bar)
	for item in [["Subir", _go_up], ["Nova pasta", _new_folder], ["Novo texto", _new_text], ["Renomear", _start_rename], ["Apagar", _ask_delete]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(item[1])
		bar.add_child(b)
		if item[0] == "Apagar":
			_delete_btn = b
	# linha de renomear (aparece no lugar, sem janela extra)
	_rename_box = HBoxContainer.new()
	_rename_box.visible = false
	_rename_edit = LineEdit.new()
	_rename_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rename_edit.text_submitted.connect(func(_t): confirm_rename())
	_rename_box.add_child(_rename_edit)
	for item in [["OK", confirm_rename], ["Cancelar", cancel_rename]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(item[1])
		_rename_box.add_child(b)
	add_child(_rename_box)
	_message = Label.new()
	_message.visible = false
	_message.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
	add_child(_message)
	_path_label = Label.new()
	_path_label.clip_text = true
	add_child(_path_label)
	list = FileList.new()
	list.app = self
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.focus_mode = Control.FOCUS_NONE
	list.item_clicked.connect(_on_item_clicked)
	list.item_activated.connect(_open_index)
	add_child(list)
	refresh()


func go_to(dir: String) -> void:
	if PedroFS.is_dir(dir):
		cwd = PedroFS.normalize(dir)
	refresh()


func refresh() -> void:
	_path_label.text = "  " + cwd
	list.clear()
	for e in PedroFS.list(cwd):
		var label: String = ("[pasta]  " if e.is_dir else "") + e.name
		var i := list.add_item(label)
		list.set_item_metadata(i, e)
	if list.item_count == 0:
		var i := list.add_item("(pasta vazia)")
		list.set_item_disabled(i, true)
		list.set_item_metadata(i, null)
	_cancel_delete()


func selected_path() -> String:
	var sel := list.get_selected_items()
	if sel.is_empty() or list.get_item_metadata(sel[0]) == null:
		return ""
	return PedroFS.join(cwd, list.get_item_metadata(sel[0]).name)


# ---------------------------------------------------------------- ações

func _on_item_clicked(index: int, _pos: Vector2, _button: int) -> void:
	_cancel_delete()
	# no celular um toque já abre; no PC precisa de duplo clique
	if DisplayServer.is_touchscreen_available():
		_open_index(index)


func _open_index(index: int) -> void:
	if list.get_item_metadata(index) == null:
		return
	var e: Dictionary = list.get_item_metadata(index)
	var path := PedroFS.join(cwd, e.name)
	if e.is_dir:
		go_to(path)
	elif desktop:
		desktop.open_file(path)


func _go_up() -> void:
	go_to(PedroFS.parent(cwd))


func _new_folder() -> void:
	PedroFS.make_dir(PedroFS.join(cwd, PedroFS.unique_name(cwd, "Nova pasta")))
	refresh()


func _new_text() -> void:
	var path := PedroFS.join(cwd, PedroFS.unique_name(cwd, "texto", ".txt"))
	PedroFS.write_text(path, "")
	refresh()
	if desktop:
		desktop.open_file(path)


## Renomear: mostra o nome atual numa caixa de texto, com OK e Cancelar.
func _start_rename() -> void:
	var path := selected_path()
	if path == "":
		_show_message("Escolha um arquivo ou pasta para renomear.")
		return
	_rename_path = path
	_rename_edit.text = PedroFS.file_name(path)
	_rename_box.visible = true
	_rename_edit.grab_focus()
	# seleciona o nome sem a extensão, para trocar só ele
	var base := _rename_edit.text.get_basename().length()
	_rename_edit.select(0, base if base > 0 else _rename_edit.text.length())


func confirm_rename() -> String:
	if _rename_path == "":
		return "nada para renomear"
	var old := _rename_path
	var why := PedroFS.rename(old, _rename_edit.text)
	if why != "":
		_show_message("Não renomeou: " + why)
		PedroAudio.play_event("erro")
		return why
	var new_path := PedroFS.join(PedroFS.parent(old), _rename_edit.text.strip_edges())
	cancel_rename()
	refresh()
	# avisa os apps que estavam com esse arquivo aberto
	if desktop:
		desktop.file_renamed(old, new_path)
	return ""


func cancel_rename() -> void:
	_rename_path = ""
	_rename_box.visible = false
	_message.visible = false


func _show_message(t: String) -> void:
	_message.text = t
	_message.visible = true
	get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(_message): _message.visible = false)


## Apagar pede confirmação: o botão vira "Confirmar?" por 3 segundos.
func _ask_delete() -> void:
	var path := selected_path()
	if path == "":
		return
	if not _confirm_delete:
		_confirm_delete = true
		_delete_btn.text = "Confirmar?"
		_delete_btn.modulate = Color(1, 0.5, 0.4)
		get_tree().create_timer(3.0).timeout.connect(_cancel_delete)
		return
	PedroFS.remove(path)
	refresh()


func _cancel_delete() -> void:
	_confirm_delete = false
	if is_instance_valid(_delete_btn):
		_delete_btn.text = "Apagar"
		_delete_btn.modulate = Color.WHITE


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	return {"dir": cwd}


func pedro_load_state(s: Dictionary) -> void:
	go_to(s.get("dir", "/Documentos"))


## Lista que reage ao World: o nome do item atingido cai em letras.
class FileList extends ItemList:
	var app: FilesApp

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		var local := get_global_transform().affine_inverse() * global_pt
		force_update_list_size()   # garante a geometria dos itens antes de consultar
		var i := get_item_at_position(local, true)
		modulate = Color(1, 0.8, 0.4)
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.4)
		if i >= 0 and app.world and get_item_metadata(i) != null:
			var e: Dictionary = get_item_metadata(i)
			app.world.spawn_glyphs(global_pt, e.name, Color(1.0, 0.85, 0.3), 18, PedroAudio.app_bus("arquivos"))
