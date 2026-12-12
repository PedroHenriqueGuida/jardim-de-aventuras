extends SceneTree
## Canhão: segurar carrega, soltar dispara; quanto mais carregou, mais forte.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _charged(world) -> Array:
	return world._projectiles.filter(func(p): return p.has("charged"))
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
	m._give("canhao")
	_ok("pegou o canhão", m.weapon == "canhao" and m.fire_spec().get("charge", false))
	var s: Dictionary = world.ship_state
	s.aim = Vector2.UP
	world._projectiles.clear()
	# segurando: carrega e não atira
	for i in 30:
		world._charge_tick(s, true, false, 1.0 / 60.0, "", true)
	_ok("segurando carrega (%.2f s)" % s.charge, s.charge > 0.45 and _charged(world).is_empty())
	world._charge_tick(s, false, false, 1.0 / 60.0, "", true)
	var b := _charged(world)
	_ok("soltou: disparou um", b.size() == 1 and s.charge == 0.0)
	_ok("meio carregado: médio", b.size() == 1 and float(b[0].charged) > 0.35 and float(b[0].charged) < 0.5 and int(b[0].dmg) == 3)
	_ok("vai para onde a nave mira", b.size() == 1 and (b[0].vel as Vector2).normalized().dot(Vector2.UP) > 0.99)
	world._projectiles.clear()
	for i in 120:
		world._charge_tick(s, true, false, 1.0 / 60.0, "", true)
	_ok("não passa do cheio", is_equal_approx(s.charge, PedroWorld.CHARGE_FULL))
	world._charge_tick(s, false, false, 1.0 / 60.0, "", true)
	b = _charged(world)
	_ok("cheio: bola grande que atravessa, dano 6", b.size() == 1 and b[0].pierce and int(b[0].dmg) == 6 and float(b[0].rad) > 20.0)
	# bola cheia passando por 3 alienígenas: tira 6 de cada
	m.enemies.clear()
	var c0: Vector2 = s.pos + Vector2(0, -200)
	for k in 3:
		m.spawn_enemy("gosma", c0 + Vector2(0, -60 * k))
	if m.enemies.size() == 3:
		for e in m.enemies:
			e.t = 1.0
			e.hp = 10
		var pr := {"pierce": true, "rad": 26.0, "dmg": 6}
		var hits := 0
		var at: Vector2 = m.hit_enemy_seg(s.pos, s.pos + Vector2(0, -400), Vector2.UP, pr)
		while at != Vector2.INF:
			hits += 1
			at = m.hit_enemy_seg(s.pos, s.pos + Vector2(0, -400), Vector2.UP, pr)
		_ok("atravessou os 3 tirando 6 de cada", hits == 3 and m.enemies.all(func(e): return int(e.hp) == 4))
	# toque rápido sai tiro pequeno; sem segurar não acontece nada
	world._projectiles.clear()
	for i in 4:
		world._charge_tick(s, true, false, 1.0 / 60.0, "", true)
	world._charge_tick(s, false, false, 1.0 / 60.0, "", true)
	b = _charged(world)
	_ok("toque rápido: tiro pequeno", b.size() == 1 and int(b[0].dmg) == 1 and not b[0].pierce)
	world._projectiles.clear()
	for i in 30:
		world._charge_tick(s, false, false, 1.0 / 60.0, "", true)
	_ok("sem segurar não carrega nem atira", s.charge == 0.0 and _charged(world).is_empty())
	# PC sem tecla (tiro automático): carrega e solta sozinho quando enche
	for i in 80:
		world._charge_tick(s, false, true, 1.0 / 60.0, "", true)
	_ok("tiro automático do PC: solta sozinho cheio", _charged(world).size() == 1 and int(_charged(world)[0].dmg) == 6)
	# caminho de verdade no celular: dedo na tela carrega, tirar o dedo dispara
	DesktopIcon.force_touch = true
	world._projectiles.clear()
	s.charge = 0.0
	world._pointer_down = true
	world._pointer_down_touch = true
	for i in 40:
		await process_frame
	_ok("dedo na tela: carrega e não sai tiro comum", float(s.get("charge", 0.0)) > 0.0 and world._projectiles.is_empty())
	world._pointer_down = false
	world._pointer_down_touch = false
	for i in 2:
		await process_frame
	_ok("tirou o dedo: sai a bola", _charged(world).size() == 1)
	DesktopIcon.force_touch = false
	var fails := 0
	for l in out:
		print(l)
		if l.begins_with("FAIL"):
			fails += 1
	print("RESULT fails=%d" % fails)
	quit(1 if fails else 0)
