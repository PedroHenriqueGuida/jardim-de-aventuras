extends SceneTree
## Noite no Jardim: a nuvem entra, cobre a lua e sai.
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
	game.start_mission(5, 3)
	await create_timer(1.2).timeout
	var w = d.world
	var m = w.mission
	m.invuln = 9999.0
	var a: Rect2 = w.play_area()
	m.hazard.st = ""
	m.hazard.t = 0.05
	var shots := {20: "entrando", 140: "cobrindo", 420: "saindo"}
	for k in 460:
		await process_frame
		m.enemies.clear()
		w.ship_state.pos = a.position + a.size * Vector2(0.4, 0.55)
		if shots.has(k):
			root.get_texture().get_image().get_region(Rect2i(640, 0, 640, 360)).save_png("/tmp/cmp/lua_%s.png" % shots[k])
			print(shots[k], " st=", m.hazard.get("st", ""))
	quit()
