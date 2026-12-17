extends SceneTree
## Foto de cada fase do Grupo 4 (cenário + bichos), sem morrer.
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
	var w = d.world
	var only := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else -1
	for lv in range(15, 20):
		if only >= 0 and lv != only:
			continue
		game.start_mission(lv, 3)
		await create_timer(9.0).timeout
		w.mission.invuln = 9999.0
		print("fase ", lv, " ", w.mission.cur.name, " inimigos=", w.mission.enemies.size(), " tipos=", w.mission.enemies.map(func(e): return e.type))
		root.get_texture().get_image().save_png("/tmp/cmp/g4_fase_%d.png" % lv)
		w.exit_mission()
		await create_timer(1.0).timeout
	quit()
