extends SceneTree
## Celular lento: a tela trava 6 s carregando. O colega não pode ser
## derrubado por isso; o aviso "ocupado" dá até 45 s de folga.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var co = d.world.coop
	co.open_room("wifi", false)
	co._add_player("web:t", "Ana")
	co.players["web:t"].last_recv = co._now()
	await process_frame
	OS.delay_msec(6000)   # este aparelho travou 6 s
	for k in 30:
		await process_frame
	print("depois de travar 6 s: Ana na sala=", co.players.has("web:t"))
	co._on_message("web:t", {"t": "coop_busy", "on": true})   # Ana avisa: vou carregar
	await create_timer(12.0).timeout
	print("Ana ocupada, 12 s sem notícias: na sala=", co.players.has("web:t"))
	co._on_message("web:t", {"t": "coop_busy", "on": false})   # acabou de carregar e sumiu de vez
	await create_timer(9.5).timeout
	print("Ana sumiu de verdade (9,5 s): na sala=", co.players.has("web:t"))
	quit()
