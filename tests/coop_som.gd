extends SceneTree
## Jogo em grupo: o tiro do convidado toca no anfitrião e vai para os outros
## convidados (não volta para ele mesmo); os sons da fase vão no pacote.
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
	var w = d.world
	var co = w.coop
	co.open_room("wifi", false)
	for id in ["web:ana", "web:bia"]:
		co._add_player(id, id.substr(4))
		co.players[id].last_recv = 9e15
	w.start_mission(game, 0, 3)
	await create_timer(2.5).timeout
	var a: Rect2 = w.play_area()
	var heard := 0
	var evs: Array = []
	for k in 60:
		await process_frame
		for id in co.players:
			co.players[id].last_recv = 9e15
			co.players[id].pos = a.position + a.size * Vector2(0.4, 0.6)
		co.players["web:ana"].fire = true
		evs.append_array(co._events)
	for h in PedroAudio.instance.history:
		if str(h.name).begins_with("tiro"):
			heard += 1
	var base := {"ev": evs.duplicate(), "pl": []}
	var to_ana: Dictionary = co.for_player(base, "web:ana")
	var to_bia: Dictionary = co.for_player(base, "web:bia")
	var cnt := func(arr): return (arr as Array).filter(func(e): return str(e[0]) == "s" and str(e[1]).begins_with("tiro")).size()
	print("tiros tocados no anfitrião=", heard, " | eventos de tiro: total=", cnt.call(evs), " para Ana=", cnt.call(to_ana.ev), " para Bia=", cnt.call(to_bia.ev))
	print("outros sons no pacote: ", evs.filter(func(e): return str(e[0]) == "s" and not str(e[1]).begins_with("tiro")).map(func(e): return e[1]))
	quit()
