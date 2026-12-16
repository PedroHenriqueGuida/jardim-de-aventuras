extends SceneTree
## Colmeia: a poça de mel (e onde o pingo vai cair) fica presa no chão quando a
## câmera anda, como as paredes do Labirinto. Também fotos da parede no escuro
## e do aviso do raio.
func _initialize() -> void:
	_run.call_deferred()
func _shot(d, lv: int, setup: Callable, file: String, rect: Rect2i) -> void:
	pass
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
	# --- mel
	game.start_mission(7, 3)
	await create_timer(2.0).timeout
	var m = w.mission
	m.invuln = 9999.0
	var a: Rect2 = w.play_area()
	for k in 60:
		await process_frame
		w.ship_state.pos = a.position + a.size * Vector2(0.2, 0.3)
	GardenBugs.add_slime(m, a.position + a.size * Vector2(0.5, 0.8), "mel")
	var p0: Vector2 = m.hazard.slime[-1].pos
	var bg = d.mission_bg
	var c0: Vector2 = bg.cam
	for k in 120:
		await process_frame
		m.enemies.clear()
		w.ship_state.pos = a.position + a.size * Vector2(0.85, 0.85)
	var p1: Vector2 = m.hazard.slime[-1].pos
	print("mel: câmera andou ", (bg.cam - c0).round(), " poça andou ", (p1 - p0).round(), " (antes ficava parada na tela)")
	w.exit_mission()
	await create_timer(1.0).timeout
	# --- paredes no escuro
	game.start_mission(9, 3)
	await create_timer(2.0).timeout
	m = w.mission
	m.invuln = 9999.0
	a = w.play_area()
	m.hazard.t = 0.0
	for k in 150:
		await process_frame
		m.enemies.clear()
		w.ship_state.pos = a.position + a.size * Vector2(0.15, 0.5)
	print("paredes: ", m.hazard.get("walls", []).size())
	root.get_texture().get_image().save_png("/tmp/cmp/parede_brilho.png")
	w.exit_mission()
	await create_timer(1.0).timeout
	# --- aviso do raio
	game.start_mission(6, 3)
	await create_timer(2.0).timeout
	m = w.mission
	m.invuln = 9999.0
	m.hazard.t = 0.0
	for k in 40:
		await process_frame
		m.enemies.clear()
		w.ship_state.pos = a.position + a.size * Vector2(0.5, 0.6)
	root.get_texture().get_image().save_png("/tmp/cmp/raio_aviso.png")
	quit()
