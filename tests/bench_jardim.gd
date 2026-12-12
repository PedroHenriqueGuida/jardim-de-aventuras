extends SceneTree
## Medição (não é teste): fase 1 com bichos, tiros nas flores e mortes por ~6 s.
## Imprime média de tempo de processo, chamadas de desenho e objetos por quadro.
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
	await create_timer(0.5).timeout
	var m: PedroMission = d.world.mission
	m.start(d.world, game, 0, 3)
	m.invuln = 999.0
	await create_timer(2.5).timeout
	var a: Rect2 = d.world.play_area()
	for t in ["gosma", "gosma", "gosma", "olhudo", "olhudo", "mastigador", "mastigador", "gosma"]:
		m.spawn_enemy(t, a.get_center() + Vector2(randf_range(-500, 500), randf_range(-200, 250)))
	await create_timer(1.0).timeout
	var frames := 0
	var t_proc := 0.0
	var calls := 0.0
	var objs := 0.0
	var t0 := Time.get_ticks_msec()
	var wall0 := t0
	while Time.get_ticks_msec() - t0 < 6000:
		await process_frame
		frames += 1
		t_proc += Performance.get_monitor(Performance.TIME_PROCESS)
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		if frames % 3 == 0:   # tiros para cima e para as flores
			d.world.spawn_projectile(game.window, d.world.ship_state.pos, Vector2(randf_range(-300, 300), 700).normalized() * 900.0)
			d.world.spawn_projectile(game.window, d.world.ship_state.pos, Vector2(randf_range(-1, 1), -1).normalized() * 900.0)
		if frames % 40 == 0 and m.enemies.size() > 2:
			m._kill(0)
			m.spawn_enemy(["gosma", "olhudo", "mastigador"][frames % 3], a.get_center() + Vector2(randf_range(-500, 500), randf_range(-200, 250)))
	var secs := (Time.get_ticks_msec() - wall0) / 1000.0
	print("BENCH particulas=%s fps=%.1f proc_ms=%.2f draw_calls=%.0f objetos=%.0f" % [GardenFX.setting(), frames / secs, t_proc / frames * 1000.0, calls / frames, objs / frames])
	quit()
