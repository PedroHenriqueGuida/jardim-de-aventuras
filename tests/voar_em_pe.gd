extends SceneTree
## Em pé, pelo caminho de verdade: toca em COMEÇAR, depois em VOAR (dedo),
## e confere que nenhuma janela fica aparecendo durante a fase.
func _initialize() -> void:
	_run.call_deferred()
func _tap(p_vp: Vector2) -> void:
	var p: Vector2 = root.get_final_transform() * p_vp
	for on in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0; e.position = p; e.pressed = on
		Input.parse_input_event(e)
		await process_frame
		await process_frame
func _run() -> void:
	root.size = Vector2i(720, 1230)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(2.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	await _tap(game.title.start_button.get_global_rect().get_center())
	await create_timer(0.8).timeout
	print("picker=", game.picker.visible)
	var voar: Button = null
	for b in game.picker.find_children("*", "Button", true, false):
		if "VOAR" in b.text:
			voar = b
	await _tap(voar.get_global_rect().get_center())
	await create_timer(6.0).timeout
	var vis := 0
	for w in d.get_windows_topmost_first():
		if w.visible:
			vis += 1
	print("FASE missao=%s janelas_visiveis=%d" % [d.world.mission != null, vis])
	# sai e entra de novo
	d.world.dock_ship()
	await create_timer(2.0).timeout
	await _tap(game.title.start_button.get_global_rect().get_center())
	await create_timer(0.8).timeout
	await _tap(voar.get_global_rect().get_center())
	await create_timer(6.0).timeout
	vis = 0
	for w in d.get_windows_topmost_first():
		if w.visible:
			vis += 1
	print("FASE2 missao=%s janelas_visiveis=%d" % [d.world.mission != null, vis])
	root.get_texture().get_image().save_png("/home/claude/shots/voar_em_pe.png")
	quit()
