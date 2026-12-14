extends SceneTree
## Sapo Guloso com o jogador parado à esquerda e depois à direita: deve olhar para o jogador.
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
	game.start_mission(2, 3)
	await create_timer(1.2).timeout
	var m = d.world.mission
	m.invuln = 9999.0
	m.enemies.clear()
	m._spawn_boss()
	for side in [-1.0, 1.0]:
		var boss = null
		for k in 200:
			await process_frame
			for e in m.enemies:
				if e.type == "sapo_guloso":
					boss = e
			if boss == null:
				continue
			boss.hp = 999.0
			boss.cool = 9.0
			boss.pos = Vector2(640, 300)
			boss.goal = boss.pos
			boss.wgoal = boss.pos
			d.world.ship_state.pos = Vector2(640 + side * 330.0, 420)
		print("lado ", side, " face ", boss.face)
		root.get_texture().get_image().get_region(Rect2i(220, 150, 840, 350)).save_png("/tmp/cmp/sapo_%d.png" % int(side))
	quit()
