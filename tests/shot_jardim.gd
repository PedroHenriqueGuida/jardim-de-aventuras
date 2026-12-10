extends SceneTree
## Capturas do Jardim de Aventuras: tela de escolha e fase 1 (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _shot(name: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("/home/claude/shots/%s.png" % name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var w = d.windows_layer.get_children()[0] if d.get("windows_layer") else null
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.title.start_pressed.emit()
	await create_timer(0.8).timeout
	await _shot("escolha_1")
	game.picker.select(0)
	await create_timer(0.9).timeout
	await _shot("escolha_2")
	game.picker.select(2)
	await create_timer(1.3).timeout
	await _shot("escolha_3")
	game.picker.select(3)
	await create_timer(1.1).timeout
	await _shot("escolha_4")
	game.picker.select(1)
	game.picker._confirm()
	var m: PedroMission = d.world.mission
	await create_timer(0.5).timeout
	m = d.world.mission
	m.start(d.world, game, 0, 3)
	m.invuln = 0.0
	d.world.ship_state.pos = d.world.play_area().get_center()
	await create_timer(1.0).timeout
	d.world.ship_state.aim = Vector2(1, -0.2).normalized()
	await _shot("fase1_jogador")
	var img: Image = root.get_texture().get_image()
	var cpos: Vector2 = d.world.ship_state.pos - d.world.fx_layer.get_global_rect().position
	img.get_region(Rect2i(Vector2i(cpos) - Vector2i(90, 70), Vector2i(180, 140))).save_png("/home/claude/shots/jogador_perto.png")
	m.invuln = 999.0
	for fi in [4, 7, 10]:
		d.mission_bg.bump_flower(fi, Vector2(1, -0.3))
	await create_timer(0.15).timeout
	await _shot("flores_tiro")
	await create_timer(0.95).timeout
	for t in ["gosma", "gosma", "olhudo", "olhudo", "mastigador", "mastigador"]:
		m.spawn_enemy(t, d.world.play_area().get_center() + Vector2(randf_range(-500, 500), randf_range(-250, 150)))
	d.world.ship_state.pos = Vector2(640, 560)
	await create_timer(2.6).timeout
	m.invuln = 0.0
	await _shot("fase1_ondas")
	for k in 3:
		if m.enemies.size() > 0:
			m._kill(0)
	for fi in [3, 6]:
		d.mission_bg.bump_flower(fi, Vector2(1, -0.3))
	await create_timer(0.18).timeout
	await _shot("particulas_" + GardenFX.setting())
	d.world.ship_state.pos = d.world.play_area().position + Vector2(640, 60)   # nave lá no alto
	await create_timer(2.0).timeout
	await _shot("fase1_alto")
	d.world.ship_state.pos = d.world.play_area().end - Vector2(640, 40)   # nave lá embaixo
	await create_timer(2.0).timeout
	await _shot("fase1_baixo")
	# bichos de chão subindo (de costas) e descendo (de frente)
	d.world.ship_state.pos = d.world.play_area().position + Vector2(640, 200)
	await create_timer(1.0).timeout
	for e in m.enemies.duplicate():
		m.enemies.erase(e)
	var a: Rect2 = d.world.play_area()
	var cx := a.get_center().x
	for i in 4:
		var t := "gosma" if i < 2 else "mastigador"
		var e1 := m.spawn_enemy(t, Vector2(cx - 360 + i * 240, a.position.y + a.size.y * 0.78))
		e1.t = 1.0
		e1.vel = Vector2(0, -60.0 if i % 2 == 0 else 60.0)
	await create_timer(0.6).timeout
	await _shot("chao_vistas")
	m.invuln = 999.0
	m._spawn_boss()
	await create_timer(3.4).timeout
	await _shot("fase1_chefao")
	m.boss.zt = 0.0   # a rainha vai para longe agora
	await create_timer(0.45).timeout
	await _shot("rainha_indo")
	await create_timer(1.75).timeout
	await _shot("rainha_longe")
	await create_timer(0.95).timeout
	await _shot("rainha_vindo")
	await create_timer(0.7).timeout
	await _shot("rainha_perto")
	quit()
