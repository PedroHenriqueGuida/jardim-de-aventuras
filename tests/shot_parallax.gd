extends SceneTree
## Capturas dos fundos em parallax da Missão (não é teste).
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
	var w = d.open_app("nave")
	w.position = Vector2(60, 600)
	await process_frame
	var game = w.content
	for lv in 5:
		game.start_mission(lv, 3)
		await create_timer(0.2).timeout   # covered: começa depois da tela de espera
		var m: PedroMission = d.world.mission
		m.invuln = 999.0
		await create_timer(3.4).timeout
		root.get_texture().get_image().save_png("/home/claude/shots/parallax_%d.png" % lv)
		d.world.dock_ship()
		await create_timer(1.0).timeout
	PedroSettings.set_value("nave", "missao_liberada", saved)
	quit()
