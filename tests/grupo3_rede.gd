extends SceneTree
## Grupo 3 em grupo: os perigos novos (chinelo, peixe/vaga-lumes, rajada,
## fios, marcha) vão no pacote "h3" e voltam iguais no convidado.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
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
	var co = w.coop
	co.open_room("wifi", false)
	co._add_player("web:ana", "Ana")
	co.players["web:ana"].last_recv = 9e15
	for lv in [10, 11, 12, 13, 14]:
		w.start_mission(game, lv, 3)
		await create_timer(2.5).timeout
		var m = w.mission
		m.invuln = 9999.0
		var a: Rect2 = w.play_area()
		var seen := {}
		for k in 600:   # ~10 s
			await process_frame
			co.players["web:ana"].last_recv = 9e15
			co.players["web:ana"].pos = a.position + a.size * Vector2(0.4, 0.6)
			var st := str(m.hazard.get("st", ""))
			if st != "":
				seen[st] = true
			if m.hazard.has("strands") and not m.hazard.strands.is_empty():
				seen["fios"] = true
			if m.hazard.has("ff"):
				seen["vaga-lumes"] = true
			for e in m.enemies:
				if e.get("march", false):
					seen["marcha"] = true
		var snap: Dictionary = co.snapshot()
		var h3: PackedFloat32Array = snap.get("h3", PackedFloat32Array())
		var before := str([m.hazard.get("st", ""), m.hazard.get("ff", []).size(), m.hazard.get("strands", []).size()])
		GardenBugs3.unpack(m, h3, func(v): return v)
		var after := str([m.hazard.get("st", ""), m.hazard.get("ff", []).size(), m.hazard.get("strands", []).size()])
		print("fase %d (%s): visto=%s pacote=%d números, igual depois=%s" % [lv + 1, m.cur.hazard, seen.keys(), h3.size(), before == after])
		w.keep_room = true
		await w.exit_mission()
		w.keep_room = false
		await create_timer(0.5).timeout
	quit()
