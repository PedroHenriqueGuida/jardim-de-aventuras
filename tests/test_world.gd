extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	d.open_app("nave")
	d.open_app("editor")
	await process_frame
	await process_frame
	var ed_win = d._open["editor"]
	ed_win.position = Vector2(740, 220)
	d._open["nave"].position = Vector2(150, 70)
	await process_frame
	var game = d._open["nave"].content
	var te: TextEdit = ed_win.content.editor
	var before := te.text
	# aim at first line of text in the editor
	var target: Vector2 = te.get_global_rect().position + Vector2(40, 12)
	var src: Vector2 = game.get_global_transform() * game.ship
	game.aim = (target - src).normalized()
	game.fire()
	await create_timer(1.0).timeout
	var after := te.text
	print("TEXT_CHANGED=", before != after)
	print("LINE0_AFTER=", te.get_line(0))
	te.undo()
	print("UNDO_RESTORED=", te.text == before)
	# hit a button
	var btn = ed_win.content.get_child(0).get_child(1)
	var bt: Vector2 = btn.get_global_rect().get_center()
	game.aim = (bt - src).normalized()
	game.fire()
	var seen_ai := false
	for i in 40:
		await create_timer(0.03).timeout
		for b in ed_win.content.get_child(0).get_children():
			if b.text == "AI!": seen_ai = true
	print("BUTTON_REACTED=", seen_ai, " projectiles_left=", d.world.projectile_count())
	# icon hit
	var icon = d.get_icons()[1]
	game.aim = (icon.get_global_rect().get_center() - src).normalized()
	game.fire()
	var spun := false
	for i in 40:
		await create_timer(0.03).timeout
		if icon.rotation != 0.0: spun = true
	print("ICON_REACTED=", spun)
	# toque: pressiona dentro da nave e arrasta até o editor
	var start: Vector2 = game.get_global_rect().get_center()
	var press := InputEventMouseButton.new(); press.button_index = MOUSE_BUTTON_LEFT; press.pressed = true; press.position = start; press.global_position = start
	Input.parse_input_event(press)
	await create_timer(0.05).timeout
	var dest: Vector2 = te.get_global_rect().position + Vector2(60, 70)
	var mv := InputEventMouseMotion.new(); mv.position = dest; mv.global_position = dest; mv.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(mv)
	var t0 := te.text
	await create_timer(0.8).timeout
	print("TOUCH_HOLDING=", game._holding, " TOUCH_BURNED=", te.text != t0)
	var rel := InputEventMouseButton.new(); rel.button_index = MOUSE_BUTTON_LEFT; rel.pressed = false; rel.position = dest
	Input.parse_input_event(rel)
	await create_timer(0.1).timeout
	print("TOUCH_RELEASED=", not game._holding)
	quit()
