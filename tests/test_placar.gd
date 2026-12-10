extends SceneTree
## Tela inicial da nave, placar local e tela de instruções.

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(name: String, cond: bool) -> void:
	print(("PASS " if cond else "FAIL ") + name)
	if not cond:
		fails += 1


func _run() -> void:
	PedroSettings.set_value("nave", "placar_local", [])
	PedroSettings.set_value("nave", "piloto", "")
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var w = d.open_app("nave")
	await process_frame
	await process_frame
	var game: ShipGame = w.content
	_ok("abre na tela inicial", game.title.visible and not game.free_mode and not game._hud.visible)
	_ok("tem botão Começar aventura", game.title.start_button.text == "COMEÇAR AVENTURA")
	_ok("placar vazio convida a jogar", game.title._table.get_child_count() == 4)
	_ok("nome padrão do piloto", PedroPlacar.pilot_name() == "Piloto")

	# placar local ordenado e limitado
	for p in [50, 300, 120]:
		PedroPlacar.add_local({"nome": "A%d" % p, "pontos": p, "fase": "x"})
	var rows := PedroPlacar.local_rows()
	_ok("placar ordena do maior", rows[0].pontos == 300 and rows[2].pontos == 50)
	for p in 15:
		PedroPlacar.add_local({"nome": "B", "pontos": 1000 + p, "fase": "x"})
	_ok("guarda só os 10 melhores", PedroPlacar.local_rows().size() == PedroPlacar.TOP and PedroPlacar.local_rows()[0].pontos == 1014)
	PedroSettings.set_value("nave", "placar_local", [])
	_ok("nome limitado a 12 letras", PedroPlacar.clean_name("abcdefghijklmnopq").length() == 12)

	# voo livre e volta ao menu
	game.title.free_button.pressed.emit()
	await process_frame
	_ok("voo livre mostra os controles antigos", game.free_mode and game._hud.visible and not game.title.visible)
	game.show_title()
	await process_frame
	_ok("Menu volta para a tela inicial", game.title.visible and not game._hud.visible)

	# iniciar missões: instruções esperando toque
	game.title.name_edit.text = "Pedro"
	game.title.name_edit.text_changed.emit("Pedro")
	game.title.start_button.pressed.emit()
	await process_frame
	var m: PedroMission = d.world.mission
	_ok("Iniciar missões começa na fase 1 com instruções", m != null and m.level == 0 and m.state == "help")
	_ok("a janela da nave some durante a missão", w.minimized and not w.visible)
	d.focus_window(w)   # clique no menu de fases devolve o foco à janela
	await process_frame
	await process_frame
	_ok("foco logo depois de começar não traz a janela de volta", w.minimized and not w.visible)
	await create_timer(1.0).timeout
	_ok("instruções esperam o toque (nada nasce)", m.state == "help" and m.enemies.is_empty() and m.wants_tap())
	m.on_tap()
	_ok("toque sai das instruções", m.state == "intro")

	# pontos acumulam de uma fase para outra e vão para o placar no fim
	m.score = 400
	m._win()
	_ok("vitória leva o total adiante", int(m.carry.total) == 400)
	m.on_tap()
	m = d.world.mission
	_ok("fase 2 começa com o total", m.level == 1 and m.run_total == 400)
	m.score = 150
	m.lives = 1
	m.invuln = 0.0
	m.shield = false
	m.damage_player(d.world.ship_state.pos)
	_ok("fim de jogo manda o total pro placar", m.state == "over" and m.reported)
	rows = PedroPlacar.local_rows()
	_ok("placar tem Pedro com 550", rows.size() == 1 and rows[0].nome == "Pedro" and int(rows[0].pontos) == 550)
	_ok("faixa mostra a posição", m.banner_sub.begins_with("1º lugar"))
	m.on_tap()
	m = d.world.mission
	_ok("tentar de novo começa partida nova", m.run_total == 0 and not m.reported)
	m.score = 30
	d.world.dock_ship()
	await process_frame
	await process_frame
	_ok("sair no meio também vai pro placar", PedroPlacar.local_rows().size() == 2)
	_ok("volta para a tela inicial", game.title.visible and not game.in_world)
	_ok("a janela da nave volta no fim", not w.minimized and w.visible)
	_ok("tabela mostra os pilotos", game.title._table.get_child_count() == 8)
	PedroSettings.set_value("nave", "placar_local", [])
	PedroSettings.set_value("nave", "piloto", "")
	print("RESULT fails=%d" % fails)
	quit()
