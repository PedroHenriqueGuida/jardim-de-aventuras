extends SceneTree
## Etapa 7.1: player de áudio (MP3/OGG/WAV), importação, Arquivos -> Música, sessão.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroFS.ensure()
	PedroFS.remove("/Música")
	PedroSettings.set_value("musica", "demo_escrita", false)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)

	_ok("mp3/ogg/wav abrem na Música; txt no Editor",
		AppRegistry.app_for_extension("MP3").app_info().id == "musica" and AppRegistry.app_for_extension("ogg").app_info().id == "musica"
		and AppRegistry.app_for_extension("wav").app_info().id == "musica" and AppRegistry.app_for_extension("txt").app_info().id == "editor")
	var mw = d.open_app("musica")
	await process_frame
	var m: MusicApp = mw.content
	_ok("primeira vez: Tema do PedroOS gravado em /Música", PedroFS.exists("/Música/" + MusicApp.DEMO_NAME) and m.playlist.size() == 1)
	_ok("tema carregado (%.1fs)" % m.player.stream.get_length(), m.player.stream != null and m.player.stream.get_length() > 5.0)
	_ok("toca no canal da Música, com espectro", m.player.bus == "App:musica" and AudioServer.get_bus_effect_count(AudioServer.get_bus_index("App:musica")) == 1)

	# importar os 3 formatos (como se viessem do aparelho)
	var src := []
	for f in ["teste_la.mp3", "teste_mi.ogg", "teste_si.wav", "nao_e_audio.txt"]:
		src.append(ProjectSettings.globalize_path("res://tests/media/" + f))
	var n: int = m.import_files(PackedStringArray(src))
	_ok("importa 3 músicas e ignora o que não é áudio (%d)" % n, n == 3 and m.playlist.size() == 4)
	var lens := {}
	for p in m.playlist:
		var s := MusicApp.load_stream(p)
		lens[p.get_extension()] = s.get_length() if s else -1.0
	_ok("MP3 abre (%.2fs)" % lens.get("mp3", -1), absf(lens.get("mp3", -1) - 3.0) < 0.2)
	_ok("OGG abre (%.2fs)" % lens.get("ogg", -1), absf(lens.get("ogg", -1) - 2.0) < 0.2)
	_ok("WAV abre", lens.get("wav", -1) > 0.5)

	# tocar / pausar / avançar
	m.play_index(0)
	await process_frame
	_ok("tocar", m.player.playing and m._play_btn.text == "Pausar")
	m._on_seek(1.5)
	m.pause()
	_ok("pausar guarda a posição", not m.player.playing and absf(m._paused_at - 1.5) < 0.3 and m._play_btn.text == "Tocar")
	var first := m.current_path
	m.next_track()
	_ok("próxima", m.current_path != first and m.player.playing)
	m.prev_track()
	_ok("anterior", m.current_path == first)
	m.pause()

	# Arquivos -> Música
	var fw = d.open_app("arquivos")
	var files = fw.content
	files.go_to("/Música")
	var idx := -1
	for i in files.list.item_count:
		var e = files.list.get_item_metadata(i)
		if e and e.name.ends_with(".ogg"): idx = i
	files._open_index(idx)
	await process_frame
	_ok("tocar um .ogg no Arquivos abre e toca na Música", m.current_path.ends_with(".ogg") and m.player.playing)

	# tiro no visualizador: scratch
	m.viz.on_world_hit(m.viz.get_global_rect().get_center(), Vector2.RIGHT)
	_ok("tiro no visualizador desafina a música", m.player.pitch_scale < 0.6)
	await create_timer(0.7).timeout
	_ok("e ela volta ao normal", absf(m.player.pitch_scale - 1.0) < 0.01)

	# mixer conhece o canal
	var vw = d.open_app("volume")
	await process_frame
	_ok("Volume tem a linha da Música", vw.content.rows.has("App:musica"))

	# sessão
	m._on_seek(0.8)
	m.pause()
	var st: Dictionary = m.pedro_save_state()
	var m2 := MusicApp.new()
	d.add_child(m2)
	await process_frame
	m2.pedro_load_state(st)
	_ok("sessão lembra música e posição", m2.current_path == m.current_path and absf(m2._paused_at - 0.8) < 0.3 and not m2.player.playing)
	m2.queue_free()
	d.close_all()
	print("RESULT fails=", fails)
	quit()
