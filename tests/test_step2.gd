extends SceneTree
## Etapa 2: minimizar, maximizar, redimensionar e barra de tarefas.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	d.open_app("nave")
	d.open_app("editor")
	await process_frame
	var nv = d._open["nave"]; var ed = d._open["editor"]
	nv.position = Vector2(150, 70); ed.position = Vector2(740, 220)
	_ok("2 botões na barra de tarefas", d._task_buttons.size() == 2)
	_ok("editor ativo e marcado na barra", d.active_window == ed and d._task_buttons[ed].button_pressed)

	# minimizar
	d.minimize_window(ed)
	await process_frame
	_ok("editor some ao minimizar", not ed.visible and ed.minimized)
	_ok("foco passa para a nave", d.active_window == nv)
	_ok("World não vê janela minimizada", not d.get_windows_topmost_first().has(ed))
	var te = ed.content.editor
	var t0: String = te.text
	var game = nv.content
	var src: Vector2 = game.get_global_transform() * game.ship
	game.aim = ((te.get_global_rect().position + Vector2(40, 12)) - src).normalized()
	game.fire()
	await create_timer(1.0).timeout
	_ok("tiro passa pelo editor minimizado", te.text == t0)

	# restaurar pela barra
	d._on_task_pressed(ed)
	await process_frame
	_ok("barra restaura o editor", ed.visible and not ed.minimized and d.active_window == ed)
	d._on_task_pressed(ed)
	_ok("clicar na janela ativa minimiza", ed.minimized)
	d._on_task_pressed(ed)

	# maximizar
	var before := Rect2(ed.position, ed.size)
	d.toggle_maximize(ed)
	await process_frame
	_ok("maximizada ocupa a área útil", Rect2(ed.position, ed.size) == d.work_area())
	_ok("conteúdo acompanha o tamanho", ed.content.size == ed.size - Vector2(8, 32))
	d.set_ui_scale(1.5)
	await process_frame
	await process_frame
	_ok("maximizada continua cheia após mudar escala", Rect2(ed.position, ed.size) == d.work_area())
	d.set_ui_scale(1.0)
	await process_frame
	await process_frame
	d.toggle_maximize(ed)
	await process_frame
	_ok("restaurar volta ao lugar e tamanho", Rect2(ed.position, ed.size) == before)

	# redimensionar
	ed.resize_to(Vector2(300, 220))
	_ok("redimensiona", ed.size == Vector2(300, 220) and ed.content.size == Vector2(292, 188))
	ed.resize_to(Vector2(50, 50))
	_ok("respeita tamanho mínimo", ed.size == PedroWindow.MIN_SIZE)
	ed.resize_to(Vector2(5000, 5000))
	_ok("não passa da tela", d.work_area().encloses(Rect2(ed.position, ed.size)))

	# fechar
	ed.closed.emit()
	await process_frame
	_ok("fechar remove da barra e foca a nave", d._task_buttons.size() == 1 and d.active_window == nv)
	print("RESULT fails=", fails)
	quit()
