class_name TextEditorApp
extends VBoxContainer
## App "Editor de Texto". Não sabe que a nave existe; só implementa reações.
## Abre e salva arquivos pelo sistema de arquivos do PedroOS (PedroFS).

const DEFAULT_PATH := "/Documentos/nota.txt"

## Avisa o desktop que algo mudou (para o desfazer geral saber a ordem).
signal pedro_changed

var editor: HitTextEdit
var current_path := DEFAULT_PATH
var window: PedroWindow
var desktop
var _last_version := 0
var _save_btn: HitButton


static func app_info() -> Dictionary:
	return {"id": "editor", "title": "Editor de Texto", "icon_label": "Editor de Texto",
		"size": Vector2(470, 340), "interaction": PedroWorld.Interaction.WORLD,
		"opens": ["txt", "md", "json", "cfg", "ini", "csv", ""]}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c - Vector2(19, 24), Vector2(38, 48)), Color(0.95, 0.95, 0.9))
	for i in 5:
		ci.draw_line(c + Vector2(-13, -14 + i * 7), c + Vector2(13 - (i % 2) * 8, -14 + i * 7), Color(0.3, 0.3, 0.4), 2.0)


func pedro_init(_world, p_window: PedroWindow, p_desktop) -> void:
	window = p_window
	desktop = p_desktop


func _ready() -> void:
	var bar := HBoxContainer.new()
	add_child(bar)
	for label in ["Novo", "Abrir", "Salvar", "Refazer"]:
		var b := HitButton.new()
		b.text = label
		b.pressed.connect(_on_button.bind(label))
		bar.add_child(b)
		if label == "Salvar":
			_save_btn = b

	editor = HitTextEdit.new()
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(editor)
	if PedroFS.exists(current_path):
		_set_text(PedroFS.read_text(current_path))
	else:
		_set_text(_welcome_text())
	editor.text_changed.connect(_on_text_changed)
	editor.burned.connect(_on_text_changed)
	_update_title()


# ---------------------------------------------------------------- arquivos

## Abre um arquivo do PedroFS (chamado pelo app Arquivos via desktop).
func open_file(path: String) -> void:
	current_path = PedroFS.normalize(path)
	_set_text(PedroFS.read_text(current_path))
	_update_title()


## O arquivo aberto (ou a pasta dele) foi renomeado no app Arquivos.
func on_file_renamed(old_path: String, new_path: String) -> void:
	if current_path == old_path:
		current_path = new_path
	elif current_path.begins_with(old_path + "/"):
		current_path = new_path + current_path.substr(old_path.length())
	else:
		return
	_update_title()


func save() -> bool:
	var ok := PedroFS.write_text(current_path, editor.text)
	PedroAudio.play_event("aviso" if ok else "erro")
	if ok and _save_btn:
		_save_btn.text = "Salvo!"
		get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(_save_btn): _save_btn.text = "Salvar")
	return ok


func _set_text(t: String) -> void:
	editor.text = t
	editor.clear_undo_history()
	_last_version = editor.get_version()


func _update_title() -> void:
	if window:
		window.title = "Editor - " + PedroFS.file_name(current_path)
		window.queue_redraw()
		window.state_changed.emit()


func _on_button(label: String) -> void:
	match label:
		"Novo":
			current_path = PedroFS.join("/Documentos", PedroFS.unique_name("/Documentos", "sem titulo", ".txt"))
			editor.select_all()
			editor.delete_selection()     # apagar assim entra no desfazer
			_update_title()
		"Abrir":
			if desktop:
				desktop.open_app("arquivos")
				var files = desktop.get_app_content("arquivos")
				if files:
					files.go_to(PedroFS.parent(current_path))
		"Salvar":
			save()
		"Refazer":
			editor.redo()


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	return {"path": current_path, "text": editor.text}


func pedro_load_state(s: Dictionary) -> void:
	current_path = s.get("path", DEFAULT_PATH)
	_set_text(s.get("text", ""))
	_update_title()


# ---------------------------------------------------------------- desfazer

## Só avisa quando nasce um passo novo no histórico de desfazer do TextEdit
## (digitar várias letras seguidas vira um passo só).
func _on_text_changed() -> void:
	var v := editor.get_version()
	if v > _last_version:
		pedro_changed.emit()
	_last_version = v


func pedro_undo() -> void:
	editor.undo()


func pedro_can_undo() -> bool:
	return editor.has_undo()


func _welcome_text() -> String:
	return "Bem-vindo ao PedroOS!\n\n" \
		+ "Abra a Nave, encoste o dedo nela e arraste até aqui\n" \
		+ "(no PC: mire com o mouse e aperte Espaço). Os tiros saem da janela do jogo,\n" \
		+ "atravessam o desktop e queimam este texto.\n\n" \
		+ "Os botões lá em cima também reagem.\n" \
		+ "A seta de desfazer (na janela ou na barra) conserta o estrago.\n\n" \
		+ "Lorem ipsum dolor sit amet, consectetur adipiscing elit.\n" \
		+ "Sed do eiusmod tempor incididunt ut labore et dolore magna.\n"
