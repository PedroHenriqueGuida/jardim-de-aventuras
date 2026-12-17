extends SceneTree
## Ajustes do Grupo 3: formigas sem ficar uma dentro da outra (cozinha e
## marcha em pelotão), peixe só sai do lago, dica/aviso dos vaga-lumes.
func _initialize() -> void:
	_run.call_deferred()
func _min_gap(m, tp: String) -> float:
	var best := 9999.0
	for a in m.enemies:
		for b in m.enemies:
			if a != b and a.type == tp and b.type == tp:
				best = minf(best, a.pos.distance_to(b.pos) / ((a.r + b.r)))
	return best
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
	# --- cozinha: formigas do açúcar
	game.start_mission(10, 3)
	await create_timer(2.5).timeout
	var m = w.mission
	m.invuln = 9999.0
	var a: Rect2 = w.play_area()
	var worst := 9999.0
	for k in 480:
		await process_frame
		w.ship_state.pos = a.position + a.size * Vector2(0.5, 0.25)
		m.hazard.t = 99.0
		if k > 120:
			worst = minf(worst, _min_gap(m, "formiga_acucar"))
	print("cozinha: menor distância entre formigas (1 = encostadas) = ", snappedf(worst, 0.01))
	w.exit_mission()
	await create_timer(1.0).timeout
	# --- piquenique: marcha
	game.start_mission(14, 3)
	await create_timer(2.5).timeout
	m = w.mission
	m.invuln = 9999.0
	m.enemies.clear()
	GardenBugs3.march(m, a, 1.0)
	print("marcha: ", m.enemies.filter(func(e): return e.get("march", false)).size(), " formigas")
	worst = 9999.0
	for k in 150:
		await process_frame
		w.ship_state.pos = a.position + a.size * Vector2(0.5, 0.25)
		m.hazard.t = 99.0
		worst = minf(worst, _min_gap(m, "formiguinha"))
		if k == 110:
			root.get_texture().get_image().save_png("/tmp/cmp/marcha.png")
	print("marcha: menor distância = ", snappedf(worst, 0.01))
	w.exit_mission()
	await create_timer(1.0).timeout
	# --- lago à noite: peixe e vaga-lumes
	game.start_mission(11, 3)
	await create_timer(2.5).timeout
	m = w.mission
	m.invuln = 9999.0
	var bg = d.mission_bg
	var inside := 0
	var jumps := 0
	var shot_tip := false
	for k in 1500:
		await process_frame
		m.enemies.clear()
		w.ship_state.pos = a.position + a.size * Vector2(0.2 + 0.6 * (0.5 + 0.5 * sin(k * 0.01)), 0.45)
		if str(m.hazard.get("st", "")) == "aviso" and float(m.hazard.t) > 1.05:
			jumps += 1
			var start := Vector2(float(m.hazard.x), float(m.hazard.y))
			var end := start + Vector2(float(m.hazard.get("span", 200.0)), 0)
			for p in bg.pond_spots():
				if absf(start.y - p[0].y) < 5.0 and absf(start.x - p[0].x) <= p[1] and absf(end.x - p[0].x) <= p[1]:
					inside += 1
					break
		if not shot_tip and m.hazard.get("told", false):
			shot_tip = true
			for q in 20:
				await process_frame
			root.get_texture().get_image().save_png("/tmp/cmp/vagalume_dica.png")
	print("peixe: ", jumps, " pulos, ", inside, " de dentro do lago")
	# pegar um vaga-lume
	var f: Dictionary = m.hazard.ff[0]
	f.cool = 0.0
	w.ship_state.pos = f.pos
	for q in 12:
		await process_frame
		w.ship_state.pos = f.pos
	print("vaga-lume: luz maior por ", snappedf(float(m.hazard.boost), 0.1), " s; som 'luz' tocou=", PedroAudio.instance.history.any(func(h): return h.name == "luz"))
	root.get_texture().get_image().save_png("/tmp/cmp/vagalume_pegou.png")
	quit()
