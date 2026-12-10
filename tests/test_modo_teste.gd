extends SceneTree
## Modo de teste secreto: 7 toques no título + código abre todas as fases.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	var saved = PedroSettings.get_value("nave", "missao_liberada", 1)
	PedroSettings.set_value("nave", "modo_teste", false)
	PedroSettings.set_value("nave", "missao_liberada", 2)
	_ok("normal: só as fases vencidas", PedroMission.unlocked() == 2)
	_ok("código errado não liga", not PedroMission.toggle_test_mode("1234") and not PedroMission.test_mode())
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var w = d.open_app("nave")
	await process_frame
	var title: ShipTitle = w.content.find_children("*", "ShipTitle", true, false)[0] if not w.content.find_children("*", "ShipTitle", true, false).is_empty() else null
	_ok("tela inicial achada", title != null)
	if title:
		for i in 6:
			var ev := InputEventMouseButton.new()
			ev.pressed = true
			ev.button_index = MOUSE_BUTTON_LEFT
			title._on_title_input(ev)
		_ok("6 toques: nada", title.find_children("*", "ConfirmationDialog", true, false).is_empty())
		var ev7 := InputEventScreenTouch.new()
		ev7.pressed = true
		title._on_title_input(ev7)
		var dl: Array = title.find_children("*", "ConfirmationDialog", true, false)
		_ok("7º toque: pede o código", dl.size() == 1)
		if dl.size() == 1:
			var le: LineEdit = dl[0].find_children("*", "LineEdit", true, false)[0]
			le.text = "PedroGuida "
			le.text_submitted.emit(le.text)
			await process_frame
			_ok("código certo: modo teste ligado", PedroMission.test_mode())
			_ok("todas as fases abertas (%d)" % PedroMission.unlocked(), PedroMission.unlocked() == PedroMission.levels().size())
			_ok("aviso na tela inicial", title._sub.text.contains("modo teste"))
			_ok("progresso guardado intacto", int(PedroSettings.get_value("nave", "missao_liberada", 1)) == 2)
	_ok("de novo com o código: desliga", PedroMission.toggle_test_mode("pedroguida") and not PedroMission.test_mode() and PedroMission.unlocked() == 2)
	PedroSettings.set_value("nave", "missao_liberada", saved)
	print("RESULT fails=%d" % fails)
	quit(1 if fails > 0 else 0)
