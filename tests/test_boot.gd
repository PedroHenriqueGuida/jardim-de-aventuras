extends SceneTree
## Tela de abertura: no ritmo da música, some sozinha, pode pular, pode desligar.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("ui", "abertura", true)
	PedroSettings.set_value("som", "atraso", 0.0)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	root.add_child(d)
	await process_frame
	var b: BootScreen = d.boot_screen
	_ok("abertura aparece ao ligar, por cima de tudo", b != null and b.get_index() == d.get_child_count() - 1)
	_ok("tempos vêm do tema sonoro (entrada %.2fs, batida %.3fs)" % [b.entry, b.beat], absf(b.entry - 1.61) < 0.01 and absf(b.beat - 0.401) < 0.01)
	await create_timer(1.0).timeout
	var music: float = PedroAudio.instance.event_position("ligar")
	var lat := AudioServer.get_output_latency()
	_ok("relógio da abertura = posição da música menos o atraso do aparelho (%.2f vs %.2f - %.3f)" % [b.elapsed(), music, lat], music >= 0.0 and absf(b.elapsed() - (music - lat)) < 0.1)
	var ended := [false]
	b.finished.connect(func(): ended[0] = true)
	await create_timer(7.0).timeout
	_ok("some sozinha no fim do trecho", ended[0] and not is_instance_valid(d.boot_screen))
	d.queue_free()
	await process_frame

	var d2 = load("res://main.tscn").instantiate()
	d2.restore_session = false
	root.add_child(d2)
	await process_frame
	var b2: BootScreen = d2.boot_screen
	var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true; ev.position = Vector2(640, 360)
	b2._gui_input(ev)
	await create_timer(0.35).timeout
	_ok("toque logo no começo não pula (é o mesmo toque que ligou)", is_instance_valid(b2) and not b2._closing)
	await create_timer(0.3).timeout
	b2._gui_input(ev)
	await create_timer(0.5).timeout
	_ok("um toque pula a abertura", not is_instance_valid(b2))
	_ok("a música continua depois de pular", PedroAudio.instance.event_position("ligar") > 0.0)
	d2._on_menu(d2.Menu.BOOT)
	_ok("menu desliga a abertura", PedroSettings.get_value("ui", "abertura", true) == false and d2._quick.get_item_text(d2._quick.get_item_index(d2.Menu.BOOT)).ends_with("não"))
	d2.queue_free()
	await process_frame
	var d3 = load("res://main.tscn").instantiate()
	d3.restore_session = false
	root.add_child(d3)
	await process_frame
	_ok("desligada, não aparece", d3.boot_screen == null)

	# ajuste "Atraso do som"
	d3._on_menu(d3.Menu.SOUND_DELAY)
	_ok("menu: atraso 0 -> 0,1 s", is_equal_approx(BootScreen.manual_delay(), 0.1) and d3._quick.get_item_text(d3._quick.get_item_index(d3.Menu.SOUND_DELAY)).ends_with("0,1 s"))
	PedroSettings.set_value("som", "atraso", 2.0)
	d3._on_menu(d3.Menu.SOUND_DELAY)
	_ok("depois de 2 s volta a 0", BootScreen.manual_delay() == 0.0)
	PedroSettings.set_value("som", "atraso", 1.0)
	d3._on_menu(d3.Menu.BOOT_NOW)
	await process_frame
	var b3: BootScreen = d3.boot_screen
	_ok("Ver abertura agora mostra a abertura e toca a música", is_instance_valid(b3) and PedroAudio.instance.event_position("ligar") >= 0.0)
	await create_timer(1.5).timeout
	var m3: float = PedroAudio.instance.event_position("ligar")
	_ok("com atraso de 1 s a animação vem 1 s depois da música (%.2f vs %.2f)" % [b3.elapsed(), m3], absf(b3.elapsed() - (m3 - AudioServer.get_output_latency() - 1.0)) < 0.1)
	b3.skip()
	await create_timer(0.5).timeout
	PedroSettings.set_value("som", "atraso", 0.0)

	# a música demora a começar: a animação espera
	if PedroAudio.instance._event_player.has("ligar"):
		PedroAudio.instance._event_player["ligar"].stop()
	var b4 := BootScreen.new()
	d3.add_child(b4)
	await create_timer(1.0).timeout
	_ok("sem a música ainda, a animação espera (não sai na frente)", b4.elapsed() <= 0.0)
	PedroAudio.play_event("ligar")
	await create_timer(0.6).timeout
	_ok("quando a música começa, a animação vai junto (%.2f)" % b4.elapsed(), b4.elapsed() > 0.3 and b4.elapsed() < 0.8)
	b4.skip()
	await create_timer(0.5).timeout
	PedroSettings.set_value("ui", "abertura", true)
	print("RESULT fails=", fails)
	quit()
