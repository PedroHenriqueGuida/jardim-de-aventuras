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
	await create_timer(3.0).timeout
	var w = d.world
	var a: Rect2 = w.play_area()
	w.ship_state.pos = Vector2(a.get_center().x, a.end.y + 500)
	for i in 60:
		await process_frame
	var m = w.mission
	print("area=", a, " ship=", w.ship_state.pos, " front_base=", m._bg().front_base_y(), " low_reach=", m.low_reach_y())
	for e in m.enemies:
		print(e.type, " y=", e.pos.y, " acerta_do_rodape=", m.can_hit(e, w.ship_state.pos.y), " acerta_de_cima=", m.can_hit(e, a.end.y - 120.0))
	print("alvo=", m.nearest_target(w.ship_state.pos), " foot_y=", m.foot_y())
	root.get_texture().get_image().save_png("/home/claude/shots/rodape.png")
	quit()
