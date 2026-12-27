extends SceneTree
## Morreu no chefão: cai uma arma forte na frente. Canhão segurando: "Solte para atirar!".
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
	game.start_mission(3, 3)
	await create_timer(2.0).timeout
	var m = w.mission
	m.enemies.clear()
	m._spawn_boss()
	await create_timer(0.3).timeout
	print("estado=", m.state, " vidas=", m.lives)
	m.pickups.clear()
	m.invuln = 0.0
	m.shield = false
	m.damage_player(w.ship_state.pos)
	print("morreu: vidas=", m.lives, " caiu=", m.pickups.filter(func(p): return p.kind in PedroMission.POWERS).map(func(p): return p.kind))
	# fora do chefão não cai
	m.invuln = 99999.0
	m.weapon = "canhao"
	m.weapon_t = 15.0
	m.pickups.clear()
	for i in 40:
		PedroInput.fire = true
		await process_frame
	await create_timer(0.4).timeout
	print("segurando: held=", w.ship_state.get("held"), " carga=", snappedf(float(w.ship_state.get("charge", 0.0)), 0.01))
	root.get_texture().get_image().save_png("/tmp/solte.png")
	PedroInput.fire = false
	await create_timer(0.3).timeout
	quit()
