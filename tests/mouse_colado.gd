extends SceneTree
## PC: segurando o botão do mouse, o inseto vai quase colado no ponteiro
## (rápido para chegar e sem deslizar depois de soltar).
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
	if w.touch_mode():
		print("modo toque: teste não se aplica")
		quit()
		return
	var a: Rect2 = w.play_area()
	var p0: Vector2 = w.ship_state.pos
	var goal := a.get_center() + Vector2(220, 90)
	root.warp_mouse(goal)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = goal
	ev.global_position = goal
	Input.parse_input_event(ev)
	var t0 := Time.get_ticks_msec()
	var reached := -1.0
	for k in 120:
		await process_frame
		w._pointer_down = true
		root.warp_mouse(goal)
		if k == 0:
			print("mouse=", w.fx_layer.get_global_mouse_position(), " inseto=", w.ship_state.pos, " botão=", Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
		var dist: float = (w.fx_layer.get_global_mouse_position() - w.ship_state.pos).length()
		if dist < 12.0 and reached < 0.0:
			reached = (Time.get_ticks_msec() - t0) / 1000.0
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	Input.parse_input_event(up)
	w._pointer_down = false
	var before: Vector2 = w.ship_state.pos
	await create_timer(0.5).timeout
	print("chegou no mouse em ", snappedf(reached, 0.01), " s; deslizou depois de soltar ", int((w.ship_state.pos - before).length()), " px")
	quit()
