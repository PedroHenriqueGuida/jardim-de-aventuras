extends SceneTree
## Ajustes: renomear no Arquivos, velocidade da nave, trechos novos do tema sonoro.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _events(a: PedroAudio, from: int) -> Array:
	var out := []
	for i in range(from, a.history.size()):
		if a.history[i].name.begins_with("evento:"): out.append(a.history[i].name.substr(7))
	return out

func _sel(files, name: String) -> void:
	for i in files.list.item_count:
		var e = files.list.get_item_metadata(i)
		if e and e.name == name: files.list.select(i)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	var a: PedroAudio = d.audio

	# --- renomear
	PedroFS.remove("/Teste")
	PedroFS.write_text("/Teste/antigo.txt", "conteúdo")
	PedroFS.write_text("/Teste/outro.txt", "x")
	_ok("PedroFS recusa nome vazio, com / e ..", PedroFS.rename("/Teste/antigo.txt", "") != "" and PedroFS.rename("/Teste/antigo.txt", "a/b") != "" and PedroFS.rename("/Teste/antigo.txt", "..") != "")
	_ok("PedroFS recusa nome que já existe", PedroFS.rename("/Teste/antigo.txt", "outro.txt").contains("já existe"))
	var ew = d.open_app("editor")
	ew.content.open_file("/Teste/antigo.txt")
	var fw = d.open_app("arquivos")
	var files = fw.content
	files.go_to("/Teste")
	_sel(files, "antigo.txt")
	files._start_rename()
	_ok("Renomear mostra a caixa com o nome atual", files._rename_box.visible and files._rename_edit.text == "antigo.txt" and files._rename_edit.get_selected_text() == "antigo")
	files._rename_edit.text = "novo.txt"
	_ok("OK renomeia", files.confirm_rename() == "" and PedroFS.exists("/Teste/novo.txt") and not PedroFS.exists("/Teste/antigo.txt") and PedroFS.read_text("/Teste/novo.txt") == "conteúdo")
	_ok("caixa some e a lista atualiza", not files._rename_box.visible and files.list.get_item_text(1).contains("novo.txt") or files.list.get_item_text(0).contains("novo.txt"))
	_ok("Editor com o arquivo aberto segue o nome novo", ew.content.current_path == "/Teste/novo.txt" and ew.title.ends_with("novo.txt"))
	_sel(files, "novo.txt")
	files._start_rename()
	files._rename_edit.text = "outro.txt"
	_ok("nome repetido: mensagem e nada muda", files.confirm_rename() != "" and files._message.visible and PedroFS.exists("/Teste/novo.txt"))
	files.cancel_rename()
	PedroFS.make_dir("/Teste/Pasta")
	PedroFS.write_text("/Teste/Pasta/dentro.txt", "y")
	ew.content.open_file("/Teste/Pasta/dentro.txt")
	files.refresh()
	_sel(files, "Pasta")
	files._start_rename()
	files._rename_edit.text = "Pasta Nova"
	files.confirm_rename()
	_ok("renomear pasta: arquivo aberto dentro dela segue junto", ew.content.current_path == "/Teste/Pasta Nova/dentro.txt" and PedroFS.read_text("/Teste/Pasta Nova/dentro.txt") == "y")
	PedroFS.remove("/Teste")
	d.close_all()

	# --- velocidade da nave
	PedroSettings.set_value("nave", "velocidade", 1)
	var nw = d.open_app("nave")
	await process_frame
	var game = nw.content
	game.set_free_mode(true)
	_ok("botão mostra Vel: Normal", game._speed_btn.text == "Vel: Normal")
	var speeds := []
	for k in 3:
		game.ship = game.size / 2
		PedroInput.move = Vector2.RIGHT
		var x0: float = game.ship.x
		await create_timer(0.3).timeout
		speeds.append(game.ship.x - x0)
		PedroInput.move = Vector2.ZERO
		game.cycle_speed()
	_ok("Normal > Rápida? ordem medida: normal %.0f, rápida %.0f, lenta %.0f" % speeds, speeds[1] > speeds[0] * 1.2 and speeds[2] < speeds[0] * 0.85)
	_ok("velocidade fica salva", PedroSettings.get_value("nave", "velocidade", -1) == game.speed_index)
	game.speed_index = 2
	d.world.launch_ship(game)
	d.world.ship_state.vel = Vector2.ZERO
	PedroInput.move = Vector2.RIGHT
	await create_timer(1.2).timeout
	var fast: float = d.world.ship_state.vel.length()
	PedroInput.move = Vector2.ZERO
	_ok("voando, Rápida passa do limite Normal (%.0f > %.0f)" % [fast, PedroWorld.SHIP_MAX_SPEED], fast > PedroWorld.SHIP_MAX_SPEED)
	d.world.dock_ship()
	game.speed_index = 1
	PedroSettings.set_value("nave", "velocidade", 1)

	# --- trechos novos do tema sonoro
	_ok("tema tem 10 eventos", a.theme_events.size() == 10)
	var h := a.history.size()
	d.minimize_window(nw)
	d.focus_window(nw)
	d.toggle_maximize(nw)
	d.toggle_maximize(nw)
	_ok("minimizar/restaurar/maximizar/desmaximizar: %s" % str(_events(a, h)), _events(a, h) == ["minimizar", "maximizar", "maximizar", "minimizar"])
	h = a.history.size()
	d.net.linked.emit("x", "right")
	_ok("ligação na rede toca 'conectar'", _events(a, h) == ["conectar"])
	d.close_all()
	print("RESULT fails=", fails)
	quit()
