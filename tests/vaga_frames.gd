extends SceneTree
## Grava quadros seguidos do vaga-lume voando parado para ver se pisca.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	InsectArt.set_current(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "vagalume")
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
	await create_timer(5.0).timeout
	var w = d.world
	for i in 24:
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var p: Vector2 = w.ship_state.pos
		var gp: Vector2 = w.fx_layer.get_global_transform_with_canvas() * p
		img.get_region(Rect2i(int(gp.x) - 90, int(gp.y) - 90, 180, 180)).save_png("/tmp/vf/f%02d.png" % i)
		print("F", i, " t=", Time.get_ticks_msec(), " pos=", p, " aim=", w.ship_state.aim)
	quit()
