extends SceneTree
## Perfil: quanto cada parte gasta por quadro com muitos bichos (fase e nº nos argumentos).
func _initialize() -> void:
	_run.call_deferred()
var T := {}
func tm(name: String, c: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	c.call()
	T[name] = T.get(name, 0) + Time.get_ticks_usec() - t0
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("nave", "modo_teste", true)
	var lv := 2
	var n := 40
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: lv = int(args[0])
	if args.size() > 1: n = int(args[1])
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for g in d.find_children("*", "ShipGame", true, false):
		game = g
	game.start_mission(lv, 3)
	await create_timer(7.0).timeout
	var w = d.world
	var m = w.mission
	m.invuln = 99999.0
	var a: Rect2 = w.play_area()
	var types: Array = []
	for wv in m.cur.waves:
		for i in range(0, wv.size(), 2):
			if not wv[i] in types: types.append(wv[i])
	while m.enemies.size() < n:
		var e: Dictionary = m.spawn_enemy(types[m.enemies.size() % types.size()], a.position + a.size * Vector2(randf(), randf_range(0.1, 0.9)), 0.0)
		e.t = 1.0
	w.set_process(false)   # eu chamo cada parte, medindo
	PedroWorld.prof_on = true
	if args.size() > 3:
		match args[3]:
			"semfundo":
				d.mission_bg.visible = false
			"semhud":
				w._hud_top.visible = false
				w._hud_bombs.visible = false
				w._hud.visible = false
			"semfx":
				w.fx_layer.visible = false
			"semsombra":
				w._shadow.visible = false
	if args.size() > 2 and args[2] == "sem3d":
		w.sprites.stack_3d = false
	var frames := 200
	for k in frames:
		w.ship_state.pos = a.position + a.size * Vector2(0.5 + 0.3 * sin(k * 0.05), 0.55)
		w._pointer_down = true
		var dt := 1.0 / 60.0
		var bounds: Rect2 = d.get_global_rect().grow(40.0)
		tm("projeteis", func(): w._update_projectiles(dt, bounds))
		tm("nave", func(): w._update_ship(dt))
		tm("missao.update", func(): m.update(dt, w.ship_state.pos))
		tm("particulas", func(): w._update_particles(dt, bounds))
		while m.enemies.size() < n:
			var e2: Dictionary = m.spawn_enemy(types[m.enemies.size() % types.size()], a.position + a.size * Vector2(randf(), randf_range(0.1, 0.9)), 0.0)
			e2.t = 1.0
		w.fx_layer.queue_redraw()
		w._shadow.queue_redraw()
		var t0 := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		T["quadro_render(+desenho)"] = T.get("quadro_render(+desenho)", 0) + Time.get_ticks_usec() - t0
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var line := "PERFIL draws=%d prims=%d " % [dc, prims] + "fase=%d bichos=%d tiros_inimigos=%d projeteis=%d |" % [lv, m.enemies.size(), m.shots.size(), w._projectiles.size()]
	for key in PedroWorld.prof:
		T[key] = PedroWorld.prof[key]
	for key in T:
		line += " %s=%.2fms" % [key, T[key] / 1000.0 / frames]
	print(line)
	quit()
