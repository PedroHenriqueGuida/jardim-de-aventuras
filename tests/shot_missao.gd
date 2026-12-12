extends SceneTree
## Capturas do modo Missão (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var saved = PedroSettings.get_value("nave", "missao_liberada", 1)
	PedroSettings.set_value("nave", "missao_liberada", 5)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var e = d.open_app("editor")
	e.position = Vector2(1100, 380)
	var c = d.open_app("calc")
	c.position = Vector2(1500, 120)
	var w = d.open_app("nave")
	w.position = Vector2(60, 560)
	await process_frame
	await process_frame
	var game = w.content
	DesktopIcon.force_touch = true
	game.start_mission(0, 5)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m: PedroMission = d.world.mission
	m.invuln = 999.0
	await create_timer(2.1).timeout
	for t in ["olhudo", "disquinho", "polvo", "cristal", "mastigador", "mastigador"]:
		m.spawn_enemy(t, d.world.play_area().get_center() + Vector2(randf_range(-500, 500), randf_range(-250, 250)))
	d.world.ship_state.pos = Vector2(700, 600)
	await create_timer(2.6).timeout
	m.invuln = 0.0
	root.get_texture().get_image().save_png("/home/claude/shots/missao_ondas.png")
	var i := 0
	for lv in [0, 1, 2, 3, 4]:
		m.start(d.world, game, lv, 3)
		m.invuln = 999.0
		m._spawn_boss()
		d.world.ship_state.pos = d.world.play_area().get_center() + Vector2(-200, 250)
		await create_timer(3.4).timeout
		m.invuln = 0.0
		root.get_texture().get_image().save_png("/home/claude/shots/missao_chefe_%d.png" % lv)
	PedroSettings.set_value("nave", "missao_liberada", saved)
	DesktopIcon.force_touch = false
	quit()
