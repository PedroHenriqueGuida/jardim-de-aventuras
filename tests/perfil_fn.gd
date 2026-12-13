extends SceneTree
## Perfil fino: custo de algumas funções com muitos bichos (µs por chamada).
func _initialize() -> void:
	_run.call_deferred()
func bench(name: String, c: Callable, n := 300) -> void:
	var t0 := Time.get_ticks_usec()
	for k in n:
		c.call()
	print("FN %s = %.1f us" % [name, float(Time.get_ticks_usec() - t0) / n])
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("nave", "modo_teste", true)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for g in d.find_children("*", "ShipGame", true, false):
		game = g
	game.start_mission(2, 3)
	await create_timer(7.0).timeout
	var w = d.world
	var m = w.mission
	m.invuln = 99999.0
	var a: Rect2 = w.play_area()
	var types := ["gosma", "olhudo", "mosquito", "caramujo", "minhoca", "sapo"]
	while m.enemies.size() < 40:
		var e: Dictionary = m.spawn_enemy(types[m.enemies.size() % types.size()], a.position + a.size * Vector2(randf(), randf_range(0.1, 0.9)), 0.0)
		e.t = 1.0
	w.set_process(false)
	var sp: Vector2 = a.get_center()
	bench("nearest_target", func(): m.nearest_target(sp))
	bench("hud_fade", func(): m._update_hud_fade(0.016, sp))
	bench("by_type", func(): m._sorted_frame = -1; m._by_type())
	bench("update_enemies(40)", func():
		var ar: Rect2 = a
		for i in range(m.enemies.size() - 1, -1, -1):
			m._update_enemy(m.enemies[i], 0.016, ar, sp))
	for tp in types:
		var es: Array = m.enemies.filter(func(q): return q.type == tp)
		bench("update_1_" + tp, func():
			for q in es:
				m._update_enemy(q, 0.016, a, sp), 100)
	bench("ground_to_screen", func(): m._bg_ground_to_screen(sp))
	bench("hud_top_key", func(): m.hud_top_key())
	bench("hit_enemy_seg", func(): m.hit_enemy_seg(sp, sp + Vector2(0, -20), Vector2.UP, {}))
	bench("dark", func(): w._update_dark(0.016))
	bench("move_factor", func(): m.move_factor(sp))
	quit()
