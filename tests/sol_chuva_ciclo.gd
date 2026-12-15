extends SceneTree
## Dia de Chuva: o sol abre e fecha sem buracos longos, mesmo com relâmpagos.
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
	await create_timer(1.5).timeout
	var w = d.world
	var bg = d.mission_bg
	w.mission.invuln = 9999.0
	var t := 0.0
	var gap := 0.0
	var worst := 0.0
	var opens := 0
	var was := false
	var flashes := 0
	while t < 80.0:
		await process_frame
		var dt := get_root().get_process_delta_time() if false else 1.0 / 60.0
		t += bg.get_process_delta_time()
		if int(t * 10) % 120 == 0 and w.mission.hazard.get("flash", 0.0) <= 0.0 and randf() < 0.05:
			w.mission.hazard.flash = 0.35   # relâmpago
			flashes += 1
		var on: bool = bg._sun_peek > 0.1
		if on and not was:
			opens += 1
		was = on
		gap = 0.0 if on else gap + bg.get_process_delta_time()
		worst = maxf(worst, gap)
	print("abriu ", opens, " vezes em 80 s; maior tempo fechado ", snappedf(worst, 0.1), " s; relâmpagos ", flashes)
	quit()
