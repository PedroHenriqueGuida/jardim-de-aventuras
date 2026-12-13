extends SceneTree
## Labirinto: a parede fica presa no chão onde caiu (anda com o cenário quando a câmera mexe).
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
	game.start_mission(9, 3)
	await create_timer(6.0).timeout
	var w = d.world
	var m = w.mission
	m.invuln = 999.0
	var a: Rect2 = w.play_area()
	w.ship_state.pos = a.position + a.size * Vector2(0.5, 0.6)
	m.hazard.walls = []
	m.hazard.t = 0.0
	await create_timer(0.3).timeout
	var wl: Dictionary = m.hazard.walls[0]
	var x0: float = wl.x
	var cam0: Vector2 = d.mission_bg.cam
	for k in 90:
		await process_frame
		w.ship_state.pos = a.position + a.size * Vector2(0.95, 0.9)
	print("PAREDE x ", x0, " -> ", wl.x, "  camera ", cam0, " -> ", d.mission_bg.cam)
	quit()
