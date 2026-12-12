extends SceneTree
## Ajudante guiado: segue a nave; arrastando com o dedo (ou mouse) muda o
## lugar dele; nunca sai da tela; o dedo que arrasta não mexe a nave.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _touch(world, idx: int, pressed: bool, gp: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.pressed = pressed
	ev.position = world._overlay.get_global_transform().affine_inverse() * gp
	world._on_overlay_input(ev)
func _drag(world, idx: int, gp: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = world._overlay.get_global_transform().affine_inverse() * gp
	world._on_overlay_input(ev)
	var em := InputEventMouseMotion.new()   # eco do toque como mouse
	em.device = InputEvent.DEVICE_ID_EMULATION
	em.button_mask = MOUSE_BUTTON_MASK_LEFT
	em.position = ev.position
	em.relative = Vector2(40, 0)
	world._on_overlay_input(em)
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("jogo", "esconder_desktop", false)
	var d = load("res://main.tscn").instantiate()
	root.add_child(d)
	for i in 4:
		await process_frame
	var w = d._open.get("nave") if d._open.has("nave") else d.open_app("nave")
	var world = d.world
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	var m: PedroMission = world.mission
	m.state = "wave"
	m.invuln = 99.0
	m._give("guiado")
	_ok("pegou o ajudante guiado", m.weapon == "guiado" and m.fire_spec().get("guided", false))
	var area: Rect2 = world.play_area()
	world.ship_state.pos = area.get_center()
	for i in 30:
		m.time += 1.0 / 60.0
		m.my_guided_pos()
	var gp := m.my_guided_pos()
	_ok("começa ao lado da nave", gp.distance_to(world.ship_state.pos + PedroMission.GUIDED_START) < 4.0)
	# arrastar com o dedo para cima e à direita
	var ship0: Vector2 = world.ship_state.pos
	_touch(world, 0, true, gp)
	_ok("dedo pegou o ajudante", world._guided_finger == 0 and m.guided_dragging)
	var to := ship0 + Vector2(120, -150)
	_drag(world, 0, gp.lerp(to, 0.5))
	_drag(world, 0, to)
	_touch(world, 0, false, to)
	_ok("o arrasto não mexeu a nave", world.ship_state.pos.distance_to(ship0) < 1.0)
	_ok("ficou onde soltei", m.my_guided_pos().distance_to(to) < 3.0 and m.helper_off.distance_to(Vector2(120, -150)) < 3.0)
	_ok("soltou", world._guided_finger == -1 and not m.guided_dragging)
	# a nave anda: ele segue mantendo o lugar
	world.ship_state.pos = ship0 + Vector2(-100, 50)
	for i in 60:
		m.time += 1.0 / 60.0
		m.my_guided_pos()
	_ok("segue a nave no lugar escolhido", m.my_guided_pos().distance_to(world.ship_state.pos + Vector2(120, -150)) < 4.0)
	# perto da borda: encosta e não passa
	world.ship_state.pos = Vector2(area.end.x - 40.0, area.position.y + 60.0)
	for i in 60:
		m.time += 1.0 / 60.0
		m.my_guided_pos()
	var g2 := m.my_guided_pos()
	_ok("na borda só encosta (%s)" % str(g2.round()), area.grow(-17.0).has_point(g2) and g2.x > area.end.x - 25.0 and g2.y < area.position.y + 25.0)
	# arrastar para fora da tela: para na borda
	m.drag_guided(Vector2(area.position.x - 300.0, area.get_center().y))
	_ok("arrastar para fora para na borda", m.my_guided_pos().x >= area.position.x + 17.0)
	# toque longe do ajudante continua pilotando
	world.ship_state.pos = area.get_center()
	for i in 60:
		m.time += 1.0 / 60.0
		m.my_guided_pos()
	_ok("toque longe não pega o ajudante", not m.try_grab_guided(area.get_center() + Vector2(300, 200)))
	_ok("tiro sai dele também", m.fire_spec().get("guided", false) and m.my_guided_pos() != Vector2.INF)
	# convidado: o deslocamento chega no anfitrião
	m.add_player("web:z")
	m.kits["web:z"].weapon = "guiado"
	world.coop.players["web:z"] = {"pos": area.get_center(), "aim": Vector2.UP, "vel": Vector2.ZERO, "piloto": "Zé", "ci": 1, "fire": false, "cool": 0.0, "seen_bomb": 0, "seen_tap": 0, "last_recv": 0.0}
	world.coop._on_input("web:z", {"x": area.get_center().x, "y": area.get_center().y, "ax": 0.0, "ay": -1.0, "ho": [50.0, -60.0]})
	_ok("convidado manda onde pôs o dele", (m.kits["web:z"].helper_off as Vector2).distance_to(Vector2(50, -60)) < 0.1)
	var snap: Dictionary = world.coop.snapshot()
	var mine = (snap.pl as Array).filter(func(e): return e[0] == "web:z")
	_ok("a foto leva a posição do ajudante dele", mine.size() == 1 and bool(mine[0][13]))
	var fails := 0
	for l in out:
		print(l)
		if l.begins_with("FAIL"):
			fails += 1
	print("RESULT fails=%d" % fails)
	quit(1 if fails else 0)
