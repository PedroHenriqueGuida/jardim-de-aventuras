extends SceneTree
## Com a língua de fora o Sapo Guloso não vira de lado, mesmo com o jogador pulando de um lado para o outro.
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
	var flips := 0
	var wrong := 0
	var n := 0
	var shot := false
	for k in 700:
		await process_frame
		var boss = null
		for e in m.enemies:
			if e.type == "sapo_guloso":
				boss = e
		if boss == null:
			continue
		# jogador pulando de um lado para o outro do sapo
		d.world.ship_state.pos = boss.pos + Vector2(120.0 if (k / 3) % 2 == 0 else -120.0, 60.0)
		if GardenBugs.tongue_out(m, boss):
			n += 1
			if boss.get("lt", false) and float(boss.lf) != float(boss.face):
				flips += 1
			for l in m.lasers:
				if l.get("tongue", false) and l.dir.x * float(boss.face) < -0.01:
					wrong += 1
			if not shot and l_t(m) > 0.8:
				shot = true
				root.get_texture().get_image().save_png("/home/claude/shots/sapo_lingua.png")
		boss.lf = boss.get("face", 1.0)
		boss.lt = GardenBugs.tongue_out(m, boss)
	print("LINGUA quadros=", n, " virou_com_lingua=", flips, " lingua_pelas_costas=", wrong)
	quit()
func l_t(m) -> float:
	for l in m.lasers:
		if l.get("tongue", false):
			return l.t
	return 0.0
