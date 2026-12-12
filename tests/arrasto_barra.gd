extends SceneTree
## Em pé: arrastar o dedo na parte preta de baixo mexe o inseto.
func _initialize() -> void:
	_run.call_deferred()
func _touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = p; e.pressed = on
	Input.parse_input_event(e)
func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i; e.position = p; e.relative = rel
	Input.parse_input_event(e)
func _run() -> void:
	root.size = Vector2i(720, 1500)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.5).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(0, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	await create_timer(5.0).timeout
	d.world.mission.invuln = 99.0
	print("em_pe=", d._portrait_fit, " visivel=", root.get_visible_rect())
	var p0: Vector2 = d.world.ship_state.pos
	var y := 1400.0
	_touch(0, Vector2(360, y), true)
	for k in 20:
		await process_frame
		_drag(0, Vector2(360 + k * 15, y - k * 4), Vector2(15, -4))
	await create_timer(0.3).timeout
	_touch(0, Vector2(660, y - 80), false)
	var p1: Vector2 = d.world.ship_state.pos
	print("ARRASTO antes=%s depois=%s mexeu=%s" % [p0, p1, p0.distance_to(p1) > 30.0])
	quit()
