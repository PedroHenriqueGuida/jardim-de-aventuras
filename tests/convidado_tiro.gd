extends SceneTree
## Convidado atirando: o tiro sai na hora do inseto dele, na mira de agora,
## e o aviso de conexão ruim aparece se o anfitrião some (sem sair da sala).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	var w = d.world
	var co = w.coop
	# 1) uma foto de verdade, feita como anfitrião
	co.open_room("wifi", true)
	co._add_player("web:eu", "Eu")
	co.players["web:eu"].last_recv = 9e15
	w.start_mission(game, 0, 3)
	await create_timer(2.5).timeout
	co.players["web:eu"].pos = w.play_area().get_center()
	await process_frame
	var snap: Dictionary = co.for_player(co.snapshot(), "web:eu")
	w.exit_mission()
	await create_timer(0.5).timeout
	# 2) agora sou o convidado recebendo essa foto
	co.role = "guest"
	co.peer = "web:srv"
	co.partner_name = "Servidor"
	co.lobby = {"srv": true}
	co._last_recv = co._now()
	co.last_snap = snap
	await w.start_coop_guest(game)
	await create_timer(2.0).timeout
	for k in 40:
		co._last_recv = co._now()
		co.last_snap = snap.duplicate()
		PedroInput.fire = true
		w.ship_state.aim = Vector2.RIGHT.rotated(k * 0.05)
		await process_frame
	var local: Array = w._projectiles.filter(func(p): return p.get("local", false))
	var last = local[-1] if not local.is_empty() else null
	print("convidado: tiros locais=", local.size(), " último sai na mira de agora=", last != null and (last.vel as Vector2).normalized().dot(w.ship_state.aim) > 0.99)
	PedroInput.fire = false
	# 3) o anfitrião some 4 s
	co._last_recv = co._now()
	await create_timer(4.0).timeout
	print("sem notícias 4 s: ainda na partida=", co.is_guest(), " aviso='", w._res_msg.text if w._res_msg and w._res_msg.visible else "", "'")
	root.get_texture().get_image().save_png("/tmp/cmp/conv.png")
	quit()
