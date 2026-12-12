extends SceneTree
## Transparência inteligente do placar e das bombinhas.

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var w = d.open_app("nave")
	await process_frame
	var world: PedroWorld = d.world
	w.content.start_mission(0, 5)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m: PedroMission = world.mission
	m.invuln = 9999.0
	await create_timer(0.3).timeout
	m.enemies.clear()
	m.state = "wave"
	m.wave = 99
	var area: Rect2 = world.play_area()
	world.ship_state.pos = area.get_center()
	await create_timer(0.5).timeout
	_ok("placar quase opaco com nada embaixo (%.2f)" % m.hud_top_alpha, m.hud_top_alpha > 0.8)
	_ok("camada do placar usa essa transparência", is_equal_approx(world._hud_top.modulate.a, m.hud_top_alpha))
	# alienígena passando por baixo do placar da direita
	var r: Rect2 = m.hud_top_rects()[0]
	var e := m.spawn_enemy("gosma", r.get_center())
	e.t = 1.0
	e.speed = 0.0
	e.vel = Vector2.ZERO
	await create_timer(0.5).timeout
	_ok("alienígena embaixo: placar apaga (%.2f)" % m.hud_top_alpha, m.hud_top_alpha < 0.4)
	m.enemies.clear()
	await create_timer(0.6).timeout
	_ok("saiu: placar volta (%.2f)" % m.hud_top_alpha, m.hud_top_alpha > 0.8)
	# nave em cima das bombinhas
	world.ship_state.pos = m.hud_bombs_rect().get_center()
	await create_timer(0.5).timeout
	_ok("nave em cima das bombinhas: elas apagam (%.2f)" % m.hud_bombs_alpha, m.hud_bombs_alpha < 0.5)
	_ok("e continuam tocáveis", m.bomb_slots().size() > 0)
	world.ship_state.pos = area.get_center()
	await create_timer(0.6).timeout
	_ok("nave saiu: bombinhas voltam (%.2f)" % m.hud_bombs_alpha, m.hud_bombs_alpha > 0.8)
	world.dock_ship()
	print("RESULT fails=%d" % fails)
	quit()
