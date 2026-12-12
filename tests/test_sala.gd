extends SceneTree
## Sala de até 8 (sem rede): cada nave com o seu kit, vidas, pontos e fantasma;
## dificuldade pela quantidade; desktop escondido; convite depois de cair.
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
	var co: PedroCoop = world.coop
	var on: PedroOnline = world.online
	var icons_before: int = d.get_icons().size()
	# finge uma sala: eu anfitrião + 3 convidados (sem rede)
	co.role = "host"
	var ids := ["web:a", "web:b", "web:c"]
	for id in ids:
		co.players[id] = {"pos": Vector2.INF, "aim": Vector2.UP, "fire": false, "cool": 0.0, "piloto": id.right(1).to_upper(),
			"ci": ids.find(id) + 1, "seen_bomb": 0, "seen_tap": 0, "last_recv": 1e9}
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	var m: PedroMission = world.mission
	for id in ids:
		m.add_player(id)
	m.state = "wave"
	m.invuln = 0.0
	var me: Vector2 = world.ship_state.pos
	var pa := me + Vector2(300, 0)
	var pb := me + Vector2(-300, 0)
	var pc := me + Vector2(0, -200)
	co.players["web:a"].pos = pa
	co.players["web:b"].pos = pb
	co.players["web:c"].pos = pc
	for id in ids:
		m.kits[id].invuln = 0.0

	_ok("4 naves na sala", co.player_count() == 4)
	_ok("desktop escondido na missão em grupo", d.get_icons().is_empty() and not d.icons_layer.visible)

	# --- bombas de cada um
	var b0 := m.bombs
	m.time += 5.0
	m.as_player("web:a", m.use_bomb.bind(pa))
	_ok("bomba do A sai das dele", int(m.kits["web:a"].bombs) == PedroMission.START_BOMBS - 1 and m.bombs == b0)
	_ok("as do B não mudam", int(m.kits["web:b"].bombs) == PedroMission.START_BOMBS)
	m.invuln = 0.0
	for id in ids:
		m.kits[id].invuln = 0.0

	# --- item vai para quem pegou
	m.pickups.clear()
	m.spawn_pickup("triplo", pb, 0, Vector2.ZERO)
	for i in 10:
		m._update_pickups(0.05, world.play_area(), me)
	_ok("arma pega pelo B fica com o B", m.kits["web:b"].weapon == "triplo" and m.kits["web:a"].weapon == "" and m.weapon == "")

	# --- pontos de quem fez
	m.enemies.clear()
	var e := m.spawn_enemy("lasca", pc + Vector2(0, -60))
	e.t = 1.0
	e.hp = 1   # (com 4 naves a lasca aguenta 2 tiros)
	var pr := world.spawn_projectile(w, pc + Vector2(0, -20), Vector2(0, -900))
	pr.owner = "web:c"
	for i in 6:
		world._update_projectiles(0.02, world.play_area().grow(200))
	_ok("abate do C conta para o C (%d)" % int(m.kits["web:c"].my_score), int(m.kits["web:c"].my_score) > 0 and m.my_score == 0)
	_ok("e entra no total da equipe", m.score >= int(m.kits["web:c"].my_score))

	# --- vidas de cada um e fantasma
	_ok("cada um começa com %d vidas" % PedroMission.LIVES, int(m.kits["web:a"].lives) == PedroMission.LIVES)
	for k in PedroMission.LIVES:
		m.kits["web:a"].invuln = 0.0
		m.damage_player(pa)
	_ok("A perdeu todas as vidas", int(m.kits["web:a"].lives) == 0)
	_ok("A virou fantasma e a missão continua", m.state == "wave" and m.alive_count() == 3)
	_ok("meu coração não foi mexido", m.lives == PedroMission.LIVES)
	_ok("inimigo não mira o fantasma", m._near_ship(pa + Vector2(5, 0), me) != pa)
	m.kits["web:a"].invuln = 0.0
	m.damage_player(pa)
	_ok("fantasma não leva golpe", int(m.kits["web:a"].lives) == 0 and m.state == "wave")
	m.time += 5.0
	_ok("fantasma não solta bomba", not m.as_player("web:a", m.use_bomb.bind(pa)))
	# tiro de fantasma não acerta
	m.enemies.clear()
	var e2 := m.spawn_enemy("lasca", pa + Vector2(0, -60))
	e2.t = 1.0
	co.players["web:a"].fire = true
	co.players["web:a"].cool = 0.0
	world._players_fire(0.016)
	var gshots: Array = world._projectiles.filter(func(p): return p.get("owner", "") == "web:a")
	_ok("fantasma atira (tiros transparentes)", not gshots.is_empty() and gshots.all(func(p): return p.get("ghost", false)))
	for i in 8:
		world._update_projectiles(0.02, world.play_area().grow(200))
	_ok("tiro de fantasma não acerta", m.enemies.has(e2) and int(e2.hp) == int(e2.maxhp))
	co.players["web:a"].fire = false

	# --- a foto: cada convidado recebe o dele e vê os outros
	var base := co.snapshot()
	var sb := co.for_player(base, "web:b")
	_ok("foto do B leva o kit do B", sb.me.w == "triplo" and int(sb.me.li) == PedroMission.LIVES)
	_ok("foto do B mostra as outras 3 naves (sem a dele)", (sb.pl as Array).size() == 3 and not (sb.pl as Array).any(func(p): return p[0] == "web:b"))
	_ok("na foto o A aparece como fantasma", (sb.pl as Array).any(func(p): return p[0] == "web:a" and p[7] == true))
	_ok("a foto diz quantos são", int(sb.n) == 4)

	# --- todos sem vida: fim
	for id in ["web:b", "web:c"]:
		for k in 6:
			m.kits[id].invuln = 0.0
			m.kits[id].shield = false
			m.damage_player(co.players[id].pos)
	_ok("só eu vivo", m.alive_count() == 1 and m.state == "wave")
	for k in 6:
		m.invuln = 0.0
		m.shield = false
		m.damage_player(me)
	_ok("todos sem vida: fim de jogo", m.state == "over")

	# --- fase seguinte: fantasmas voltam com as vidas; pontos de cada um passam
	m.state = "wave"
	var c_pts := int(m.kits["web:c"].my_score)
	m._win()
	var carry: Dictionary = m.carry
	m.start(world, w.content, 1, -1, carry)
	_ok("fase 2: o A volta vivo", int(m.kits["web:a"].lives) == PedroMission.LIVES)
	_ok("fase 2: os pontos do C continuam", int(m.kits["web:c"].my_score) == c_pts)

	# --- dificuldade
	var hp1: int = PedroMission.TYPES["polvo"].hp
	var e3 := m.spawn_enemy("polvo", me + Vector2(0, -300))
	_ok("inimigo mais forte com 4 naves (%d > %d)" % [int(e3.maxhp), hp1], int(e3.maxhp) > hp1)

	# --- zoom: no computador fica 100%; com zoom do aparelho maior, abre com mais gente
	_ok("zoom do grupo no PC = 100%", is_equal_approx(world.group_zoom(), 1.0))

	# --- fim da sala: desktop volta; canal velho fecha e o convite vai pelo saguão
	world.dock_ship()
	await process_frame
	_ok("desktop voltou depois da missão", d.icons_layer.visible and d.get_icons().size() == icons_before)
	on.peers["web:z"] = {"name": "Z", "dev": "z", "rtc": false, "plat": "", "sala": 0}
	on.open_link("web:z", true)
	_ok("canal aberto", on.link_mode("web:z") != "")
	co._finish("")
	_ok("sala acabou: canais fechados", on.link_mode("web:z") == "")
	on.open_link("web:z", true)   # canal velho esquecido de propósito
	on._pending_out.clear()
	co.invite("web:z")
	var lobby := on._pending_out.any(func(x): return x.topic == "realtime:" + PedroOnline.LOBBY and str(x.payload.payload.get("m", {}).get("t", "")) == "coop_inv")
	_ok("convite novo vai pelo saguão e fecha o canal velho", lobby and on.link_mode("web:z") == "")

	# --- economia do Supabase: no máximo 2 pela ponte; os outros saem
	on.close_link()
	var now := Time.get_ticks_msec() / 1000.0
	for k in 4:
		var pid := "web:p%d" % k
		on.peers[pid] = {"name": "P", "dev": "p%d" % k, "rtc": false, "plat": "", "sala": 0}
		on.open_link(pid, true)
		on._links[pid].since = now - 30.0 + k   # todos na ponte há tempo
	var extra: Array = on.relay_overflow(PedroCoop.MAX_RELAY)
	_ok("ponte cheia: só os 2 primeiros ficam (saem %s)" % str(extra), extra == ["web:p2", "web:p3"])
	on.close_link()
	_ok("Supabase desligado fora da Nave (testes não conectam)", not on.is_connected_online())

	for l in out: print(l)
	print("RESULT fails=%d" % out.filter(func(l): return l.begins_with("FAIL")).size())
	quit()
