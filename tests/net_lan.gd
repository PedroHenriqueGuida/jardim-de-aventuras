extends SceneTree
## Teste de rede "dois aparelhos de verdade": cada processo roda em uma rede
## isolada (IP próprio) e com dados próprios. NÃO usa conectar por IP:
## os dois precisam se achar sozinhos pelo broadcast.
##   -- A   pede para o B ficar à direita, manda 3 tiros e espera 2 asteroides de volta
##   -- B   aceita, conta o que chega e devolve 2 asteroides

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var who: String = OS.get_cmdline_user_args()[0]
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.net.my_name = "Aparelho-" + who
	for icon in d.get_icons(): icon.interaction = PedroWorld.Interaction.NONE   # tela livre para os tiros
	var got := {"bullet": 0, "rock": 0}
	d.net.object_received.connect(func(k, e, f, v, x): got[k] += 1)
	print("%s: ip=%s porta=%d" % [who, PedroNet.local_ips(), d.net.port])

	var other := ""
	for i in 100:   # até 10 s procurando pelo broadcast
		await create_timer(0.1).timeout
		for id in d.net.peers:
			if d.net.peers[id].name.begins_with("Aparelho-"): other = id
		if other != "": break
	print("%s: achou o outro sozinho = %s (%s)" % [who, other != "", d.net.peers[other].ip if other != "" else "-"])
	if other == "":
		quit(); return

	if who == "A":
		d.net.request_link(other, "right")
		for i in 50:
			await create_timer(0.1).timeout
			if d.net.peer_for_side("right") == other: break
		print("A: ligado ao B pela direita = %s" % (d.net.peer_for_side("right") == other))
		for k in 3:
			d.world.spawn_projectile(null, Vector2(1275, 200 + k * 120), Vector2(900, 0))
			await create_timer(0.15).timeout
		for i in 60:
			await create_timer(0.1).timeout
			if got.rock >= 2: break
		print("A: asteroides que voltaram do B = %d" % got.rock)
	else:
		for i in 80:
			await create_timer(0.1).timeout
			if not d.net.pending.is_empty():
				d.net.accept_link(d.net.pending.keys()[0])
				print("B: pedido aceito (A fica à %s)" % PedroNet.SIDE_NAMES[d.net.peers[other].side])
				break
		for i in 60:
			await create_timer(0.1).timeout
			if got.bullet >= 3: break
		print("B: tiros que chegaram do A = %d" % got.bullet)
		for k in 2:
			d.world.spawn_asteroid(Vector2(5, 300 + k * 100), 16.0, Vector2(-500, 0))
			await create_timer(0.2).timeout
		await create_timer(1.0).timeout
	await create_timer(0.5).timeout
	quit()
