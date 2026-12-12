extends SceneTree
## Come-come (mastigador) e resistência dos chefões.

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)


func _run() -> void:
	# estes testes usam ícones e janelas durante a missão (padrão agora: escondidos)
	PedroSettings.set_value("jogo", "esconder_desktop", false)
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
	m.on_tap() if m.state == "help" else null
	await create_timer(0.3).timeout
	m.enemies.clear()
	m.state = "wave"
	m.wave = 99   # não chama a próxima onda
	var area: Rect2 = world.play_area()

	# sem janelas abertas (a da nave está minimizada): vai morder um ícone
	world.ship_state.pos = area.end - Vector2(60, 60)
	var icon: DesktopIcon = d.get_icons()[0]
	var art: Vector2 = icon.get_global_transform() * DesktopIcon.ART_CENTER
	var e := m.spawn_enemy("mastigador", art + Vector2(120, 0))
	e.t = 1.0
	await create_timer(0.1).timeout
	_ok("sem janela, escolhe um ícone para morder", e.win is DesktopIcon)
	var bitten := false
	for k in 40:
		await create_timer(0.1).timeout
		if not m._icon_hits.is_empty():
			bitten = true
			break
	var bit_art: Vector2 = e.win.get_global_transform() * DesktopIcon.ART_CENTER if e.win is DesktopIcon else Vector2.INF
	_ok("chega no ícone mais perto e morde (conta como golpe no ícone)", bitten and e.pos.distance_to(bit_art) < 40.0 and m._icon_hits.has(e.win.get_instance_id()))

	# nave por perto: larga o ícone e vai atrás dela
	world.ship_state.pos = e.pos + Vector2(200, 0)
	await create_timer(0.3).timeout
	_ok("nave perto: corre atrás dela", e.win == null and e.vel.dot(Vector2.RIGHT) > 0.0)
	world.ship_state.pos = e.pos + Vector2(600, 0)
	await create_timer(0.2).timeout
	_ok("nave longe: volta a procurar o que morder", e.win != null)

	# chefões: +20% e cada seguinte +15%
	var base := 100
	m.level = 0
	var b1 := m.boss_hp(base)
	m.level = 1
	var b2 := m.boss_hp(base)
	m.level = 2
	var b3 := m.boss_hp(base)
	_ok("1º chefão 20%% mais resistente (%d)" % b1, b1 == 120)
	_ok("2º chefão +15%% sobre o 1º (%d)" % b2, b2 == 138)
	_ok("3º chefão +15%% sobre o 2º (%d)" % b3, b3 == ceili(100 * 1.2 * 1.15 * 1.15))
	m.level = 0
	m._spawn_boss()
	_ok("chefão nasce com a vida nova", m.boss.maxhp == m.boss_hp(int(m.bosses[m.cur.boss].hp)) and m.boss.hp == m.boss.maxhp)
	world.dock_ship()
	print("RESULT fails=%d" % fails)
	PedroSettings.set_value("jogo", "esconder_desktop", null)
	quit()
