extends SceneTree
## Jogo em grupo: "Voltar todos para a sala" acaba a fase sem fechar a sala;
## escolher outra fase e jogar de novo. Convidado também volta para a sala.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("nave", "modo_teste", true)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	var w = d.world
	var co = w.coop
	co.open_room("wifi", false)
	co._add_player("web:ana", "Ana")
	co.players["web:ana"].last_recv = 9e15
	game.lobby.open()
	await create_timer(0.5).timeout
	game.lobby._next_level()
	game.lobby._next_level()
	game.lobby._refresh()
	print("sala: ", game.lobby._level_btn.text)
	game.lobby.fly_pressed.emit()
	await create_timer(2.5).timeout
	print("jogando fase=", w.mission.level if w.mission else -1)
	w.open_pause()
	print("pausa: botões=", [w._pause_room.text if w._pause_room.visible else "-", w._pause_exit.text])
	w._pause_room.pressed.emit()
	await create_timer(2.0).timeout
	print("voltou: missão=", w.mission != null, " sala aberta=", co.is_host(), " jogadores=", co.players.size(), " tela da sala=", game.lobby.visible, " código=", co.code)
	root.get_texture().get_image().save_png("/tmp/cmp/volta_sala.png")
	game.lobby.fly_pressed.emit()
	await create_timer(2.5).timeout
	print("jogando de novo: fase=", w.mission.level if w.mission else -1, " sala=", co.is_host())
	# convidado recebendo "coop_back"
	w.keep_room = true
	await w.exit_mission()
	w.keep_room = false
	co.role = "guest"
	co.peer = "web:srv"
	co.players.clear()
	co._last_recv = co._now()
	w.start_mission(game, 0, 3)
	await create_timer(2.5).timeout
	co._on_message("web:srv", {"t": "coop_back"})
	await create_timer(1.0).timeout
	co._on_message("web:srv", {"t": "coop_snap", "lv": 0})   # foto atrasada da fase que acabou
	await create_timer(1.0).timeout
	print("convidado voltou: missão=", w.mission != null, " na sala=", co.is_guest(), " tela da sala=", game.lobby.visible, " foto atrasada ignorada=", co.last_snap.is_empty())
	quit()
