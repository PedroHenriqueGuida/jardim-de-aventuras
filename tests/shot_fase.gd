extends SceneTree
## Captura uma fase: tela das ondas e do chefão.  -- fase=N (índice)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var lv := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fase="):
			lv = int(a.substr(5))
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(lv, 3)
	var m = d.world.mission
	await create_timer(9.0).timeout
	m.invuln = 999.0
	root.get_texture().get_image().save_png("/home/claude/shots/fase%d_a.png" % lv)
	await create_timer(4.0).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/fase%d_b.png" % lv)
	m.enemies.clear()
	m._spawn_boss()
	await create_timer(5.0).timeout
	m.invuln = 999.0
	root.get_texture().get_image().save_png("/home/claude/shots/fase%d_chefe.png" % lv)
	quit()
