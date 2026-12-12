extends SceneTree
## Mede quanto cada passagem trava (código síncrono antes de aparecer algo).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var t := Time.get_ticks_msec()
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	print("TEMPO abrir=", Time.get_ticks_msec() - t)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	t = Time.get_ticks_msec()
	game.pick_insect(game.start_missions)
	print("TEMPO abrir_escolha=", Time.get_ticks_msec() - t)
	await create_timer(1.0).timeout
	t = Time.get_ticks_msec()
	d.world.start_mission(game, 1, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	print("TEMPO iniciar_fase=", Time.get_ticks_msec() - t)
	await create_timer(4.0).timeout
	var m = d.world.mission
	t = Time.get_ticks_msec()
	m.state = "won"
	m.start(d.world, game, 2, -1, m.carry)
	print("TEMPO proxima_fase=", Time.get_ticks_msec() - t)
	await create_timer(4.0).timeout
	t = Time.get_ticks_msec()
	d.world.dock_ship()
	print("TEMPO sair=", Time.get_ticks_msec() - t)
	t = Time.get_ticks_msec()
	await process_frame
	await process_frame
	print("TEMPO 2quadros_depois_sair=", Time.get_ticks_msec() - t)
	quit()
