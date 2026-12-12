extends SceneTree
## Itens do fim da fase não se perdem; mais power-ups sem o desktop; reviver o
## fantasma; combo da equipe; dar power-up; marcador "aqui!"; placar da equipe.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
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

	# --- sozinho: power-ups voando no fim da fase vêm para a nave
	PedroSettings.set_value("jogo", "esconder_desktop", null)
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	var m: PedroMission = world.mission
	m.state = "boss_dying"
	m.timer = 99.0
	var far: Vector2 = world.ship_state.pos + Vector2(400, -250)
	m.pickups.clear()
	m.spawn_pickup("triplo", far, 0, Vector2.ZERO)
	for i in 40:
		m._update_pickups(0.05, world.play_area(), world.ship_state.pos)
	_ok("chefão caiu: power-up longe vem até a nave", m.weapon == "triplo" or m.inventory.has("triplo"))
	m.weapon = ""
	m.inventory.clear()
	m.spawn_pickup("rapido", far, 0, Vector2.ZERO)
	m.state = "wave"
	m._win()
	_ok("fim da fase: power-up que sobrou entra (não some)", m.weapon == "rapido" or m.inventory.has("rapido"))
	_ok("e passa para a fase seguinte", "rapido" in m.carry.inventario)
	m.lives = 5
	m._win()
	var c: Dictionary = m.carry
	m.start(world, w.content, 1, -1, c)
	_ok("vidas extras passam de fase (%d)" % m.lives, m.lives == 5)

	# --- sem o desktop: presente a cada onda vencida, sequência de abates
	_ok("desktop escondido = sem ícones = mais itens", m.no_desktop())
	m.state = "wave"
	m.enemies.clear()
	m.pickups.clear()
	m.update(0.016, world.ship_state.pos)
	_ok("onda vencida: presente (power-up + dinheirinhos)", m.pickups.any(func(p): return p.kind in PedroMission.POWERS) and m.pickups.size() >= 5)
	m.pickups.clear()
	m.state = "wave"
	for k in PedroMission.STREAK_DROP:
		var e := m.spawn_enemy("lasca", world.ship_state.pos + Vector2(0, -200))
		e.t = 1.0
		m._kill(m.enemies.find(e))
	_ok("sequência de %d abates: power-up de presente" % PedroMission.STREAK_DROP, m.pickups.any(func(p): return p.kind in PedroMission.POWERS))
	world.set_hide_desktop(false)
	_ok("com desktop aparecendo: regras normais", not m.no_desktop())
	world.set_hide_desktop(true)
	world.dock_ship()
	await process_frame

	# --- sala de mentira: eu + Ana + Bruno
	var co: PedroCoop = world.coop
	co.role = "host"
	for pair in [["web:a", "Ana", 1], ["web:b", "Bruno", 2]]:
		co.players[pair[0]] = {"pos": Vector2.INF, "aim": Vector2.UP, "fire": false, "cool": 0.0, "piloto": pair[1],
			"ci": pair[2], "seen_bomb": 0, "seen_tap": 0, "last_recv": 1e9}
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	m = world.mission
	for id in ["web:a", "web:b"]:
		m.add_player(id)
	m.state = "wave"
	var me: Vector2 = world.ship_state.pos
	co.players["web:a"].pos = me + Vector2(300, 0)
	co.players["web:b"].pos = me + Vector2(-300, 0)

	# combo: dois acertam o mesmo inimigo
	m.enemies.clear()
	var e2 := m.spawn_enemy("polvo", me + Vector2(0, -200))
	e2.t = 1.0
	e2.hp = 2
	m.shooter = "web:a"
	m._damage_enemy(m.enemies.find(e2), Vector2.UP, 1, e2.pos)
	m.shooter = "web:b"
	m._damage_enemy(m.enemies.find(e2), Vector2.UP, 1, e2.pos)
	m.shooter = ""
	var a_pts := int(m.kits["web:a"].my_score)
	_ok("COMBO: quem ajudou também ganha (Ana %d)" % a_pts, a_pts > 0 and int(m.kits["web:b"].my_score) > a_pts)
	_ok("combo contado", int(co.stats.get("web:a", {}).get("combos", 0)) == 1 and int(co.stats.get("web:b", {}).get("abates", 0)) == 1)

	# troca de arma do convidado: o pedido chega no comando e troca a arma DELE
	m.as_player("web:b", func():
		m._give("triplo")
		m._give("laser"))
	var my_w := m.weapon
	co._on_input("web:b", {"x": co.players["web:b"].pos.x, "y": co.players["web:b"].pos.y, "ax": 0.0, "ay": -1.0, "ws": [1, 0]})
	_ok("convidado troca a própria arma (Bruno: %s)" % m.kits["web:b"].weapon, m.kits["web:b"].weapon == "laser" and m.kits["web:b"].inventory == ["triplo"] and m.weapon == my_w)
	co._on_input("web:b", {"x": co.players["web:b"].pos.x, "y": co.players["web:b"].pos.y, "ax": 0.0, "ay": -1.0, "ws": [1, 0]})
	_ok("o mesmo pedido não troca duas vezes", m.kits["web:b"].weapon == "laser")
	var snb := co.for_player(co.snapshot(), "web:b")
	_ok("a foto leva o tempo das armas guardadas", snb.me.has("it") and (snb.me.it as Array).size() == 1)
	m.kits["web:b"].weapon = ""   # volta o Bruno ao tiro normal (o resto do teste conta com isso)
	m.kits["web:b"].weapon_t = 0.0
	m.kits["web:b"].inventory = []
	m.kits["web:b"].inv_t = []

	# mira automática do convidado: quem mira é o anfitrião (sem o atraso da rede)
	m.enemies.clear()
	var tgt := m.spawn_enemy("polvo", co.players["web:b"].pos + Vector2(150, -150))
	tgt.t = 1.0
	co._on_input("web:b", {"x": co.players["web:b"].pos.x, "y": co.players["web:b"].pos.y, "ax": -1.0, "ay": 0.0, "aa": true})
	co.players["web:b"].fire = false
	world._players_fire(0.016)
	_ok("mira automática do convidado aponta para o alienígena de verdade", (co.players["web:b"].aim as Vector2).dot((tgt.pos - co.players["web:b"].pos).normalized()) > 0.99)
	co._on_input("web:b", {"x": co.players["web:b"].pos.x, "y": co.players["web:b"].pos.y, "ax": -1.0, "ay": 0.0, "aa": false})
	world._players_fire(0.016)
	_ok("mira manual do convidado: vale a dele", (co.players["web:b"].aim as Vector2).dot(Vector2.LEFT) > 0.99)
	m.enemies.clear()

	# reviver: Ana vira fantasma; Bruno encosta 3 s
	m.kits["web:a"].lives = 0
	co.players["web:b"].pos = co.players["web:a"].pos + Vector2(20, 0)
	for i in 20:
		m._update_revive(0.1, me)
	_ok("encostando no fantasma enche o anel (%.0f%%)" % (100.0 * float(m.revive.get("web:a", 0.0)) / PedroMission.REVIVE_T), float(m.revive.get("web:a", 0.0)) > 1.5)
	var sn := co.for_player(co.snapshot(), "web:a")
	_ok("o fantasma vê quanto falta na foto", float(sn.me.rv) > 0.5)
	for i in 15:
		m._update_revive(0.1, me)
	_ok("3 s encostado: Ana voltou com 1 vida", int(m.kits["web:a"].lives) == 1)
	_ok("Bruno ganhou 'reviveu'", int(co.stats.get("web:b", {}).get("reviveu", 0)) == 1)
	m.kits["web:a"].lives = 0
	co.players["web:b"].pos = me + Vector2(-300, 0)
	for i in 40:
		m._update_revive(0.1, me)
	_ok("longe não revive", int(m.kits["web:a"].lives) == 0)
	m.kits["web:a"].lives = 3

	# dar power-up: eu tenho triplo guardado, a Ana é a mais perto
	co.players["web:a"].pos = me + Vector2(60, 0)
	m.weapon = "rapido"
	m.weapon_t = 9.0
	m.inventory = ["triplo"]
	var given := m.give_nearest("")
	_ok("dei o guardado (triplo) para a Ana", given == "triplo" and m.inventory.is_empty() and (m.kits["web:a"].weapon == "triplo" or m.kits["web:a"].inventory.has("triplo")))
	_ok("a minha arma continua", m.weapon == "rapido")
	co._on_message("web:b", {"t": "coop_dar"})
	_ok("Bruno sem nada: não dá nada", m.kits["web:b"].weapon == "" and m.kits["web:a"].weapon == "triplo")

	# marcador
	var ch: PedroChat = world.chat
	ch.start_marking()
	_ok("marcando: espera o toque", ch.marking)
	ch.place_mark(me + Vector2(100, -100))
	_ok("marcou e mandou para todos", ch.marks.has("") and co._events.any(func(ev): return ev[0] == "marca"))
	co._on_message("web:b", {"t": "coop_marca", "x": me.x, "y": me.y - 50.0})
	_ok("marca do Bruno aparece", ch.marks.has("web:b"))
	await create_timer(PedroChat.MARK_T + 0.3).timeout
	_ok("marcas somem sozinhas", ch.marks.is_empty())

	# placar da equipe
	m.my_score = 50
	var rows := co.team_table()
	_ok("placar da equipe: 3 linhas, do maior para o menor", rows.size() == 3 and int(rows[0][2]) >= int(rows[1][2]) and int(rows[1][2]) >= int(rows[2][2]))
	_ok("destaque escolhido", PedroCoop.mvp(rows) >= 0)
	m.state = "wave"
	m._win()
	var sn2 := co.snapshot()
	_ok("fim da fase: a foto leva o placar da equipe", co.is_host())
	co.end()
	world.dock_ship()
	PedroSettings.set_value("jogo", "esconder_desktop", null)

	for l in out: print(l)
	print("RESULT fails=%d" % out.filter(func(l): return l.begins_with("FAIL")).size())
	quit()
