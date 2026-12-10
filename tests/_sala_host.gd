extends SceneTree
## Teste com vários processos: este é o ANFITRIÃO (tools/testar_sala.sh).
## Chama os convidados 1..N-1 e aceita sozinho quem PEDE para entrar no meio
## (o último convidado). Variáveis: SALA_N (naves no total), DUPLA (wifi|internet),
## RODADA, PONTE_TESTE.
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
	var net: PedroNet = d.net
	net.my_id = "anfitriao1"
	net.my_name = "Anfitriao"
	PedroPlacar.set_pilot_name("Anfitriao")
	var w = d.open_app("nave")
	await process_frame
	var world: PedroWorld = d.world
	var co: PedroCoop = world.coop
	var n := int(OS.get_environment("SALA_N")) if OS.get_environment("SALA_N") != "" else 4
	var inet := OS.get_environment("DUPLA") == "internet"
	var run := OS.get_environment("RODADA")
	var ids: Array = []
	for i in range(1, n):
		ids.append(("web:teste-conv%d-%s" % [i, run]) if inet else "convidado%d" % i)
	var invited: Array = ids.slice(0, ids.size() - 1) if n > 2 else ids   # o último pede para entrar no meio
	co.join_requested.connect(func(id, who): co.admit(id, who))   # aceita sozinho
	var grupo := OS.get_environment("SALA_GRUPO")
	var grupo_antes: bool = grupo != "" and PedroPackages.db().apps.has(grupo)   # devolve como achou
	if grupo != "":
		await PedroGroups.ensure(grupo, d)
		PedroCoop.set_chosen_group(grupo)
	var t := 0.0
	if inet:
		world.online.my_id = "teste-anf-" + run
		world.online.server_override = OS.get_environment("PONTE_TESTE")
		world.online.start()
	while t < 25.0:
		if not inet:
			net.connect_ip("127.0.0.1")
		if invited.all(func(id): return co.available().any(func(p): return p.id == id)):
			break
		await create_timer(0.5).timeout
		t += 0.5
	_ok("achou os %d convidados para chamar" % invited.size(), invited.all(func(id): return co.available().any(func(p): return p.id == id)))
	for id in invited:
		co.invite(id)
	t = 0.0
	while co.players.size() < invited.size() and t < 15.0:
		await create_timer(0.2).timeout
		t += 0.2
	_ok("convites aceitos: %d na sala" % co.player_count(), co.is_host() and co.players.size() >= invited.size())
	await create_timer(0.5).timeout
	_ok("missão começou", world.mission != null and not world.mission.replica)
	if grupo != "":
		_ok("sala no grupo escolhido (%s)" % str(world.mission.cur.get("id", "")), PedroGroups.of_level(world.mission.cur) == grupo)
	world.mission.invuln = 9999.0
	# o último entra no meio (pede; o anfitrião aceita sozinho)
	t = 0.0
	while co.players.size() < ids.size() and t < 20.0:
		await create_timer(0.2).timeout
		t += 0.2
	_ok("quem pediu entrou no meio da missão: %d/%d" % [co.player_count(), PedroCoop.MAX_PLAYERS], co.player_count() == n)
	await create_timer(1.0).timeout
	world.chat.say("Vamos!")   # balão: os convidados conferem se viram
	var heard := {}
	for k in 45:
		for id in ids:
			if world.chat.bubbles.has(id):
				heard[id] = true
		await create_timer(0.2).timeout
	_ok("ouviu a fala de cada convidado (%d de %d)" % [heard.size(), ids.size()], heard.size() == ids.size())
	if inet:
		var modes := ids.map(func(id): return world.online.link_mode(id))
		print("ligações: ", modes)
		_ok("todos ligados direto (WebRTC)", modes.all(func(m): return m == "direto"))
	var all_pos: bool = ids.all(func(id): return co.players.has(id) and co.players[id].pos != Vector2.INF)
	_ok("naves de todos chegando", all_pos)
	# quem atirou no último segundo (os tiros saem rápido do campo)
	var seen := {}
	for k in 60:
		for p in world._projectiles:
			seen[str(p.get("owner", ""))] = true
		await process_frame
	var shooting := ids.filter(func(id): return seen.has(id)).size()
	_ok("convidados atirando (%d de %d)" % [shooting, ids.size()], shooting == ids.size())
	var bombed: Array = ids.filter(func(id): return float(world.mission.kits.get(id, {}).get("_last_bomb", -99.0)) > 0.0)
	_ok("cada um soltou a SUA bomba (%d de %d) e as minhas ficaram" % [bombed.size(), ids.size()], bombed.size() == ids.size() and world.mission.bombs == PedroMission.START_BOMBS)
	_ok("inimigos na missão (%d)" % world.mission.enemies.size(), world.mission.enemies.size() > 0)
	await create_timer(1.0).timeout
	world.dock_ship()   # anfitrião sai: a sala acaba para todos
	await create_timer(1.5).timeout
	_ok("anfitrião fechou a sala", not co.active())
	if grupo != "" and not grupo_antes:
		PedroPackages.uninstall(grupo)
	for l in out: print(l)
	print("RESULT fails=%d" % out.filter(func(l): return l.begins_with("FAIL")).size())
	quit()
