extends SceneTree
## Virar o celular no meio da fase: vários tamanhos seguidos → o cenário é
## remontado uma vez só, depois que o tamanho para de mudar.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(720, 1280)   # em pé
	PedroSettings.set_value("nave", "modo_teste", true)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(0, 3)
	await create_timer(2.5).timeout
	var bg = d.mission_bg
	var builds := [0]
	var orig_size: Vector2 = bg._built_size
	# conta quantas vezes monta
	var t0 := Time.get_ticks_msec()
	for sz in [Vector2i(900, 1100), Vector2i(1100, 900), Vector2i(1280, 720), Vector2i(1560, 720)]:   # girando
		root.size = sz
		await process_frame
		await process_frame
		if bg._built_size != orig_size:
			builds[0] += 1
			orig_size = bg._built_size
	await create_timer(1.0).timeout
	if bg._built_size != orig_size:
		builds[0] += 1
	print("montou o cenário ", builds[0], " vez(es) ao virar; tamanho final ", bg.size, " montado ", bg._built_size, " aviso=", d.world._res_msg != null)
	root.get_texture().get_image().save_png("/tmp/cmp/virado.png")
	quit()
