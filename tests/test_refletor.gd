extends SceneTree
## Escudo refletor: 5 s devolvendo os tiros dos alienígenas na direção contrária.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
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
	m.enemies.clear()
	var area: Rect2 = world.play_area()
	var ship: Vector2 = area.get_center()
	world.ship_state.pos = ship
	m.invuln = 0.0
	m._give("triplo")
	m._give("refletor")
	_ok("liga na hora, 5 s", is_equal_approx(m.reflect_t, 5.0))
	_ok("não ocupa a arma nem o inventário", m.weapon == "triplo" and m.inventory.is_empty())
	var lives0 := m.lives
	var n0: int = world._projectiles.size()
	m.shots.append({"pos": ship + Vector2(0, -60), "vel": Vector2(0, 300), "r": 5.0, "life": 5.0, "color": Color.RED})
	for i in 20:
		m._update_shots(1.0 / 60.0, area, ship)
	_ok("o tiro não acertou", m.lives == lives0 and m.shots.is_empty())
	var back = world._projectiles.filter(func(p): return p.get("reflected", false))
	_ok("voltou como tiro da nave", back.size() == 1)
	_ok("na direção contrária (para cima)", back.size() == 1 and (back[0].vel as Vector2).normalized().dot(Vector2.UP) > 0.99)
	# de lado também volta pelo mesmo caminho
	m.shots.append({"pos": ship + Vector2(80, 0), "vel": Vector2(-300, 0), "r": 5.0, "life": 5.0, "color": Color.RED})
	for i in 20:
		m._update_shots(1.0 / 60.0, area, ship)
	back = world._projectiles.filter(func(p): return p.get("reflected", false))
	_ok("tiro de lado volta para a direita", back.size() == 2 and (back[1].vel as Vector2).normalized().dot(Vector2.RIGHT) > 0.99)
	# o tempo acaba em 5 s (corre junto com a arma)
	m._tick_weapon(4.9)
	_ok("ainda ligado aos 4,9 s", m.reflect_t > 0.0)
	m._tick_weapon(0.2)
	_ok("desliga aos 5 s", m.reflect_t == 0.0)
	m.invuln = 0.0
	m.shield = false
	m.shots.append({"pos": ship + Vector2(0, -60), "vel": Vector2(0, 300), "r": 5.0, "life": 5.0, "color": Color.RED})
	for i in 20:
		m._update_shots(1.0 / 60.0, area, ship)
	_ok("sem refletor o tiro acerta", m.lives == lives0 - 1)
	# grupo: o refletor de um convidado é dele
	m.add_player("web:r")
	world.coop.players["web:r"] = {"pos": ship + Vector2(300, 0), "aim": Vector2.UP, "vel": Vector2.ZERO, "piloto": "Rui", "ci": 1, "fire": false, "cool": 0.0, "seen_bomb": 0, "seen_tap": 0, "last_recv": 0.0}
	m.as_player("web:r", m._give.bind("refletor"))
	_ok("refletor do convidado no kit dele", float(m.kits["web:r"].reflect_t) == 5.0 and m.reflect_t == 0.0)
	_ok("o meu continua desligado", not m._reflect_at(ship))
	var snb: Dictionary = world.coop.for_player(world.coop.snapshot(), "web:r")
	_ok("a foto leva o tempo do refletor", is_equal_approx(float(snb.me.get("rf", 0.0)), 5.0))
	var fails := 0
	for l in out:
		print(l)
		if l.begins_with("FAIL"):
			fails += 1
	print("RESULT fails=%d" % fails)
	quit(1 if fails else 0)
