extends SceneTree
## Etapa 6: arquivos (PedroFS + app Arquivos), sessão e temas.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _new_desktop(restore: bool):
	var d = load("res://main.tscn").instantiate()
	d.restore_session = restore
	d.show_boot = false
	root.add_child(d)
	await process_frame
	await process_frame
	return d

func _run() -> void:
	root.size = Vector2i(1280, 720)
	# ---------- PedroFS
	PedroFS.ensure()
	PedroFS.remove("/Teste")
	_ok("normaliza caminhos", PedroFS.normalize("a//b/./c/") == "/a/b/c")
	_ok("recusa '..'", PedroFS.real("/../segredo") == "" and not PedroFS.write_text("/../x.txt", "x"))
	_ok("escreve e lê", PedroFS.write_text("/Teste/a.txt", "olá") and PedroFS.read_text("/Teste/a.txt") == "olá")
	PedroFS.make_dir("/Teste/Zpasta")
	PedroFS.make_dir("/Teste/Apasta")
	PedroFS.write_text("/Teste/b.txt", "")
	var names := []
	for e in PedroFS.list("/Teste"): names.append(e.name)
	_ok("lista: pastas primeiro, em ordem (%s)" % str(names), names == ["Apasta", "Zpasta", "a.txt", "b.txt"])
	_ok("nome único", PedroFS.unique_name("/Teste", "a", ".txt") == "a 2.txt")
	_ok("pai e nome", PedroFS.parent("/Teste/a.txt") == "/Teste" and PedroFS.file_name("/Teste/a.txt") == "a.txt")

	# ---------- app Arquivos + editor
	var d = await _new_desktop(false)
	d.set_ui_scale(1.0)
	_ok("4 apps no registro (Arquivos incluído)", AppRegistry.find("arquivos") != null and d.get_icons().size() == AppRegistry.all().size())
	d._on_menu(d.Menu.APP_BASE + 3)
	await process_frame
	var fw = d._open.get("arquivos")
	_ok("menu iniciar abre o Arquivos", fw != null)
	var files = fw.content
	files.go_to("/Teste")
	_ok("Arquivos lista a pasta", files.list.item_count == 4 and files._path_label.text.strip_edges() == "/Teste")
	files._open_index(0)
	_ok("tocar numa pasta entra nela", files.cwd == "/Teste/Apasta")
	files._go_up()
	files._new_folder()
	_ok("nova pasta", PedroFS.is_dir("/Teste/Nova pasta"))
	# abrir a.txt no editor
	var idx := -1
	for i in files.list.item_count:
		if files.list.get_item_metadata(i).name == "a.txt": idx = i
	files._open_index(idx)
	await process_frame
	var ew = d._open.get("editor")
	_ok("tocar num .txt abre no Editor", ew != null and ew.content.editor.text == "olá" and ew.content.current_path == "/Teste/a.txt")
	_ok("título mostra o arquivo", ew.title.ends_with("a.txt") and d._task_buttons[ew].text.ends_with("a.txt"))
	ew.content.editor.text = "mudou"
	ew.content.save()
	_ok("Salvar grava no PedroFS", PedroFS.read_text("/Teste/a.txt") == "mudou")
	# apagar com confirmação
	files.refresh()
	for i in files.list.item_count:
		if files.list.get_item_metadata(i).name == "b.txt": files.list.select(i)
	files._ask_delete()
	_ok("apagar pede confirmação", PedroFS.exists("/Teste/b.txt") and files._delete_btn.text == "Confirmar?")
	files._ask_delete()
	_ok("segundo toque apaga", not PedroFS.exists("/Teste/b.txt"))
	# World: tiro na lista solta o nome do arquivo
	var g0: int = d.world.glyph_count()
	files.list.force_update_list_size()
	var ir: Rect2 = files.list.get_item_rect(0)
	files.list.on_world_hit(files.list.get_global_transform() * ir.get_center(), Vector2.RIGHT)
	_ok("tiro num item solta o nome em letras", d.world.glyph_count() > g0)

	# ---------- temas
	d.set_color_theme("Templo")
	_ok("tema muda e fica salvo", PedroTheme.current == "Templo" and PedroSettings.get_value("ui", "theme", "") == "Templo")
	_ok("menu mostra o tema", d._quick.get_item_text(d._quick.get_item_index(d.Menu.THEME)) == "Tema: Templo")
	d.set_color_theme("Noite")

	# ---------- sessão
	d.open_app("calc")
	var cw = d._open["calc"]
	cw.content.press_key("4"); cw.content.press_key("2")
	cw.position = Vector2(300, 50)
	ew.content.editor.text = "texto da sessão"
	d.toggle_maximize(fw)
	d.minimize_window(fw)
	ew.interaction = PedroWorld.Interaction.NONE
	d.focus_window(cw)
	d.save_session()
	d.queue_free()
	await process_frame
	var d2 = await _new_desktop(true)
	await process_frame
	var ew2 = d2._open.get("editor"); var cw2 = d2._open.get("calc"); var fw2 = d2._open.get("arquivos")
	_ok("sessão reabre as 3 janelas", ew2 != null and cw2 != null and fw2 != null)
	if ew2 and cw2 and fw2:
		_ok("posição restaurada", cw2.position == Vector2(300, 50))
		_ok("visor da calc restaurado", cw2.content.display.text == "42")
		_ok("texto e arquivo do editor restaurados", ew2.content.editor.text == "texto da sessão" and ew2.content.current_path == "/Teste/a.txt")
		_ok("pasta do Arquivos restaurada", fw2.content.cwd == "/Teste")
		_ok("minimizada e maximizada restauradas", fw2.minimized and fw2.maximized)
		_ok("política restaurada", ew2.interaction == PedroWorld.Interaction.NONE)
		_ok("janela ativa restaurada", d2.active_window == cw2)
		_ok("desfazer começa vazio", d2._undo_order.is_empty())
	d2.close_all()
	await process_frame
	d2.save_session()
	PedroFS.remove("/Teste")
	print("RESULT fails=", fails)
	quit()
