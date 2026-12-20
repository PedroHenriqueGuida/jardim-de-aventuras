extends SceneTree
## PC: sem segurar o botão, o inseto segue o mouse (depois que ele se mexe) e
## atira sozinho; desligando a opção, só segue segurando o botão.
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
	game.start_mission(0, 3)
	await create_timer(3.0).timeout
	w.mission.invuln = 9999.0
	for follow in [true, false]:
		PedroSettings.set_value("jogo", "mouse_segue", follow)
		var a: Rect2 = w.play_area()
		var goal := a.get_center() + (Vector2(220, 90) if follow else Vector2(-220, -60))
		var p0: Vector2 = w.ship_state.pos
		root.warp_mouse(goal)
		var mv := InputEventMouseMotion.new()
		mv.position = goal
		mv.relative = Vector2(30, 0)
		Input.parse_input_event(mv)
		await create_timer(1.0).timeout
		print("segue=", follow, ": andou ", int((w.ship_state.pos - p0).length()), " px; longe do mouse ", int((goal - w.ship_state.pos).length()), " px")
	PedroSettings.set_value("jogo", "mouse_segue", true)
	quit()
