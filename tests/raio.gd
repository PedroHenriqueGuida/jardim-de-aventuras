extends SceneTree
## Dia de Chuva: o aviso do raio e o raio caindo (com o clarão).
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
	game.start_mission(6, 3)
	await create_timer(0.3).timeout
	var w = d.world
	var m = w.mission
	await create_timer(7.0).timeout
	var a: Rect2 = w.play_area()
	w.ship_state.pos = a.position + a.size * Vector2(0.4, 0.55)
	m.hazard.t = 0.0
	await create_timer(0.6).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/raio_aviso.png")
	var lives0: int = m.lives
	await create_timer(0.55).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/raio_cai.png")
	await create_timer(0.4).timeout
	print("RAIO vidas ", lives0, " -> ", m.lives)
	quit()
