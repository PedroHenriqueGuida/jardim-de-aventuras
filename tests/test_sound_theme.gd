extends SceneTree
## Etapa 7.2: tema sonoro com a música do Pedro (trechos por evento).

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _events(a: PedroAudio, from: int) -> Array:
	var out := []
	for i in range(from, a.history.size()):
		if a.history[i].name.begins_with("evento:"): out.append(a.history[i].name.substr(7))
	return out

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var a: PedroAudio = d.audio
	_ok("tema carregado: música + 10 eventos", a.theme_stream != null and a.theme_events.size() == 10)
	_ok("música tem a duração certa (%.1fs)" % a.theme_stream.get_length(), absf(a.theme_stream.get_length() - 144.6) < 1.0)
	_ok("ligar o PedroOS toca a abertura", _events(a, 0).has("ligar"))
	var tp: AudioStreamPlayer = a._theme_players[0]
	_ok("abertura no canal Sistema, a partir de 0s", tp.playing and tp.bus == "Sistema" and tp.get_playback_position() < 1.0)

	var h := a.history.size()
	var w = d.open_app("calc")
	_ok("abrir janela toca 'abrir_janela'", _events(a, h) == ["abrir_janela"])
	var p: AudioStreamPlayer = a._theme_players[(a._theme_next + 2) % 3]
	_ok("trecho cortado do evento, tocando do começo (%.2fs)" % p.get_playback_position(), p.playing and p.stream == a.theme_events["abrir_janela"].get("clip") and p.get_playback_position() < 0.3)
	_ok("todos os eventos têm trecho cortado (sem procurar no MP3)", a.theme_events.values().all(func(c): return c.has("clip")))
	await create_timer(0.9).timeout
	_ok("e para sozinho no fim do trecho", not p.playing)

	h = a.history.size()
	w.content.press_key("1"); w.content.press_key("/"); w.content.press_key("0"); w.content.press_key("=")
	_ok("conta impossível toca 'erro'", _events(a, h) == ["erro"])
	h = a.history.size()
	w.closed.emit()
	await process_frame
	_ok("fechar janela toca 'fechar_janela'", _events(a, h) == ["fechar_janela"])

	h = a.history.size()
	d.open_app("nave"); d.open_app("editor")
	d._quiet = false
	var h2 := a.history.size()
	d.close_all()
	_ok("fechar todas toca o som uma vez só", _events(a, h2) == ["fechar_janela"])

	# restaurar sessão não faz barulho de abrir janela
	d.open_app("calc"); d.save_session(); d.close_all()
	await process_frame
	h = a.history.size()
	d.load_session()
	_ok("restaurar sessão é silencioso", not _events(a, h).has("abrir_janela") and d._open.has("calc"))
	d.close_all()

	# evento sem trecho usa o som de reserva; tema ausente também
	a.theme_events.erase("aviso")
	h = a.history.size()
	PedroAudio.play_event("aviso")
	_ok("sem trecho: usa o bip sintetizado", a.history[a.history.size() - 1].name == "bip")
	_ok("tema inválido não quebra", not a.load_sound_theme("res://nao_existe.json") and a.theme_stream == null)
	_ok("sem tema, eventos usam reserva", PedroAudio.play_event("erro") > 0.0)
	a.load_sound_theme()
	_ok("menu tem Desligar", d._menu.get_item_index(d.Menu.SHUTDOWN) >= 0)
	d.save_session()
	print("RESULT fails=", fails)
	quit()
