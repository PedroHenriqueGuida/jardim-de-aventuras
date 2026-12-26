extends SceneTree
## Jogo lento: pergunta uma vez se pode diminuir a resolução (pausa enquanto isso).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1560, 720)
	PedroSettings.set_value("nave", "modo_teste", true)
	PedroSettings.set_value("jogo", "resolucao_menor", "")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	var w = d.world
	w.weak_gpu = true
	game.start_mission(2, 3)
	await create_timer(3.0).timeout
	w.mission.invuln = 9999.0
	w.set_perf_mode("auto")
	w.weak_gpu = true
	for i in 200:
		w._frame_ms = 45.0
		w._update_res(0.016)
		if w._res_ask != null and w._res_ask.visible:
			break
	await create_timer(0.5).timeout
	print("perguntou=", w._res_ask != null and w._res_ask.visible, " parado=", w.menu_open, " degrau=", w._res_step)
	root.get_texture().get_image().save_png("/tmp/pergunta_res.png")
	w._res_reply("sim")
	await create_timer(0.3).timeout
	print("sim: degrau=", w._res_step, " resposta=", w.res_answer(), " parado=", w.menu_open)
	w.set_res_answer("nao")
	print("nao: degrau=", w._res_step)
	PedroSettings.set_value("jogo", "resolucao_menor", "")
	w.exit_mission()
	await create_timer(0.5).timeout
	quit()
