extends SceneTree
## Sala com código: anfitrião abre, um convidado (simulado) entra com o código,
## aparece na sala com o inseto dele, e o VOAR! começa a missão com ele.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	var co: PedroCoop = d.world.coop
	game.open_lobby()
	game.lobby._set_via("internet")
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/sala_inicio.png")
	co.open_room("internet")
	await create_timer(0.6).timeout
	print("SALA codigo=", co.code, " papel=", co.role)
	co._on_message("web:ana", {"t": "coop_join", "piloto": "Ana", "code": "ERRADO1", "ins": "abelha"})
	co._on_message("web:bia", {"t": "coop_join", "piloto": "Bia", "code": co.code.to_lower(), "ins": "libelula"})
	co._on_message("web:bia", {"t": "coop_hi", "ins": "vagalume"})
	await create_timer(0.8).timeout
	print("SALA jogadores=", co.players.keys(), " inseto_bia=", co.players.get("web:bia", {}).get("ins"), " lista=", co.lobby_players())
	root.get_texture().get_image().save_png("/home/claude/shots/sala_anfitriao.png")
	for k in 6:
		co._on_message("web:bia", {"t": "coop_hi", "ins": "vagalume"})
		await create_timer(0.5).timeout
	print("SALA ainda_na_sala=", co.players.has("web:bia"))
	game.lobby.fly_pressed.emit()
	await create_timer(1.0).timeout
	print("SALA missao=", d.world.mission != null, " jogadores_na_missao=", d.world.mission.kits.keys() if d.world.mission else [])
	print("P1")
	co.end()
	print("P2")
	await create_timer(0.5).timeout
	print("P3")
	d.world.dock_ship()
	print("P4")
	await create_timer(1.0).timeout
	print("P5")
	# convidado simulado
	co._become_guest("web:host")
	co.started.emit("guest")
	print("P6")
	co._on_message("web:host", {"t": "coop_lobby", "pl": [["Pedro", "joaninha", 0, true], ["Eu", "vagalume", 1, false]], "gnome": "Grupo 1", "code": "SAPO42"})
	print("P7")
	await create_timer(0.6).timeout
	print("P8")
	root.get_texture().get_image().save_png("/home/claude/shots/sala_convidado.png")
	print("P9")
	print("CONVIDADO na_sala=", game.lobby.visible, " voando=", d.world.is_ship_flying())
	co._last_recv = Time.get_ticks_msec() / 1000.0
	co.last_snap = {"t": "coop_snap", "st": "intro", "pl": [], "fa": [0, 0, 1066, 600]}
	await create_timer(1.0).timeout
	print("CONVIDADO missao=", d.world.mission != null, " replica=", d.world.mission.replica if d.world.mission else false)
	quit()
