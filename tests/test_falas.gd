extends SceneTree
## Balõezinhos de fala na sala + desktop escondido por padrão na missão.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var w = d.open_app("nave")
	await process_frame
	var world: PedroWorld = d.world
	var chat: PedroChat = world.chat

	# --- desktop escondido por padrão (sozinho também); dá para desligar
	PedroSettings.set_value("jogo", "esconder_desktop", null)
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	_ok("sozinho: desktop escondido por padrão", not d.icons_layer.visible)
	world.set_hide_desktop(false)
	_ok("desligando a opção o desktop volta", d.icons_layer.visible)
	world.set_hide_desktop(true)
	_ok("ligando de novo some", not d.icons_layer.visible)
	_ok("sozinho não tem botão Falar", not chat.can_talk())
	world.dock_ship()
	await process_frame
	_ok("fim da missão: desktop de volta", d.icons_layer.visible)

	# --- sala de mentira: eu anfitrião + 1 convidado
	var co: PedroCoop = world.coop
	co.role = "host"
	co.players["web:a"] = {"pos": Vector2.INF, "aim": Vector2.UP, "fire": false, "cool": 0.0, "piloto": "Ana",
		"ci": 1, "seen_bomb": 0, "seen_tap": 0, "last_recv": 1e9}
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	var c: Vector2 = world.play_area().get_center()
	world.ship_state.pos = c
	co.players["web:a"].pos = c + Vector2(200, 0)
	_ok("em sala tem o botão Falar", chat.can_talk())
	_ok("eu falo: balão na minha nave", chat.say("Vamos!") and chat.bubbles.has("") and chat.bubbles[""].txt == "Vamos!")
	_ok("e vai para os convidados na foto", co._events.any(func(e): return e[0] == "fala" and e[1] == PedroCoop.HOST_ID and e[2] == "Vamos!"))
	_ok("anti-enxurrada: falar de novo na hora não vai", not chat.say("Oi"))
	co._on_message("web:a", {"t": "coop_fala", "txt": "Socorro!\n\u0007"})
	_ok("convidado falou: balão na nave dele (texto limpo)", chat.bubbles.has("web:a") and chat.bubbles["web:a"].txt == "Socorro!")
	_ok("e é repassado para todos", co._events.any(func(e): return e[0] == "fala" and e[1] == "web:a"))
	_ok("texto comprido é cortado em %d" % PedroChat.MAX_LEN, PedroChat.clean("x".repeat(200)).length() == PedroChat.MAX_LEN)
	# segue a nave macio
	for i in 5:
		await process_frame
	co.players["web:a"].pos = c + Vector2(200, -150)
	await process_frame
	var bp: Vector2 = chat.bubbles["web:a"].pos
	_ok("balão vai atrás da nave aos poucos (macio)", bp.y < c.y and bp.y > c.y - 150.0)
	await create_timer(1.2).timeout
	_ok("e chega nela", chat.bubbles["web:a"].pos.distance_to(c + Vector2(200, -150)) < 3.0)

	# --- convidado: a própria fala vem na foto e não duplica
	co.last_snap = {"eu": "web:a", "pl": []}
	chat.bubbles.clear()
	chat.on_event("web:a", "Boa!")
	_ok("convidado não duplica a própria fala", not chat.bubbles.has("web:a"))
	chat.on_event("anf", "Valeu!")
	_ok("fala do anfitrião aparece", chat.bubbles.has("anf"))

	# --- caixinha de texto: o teclado não mexe a nave
	chat.open_box(world._overlay)
	_ok("caixinha aberta", chat.typing and chat._edit.has_focus())
	Input.action_press("ui_right")
	_ok("digitando: teclas não valem para a nave", not world._key(KEY_D))
	chat._edit.text = "Me espera!"
	chat._last_sent = -99.0
	chat._edit.text_submitted.emit(chat._edit.text)
	_ok("Enter manda e fecha", not chat.typing and chat.bubbles.has("") and chat.bubbles[""].txt == "Me espera!")

	# --- some depois de alguns segundos
	chat.bubbles[""].t = chat.bubbles[""].life
	await process_frame
	await process_frame
	_ok("balão some sozinho", not chat.bubbles.has(""))
	co.end()
	world.dock_ship()
	PedroSettings.set_value("jogo", "esconder_desktop", null)

	for l in out: print(l)
	print("RESULT fails=%d" % out.filter(func(l): return l.begins_with("FAIL")).size())
	quit()
