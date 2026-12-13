extends SceneTree
## Bicho do lado de uma flor/cogumelo: o tiro passa pela flor e acerta o bicho.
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
	await create_timer(7.0).timeout
	var w = d.world
	var m = w.mission
	var bg = d.mission_bg
	bg._flower_cache()
	var fc: Vector2 = bg.flower_center(0)
	print("FLOR sem_bicho_segura=", not m.enemy_near(fc, PedroWorld.FLOWER_SHIELD_R) or m.enemies.is_empty())
	m.enemies.clear()
	var e: Dictionary = m.spawn_enemy("gosma", fc + Vector2(40, 0), 0.0)
	e.t = 1.0
	e.pos = fc + Vector2(40, 0)
	print("FLOR com_bicho_do_lado_deixa_passar=", m.enemy_near(fc, PedroWorld.FLOWER_SHIELD_R))
	var n_ok := 0
	for k in 20:
		var x: Dictionary = m.spawn_enemy("larvinha", Vector2(fc.x, fc.y), 0.0)
		if bg.flower_hit(x.pos - Vector2(55, 0), x.pos + Vector2(55, 0)) < 0:
			n_ok += 1
	print("FLOR larvinhas_longe_das_flores=", n_ok, "/20")
	quit()
