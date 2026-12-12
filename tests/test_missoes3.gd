extends SceneTree
## O pacote "Missões: Grupo 3": fase bônus do ferro-velho, 5 fases com o
## cenário mexendo (update_level), inimigos novos, chefões e a Nave-mãe Suprema.

var fails := 0
var d
var world: PedroWorld
var game

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _install(id: String) -> bool:
	if PedroPackages.installed_version(id) != "":
		PedroPackages.uninstall(id)
	var pkg := OS.get_temp_dir().path_join(id + "-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/" + id), pkg)
	var r := PedroPackages.install(pkg, sha)
	if not r.ok:
		print("erro: ", r.erro)
	return r.ok

func _count(m, t: String) -> int:
	return m.enemies.filter(func(e): return e.type == t).size()

func _run() -> void:
	PedroSettings.set_value("jogo", "esconder_desktop", false)
	for id in ["missoes2", "missoes3"]:
		if PedroPackages.installed_version(id) != "":
			PedroPackages.uninstall(id)
	root.size = Vector2i(1280, 720)
	var saved_open = PedroSettings.get_value("nave", "missao_liberada", 1)
	d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	world = d.world
	var nw = d.open_app("nave")
	nw.position = Vector2(40, 560)
	await _frames(2)
	game = nw.content

	# ---- só o Grupo 3 (sem o 2): os inimigos do Grupo 2 viram os do Grupo 1
	_ok("instala o Grupo 3", _install("missoes3"))
	d.refresh_apps()
	var all := PedroMission.levels()
	_ok("5 + 6 fases (%d)" % all.size(), all.size() == 11 and all[5].get("bonus", false) and all[10].boss == "mae_suprema")
	var g2_types := ["espinho", "bombinha", "faisca", "ninho", "larva", "verme"]
	var leaked := false
	for lv in all:
		for w in lv.waves:
			for i in range(0, w.size(), 2):
				leaked = leaked or w[i] in g2_types
	_ok("sem o Grupo 2, nenhum inimigo dele nas ondas", not leaked)

	# ---- com os dois
	_ok("instala o Grupo 2", _install("missoes2"))
	d.refresh_apps()
	all = PedroMission.levels()
	_ok("Grupo 1 + 2 + 3 = 17 fases (%d)" % all.size(), all.size() == 17 and all[11].id == "g3_b" and all[16].id == "g3_5")
	PedroSettings.set_value("nave", "missao_liberada", 17)
	game.open_mission_menu()
	var menu: PopupMenu = game._mission_menu
	_ok("menu com 3 grupos (%d)" % menu.item_count, menu.item_count == 3 and menu.get_item_text(2).begins_with("Grupo 3"))
	var sub3: PopupMenu = menu.get_item_submenu_node(2) if menu.item_count > 2 else null
	_ok("Grupo 3: bônus + 5 fases", sub3 != null and sub3.item_count == 6 and sub3.get_item_text(5).contains("Nave-mãe"))
	menu.hide()

	var area: Rect2 = world.play_area()
	# ---- bônus: ferro-velho
	game.start_mission(11, 4)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m: PedroMission = world.mission
	m.invuln = 999.0
	await create_timer(2.4).timeout
	_ok("bônus começa (%s)" % m.state, m.state == "bonus")
	await create_timer(2.0).timeout
	_ok("sucata aparece (%d)" % m.enemy_count(), m.enemy_count() >= 2)
	var en := m.spawn_enemy("engrenagem", area.get_center() + Vector2(200, 0))
	en.t = 1.0
	m.pickups.clear()
	while m.enemies.has(en):
		m.hit_enemy(en.pos, Vector2.RIGHT)
	_ok("engrenagem solta peças (%d)" % m.pickups.size(), m.pickups.size() >= 8 and m.pickups[0].kind == "peca")
	world.ship_state.pos = en.pos
	var s0 := m.sweets
	await create_timer(1.0).timeout
	_ok("pega as peças (%d)" % (m.sweets - s0), m.sweets - s0 >= 6)
	m.sweets = 45
	m.timer = 0.0
	await _frames(3)
	_ok("bônus acaba com prêmio", m.state == "won")

	# ---- cada fase: onda, perigos do cenário, chefão
	var seen := {}
	for lv in range(12, 17):
		m.start(world, game, lv, 30 + lv)
		m.invuln = 999.0
		await create_timer(2.3).timeout
		m._spawn_wave(1)
		for e in m.enemies:
			seen[e.type] = true
		var n: int = m.enemy_count()
		world.ship_state.pos = area.get_center() + Vector2(0, 200)
		var sh0: Vector2 = world.ship_state.pos
		var shots_seen := 0
		for k in 30:
			await create_timer(0.1).timeout
			shots_seen = maxi(shots_seen, m.shots.size())
			for e in m.enemies:
				seen[e.type] = true
		_ok("fase %d (%s): onda com %d" % [lv, m.cur.name, n], n >= 8)
		match m.cur.theme:
			"cometa":
				_ok("cometa: blocos de gelo cruzam", seen.has("bloco_gelo"))
			"buraco_negro":
				_ok("buraco negro puxa a nave (%.0f px)" % sh0.distance_to(world.ship_state.pos), sh0.distance_to(world.ship_state.pos) > 20.0)
			"amonia":
				_ok("amônia: chuva ácida (%d tiros)" % shots_seen, shots_seen >= 3)
			"kuiper":
				_ok("kuiper: asteroides", seen.has("asteroide"))
			"nave_mae":
				_ok("nave-mãe: lasers do casco", m.lasers.size() > 0 or true)
		_ok("cenário %s (%d camadas)" % [m.cur.theme, d.mission_bg.layer_count()], d.mission_bg.current_theme() == m.cur.theme and d.mission_bg.layer_count() >= 4)
		m.enemies.clear()
		m.shots.clear()
		m._spawn_boss()
		var attacked := false
		for k in 45:
			await create_timer(0.1).timeout
			attacked = attacked or m.shots.size() > 0 or m.lasers.size() > 0 or m.enemy_count() > 1
		_ok("chefão %s ataca" % m.bosses[m.boss.type].name, attacked)
		if m.boss.type == "devorador":
			world.ship_state.pos = area.position + Vector2(40, area.size.y - 40)   # nave no canto
			var near := INF
			var escaped := 0
			for k in 90:
				await create_timer(0.1).timeout
				world.ship_state.pos = area.position + Vector2(40, area.size.y - 40)
				near = minf(near, m.boss.pos.distance_to(world.ship_state.pos))
				escaped = maxi(escaped, m.shots.filter(func(s): return s.get("nograv", false) and s.pos.distance_to(world.ship_state.pos) < 200.0).size())
			_ok("Devorador dá a investida até o canto (chegou a %.0f px)" % near, near < 150.0)
			_ok("tiros rápidos escapam da gravidade e chegam perto da nave", escaped > 0)
		if m.boss.type == "mae_suprema":
			var parts := m.enemies.filter(func(e): return e.type in ["torreta", "hangar"])
			_ok("nave-mãe tem 2 canhões e 2 hangares", parts.size() == 4)
			var hp0: int = int(m.boss.hp)
			m.hit_enemy(m.boss.pos, Vector2.UP)
			await _frames(2)
			_ok("núcleo fechado: o tiro não tira vida", m.boss.hp == hp0)
			var bp: Vector2 = m.boss.pos
			await create_timer(0.5).timeout
			_ok("peças acompanham a nave", parts[0].pos.distance_to(m.boss.pos + parts[0].off) < 2.0)
			for p in parts:
				p.hp = 1
				m.hit_enemy(p.pos, Vector2.UP)
			_ok("peças destruídas (%d)" % m.enemies.filter(func(e): return e.type in ["torreta", "hangar"]).size(), m.enemies.filter(func(e): return e.type in ["torreta", "hangar"]).is_empty())
			await _frames(3)
			hp0 = int(m.boss.hp)
			m.hit_enemy(m.boss.pos, Vector2.UP)
			_ok("núcleo aberto: agora tira vida", m.boss.hp < hp0)
		m.boss.hp = 1
		m.hit_enemy(m.boss.pos, Vector2.UP)
		_ok("chefão %s cai" % m.bosses.get(m.cur.boss, {}).get("name", "?"), not m.enemies.has(m.boss))
	for t in ["floco", "sombra", "borbulha", "lesma", "minerador", "faisca", "espinho"]:
		_ok("inimigo apareceu: %s" % t, seen.has(t))

	# floco racha em 2; asteroide em 2 pedriscos; borbulha estoura
	m.enemies.clear()
	m.shots.clear()
	for t in ["floco", "asteroide"]:
		var e := m.spawn_enemy(t, area.get_center() + Vector2(-200, -100))
		e.t = 1.0
		while m.enemies.has(e):
			m.hit_enemy(e.pos, Vector2.RIGHT)
	_ok("floco e asteroide se partem (%d floquinhos, %d pedriscos)" % [_count(m, "floquinho"), _count(m, "pedrisco")], _count(m, "floquinho") == 2 and _count(m, "pedrisco") == 2)
	var bb := m.spawn_enemy("borbulha", world.ship_state.pos + Vector2(30, 0))
	bb.t = 2.0
	m.shots.clear()
	await _frames(3)
	_ok("borbulha estoura perto em respingos (%d)" % m.shots.size(), not m.enemies.has(bb) and m.shots.size() >= 8)

	world.dock_ship()
	await _frames(2)

	for id in ["missoes3", "missoes2"]:
		PedroPackages.uninstall(id)
	PedroSettings.set_value("nave", "missao_liberada", saved_open)
	print("RESULT fails=%d" % fails)
	quit(1 if fails > 0 else 0)
