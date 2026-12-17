extends SceneTree
## Resolução menor: o zoom da fase diminui na mesma medida que os bichos
## crescem (tudo fica do tamanho de 100%, campo um pouco maior) e volta no fim.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1560, 720)
	PedroSettings.set_value("nave", "modo_teste", true)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	var w = d.world
	game.start_mission(14, 3)
	await create_timer(3.0).timeout
	w.mission.invuln = 9999.0
	w.set_perf_mode("eco")
	for st in [0, 4, 6, 0]:
		var k: float = w.RES_STEPS[st]
		w._res_step = st
		w._res_slow = -99.0
		w._res_now = k
		w._set_res(k)
		await create_timer(1.5).timeout
		var img := root.get_texture().get_image()
		print("res=", k, " modo=", root.content_scale_mode, " desenho=", img.get_size(), " area=", w.play_area().size.round(), " zoom=", snappedf(d.ui_scale, 0.01), " inimigos=", w.mission.enemies.size())
		img.save_png("/tmp/cmp/app_%s.png" % str(k))
	w.set_perf_mode("auto")
	w.exit_mission()
	await create_timer(0.5).timeout
	print("fim: modo=", root.content_scale_mode, " zoom=", d.ui_scale)
	quit()
