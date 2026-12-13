extends SceneTree
## Noite no Jardim: o inseto no meio do chão (a luz em volta dele) e o Morcegão.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("nave", "modo_teste", true)
	var ins := "joaninha"
	for a in OS.get_cmdline_user_args():
		ins = a
	InsectArt.set_current(ins)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(5, 3)
	await create_timer(0.3).timeout
	var w = d.world
	var m = w.mission
	m.invuln = 9999.0
	var a: Rect2 = w.play_area()
	for k in 420:
		await process_frame
		w.ship_state.pos = a.position + a.size * Vector2(0.5, 0.62)
	root.get_texture().get_image().save_png("/home/claude/shots/noite_onda.png")
	m.enemies.clear()
	m._spawn_boss()
	for k in 240:
		await process_frame
		w.ship_state.pos = a.position + a.size * Vector2(0.45, 0.45)
	root.get_texture().get_image().save_png("/home/claude/shots/noite_chefe.png")
	quit()
