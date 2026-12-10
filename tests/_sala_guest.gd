extends SceneTree
## Teste com vários processos: um CONVIDADO. SALA_I = qual (1..N-1);
## SALA_ENTRA=1: em vez de esperar convite, pede para entrar na sala aberta.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1000, 600)   # tela diferente do anfitrião
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var i := OS.get_environment("SALA_I")
	var inet := OS.get_environment("DUPLA") == "internet"
	var run := OS.get_environment("RODADA")
	var n := int(OS.get_environment("SALA_N")) if OS.get_environment("SALA_N") != "" else 4
	var net: PedroNet = d.net
	net.my_id = "convidado" + i
	net.my_name = "Convidado" + i
	PedroPlacar.set_pilot_name("Conv" + i)
	var world: PedroWorld = d.world
	var co: PedroCoop = world.coop
	var host := "web:teste-anf-" + run if inet else "anfitriao1"
	var grupo := OS.get_environment("SALA_GRUPO")
	var grupo_antes: bool = grupo != "" and PedroPackages.db().apps.has(grupo)   # devolve como achou
	if grupo != "":
		AppRegistry.unregister(grupo)   # este convidado não tem o grupo (só nesta sessão)
		d.refresh_apps()
	var got := []
	co.invited.connect(func(id, who): got.append([id, who]))
	if inet:
		world.online.my_id = "teste-conv%s-%s" % [i, run]
		world.online.server_override = OS.get_environment("PONTE_TESTE")
		world.online.start()
	d.open_app("nave")
	await process_frame
	var t := 0.0
	if OS.get_environment("SALA_ENTRA") == "1":
		# espera a sala aparecer aberta na lista e pede para entrar
		while t < 40.0:
			if not inet:
				net.connect_ip("127.0.0.1")
			if co.available().any(func(p): return p.id == host and int(p.sala) > 0):
				break
			await create_timer(0.5).timeout
			t += 0.5
		_ok("vê a sala aberta do anfitrião", co.available().any(func(p): return p.id == host and int(p.sala) > 0))
		co.ask_join(host)
	else:
		while got.is_empty() and t < 30.0:
			if not inet:
				net.connect_ip("127.0.0.1")
			await create_timer(0.5).timeout
			t += 0.5
		_ok("recebeu o convite", not got.is_empty())
		if got.is_empty():
			for l in out: print(l)
			quit()
			return
		co.accept(got[0][0])
	t = 0.0
	while not co.is_guest() and t < 15.0:
		await create_timer(0.2).timeout
		t += 0.2
	await create_timer(1.5).timeout
	_ok("entrou como convidado em réplica", co.is_guest() and world.mission != null and world.mission.replica)
	world._pointer_down = true      # atirando
	world._pointer_down_touch = true
	t = 0.0
	# (quem acabou de entrar aparece quando mandar a primeira posição)
	while (int(co.last_snap.get("n", 0)) < n or (co.last_snap.get("pl", []) as Array).size() < n - 1) and t < 15.0:
		await create_timer(0.3).timeout
		t += 0.3
	_ok("recebendo as fotos (sala com %d)" % int(co.last_snap.get("n", 0)), int(co.last_snap.get("n", 0)) == n)
	if grupo != "":
		_ok("baixou o grupo que faltava e está na mesma fase (%s)" % str(world.mission.cur.get("id", "")),
			PedroGroups.installed(grupo) and str(world.mission.cur.get("id", "")) == str(co.last_snap.get("lid", "-")))
	_ok("vê as outras %d naves" % (n - 1), (co.last_snap.get("pl", []) as Array).size() == n - 1)
	var li := int(co.last_snap.get("me", {}).get("li", -1))   # (pode já ter levado um golpe)
	_ok("tem as SUAS vidas (%d)" % li, li >= 1 and li <= PedroMission.MAX_LIVES and world.mission.lives == li)
	t = 0.0
	while not world.chat.bubbles.has(PedroCoop.HOST_ID) and t < 12.0:
		await create_timer(0.1).timeout
		t += 0.1
	_ok("viu o balão do anfitrião ('%s')" % str(world.chat.bubbles.get(PedroCoop.HOST_ID, {}).get("txt", "")), world.chat.bubbles.has(PedroCoop.HOST_ID))
	_ok("fala de volta", world.chat.say("Oi do " + i))
	world.mission.state = "wave" if world.mission.state == "intro" else world.mission.state
	world.mission.use_bomb()
	await create_timer(2.0).timeout
	_ok("vê os inimigos (%d aqui)" % world.mission.enemies.size(), world.mission.enemies.size() > 0)
	_ok("placar mostra os meus pontos e os da equipe", world.mission.group_mode())
	t = 0.0
	while co.active() and t < 25.0:
		await create_timer(0.2).timeout
		t += 0.2
	await create_timer(0.3).timeout
	_ok("anfitrião fechou: convidado sai também", not co.active() and world.mission == null)
	if grupo != "" and not grupo_antes:
		PedroPackages.uninstall(grupo)
	for l in out: print(l)
	print("RESULT fails=%d" % out.filter(func(l): return l.begins_with("FAIL")).size())
	quit()
