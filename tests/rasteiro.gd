extends SceneTree
## Rasteiro: tiro de quem está no alto passa por cima; de quem está embaixo acerta.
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
	game.start_mission(0, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	await create_timer(4.0).timeout
	var m = d.world.mission
	var e = m.spawn_enemy("gosma", Vector2(640, 700), 0.0)
	e.low = true
	e.t = 1.0
	m._ground(e, d.world.play_area())
	var a: Rect2 = d.world.play_area()
	var alto: Vector2 = m.hit_enemy_seg(e.pos - Vector2(0, 30), e.pos + Vector2(0, 30), Vector2.DOWN, {"y0": a.position.y + 50.0})
	var mira_alto: Vector2 = m.nearest_target(Vector2(e.pos.x, a.position.y + 50.0))
	var baixo: Vector2 = m.hit_enemy_seg(e.pos - Vector2(30, 0), e.pos + Vector2(30, 0), Vector2.RIGHT, {"y0": a.end.y - 20.0})
	print("RASTEIRO alto_acertou=%s mira_alto=%s baixo_acertou=%s" % [alto != Vector2.INF, mira_alto == e.pos, baixo != Vector2.INF])
	var v = m.spawn_enemy("olhudo", Vector2(640, a.position.y + 60.0), 0.0)
	v.t = 1.0
	v.z = 0.0
	var de_baixo: Vector2 = m.hit_enemy_seg(v.pos - Vector2(0, 30), v.pos + Vector2(0, 30), Vector2.UP, {"y0": a.end.y - 20.0})
	var do_meio: Vector2 = m.hit_enemy_seg(v.pos - Vector2(0, 30), v.pos + Vector2(0, 30), Vector2.UP, {"y0": a.position.y + a.size.y * 0.5})
	print("ALTO de_baixo_acertou=%s do_meio_acertou=%s" % [de_baixo != Vector2.INF, do_meio != Vector2.INF])
	quit()
