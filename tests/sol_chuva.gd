extends SceneTree
## Dia de Chuva: o sol aparece entre as nuvens (fraco, tremendo, gotas brilhando).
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
	game.start_mission(6, 3)
	await create_timer(2.0).timeout
	var w = d.world
	var bg = d.mission_bg
	w.mission.invuln = 9999.0
	bg.time = 115.5
	var a: Rect2 = w.play_area()
	for k in 40:
		await process_frame
		w.mission.enemies.clear()
		w.mission.hazard.flash = 0.0
		w.ship_state.pos = a.position + a.size * Vector2(0.6, 0.45)
	root.get_texture().get_image().get_region(Rect2i(80, 0, 640, 360)).save_png("/tmp/cmp/sol_chuva.png")
	quit()
