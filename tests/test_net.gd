extends SceneTree
## Etapa 8: rede — descoberta, ligação com aceite, tiros/asteroides atravessando,
## segurança (sem ligação nada passa; mensagens inválidas ignoradas; limite por segundo).
## Usa UDP de verdade em 127.0.0.1: o desktop + um "outro PedroOS" de mentira.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _wait(s := 0.3) -> void:
	await create_timer(s).timeout

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	var net: PedroNet = d.net
	_ok("rede do desktop abriu porta UDP (%d)" % net.port, net.is_running() and net.port >= PedroNet.BASE_PORT)

	# o "outro PedroOS"
	var other := PedroNet.new()
	root.add_child(other)
	other.my_id = "outro0001"
	other.my_name = "PedroOS-do-amigo"
	_ok("outro PedroOS abriu porta", other.start(47900))
	var got := []
	other.object_received.connect(func(k, e, f, v, x): got.append([k, e, f, v, x]))

	# descoberta por IP (broadcast pode não existir aqui)
	other.connect_ip("127.0.0.1")
	await _wait()
	_ok("desktop encontrou o outro", net.peers.has("outro0001") and net.peers["outro0001"].name == "PedroOS-do-amigo")
	_ok("e o outro encontrou o desktop (resposta)", other.peers.has(net.my_id))

	# sem ligação: nada atravessa
	d.world.spawn_projectile(null, Vector2(1270, 300), Vector2(900, 0))
	await _wait()
	_ok("sem ligação o tiro não vai", got.is_empty())
	other._send(net.my_id, {"t": "obj", "kind": "bullet", "f": 0.5, "vx": -900, "vy": 0})
	await _wait(0.1)
	_ok("sem ligação o desktop ignora objetos", d.world.projectile_count() == 0)

	# pedido de ligação: o amigo quer ficar à DIREITA do desktop
	# (do ponto de vista do amigo, o desktop fica à esquerda dele)
	other.request_link(net.my_id, "left")
	await _wait()
	_ok("pedido chegou: amigo à direita", net.pending.get("outro0001", "") == "right")
	_ok("pedido abre o app Rede", d._open.has("rede"))
	var app = d._open["rede"].content
	app.refresh()
	_ok("app mostra Aceitar/Recusar", app._request_box.visible and app._request_label.text.contains("direita"))
	app._answer(true)
	await _wait()
	_ok("ligado dos dois lados", net.peer_for_side("right") == "outro0001" and other.peer_for_side("left") == net.my_id)

	# tiro do desktop sai pela direita e chega na esquerda do amigo
	d.world.spawn_projectile(null, Vector2(1270, 360), Vector2(900, -30))
	await _wait()
	_ok("tiro atravessou: %s" % str(got.slice(0, 1)), got.size() == 1 and got[0][0] == "bullet" and got[0][1] == "left" and absf(got[0][2] - 0.5) < 0.05)
	_ok("e sumiu deste desktop", d.world.projectile_count() == 0)

	# tiro do amigo chega pela borda direita do desktop
	other.send_object("left", "bullet", 0.25, Vector2(-900, 0))
	await _wait(0.15)
	var arrived := false
	for p in d.world._projectiles:
		if p.remote and p.pos.x > 1100 and absf(p.pos.y - 180) < 40: arrived = true
	_ok("tiro do amigo apareceu na borda direita (rosa)", arrived)

	# asteroide caindo de lado
	got.clear()
	d.world.spawn_asteroid(Vector2(1250, 200), 18.0, Vector2(400, 0))
	await _wait(0.4)
	_ok("asteroide atravessou com o tamanho", got.size() >= 1 and got[0][0] == "rock" and absf(got[0][4].r - 18.0) < 0.5)

	# segurança: mensagens estranhas
	var n0: int = d.world.projectile_count() + d.world.rock_count()
	for bad in ['nao é json', '{"t":"obj"}', '{"t":"obj","id":"outro0001","kind":"bomba","f":0.5,"vx":1,"vy":1}',
			'{"t":"obj","id":"outro0001","kind":"bullet","f":"x","vx":1,"vy":1}', '{"t":"obj","id":"estranho","kind":"bullet","f":0.5,"vx":1,"vy":1}']:
		other._udp.set_dest_address("127.0.0.1", net.port)
		other._udp.put_packet(bad.to_utf8_buffer())
	await _wait(0.1)
	_ok("mensagens inválidas ou de estranhos são ignoradas", d.world.projectile_count() + d.world.rock_count() == n0)
	other._send(net.my_id, {"t": "obj", "kind": "bullet", "f": 9.0, "vx": 99999, "vy": 0})
	await _wait(0.05)
	var clamped := true
	for p in d.world._projectiles:
		if p.remote and p.vel.length() > PedroNet.MAX_SPEED + 1: clamped = false
	_ok("valores absurdos são limitados", clamped)
	await _wait(1.1)
	var before: int = d.world.projectile_count()
	for i in 100:
		other.send_object("left", "bullet", 0.5, Vector2(-10, 0))
	await _wait(0.1)
	var added: int = d.world.projectile_count() - before
	_ok("limite por segundo (%d de 100 passaram)" % added, added <= PedroNet.MAX_OBJ_PER_SEC)

	# soltar
	other.unlink(net.my_id)
	await _wait()
	_ok("soltar desfaz a ligação nos dois", net.peer_for_side("right") == "" and other.peer_for_side("left") == "")
	other.queue_free()
	d.close_all()
	print("RESULT fails=", fails)
	quit()
