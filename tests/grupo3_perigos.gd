extends SceneTree
## Fotos dos perigos do Grupo 3 no meio da ação.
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
	var cases := [[10, "aviso", 0.5], [11, "pulo", 0.45], [12, "rajada", 1.2]]
	for c in cases:
		game.start_mission(c[0], 3)
		await create_timer(2.5).timeout
		var m = w.mission
		m.invuln = 9999.0
		var a: Rect2 = w.play_area()
		for k in 30:
			await process_frame
			w.ship_state.pos = a.position + a.size * Vector2(0.45, 0.55)
		m.hazard.st = c[1]
		m.hazard.t = c[2]
		m.hazard.x = a.position.x + a.size.x * 0.4
		m.hazard.y = a.position.y + a.size.y * 0.65
		m.hazard.dir = 1.0
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("/tmp/cmp/perigo_%d.png" % c[0])
		w.exit_mission()
		await create_timer(1.0).timeout
	quit()
