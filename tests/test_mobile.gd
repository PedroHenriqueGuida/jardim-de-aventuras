extends SceneTree
## Controles para celular: direcional + FOGO na tela, desfazer por janela e geral.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down
	Input.parse_input_event(e)

func _drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p
	Input.parse_input_event(e)

func _key(calc, k: String) -> Button:
	for b in calc.get_child(1).get_children():
		if b.text == k: return b
	return null

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	d.set_pad_mode("auto")
	d.open_app("nave").content.set_free_mode(true)   # voo livre dentro da janela
	d.open_app("editor")
	d.open_app("calc")
	await process_frame
	var nv = d._open["nave"]; var ed = d._open["editor"]; var cw = d._open["calc"]
	nv.position = Vector2(150, 70); ed.position = Vector2(740, 220); cw.position = Vector2(700, 10)
	d.focus_window(nv)
	await process_frame
	_ok("auto sem tela de toque: controle escondido", not d.pad.visible)
	d.set_pad_mode("ligado")
	await process_frame
	_ok("ligado + nave ativa: controle aparece", d.pad.visible)
	_ok("controle ocupa a tela toda", d.pad.size == d.size)
	_ok("direcional dentro da tela", Rect2(Vector2.ZERO, d.size).has_point(d.pad.stick_center()) and Rect2(Vector2.ZERO, d.size).has_point(d.pad.fire_center()))
	d.focus_window(ed)
	await process_frame
	_ok("editor ativo: controle some", not d.pad.visible)
	d.focus_window(nv)
	await process_frame

	_ok("toda janela tem o botão desfazer", ed._buttons.size() == 4 and cw._buttons.size() == 4 and nv._buttons.size() == 4)

	# --- direcional
	var game = nv.content
	var sc: Vector2 = d.pad.stick_center()
	var x0: float = game.ship.x
	_touch(0, sc, true)
	_drag(0, sc + Vector2(80, 0))
	await process_frame
	_ok("direcional p/ direita: move.x=%.2f" % PedroInput.move.x, PedroInput.move.x > 0.9)
	await create_timer(0.3).timeout
	_ok("nave anda para a direita", game.ship.x > x0 + 30)
	_ok("nave mira para onde anda", game.aim.x > 0.9)
	# --- fogo ao mesmo tempo (multitoque)
	var n0: int = d.world.projectile_count()
	_touch(1, d.pad.fire_center(), true)
	await create_timer(0.1).timeout
	_ok("FOGO com o direcional segurado (multitoque)", PedroInput.fire and d.world.projectile_count() > n0)
	_touch(1, d.pad.fire_center(), false)
	_touch(0, sc + Vector2(80, 0), false)
	await process_frame
	_ok("soltar zera o controle", PedroInput.move == Vector2.ZERO and not PedroInput.fire)

	# --- toque no controle não foca janela atrás dele
	ed.position = Vector2(0, 400)
	await process_frame
	var mb := InputEventMouseButton.new(); mb.button_index = MOUSE_BUTTON_LEFT; mb.pressed = true; mb.position = sc
	Input.parse_input_event(mb)
	mb = mb.duplicate(); mb.pressed = false
	Input.parse_input_event(mb)
	await process_frame
	_ok("toque no controle não rouba o foco", d.active_window == nv)
	ed.position = Vector2(740, 220)

	# --- voo com o direcional
	game.aim = Vector2.RIGHT
	d.world.launch_ship(game)
	d.world.ship_state.vel = Vector2.ZERO
	await process_frame
	_ok("controle continua visível durante o voo", d.pad.visible)
	_touch(0, sc, true)
	_drag(0, sc + Vector2(0, -80))
	await create_timer(0.2).timeout
	_ok("voo: direcional para cima acelera para cima", d.world.ship_state.vel.y < -50)
	_touch(0, sc, false)
	d.world.dock_ship()
	await process_frame

	# --- desfazer por janela (calculadora)
	var calc = cw.content
	await create_timer(1.0).timeout   # espera os tiros do teste anterior sumirem
	calc.press_key("C")
	for k in ["1", "2", "3"]:
		calc.press_key(k)
	d.undo_window(cw)
	_ok("desfazer na janela: 123 -> 12", calc.display.text == "12")

	# --- desfazer geral respeita a ordem entre apps
	var te = ed.content.editor
	var t0: String = te.text
	te.on_world_hit(te.get_global_rect().position + Vector2(30, 12), Vector2.RIGHT)  # queima o editor
	await process_frame
	calc.press_key("9")                                                              # depois mexe na calc
	_ok("preparação: editor queimado e calc=129", te.text != t0 and calc.display.text == "129")
	d.undo_global()
	_ok("desfazer geral 1: volta a calc (último estrago)", calc.display.text == "12" and te.text != t0)
	d.undo_global()
	_ok("desfazer geral 2: conserta o editor", te.text == t0)

	# --- digitar várias letras = um passo no desfazer geral
	var before: int = d._undo_order.size()
	te.set_caret_line(0); te.set_caret_column(0)
	for ch in "abc":
		te.insert_text_at_caret(ch)
	await process_frame
	var added: int = d._undo_order.size() - before
	_ok("digitar 'abc' gera poucos passos (%d)" % added, added >= 1 and added <= 3)
	# ícones nunca ficam embaixo do direcional, em nenhuma escala
	d.close_all()
	d.set_pad_mode("ligado")
	for f in [1.0, 1.25, 1.5, 2.0]:
		d.set_ui_scale(f)
		await process_frame
		await process_frame
		var stick: Rect2 = d.pad.stick_rect()
		var free := true
		var inside := true
		for icon in d.get_icons():
			var r := Rect2(icon.position, icon.size)
			free = free and not r.intersects(stick) and not r.intersects(d.pad.fire_rect())
			inside = inside and Rect2(Vector2.ZERO, d.size).encloses(r)
		_ok("escala %d%%: ícones livres do direcional e dentro da tela" % roundi(f * 100), free and inside)
	d.set_ui_scale(1.0)
	d.set_pad_mode("auto")
	print("RESULT fails=", fails)
	quit()
