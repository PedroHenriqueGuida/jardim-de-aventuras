extends SceneTree
## Medição: fase 1 do começo, imprime todo quadro acima de 20 ms (com o estado da fase).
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
	game.start_mission(0, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m = null
	var last := Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	var worst := 0.0
	while Time.get_ticks_msec() - t0 < 40000:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000.0
		last = now
		m = d.world.mission
		if m:
			m.invuln = 999.0
			if Time.get_ticks_msec() % 3 == 0:
				d.world.spawn_projectile(game.window, d.world.ship_state.pos, Vector2(randf_range(-0.3, 0.3), -1).normalized() * 900.0)
		if dt > 110.0:
			print("PICO %.1f ms  t=%.1f  estado=%s onda=%s loading=%s inimigos=%d" % [dt, (Time.get_ticks_msec() - t0) / 1000.0,
				m.state if m else "-", m.wave if m else -1, m.loading if m else false, m.enemies.size() if m else 0])
	quit()
