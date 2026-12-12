extends SceneTree
## Foto do anfitrião aplicada num convidado simulado: o jardim chega inteiro?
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
	for lv in [1, 2, 3, 4]:
		w.start_mission(game, lv, 3)
		await create_timer(0.3).timeout
		var m = w.mission
		m.invuln = 9999.0
		await create_timer(8.0).timeout
		if lv == 2:
			m.enemies.clear()
			m._spawn_boss()
			await create_timer(1.0).timeout
			m.boss.cool = 0.0
			await create_timer(0.5).timeout
		if lv == 3:
			GardenBugs.add_web(m, w.play_area().get_center())
		if lv == 4:
			m.hazard.st = "rajada"
			m.hazard.t = 1.2
			m.hazard.dir = 1.0
		w.coop.players["web:teste"] = {"pos": w.play_area().get_center(), "aim": Vector2.UP, "fire": false, "cool": 0.0, "piloto": "Ana", "ci": 1,
			"seen_bomb": 0, "seen_tap": 0, "last_recv": 9e9, "ins": "abelha"}
		w.coop.host_area = w.play_area()
		var sn: Dictionary = w.coop.snapshot()
		w.coop.players.clear()
		var g := PedroMission.new()
		g.world = w
		g.cur = m.cur
		g.replica = true
		g.apply_snapshot(sn, w.coop)
		var ok_pop := 0
		var ok_under := 0
		var ok_face := 0
		for i in m.enemies.size():
			var a: Dictionary = m.enemies[i]
			var b: Dictionary = g.enemies[i]
			if a.has("pop") == b.has("pop") and bool(a.get("hide", false)) == bool(b.get("hide", false)):
				ok_pop += 1
			if bool(a.get("under", false)) == bool(b.get("under", false)) and bool(a.get("low", false)) == bool(b.get("low", false)) and bool(a.get("roll", false)) == bool(b.get("roll", false)):
				ok_under += 1
			if float(a.get("face", 1.0)) == float(b.get("face", 1.0)):
				ok_face += 1
		var tongues := g.lasers.filter(func(l): return l.get("tongue", false)).size()
		print("FASE ", lv, " bichos=", m.enemies.size(), " minhoca_ok=", ok_pop, " marcas_ok=", ok_under, " lado_ok=", ok_face,
			" linguas host=", m.lasers.filter(func(l): return l.get("tongue", false)).size(), " convidado=", tongues,
			" teias host=", m.hazard.get("webs", []).size(), " convidado=", g.hazard.get("webs", []).size(),
			" vento convidado=", g.wind_push(), " insetos=", sn.pl.map(func(p): return p[16]))
		g.free() if g is Object and not g is RefCounted else null
	quit()
