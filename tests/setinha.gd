extends SceneTree
## Sobra 1 bicho longe na fase escura: depois de uns segundos, aviso e setinha.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("nave", "modo_teste", true)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(5, 3)
	await create_timer(1.5).timeout
	var w = d.world
	var m = w.mission
	m.invuln = 9999.0
	var a: Rect2 = w.play_area()
	while m.state != "wave":
		await process_frame
	while m.enemies.size() > 1:
		m.enemies.pop_back()
	for k in 480:
		await process_frame
		w.ship_state.pos = a.position + a.size * Vector2(0.25, 0.5)
		if m.enemies.size() == 1:
			m.enemies[0].pos = a.position + a.size * Vector2(0.85, 0.8)
			m.enemies[0].hp = 99.0
		if k == 400:
			root.get_texture().get_image().save_png("/tmp/cmp/setinha.png")
	print("few_t=", m._few_t, " inimigos=", m.enemies.size())
	quit()
