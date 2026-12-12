extends SceneTree
## Modo Missão da Nave: arrastar em qualquer lugar, ondas, inimigos, chefões,
## vidas, mordidas nas janelas, desbloqueio de fases.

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

func _run() -> void:
	# estes testes usam ícones e janelas durante a missão (padrão agora: escondidos)
	PedroSettings.set_value("jogo", "esconder_desktop", false)
	# começa sem o Grupo 2 (outro teste pode ter deixado instalado)
	for gid in ["missoes2", "missoes3"]:
		if PedroPackages.installed_version(gid) != "":
			PedroPackages.uninstall(gid)
	root.size = Vector2i(1280, 720)
	var saved_open = PedroSettings.get_value("nave", "missao_liberada", 1)
	var saved_rec = PedroSettings.get_value("nave", "recorde_0", 0)
	PedroSettings.set_value("nave", "missao_liberada", 1)
	PedroSettings.set_value("nave", "recorde_0", 0)
	d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	world = d.world
	var nw = d.open_app("nave")
	nw.position = Vector2(40, 60)
	var ed = d.open_app("editor")
	ed.position = Vector2(760, 300)
	await _frames(3)
	game = nw.content
	DesktopIcon.force_touch = true

	# --- fases trancadas
	game.start_mission(3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	_ok("fase trancada não começa", not world.in_mission())

	# --- voo livre no toque: arrastar move a nave (relativo), mira para onde anda
	world.launch_ship(game)
	await _frames(2)
	var p0: Vector2 = world.ship_state.pos
	world.drag_ship(Vector2(80, 0))
	await _frames(2)
	var p1: Vector2 = world.ship_state.pos
	_ok("arrastar move a nave como trackpad (%.0f px)" % (p1.x - p0.x), p1.x - p0.x > 60.0)
	_ok("mira segue o arrasto", world.ship_state.aim.dot(Vector2.RIGHT) > 0.9)
	_ok("controle na tela some no voo por toque", not d.pad.visible)
	# arrasto pelo overlay, num ponto longe da nave (em cima do editor)
	var far: Vector2 = ed.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = far
	press.global_position = far
	Input.parse_input_event(press)
	await _frames(2)
	var p2: Vector2 = world.ship_state.pos
	var mm := InputEventMouseMotion.new()
	mm.position = far + Vector2(0, 40)
	mm.global_position = mm.position
	mm.relative = Vector2(0, 40)
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(mm)
	await _frames(3)
	var p3: Vector2 = world.ship_state.pos
	_ok("arrastar longe da nave também pilota (%.0f px)" % (p3.y - p2.y), p3.y - p2.y > 30.0)
	_ok("arrastar em cima do editor não empurra o editor", ed.position == Vector2(760, 300))
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT
	rel.pressed = false
	rel.position = mm.position
	rel.global_position = mm.position
	Input.parse_input_event(rel)
	await _frames(2)
	world.dock_ship()
	await _frames(2)

	# --- começa a fase 1
	game.start_mission(0, 7)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	await _frames(2)
	var m: PedroMission = world.mission
	_ok("missão começa e a nave voa", world.in_mission() and world.is_ship_flying())
	_ok("faixa da fase aparece", m.banner == "Fase 1" and m.banner_sub == "Pântano de Gosma")
	_ok("começa com 3 vidas", m.lives == 3)
	await create_timer(1.0).timeout
	_ok("fundo em parallax da fase aparece", d.mission_bg.visible and d.mission_bg.alpha > 0.9 and d.mission_bg.current_theme() == "pantano")
	_ok("cenários repetem depois da 5ª fase", MissionParallax.theme_for(5) == "pantano" and MissionParallax.theme_for(9) == "cristal")
	await create_timer(2.4).timeout
	_ok("primeira onda chegou (%d inimigos)" % m.enemy_count(), m.state == "wave" and m.enemy_count() == 5)
	# nave longe de tudo e invulnerável enquanto testamos
	m.invuln = 999.0
	await create_timer(1.2).timeout
	var moved_any := false
	for e in m.enemies:
		if e.pos.distance_to(e.goal) > 5.0:
			moved_any = true
	_ok("inimigos andam pelo desktop", moved_any)
	_ok("sem o dedo na tela não atira", world.projectile_count() == 0)
	world._pointer_down_touch = true
	world._pointer_down = true
	await create_timer(0.6).timeout
	_ok("dedo na tela: mira e atira sozinha no alvo", world.projectile_count() > 0 or m.score > 0 or m.enemies.any(func(e): return e.hp < e.maxhp))
	world._pointer_down_touch = false
	world._pointer_down = false
	await create_timer(0.6).timeout
	var shots_after := world.projectile_count()
	await create_timer(0.3).timeout
	_ok("tirou o dedo: para de atirar", world.projectile_count() <= shots_after)

	# --- acertar inimigos
	var e0: Dictionary = m.enemies[0]
	var hp0: int = e0.hp
	_ok("tiro do jogador acerta alienígena", m.hit_enemy(e0.pos, Vector2.RIGHT) and (e0.hp < hp0 or not m.enemies.has(e0)))
	var sc0 := m.score
	while m.enemies.has(e0):
		m.hit_enemy(e0.pos, Vector2.RIGHT)
	_ok("matar dá pontos", m.score > sc0)
	# cristal parte em lascas
	var cr := m.spawn_enemy("cristal", Vector2(400, 300))
	cr.t = 1.0
	var n_before := m.enemy_count()
	while m.enemies.has(cr):
		m.hit_enemy(cr.pos, Vector2.UP)
	_ok("cristal parte em 3 lascas", m.enemy_count() == n_before - 1 + 3)
	# um tiro do jogador de verdade (projétil do World) também acerta
	var tgt := m.spawn_enemy("polvo", world.ship_state.pos + Vector2(160, 0))
	tgt.t = 1.0
	tgt.vel = Vector2.ZERO
	var tgt_hp: int = tgt.hp
	world.spawn_projectile(game.window, world.ship_state.pos + Vector2(20, 0), Vector2(PedroWorld.BULLET_SPEED, 0))
	await create_timer(0.3).timeout
	_ok("projétil do World fere o alienígena", tgt.hp < tgt_hp or not m.enemies.has(tgt))

	# --- mastigador morde a janela do editor
	var te: TextEdit = ed.content.editor
	var text0 := te.text
	var sc_before: int = ed._scorch.size()
	var r: Rect2 = ed.get_global_rect()
	var mast := m.spawn_enemy("mastigador", Vector2(r.position.x - 60, r.get_center().y))
	mast.t = 1.0
	await create_timer(2.5).timeout
	_ok("mastigador foi até a janela", mast.win == ed)
	_ok("mastigador morde a janela", te.text != text0 or ed._scorch.size() > sc_before or ed.position != Vector2(760, 300))
	te.text = text0
	ed.position = Vector2(760, 300)

	# --- tiro alienígena acerta janela
	await _frames(2)
	r = ed.get_global_rect()
	var shots0 := m.shots.size()
	m._shoot(Vector2(r.position.x - 30, r.position.y + 12), Vector2(260, 0), Color.RED)
	var hit_win := false
	for i in 30:
		await create_timer(0.03).timeout
		if ed.position != Vector2(760, 300) or ed._scorch.size() > sc_before or te.text != text0:
			hit_win = true
	_ok("tiro alienígena acerta as janelas", hit_win)
	_ok("janela da nave fica fora do caminho na missão", game.window.minimized and not world.hit_test(game.window.get_global_rect().get_center(), game.window, PedroWorld.LAYER_BULLET).kind in ["target", "frame"])

	# --- dano e vidas
	m.invuln = 0.0
	m.damage_player(world.ship_state.pos)
	_ok("dano tira uma vida", m.lives == 2 and m.invuln > 0.0)
	m.damage_player(world.ship_state.pos)
	_ok("invulnerável logo depois do dano", m.lives == 2)
	m.invuln = 0.0
	world.spawn_asteroid(world.ship_state.pos + Vector2(0, -2), 18.0, Vector2(0, 50))
	await _frames(3)
	_ok("asteroide na missão tira vida sem encerrar", m.lives == 1 and world.in_mission())
	m.invuln = 999.0
	m.lives = 3

	# --- pular as ondas até o chefão
	var guard := 0
	while m.state != "boss" and guard < 200:
		m.enemies.clear()
		await create_timer(0.05).timeout
		guard += 1
	_ok("depois das ondas vem o chefão", m.state == "boss" and m.boss.type == "rainha")
	_ok("faixa do chefão", m.banner == "CHEFÃO" and m.banner_sub == "Rainha Gosma")
	await create_timer(3.0).timeout
	_ok("chefão atira", m.shots.size() > 0)
	m.boss.hp = int(m.boss.maxhp / 2) - 1
	await _frames(2)
	_ok("chefão entra na fase 2 abaixo de 50%", m.boss.phase == 2)
	while m.boss.hp > 0:
		m.hit_enemy(m.boss.pos, Vector2.UP)
	await _frames(2)
	_ok("chefão derrotado explode", m.state == "boss_dying")
	_ok("chefão solta chuva de itens", m.pickups.filter(func(p): return p.kind in PedroMission.LOOT).size() >= 10)
	await create_timer(2.6).timeout
	_ok("fase concluída", m.state == "won" and m.banner == "Fase concluída!")
	_ok("próxima fase liberada", PedroMission.unlocked() == 2)
	_ok("recorde salvo", PedroMission.record(0) == m.score and m.score > 0)
	await create_timer(1.0).timeout
	_ok("pede toque para continuar", m.wants_tap())
	m.on_tap()
	_ok("toque leva à fase 2", world.mission.level == 1 and world.mission.state == "intro")
	await create_timer(1.8).timeout
	_ok("fase 2 troca o cenário", d.mission_bg.current_theme() == "nebulosa" and d.mission_bg.alpha > 0.9)

	# --- todos os chefões funcionam
	var names := []
	for lv in PedroMission.LEVELS.size():
		world.mission.start(world, game, lv, 11 + lv)
		m = world.mission
		m.invuln = 999.0
		m._spawn_boss()
		world.ship_state.pos = world.play_area().get_center() + Vector2(0, 150)
		await create_timer(4.2).timeout
		names.append(m.boss.type)
		var attacked: bool = m.shots.size() > 0 or m.lasers.size() > 0 or m.enemy_count() > 1
		_ok("chefão %s ataca" % PedroMission.BOSSES[m.boss.type].name, attacked)
	_ok("5 chefões diferentes", names == ["rainha", "olho", "nave_mae", "kraken", "imperador"])

	# raio do Olho Supremo fere
	world.mission.start(world, game, 1, 3)
	m = world.mission
	m._spawn_boss()
	var sp: Vector2 = world.ship_state.pos
	m.lasers.append({"from": sp + Vector2(-300, 0), "dir": Vector2.RIGHT, "t": 0.85, "warn": 0.9, "dur": 0.5, "hit_windows": false, "owner": {}})
	m.invuln = 0.0
	await create_timer(0.2).timeout
	_ok("raio do Olho Supremo tira vida", m.lives < 3)

	# --- fim de jogo e recomeço
	m.invuln = 0.0
	m.lives = 1
	m.damage_player(world.ship_state.pos)
	_ok("sem vidas: fim de jogo", m.state == "over" and not m.ship_alive() and m.banner == "Fim de jogo")
	var pos_dead: Vector2 = world.ship_state.pos
	world.drag_ship(Vector2(100, 0))
	await _frames(2)
	_ok("nave parada depois de perder", world.ship_state.pos == pos_dead)
	await create_timer(1.0).timeout
	m.on_tap()
	_ok("toque recomeça a fase", world.mission.lives == 3 and world.mission.state == "intro" and world.mission.level == 1)

	# --- PC: mira no mouse e atira sozinho na missão
	DesktopIcon.force_touch = false
	m = world.mission
	m.invuln = 999.0
	await create_timer(2.6).timeout
	var proj0 := world.projectile_count()
	await create_timer(0.4).timeout
	_ok("PC: tiro automático na missão", world.projectile_count() > 0 or proj0 > 0)
	DesktopIcon.force_touch = true

	world.mission.start(world, game, 0, 9)
	world.mission.invuln = 999.0
	await create_timer(2.5).timeout
	# câmera macia: segue a nave sem passar do ponto, e o chão muda de perspectiva
	var bg: MissionParallax = d.mission_bg
	var area: Rect2 = world.play_area()
	world.ship_state.pos = Vector2(area.get_center().x, area.position.y + 20)   # nave lá no alto
	var ys := []
	for i in 40:
		await process_frame
		ys.append(bg.cam.y)
	var goal: float = (world.ship_state.pos - bg.get_global_rect().get_center()).y * MissionParallax.CAM_RANGE.y
	var mono := true
	for i in range(1, ys.size()):
		if ys[i] > ys[i - 1] + 0.01 or ys[i] < goal - 0.5:
			mono = false
	_ok("câmera vai até a nave sem tranco nem passar do ponto", mono and ys[0] > ys[-1])
	await create_timer(2.0).timeout
	var ground = bg._layers.filter(func(l): return l.ground)
	_ok("nave no alto: chão estica (vê mais chão)", not ground.is_empty() and ground[-1].scale.y > 1.03)
	world.ship_state.pos = Vector2(area.get_center().x, area.end.y - 20)
	await create_timer(2.5).timeout
	_ok("nave embaixo: chão achata", ground[-1].scale.y < 0.97)
	_ok("camada da frente anda mais que a do fundo", absf(ground[-1].para.scroll_offset.y) > absf(ground[0].para.scroll_offset.y))
	# --- sair
	world.dock_ship()
	await _frames(2)
	_ok("sair da missão volta para a janela", not world.in_mission() and not world.is_ship_flying())
	await create_timer(1.0).timeout
	_ok("fundo da missão some ao sair", not d.mission_bg.visible)
	_ok("janela avisa que a missão acabou", game.last_result != "")
	game.open_mission_menu()
	var menu: PopupMenu = game._mission_menu
	var g1: PopupMenu = menu.get_item_submenu_node(0)
	_ok("menu: Grupo 1 com submenu de 5 fases (2 liberadas)", menu.get_item_text(0).begins_with("Grupo 1") and g1 != null and g1.item_count == 5 and not g1.is_item_disabled(1) and g1.is_item_disabled(2))
	_ok("menu mostra os Grupos 2 e 3 para instalar", menu.item_count == 3 and menu.get_item_text(1).contains("Grupo 2") and menu.get_item_text(1).contains("instalar") and menu.get_item_text(2).contains("Grupo 3"))
	var g2: PopupMenu = menu.get_item_submenu_node(1)
	g2.id_pressed.emit(g2.get_item_id(0))
	await process_frame
	_ok("instalar abre a PedroStore", d._open.has("loja"))
	game._mission_menu.hide()

	DesktopIcon.force_touch = false
	PedroSettings.set_value("nave", "missao_liberada", saved_open)
	PedroSettings.set_value("nave", "recorde_0", saved_rec)
	print("RESULT fails=", fails)
	quit(1 if fails else 0)
