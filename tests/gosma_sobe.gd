extends SceneTree
## Passando no mel: sobem gotinhas da cor do mel e toca a lama escorrendo;
## parado, não. Foto da nave no mel.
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
	game.start_mission(7, 3)
	await create_timer(2.0).timeout
	var m = w.mission
	m.invuln = 9999.0
	var a: Rect2 = w.play_area()
	var c := a.position + a.size * Vector2(0.5, 0.75)
	GardenBugs.add_slime(m, c, "mel")
	m.hazard.slime[-1].t = 1.0
	var sounds := [0]
	var old_play = null
	for k in 40:   # parado em cima
		await process_frame
		m.enemies.clear()
		w.ship_state.pos = m.hazard.slime[-1].pos
	c = m.hazard.slime[-1].pos
	print("parado: gotinhas=", w._goo.size(), " voando=", w.is_ship_flying(), " cor=", m.goo_color(c), " pausa=", w.is_paused(), " slime=", m.hazard.slime[-1].pos, " c=", c, " mf=", m.move_factor(c))
	for k in 40:   # andando de um lado para o outro dentro da poça
		await process_frame
		m.enemies.clear()
		w.ship_state.pos = Vector2(m.hazard.slime[-1].pos) + Vector2(sin(k * 0.3) * 40.0, 0)
	print("andando: gotinhas=", w._goo.size(), " cor=", w._goo[0].col if w._goo.size() > 0 else "-", " som em ", snappedf(w._goo_sound, 0.01))
	root.get_texture().get_image().save_png("/tmp/cmp/gosma.png")
	w.exit_mission()
	await create_timer(1.0).timeout
	print("fora da fase: gotinhas=", w._goo.size())
	quit()
