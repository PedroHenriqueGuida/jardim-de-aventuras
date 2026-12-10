extends SceneTree
## Etapa 3: app novo (calculadora) reage ao World sem mudanças no World/Desktop.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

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
	_ok("ícones = apps do registro", d.get_icons().size() == AppRegistry.all().size())

	# lógica da calculadora
	var ev := CalculatorApp.evaluate
	_ok("12+3*2 = 18", ev.call("12+3*2") == "18")
	_ok("7/2 = 3.5", ev.call("7/2") == "3.5")
	_ok("1.5*2 = 3", ev.call("1.5*2") == "3")
	_ok("10-4/0 = ERRO", ev.call("10-4/0") == "ERRO")
	_ok("3++ = ERRO", ev.call("3++") == "ERRO")
	_ok("binário: 7 -> 111", CalculatorApp.key_binary("7") == "111")
	_ok("binário: 0 -> 0", CalculatorApp.key_binary("0") == "0")
	_ok("binário: + -> 101011", CalculatorApp.key_binary("+") == "101011")

	d.open_app("nave").content.set_free_mode(true)   # voo livre dentro da janela
	d.open_app("calc")
	await process_frame
	var nv = d._open["nave"]; var cw = d._open["calc"]
	nv.position = Vector2(150, 70); cw.position = Vector2(820, 120)
	await process_frame
	var calc = cw.content
	for k in ["4", "+", "5", "="]:
		_key(calc, k).pressed.emit()
	_ok("teclas: 4+5= mostra 9", calc.display.text == "9")
	_key(calc, "C").pressed.emit()

	# tiro na tecla 7: o tiro "aperta" a tecla
	var game = nv.content
	game.ship = Vector2(260, 190)   # posição de antes (janela 520x380)
	var src: Vector2 = game.get_global_transform() * game.ship
	var k7 := _key(calc, "7")
	game.aim = (k7.get_global_rect().get_center() - src).normalized()
	game.fire()
	var bits := ""
	for i in 40:
		await create_timer(0.025).timeout
		if d.world.glyph_count() > 0 and bits == "":
			bits = d.world.glyph_text()
	_ok("bits caem como partículas (%s)" % bits, bits != "" and bits == CalculatorApp.key_binary(calc.display.text.right(1)))
	await create_timer(2.0).timeout
	_ok("partículas somem depois", d.world.glyph_count() == 0)
	_ok("tiro apertou uma tecla (visor=%s)" % calc.display.text, calc.display.text != "0")
	_ok("tecla não muda de texto", k7.text == "7")

	# tiro no visor
	game.aim = (calc.display.get_global_rect().get_center() - src).normalized()
	game.fire()
	await create_timer(1.0).timeout
	_ok("tiro no visor mostra ERRO", calc.display.text == "ERRO")
	print("RESULT fails=", fails)
	quit()
