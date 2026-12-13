extends SceneTree
## Labirinto: o inseto não atravessa a parede de terra (só pela passagem).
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
	game.start_mission(9, 3)
	await create_timer(4.0).timeout
	var m = d.world.mission
	var a: Rect2 = d.world.play_area()
	m.hazard.walls = [{"x": a.get_center().x, "gy": a.position.y + a.size.y * 0.3, "t": 2.0, "life": 99.0}]
	var p := Vector2(a.get_center().x - 60.0, a.position.y + a.size.y * 0.8)
	var blocked: Vector2 = m.block_walls(p, p + Vector2(80, 0))
	var p2 := Vector2(a.get_center().x - 60.0, a.position.y + a.size.y * 0.3)
	var through: Vector2 = m.block_walls(p2, p2 + Vector2(80, 0))
	print("PAREDE embaixo: ", p.x + 80.0, " -> ", blocked.x, "  na passagem: ", p2.x + 80.0, " -> ", through.x)
	quit()
