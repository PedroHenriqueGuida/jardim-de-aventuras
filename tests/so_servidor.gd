extends SceneTree
## "Só servidor": sala criada por um aparelho que não joga. Um convidado
## simulado (Ana) joga; o servidor mostra o painel e não desenha a fase.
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
	co.open_room("wifi", true)
	co._add_player("web:teste", "Ana")
	co.players["web:teste"].last_recv = 9e15
	co.players["web:teste"].ins = "abelha"
	print("sala: jogadores=", co.lobby_players().size(), " contagem=", co.player_count())
	game.lobby.open()
	await create_timer(0.8).timeout
	root.get_texture().get_image().save_png("/tmp/cmp/srv_sala.png")
	game.lobby.visible = false
	w.start_mission(game, 0, 3)
	await create_timer(2.5).timeout
	var m = w.mission
	var a: Rect2 = w.play_area()
	for k in 240:
		await process_frame
		co.players["web:teste"].pos = a.position + a.size * Vector2(0.3 + 0.4 * sin(k * 0.02), 0.6)
		co.players["web:teste"].last_recv = 9e15
	var e0 = m.enemies[0] if not m.enemies.is_empty() else null
	print("espectador=", m.spectator, " vidas_host=", m.lives, " fantasma=", m.is_ghost(), " vivos=", m.alive_count(),
		" alvo=", m._near_ship(e0.pos, w.ship_state.pos) if e0 else Vector2.ZERO, " ana=", co.players["web:teste"].pos)
	var sn: Dictionary = co.snapshot()
	print("foto: naves=", sn.pl.size(), " n=", sn.n, " painel=", game.server_panel.visible, " fase_visivel=", w.fx_layer.visible, " max_fps=", Engine.max_fps)
	co.send_notice("Bora, Ana!")
	game.server_panel.add_line("(teste) recado enviado")
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png("/tmp/cmp/srv_painel.png")
	game.server_panel.set_watching(true)
	for k in 90:
		await process_frame
		co.players["web:teste"].pos = a.position + a.size * Vector2(0.6, 0.5)
		co.players["web:teste"].last_recv = 9e15
	print("assistindo: fase_visivel=", w.fx_layer.visible, " camera=", w.ship_state.pos, " max_fps=", Engine.max_fps)
	root.get_texture().get_image().save_png("/tmp/cmp/srv_assiste.png")
	# Ana perde todas as vidas: fim de jogo
	m.kits["web:teste"].lives = 1
	m.kits["web:teste"].invuln = 0.0
	m.as_player("web:teste", m.damage_player.bind(co.players["web:teste"].pos))
	await create_timer(0.3).timeout
	print("Ana sem vidas: estado=", m.state)
	quit()
