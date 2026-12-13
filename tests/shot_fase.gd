extends SceneTree
## Captura uma fase: tela das ondas e do chefão.  -- fase=N (índice)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var lv := 1
	var low := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fase="):
			lv = int(a.substr(5))
		if a == "baixo":
			low = true
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("nave", "modo_teste", true)   # todas as fases abertas
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(lv, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m = d.world.mission
	if low:   # segura o inseto lá embaixo
		var hold := func():
			var a: Rect2 = d.world.play_area()
			d.world.ship_state.pos = Vector2(a.get_center().x, a.end.y - 40.0)
		for k in 540:
			await process_frame
			hold.call()
			var has_under: bool = m.enemies.any(func(e): return e.get("under", false) and e.t > 1.0)
			if k % 20 == 10 and has_under:
				root.get_texture().get_image().save_png("/home/claude/shots/fase%d_terra.png" % lv)
				for e in m.enemies:
					if e.type == "minhoca_terra":
						print("TERRA pos=%s base=%.0f fim=%.0f t=%.1f r=%.1f low=%s under=%s origin=%s sprite=%s" % [e.pos, d.mission_bg.front_base_y(), d.world.play_area().end.y, e.t, e.r, e.get("low"), e.get("under"), d.world.fx_layer.get_global_rect().position, d.world.sprites.has("minhoca_terra", e.r0)])
	await create_timer(9.0 if not low else 0.5).timeout
	m.invuln = 999.0
	root.get_texture().get_image().save_png("/home/claude/shots/fase%d_a.png" % lv)
	for e in m.enemies:
		if e.type == "minhoca_terra":
			print("TERRA pos=%s base=%.0f fim=%.0f" % [e.pos, d.mission_bg.front_base_y(), d.world.play_area().end.y])
	await create_timer(4.0).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/fase%d_b.png" % lv)
	m.enemies.clear()
	m._spawn_boss()
	await create_timer(5.0).timeout
	m.invuln = 999.0
	root.get_texture().get_image().save_png("/home/claude/shots/fase%d_chefe.png" % lv)
	quit()
