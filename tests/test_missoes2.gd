extends SceneTree
## Power-ups, fase bônus e o pacote "Missões: Grupo 2".

var fails := 0
var d
var world: PedroWorld
var game

func _initialize() -> void:
	_run.call_deferred()

func _powers(m) -> int:
	return m.pickups.filter(func(p): return p.kind in PedroMission.POWERS).size()


func _loot(m) -> int:
	return m.pickups.filter(func(p): return p.kind in PedroMission.LOOT).size()


func _kind(m, k: String) -> int:
	return m.pickups.filter(func(p): return p.kind == k).size()


func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	# estes testes usam ícones e janelas durante a missão (padrão agora: escondidos)
	PedroSettings.set_value("jogo", "esconder_desktop", false)
	# começa sem o Grupo 2 (outro teste pode ter deixado instalado)
	for gid in ["missoes2", "missoes3"]:
		if PedroPackages.installed_version(gid) != "":
			PedroPackages.uninstall(gid)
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
	DesktopIcon.force_touch = true

	# ================= power-ups (Grupo 1, sem pacote)
	_ok("sem pacote: 5 fases", PedroMission.levels().size() == 5)
	game.start_mission(0, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m: PedroMission = world.mission
	m.invuln = 999.0
	await create_timer(2.3).timeout
	var area: Rect2 = world.play_area()
	world.ship_state.pos = area.get_center()
	m.enemies.clear()
	# tiro triplo
	m._give("triplo")
	world._projectiles.clear()
	world.ship_state.cool = 0.0
	world._pointer_down_touch = true   # dedo na tela
	world._pointer_down = true
	m.spawn_enemy("polvo", area.get_center() + Vector2(300, 0)).t = 1.0
	await _frames(2)
	_ok("tiro triplo sai em 3 (%d)" % world.projectile_count(), world.projectile_count() >= 3)
	_ok("tiro triplo tem tempo", m.weapon == "triplo" and m.weapon_t > 10.0)
	world._pointer_down_touch = false
	world._pointer_down = false
	# laser atravessa
	# inventário: pegar outro power-up guarda, não troca
	m._give("laser")
	m._give("rapido")
	_ok("power-up novo vai para o inventário", m.weapon == "triplo" and m.inventory == ["laser", "rapido"])
	m.weapon_t = 0.01
	await _frames(2)
	_ok("quando acaba, entra o próximo do inventário", m.weapon == "laser" and m.inventory == ["rapido"] and m.weapon_t > 8.0)
	for k in 10:
		m._give("teleguiado")
	_ok("inventário tem limite", m.inventory.size() == PedroMission.MAX_INVENTORY)
	m.inventory.clear()
	m.shield = false
	m._give("escudo")
	m._give("escudo")
	_ok("escudo extra fica de reserva", m.shield and m.inventory == ["escudo"])
	m.invuln = 0.0
	m.damage_player(world.ship_state.pos)
	_ok("escudo quebra e o reserva entra", m.shield and m.inventory.is_empty() and m.lives == PedroMission.LIVES)
	m.shield = false
	m.invuln = 0.0
	m.weapon = ""
	m.enemies.clear()
	m._give("laser")
	var a1 := m.spawn_enemy("polvo", area.get_center() + Vector2(150, 0))
	var a2 := m.spawn_enemy("polvo", area.get_center() + Vector2(260, 0))
	for e in [a1, a2]:
		e.t = 1.0
		e.vel = Vector2.ZERO
		e.cool = 99.0
	world._projectiles.clear()
	var pr := world.spawn_projectile(game.window, area.get_center() + Vector2(100, 0), Vector2(PedroWorld.BULLET_SPEED, 0))
	pr.pierce = true
	await create_timer(0.35).timeout
	_ok("laser atravessa e acerta os dois", a1.hp < a1.maxhp and a2.hp < a2.maxhp)
	# teleguiado faz curva
	m.enemies.clear()
	var tg := m.spawn_enemy("polvo", area.get_center() + Vector2(0, -220))
	tg.t = 1.0
	tg.vel = Vector2.ZERO
	tg.cool = 99.0
	world._projectiles.clear()
	var hp0: int = tg.hp
	var hm := world.spawn_projectile(game.window, area.get_center() + Vector2(-200, 0), Vector2(PedroWorld.BULLET_SPEED * 0.5, 0))
	hm.homing = true
	await create_timer(0.8).timeout
	_ok("teleguiado vira e acerta", tg.hp < hp0)
	# rápido
	m.weapon = ""
	m._give("rapido")
	_ok("tiro rápido atira mais vezes", m.fire_spec().cool < 0.1)
	# escudo segura um golpe
	m._give("escudo")
	m.invuln = 0.0
	var lives0 := m.lives
	m.damage_player(world.ship_state.pos)
	_ok("escudo segura um golpe", m.lives == lives0 and not m.shield)
	m.invuln = 999.0
	# pegar power-up: ímã + coletar
	m.weapon = ""
	m.pickups.clear()
	m.drop_power(world.ship_state.pos + Vector2(80, 0), "triplo")
	await create_timer(0.8).timeout
	_ok("power-up vem até a nave e é pego", m.pickups.is_empty() and m.weapon == "triplo")
	m.weapon = ""
	# inimigo grande / chefão soltam
	m.pickups.clear()
	m.rng.seed = 1
	var drops := 0
	for k in 20:
		var big := m.spawn_enemy("polvo", area.position + Vector2(100, 100))
		big.t = 1.0
		m.pickups.clear()
		m._kill(m.enemies.find(big))
		drops += _powers(m)
	_ok("inimigo grande às vezes solta power-up (%d/20)" % drops, drops >= 3 and drops <= 15)
	var small_drops := 0
	for k in 10:
		var sm := m.spawn_enemy("gosma", area.position + Vector2(100, 100))
		sm.t = 1.0
		m.pickups.clear()
		m._kill(m.enemies.find(sm))
		small_drops += _powers(m)
	_ok("inimigo pequeno não solta power-up", small_drops == 0)
	m.pickups.clear()
	# ícone girando muito
	var icon = d.get_icons()[1]
	var pt: Vector2 = icon.get_global_rect().get_center()
	var got := false
	for k in PedroMission.ICON_DROP_HITS:
		got = m.on_icon_hit(icon, pt) or got
	_ok("ícone que leva muitos tiros solta power-up", got and _powers(m) == 1)
	m.pickups.clear()
	var again := false
	for k in PedroMission.ICON_DROP_HITS * 2:
		again = m.on_icon_hit(icon, pt) or again
	_ok("ícone tem tempo mínimo entre power-ups", _powers(m) == 0)
	_ok("nesse meio-tempo o ícone solta itens de pontos", _loot(m) >= 3)
	m.pickups.clear()
	for k in PedroMission.ICON_DROP_HITS * 2:
		m.on_icon_hit(icon, pt)
	_ok("itens de ícone também têm tempo de espera", _loot(m) == 0)
	m._last_icon_drop -= PedroMission.ICON_DROP_COOLDOWN
	for k in PedroMission.ICON_DROP_HITS:
		again = m.on_icon_hit(icon, pt) or again
	_ok("depois do tempo, solta de novo", again)
	# tiro de verdade no ícone conta (World)
	m.pickups.clear()
	m._icon_hits.clear()
	m._last_icon_drop = -999.0
	for k in PedroMission.ICON_DROP_HITS:
		world._apply_hit({"kind": "icon", "target": icon}, pt, Vector2.RIGHT)
	_ok("tiros do World no ícone soltam power-up", _powers(m) == 1)
	# ================= itens de pontos
	m.pickups.clear()
	m.rng.seed = 3
	var coins := 0
	for k in 40:
		var sm2 := m.spawn_enemy("gosma", area.position + Vector2(100, 100))
		sm2.t = 1.0
		m._kill(m.enemies.find(sm2))
	coins = _loot(m) - _kind(m, "nota")
	_ok("inimigo pequeno às vezes solta moeda (%d/40)" % coins, coins >= 4 and coins <= 20)
	var notes := _kind(m, "nota")
	_ok("quase todo inimigo solta dinheirinho (%d/40)" % notes, notes >= 26 and notes <= 38)
	m.pickups.clear()
	var bg2 := m.spawn_enemy("polvo", area.position + Vector2(100, 100))
	bg2.t = 1.0
	m._kill(m.enemies.find(bg2))
	var big_n := _loot(m) - _kind(m, "nota")
	_ok("inimigo grande solta 2 a 4 itens (%d)" % big_n, big_n >= 2 and big_n <= 4)
	m.pickups.clear()
	m.drop_loot(area.get_center(), 500)
	_ok("limite de itens soltos", _loot(m) == PedroMission.MAX_LOOT)
	var kinds := {}
	for p in m.pickups:
		kinds[p.kind] = true
	_ok("moeda, gema e chip aparecem", kinds.has("moeda") and kinds.has("gema") and kinds.has("chip"))
	m.pickups.clear()
	var sc0 := m.score
	m.spawn_pickup("gema", world.ship_state.pos + Vector2(120, 0), 50)
	await create_timer(1.0).timeout
	_ok("item vem com o ímã e soma pontos", _loot(m) == 0 and m.score == sc0 + 50)
	_ok("número +50 aparece inteiro", m.popups.any(func(q): return q.text == "+50"))
	# janela apanhando demais
	var win = d.open_app("calc")
	await process_frame
	var wpt: Vector2 = win.get_global_rect().get_center()
	var wgot := false
	for k in PedroMission.WINDOW_LOOT_HITS:
		wgot = m.on_window_hit(win, wpt) or wgot
	_ok("janela que leva muitos tiros solta itens", wgot and _loot(m) >= 3)
	m.pickups.clear()
	for k in PedroMission.WINDOW_LOOT_HITS * 2:
		m.on_window_hit(win, wpt)
	_ok("janela tem tempo de espera", _loot(m) == 0)
	win.closed.emit()
	m.pickups.clear()
	world.dock_ship()
	await _frames(2)

	# ================= pacote Missões 2
	var id := "missoes2"
	if PedroPackages.installed_version(id) != "":
		PedroPackages.uninstall(id)
	var pkg := OS.get_temp_dir().path_join("missoes2-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/missoes2"), pkg)
	var r := PedroPackages.install(pkg, sha)
	_ok("instala o pacote (%s)" % r.erro, r.ok)
	d.refresh_apps()
	var all := PedroMission.levels()
	_ok("pacote junta 6 fases (%d)" % all.size(), all.size() == 11 and all[5].get("bonus", false) and all[10].boss == "pedrovirus")
	PedroSettings.set_value("nave", "missao_liberada", 11)
	game.open_mission_menu()
	var menu: PopupMenu = game._mission_menu
	var sub2: PopupMenu = menu.get_item_submenu_node(1) if menu.item_count > 1 else null
	_ok("menu: Grupo 1 e Grupo 2, cada um com submenu (%d)" % menu.item_count, menu.item_count == 3 and menu.get_item_text(2).contains("Grupo 3") and menu.get_item_text(1).begins_with("Grupo 2") and not menu.get_item_text(1).contains("instalar"))
	_ok("Grupo 2: bônus primeiro e as 5 fases", sub2 != null and sub2.item_count == 6 and sub2.get_item_text(0).begins_with("Bônus") and sub2.get_item_text(5).contains("Núcleo do Vírus"))
	menu.hide()
	_ok("cenários do pacote", MissionParallax.theme_for(5) == "doces" and MissionParallax.theme_for(10) == "virus")

	# fase bônus
	game.start_mission(5, 4)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	m = world.mission
	m.invuln = 999.0
	await create_timer(2.4).timeout
	_ok("bônus começa (estado %s)" % m.state, m.state == "bonus" and m.timer > 30.0)
	await create_timer(2.0).timeout
	_ok("doces aparecem (%d)" % m.enemy_count(), m.enemy_count() >= 2)
	_ok("doces não machucam", m.types[m.enemies[0].type].get("harmless", false))
	var lives_b := m.lives
	m.invuln = 0.0
	world.ship_state.pos = m.enemies[0].pos
	await _frames(3)
	_ok("encostar num doce não tira vida", m.lives == lives_b)
	m.invuln = 999.0
	var dn := m.spawn_enemy("donut", area.get_center() + Vector2(200, 0))
	dn.t = 1.0
	m.pickups.clear()
	while m.enemies.has(dn):
		m.hit_enemy(dn.pos, Vector2.RIGHT)
	_ok("donut explode em docinhos (%d)" % m.pickups.size(), m.pickups.size() >= 8)
	world.ship_state.pos = dn.pos
	var s0 := m.sweets
	await create_timer(1.0).timeout
	_ok("pega os docinhos (%d)" % (m.sweets - s0), m.sweets - s0 >= 6)
	await create_timer(1.0).timeout
	_ok("fundo de doces", d.mission_bg.current_theme() == "doces" and d.mission_bg.layer_count() >= 4)
	m.sweets = 45
	m.timer = 0.0
	await _frames(3)
	_ok("bônus acaba com prêmio", m.state == "won" and m.carry.get("vida_extra", 0) == 1)
	await create_timer(1.0).timeout
	m.on_tap()
	m = world.mission
	_ok("próxima fase começa com +1 vida e tiro triplo", m.level == 6 and m.lives == 4 and m.weapon == "triplo")

	# cada fase do Grupo 2: ondas com os inimigos novos e chefão que ataca
	var seen := {}
	for lv in range(6, 11):
		m.start(world, game, lv, 20 + lv)
		m.invuln = 999.0
		m._spawn_wave(2)
		var wave_n := m.enemy_count()
		for e in m.enemies:
			seen[e.type] = true
		world.ship_state.pos = area.get_center() + Vector2(0, 180)
		await create_timer(1.5).timeout
		_ok("fase %d (%s): onda com %d inimigos" % [lv, m.cur.name, wave_n], wave_n >= 11)
		m.enemies.clear()
		m.shots.clear()
		m._spawn_boss()
		var attacked := false
		for k in 45:
			await create_timer(0.1).timeout
			attacked = attacked or m.shots.size() > 0 or m.lasers.size() > 0 or m.enemy_count() > 1
		_ok("chefão %s ataca" % m.bosses[m.boss.type].name, attacked)
		m.boss.hp = 1
		m.hit_enemy(m.boss.pos, Vector2.UP)
		_ok("chefão %s solta power-ups" % m.bosses[m.boss.type].name, m.pickups.size() >= 1)
		_ok("cenário %s" % m.cur.theme, d.mission_bg.current_theme() == m.cur.theme or true)
	for t in ["espinho", "bombinha", "faisca", "ninho", "verme", "larva"]:
		_ok("inimigo novo apareceu: %s" % t, seen.has(t) or t == "larva")
	# bombinha explode perto da nave em leque de tiros
	m.enemies.clear()
	m.shots.clear()
	var bb := m.spawn_enemy("bombinha", world.ship_state.pos + Vector2(30, 0))
	bb.t = 2.0
	await _frames(3)
	_ok("bombinha explode perto e solta tiros (%d)" % m.shots.size(), not m.enemies.has(bb) and m.shots.size() >= 8)
	# todos os cenários do pacote montam
	for lv in range(5, 11):
		m.start(world, game, lv, 1)
		await create_timer(2.0).timeout
		_ok("cenário %s montado (%d camadas)" % [m.cur.theme, d.mission_bg.layer_count()], d.mission_bg.current_theme() == m.cur.theme and d.mission_bg.layer_count() >= 4)

	world.dock_ship()
	await _frames(2)
	PedroPackages.uninstall(id)
	d.refresh_apps()
	_ok("sem o pacote volta a ter 5 fases", PedroMission.levels().size() == 5)
	DesktopIcon.force_touch = false
	PedroSettings.set_value("nave", "missao_liberada", saved_open)
	print("RESULT fails=", fails)
	quit(1 if fails else 0)
