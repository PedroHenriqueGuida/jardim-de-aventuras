extends SceneTree
## AJUDA: o chefão solta arma forte a cada 25% de vida perdida (e bomba em 50%
## e 25%); muito tempo só com o tiro simples, o próximo bicho solta arma forte.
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
	game.start_mission(17, 3)
	await create_timer(2.0).timeout
	var m = w.mission
	m.invuln = 99999.0
	# tempo só com tiro simples
	m.weapon = ""
	await create_timer(0.5).timeout
	m._plain_t = 20.0
	m.pickups.clear()
	var e: Dictionary = m.spawn_enemy("alien_guerreiro", w.play_area().get_center(), 0.0)
	await process_frame
	m._kill(m.enemies.find(e))
	print("ajuda: ", m.pickups.filter(func(p): return p.kind in PedroMission.POWERS).map(func(p): return p.kind))
	# chefão
	m.enemies.clear()
	m._spawn_boss()
	var b: Dictionary = m.boss
	for pct in [0.7, 0.45, 0.2]:
		m.pickups.clear()
		b.hp = int(b.maxhp * pct)
		for k in 3:
			await process_frame
		print("chefão em ", int(pct * 100), "%: ", m.pickups.filter(func(p): return p.kind in PedroMission.POWERS).map(func(p): return p.kind))
	quit()
