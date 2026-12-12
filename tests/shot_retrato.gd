extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(720, 1560)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(0, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	await create_timer(0.6).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/retrato_carr.png")
	await create_timer(3.0).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/retrato.png")
	quit()
