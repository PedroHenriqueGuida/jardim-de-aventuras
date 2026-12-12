extends SceneTree
## Sapo Guloso parado com a língua de fora; mosquitos arrancam rápido.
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
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m = d.world.mission
	await create_timer(1.0).timeout
	m.invuln = 9999.0
	m.enemies.clear()
	m._spawn_boss()
	var moved_out := 0.0
	var tongue_frames := 0
	var last := {}
	var maxsp := 0.0
	var mq_seen := 0
	for k in 900:
		await process_frame
		var boss = null
		for e in m.enemies:
			if e.type == "sapo_guloso":
				boss = e
			if e.type == "mosquito":
				mq_seen += 1
				if last.has(e.seed):
					maxsp = maxf(maxsp, (e.pos - last[e.seed]).length())
				last[e.seed] = e.pos
		if boss != null:
			if GardenBugs.tongue_out(m, boss):
				tongue_frames += 1
				if last.has("boss"):
					moved_out += (boss.pos - last["boss"]).length()
			last["boss"] = boss.pos
	print("LINGUA quadros=", tongue_frames, " andou_com_lingua=", moved_out, " mosquito_quadros=", mq_seen, " maior_passo_mosquito=", maxsp)
	quit()
