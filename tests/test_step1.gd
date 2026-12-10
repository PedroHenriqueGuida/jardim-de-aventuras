extends SceneTree
## Etapa 1: registro de apps, escala da interface e encaixe das janelas.

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	print(("PASS " if cond else "FAIL ") + name)

func _inside(d, w) -> bool:
	var a: Rect2 = d.work_area()
	return a.encloses(Rect2(w.position, w.size))

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	_ok("icones vêm do registro", d.get_icons().size() == AppRegistry.all().size())
	d.set_ui_scale(1.0)
	await process_frame
	d.open_app("editor")
	d.open_app("nave")
	await process_frame
	var ed = d._open["editor"]; var nv = d._open["nave"]
	_ok("janelas dentro da tela (100%)", _inside(d, ed) and _inside(d, nv))
	for f in [1.25, 1.5, 2.0]:
		d.set_ui_scale(f)
		await process_frame
		await process_frame
		_ok("janelas dentro da tela (%d%%) area=%s" % [f * 100, d.work_area().size], _inside(d, ed) and _inside(d, nv))
	d.set_ui_scale(1.0)
	await process_frame
	await process_frame
	_ok("janela volta ao tamanho preferido", ed.size == ed.preferred_size)
	d.cycle_ui_scale()
	_ok("botão de escala avança (100% → 112%)", is_equal_approx(d.ui_scale, PedroSettings.SCALES[1]))
	_ok("escala salva", is_equal_approx(float(PedroSettings.get_value("ui", "scale", 0.0)), PedroSettings.SCALES[1]))
	d.set_ui_scale(1.0)
	quit()
