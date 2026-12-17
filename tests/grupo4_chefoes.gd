extends SceneTree
## Chefões do Grupo 4: cada um passa pelos estados dele, e as regras especiais
## funcionam (espelho devolve o tiro, guardas protegem o Cérebro, tromba puxa).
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
	var ok := true
	for lv in range(15, 20):
		game.start_mission(lv, 3)
		await create_timer(1.5).timeout
		var m = w.mission
		m.invuln = 99999.0
		m.enemies.clear()
		m._spawn_boss()
		var b: Dictionary = m.boss
		var seen := {}
		var key: String = {"grilo_toupeira": "gst", "besouro_joia": "jst", "alien_tanque": "", "cortador_rei": "kst", "cerebro": "sst"}[b.type]
		var extra := ""
		var lobbed := 0
		var shot_photo := false
		for k in 60 * 16:
			await process_frame
			m.invuln = 99999.0
			b.hp = maxi(int(b.hp), int(b.maxhp * 0.6))
			if key != "":
				seen[str(b.get(key, ""))] = true
			for s in m.shots:
				if s.has("g"):
					lobbed += 1
			if k == 60 * 7 and not shot_photo:
				shot_photo = true
				root.get_texture().get_image().save_png("/tmp/cmp/g4_chefe_%d.png" % lv)
			match b.type:
				"besouro_joia":
					if b.get("mirror", false) and not extra.contains("espelho"):
						var hp0: int = int(b.hp)
						var n0: int = m.shots.size()
						m.hit_enemy(b.pos, Vector2.UP)
						extra += "espelho(hp %d->%d, tiros %d->%d) " % [hp0, int(b.hp), n0, m.shots.size()]
				"cerebro":
					if b.get("armor", false) and not extra.contains("escudo"):
						var hp1: int = int(b.hp)
						m.hit_enemy(b.pos, Vector2.UP)
						extra += "escudo(hp %d->%d) " % [hp1, int(b.hp)]
					if float(m.hazard.get("suck", 0.0)) >= 1.0 and not extra.contains("puxa"):
						var pv: Vector2 = GardenBugs4.push(m, b.pos + Vector2(0, 250), w.play_area())
						extra += "puxa(%d) " % int(pv.length())
					if k == 60 * 9:   # mata os guardas: o escudo cai
						for i in range(m.enemies.size() - 1, -1, -1):
							if m.enemies[i].type == "alien_guarda":
								m._kill(i)
						await process_frame
						var hp2: int = int(b.hp)
						m.hit_enemy(b.pos, Vector2.UP)
						extra += "sem guardas(armor=%s, hp %d->%d) " % [str(b.get("armor", false)), hp2, int(b.hp)]
		if b.type == "grilo_toupeira":
			extra += "gelo=%d " % m.hazard.get("ice", []).size()
		print(b.type, " estados=", seen.keys(), " arcos=", lobbed > 0, " ", extra)
		w.exit_mission()
		await create_timer(0.8).timeout
	quit()
