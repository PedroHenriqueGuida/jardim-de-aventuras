extends SceneTree
## Etapa 7: áudio — canais por app, sons sintetizados, sons dos eventos do World, mixer.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _heard(a: PedroAudio, name: String, bus: String, from: int) -> bool:
	for i in range(from, a.history.size()):
		if str(a.history[i].name).begins_with(name) and a.history[i].bus == bus:   # "explosao" pode ser qualquer uma das 3
			return true
	return false

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	var a: PedroAudio = d.audio

	# canais
	var ok_buses := AudioServer.get_bus_index("Sistema") != -1
	for app in AppRegistry.all():
		ok_buses = ok_buses and AudioServer.get_bus_index(PedroAudio.app_bus(app.app_info().id)) != -1
	_ok("um canal por app + Sistema", ok_buses)

	# sons sintetizados não estão vazios nem mudos
	var all_ok := true
	for n in ["tiro", "explosao", "pedra", "bip", "clique", "impacto", "voar"]:
		var w: AudioStreamWAV = a.sounds.get(n)
		var peak := 0
		if w:
			for i in range(0, w.data.size(), 2):
				peak = maxi(peak, absi(w.data.decode_s16(i)))
		all_ok = all_ok and w != null and w.data.size() > 200 and peak > 3000
	_ok("7 sons sintetizados com áudio de verdade", all_ok)

	# volume e mudo
	a.set_volume("App:nave", 50)
	var db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("App:nave"))
	_ok("volume 50%% vira dB (%.1f)" % db, db < -5.0 and db > -15.0)
	a.set_volume("App:nave", 0)
	_ok("volume 0 = silêncio", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("App:nave")) <= -79.0)
	a.set_volume("App:nave", 80)
	a.set_muted("App:calc", true)
	_ok("mudo", AudioServer.is_bus_mute(AudioServer.get_bus_index("App:calc")))
	_ok("volume salvo", PedroSettings.get_value("audio", "App:nave", 0.0) == 80.0 and PedroSettings.get_value("audio", "mudo:App:calc", false) == true)
	a.set_muted("App:calc", false)

	# eventos do World tocam no canal certo
	d.open_app("nave")
	d.open_app("editor")
	await process_frame
	var nv = d._open["nave"]; var ed = d._open["editor"]
	nv.position = Vector2(150, 70); ed.position = Vector2(740, 220)
	await process_frame
	var game = nv.content
	var te = ed.content.editor
	var h0 := a.history.size()
	game.aim = ((te.get_global_rect().position + Vector2(40, 12)) - game.get_global_transform() * game.ship).normalized()
	game.fire()
	_ok("tiro toca no canal da Nave", _heard(a, "tiro", "App:nave", h0))
	await create_timer(0.9).timeout
	_ok("explosão toca no canal do app atingido (Editor)", _heard(a, "explosao", "App:editor", h0))
	h0 = a.history.size()
	d.world.spawn_asteroid(Vector2(560, 250), 20.0, Vector2.ZERO)
	d.world._break_rock(0, Vector2.RIGHT)
	_ok("asteroide quebrando toca 'pedra' no Sistema", _heard(a, "pedra", "Sistema", h0))
	h0 = a.history.size()
	d.world.launch_ship(game)
	_ok("decolar toca 'voar'", _heard(a, "voar", "App:nave", h0))
	d.world.dock_ship()
	h0 = a.history.size()
	d.world.spawn_glyphs(Vector2(300, 300), "101", Color.GREEN, 22, "App:calc")
	await create_timer(0.3).timeout
	var bips := 0
	for i in range(h0, a.history.size()):
		if a.history[i].name == "bip": bips += 1
	_ok("bits caindo tocam uma melodia (3 notas, %d)" % bips, bips == 3)

	# mixer
	var vw = d.open_app("volume")
	await process_frame
	var mixer = vw.content
	_ok("mixer tem uma linha por canal", mixer.rows.size() == a.bus_names().size())
	_ok("nomes amigáveis", VolumeApp.bus_title("Master") == "Geral" and VolumeApp.bus_title("App:calc") == "Calculadora")
	mixer.rows["App:editor"].slider.value = 30
	_ok("arrastar a barra muda o volume do canal", a.get_volume("App:editor") == 30.0)
	mixer.rows["Sistema"].mute.button_pressed = true
	_ok("botão mudo do mixer", a.is_muted("Sistema") and mixer.rows["Sistema"].mute.text == "mudo")
	mixer.rows["Sistema"].mute.button_pressed = false
	h0 = a.history.size()
	mixer.rows["App:editor"].slider.on_world_hit(mixer.rows["App:editor"].slider.get_global_rect().get_center(), Vector2.RIGHT)
	_ok("tiro na barra 'canta' o volume no canal dela", _heard(a, "bip", "App:editor", h0))

	# volume salvo vale para a próxima vez
	d.queue_free()
	await process_frame
	var d2 = load("res://main.tscn").instantiate()
	d2.restore_session = false
	d2.show_boot = false
	root.add_child(d2)
	await process_frame
	_ok("volume sobrevive a reiniciar", absf(d2.audio.get_volume("App:editor") - 30.0) < 0.01)
	d2.audio.set_volume("App:editor", 80)
	print("RESULT fails=", fails)
	quit()
