extends SceneTree
## Jogo em grupo: os perigos do Grupo 4 (gelo, balanço, cápsulas, ordens,
## tromba) passam do anfitrião para o convidado iguais.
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
	for lv in [15, 17, 19]:
		game.start_mission(lv, 3)
		await create_timer(9.0).timeout
		var m = w.mission
		var hz: Dictionary = m.hazard
		hz.st = "balanco"
		hz.order = "cerco"
		hz.suck = 1.0
		var h4 := GardenBugs4.pack(m)
		var before := [hz.get("ice", []).size(), hz.get("pods", []).size(), str(hz.order), float(hz.suck)]
		hz.ice = []
		hz.pods = []
		hz.order = ""
		hz.suck = 0.0
		GardenBugs4.unpack(m, h4, func(v): return v)
		var after := [hz.get("ice", []).size(), hz.get("pods", []).size(), str(hz.order), float(hz.suck)]
		print(m.cur.name, " antes=", before, " depois=", after, " ", "IGUAL" if str(before) == str(after) else "DIFERENTE")
		w.exit_mission()
		await create_timer(0.8).timeout
	quit()
