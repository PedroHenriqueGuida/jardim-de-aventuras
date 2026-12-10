extends SceneTree
## Teste com DOIS processos (como dois aparelhos). Este é o A: liga o B à direita e atira.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	d.net.connect_ip("127.0.0.1")
	var b_id := ""
	for i in 50:
		await create_timer(0.1).timeout
		for id in d.net.peers:
			if d.net.peers[id].name == "PedroOS-B": b_id = id
		if b_id != "": break
	print("A achou B: ", b_id != "")
	d.net.request_link(b_id, "right")
	for i in 50:
		await create_timer(0.1).timeout
		if d.net.peer_for_side("right") == b_id: break
	print("A ligado: ", d.net.peer_for_side("right") == b_id)
	for k in 3:
		d.world.spawn_projectile(null, Vector2(1270, 200 + k * 100), Vector2(900, 0))
		await create_timer(0.2).timeout
	await create_timer(1.0).timeout
	quit()
