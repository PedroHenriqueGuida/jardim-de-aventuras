extends SceneTree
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
	game.start_mission(1, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	await create_timer(4.0).timeout
	var w = d.world
	root.get_texture().get_image().save_png("/home/claude/shots/pausa_botao.png")
	w._pause_btn.pressed.emit()
	var t0: float = w.mission.time
	await create_timer(1.0).timeout
	print("PAUSADO=", w.is_paused(), " tempo_andou=", w.mission.time - t0)
	root.get_texture().get_image().save_png("/home/claude/shots/pausa_menu.png")
	w._pause_ajustes.pressed.emit()
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/pausa_ajustes.png")
	quit()
