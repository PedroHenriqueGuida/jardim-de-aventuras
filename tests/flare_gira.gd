extends SceneTree
## Flare: inseto parado na esquerda, andando, e parado na direita.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("nave", "modo_teste", true)
	var lv := 0
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			lv = int(a)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(lv, 3)
	await create_timer(0.3).timeout
	var w = d.world
	w.mission.invuln = 9999.0
	var a: Rect2 = w.play_area()
	for k in 300:
		await process_frame
		w.mission.enemies.clear()
		w.ship_state.pos = a.position + a.size * Vector2(0.12, 0.55)
	root.get_texture().get_image().save_png("/tmp/cmp/fl_esq.png")
	print("esq cobre=", _cover(d))
	for k in 40:
		await process_frame
		w.mission.enemies.clear()
		w.ship_state.pos = a.position + a.size * Vector2(0.12 + 0.76 * k / 40.0, 0.55)
	root.get_texture().get_image().save_png("/tmp/cmp/fl_meio.png")
	print("meio cobre=", _cover(d))
	for k in 600:
		await process_frame
		w.mission.enemies.clear()
		w.ship_state.pos = a.position + a.size * Vector2(0.12 + 0.76 * (0.5 + 0.5 * sin(k * 0.02)), 0.55)
		if k % 40 == 0:
			printraw(_cover(d), "| ")
		if k == 200:
			root.get_texture().get_image().save_png("/tmp/cmp/fl_x1.png")
		if k == 400:
			root.get_texture().get_image().save_png("/tmp/cmp/fl_x2.png")
	root.get_texture().get_image().save_png("/tmp/cmp/fl_dir.png")
	print("dir cobre=", _cover(d))
	for y in [0.15, 0.55, 0.97]:
		for k in 150:
			await process_frame
			w.mission.enemies.clear()
			w.ship_state.pos = a.position + a.size * Vector2(0.15, y)
		print("altura ", y, " chao=", _ground(d))
		root.get_texture().get_image().save_png("/tmp/cmp/fl_y%d.png" % int(y * 100))
	quit()
func _ground(d) -> String:
	var out := ""
	for n in d.find_children("*", "", true, false):
		if "_flare_ground" in n and n.get("_flare") != null:
			out += "%.2f esconde=%.2f " % [n._flare_ground, n._ground_hide(n.size * Vector2(n.gstyle().sun[0]))]
	return out
func _cover(d) -> String:
	var out := ""
	for n in d.find_children("*", "", true, false):
		if "_flare_cover" in n and n.get("_flare") != null:
			out += "%.2f " % n._flare_cover
	return out
