extends SceneTree
## Arrastar janela e redimensionar seguem o dedo (posição absoluta, não o relative,
## que no navegador vem em outra escala).

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _mouse(pos: Vector2, pressed := -1, rel := Vector2.ZERO) -> void:
	var e: InputEvent
	if pressed >= 0:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed == 1
	else:
		e = InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.relative = rel
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	for scale in [1.0, 1.5]:
		d.set_ui_scale(scale)
		await process_frame
		var w = d.open_app("editor")
		w.position = Vector2(200, 120)
		await process_frame
		var k: float = root.content_scale_factor
		var grab: Vector2 = w.get_global_rect().position + Vector2(60, 10)   # no título (coordenadas do desktop)
		var screen := grab * k
		_mouse(screen, 1)
		await process_frame
		# relative "errado" de propósito (como no navegador): a janela deve seguir a posição
		for i in 10:
			_mouse(screen + Vector2(20 * (i + 1), 12 * (i + 1)) * k, -1, Vector2(3, 1))
			await process_frame
		var under: Vector2 = w.get_global_rect().position + Vector2(60, 10)
		var finger: Vector2 = grab + Vector2(200, 120)
		_ok("escala %.1f: título fica sob o dedo (erro %.1f px)" % [scale, under.distance_to(finger)], under.distance_to(finger) < 1.5)
		_mouse(screen + Vector2(200, 120) * k, 0)
		await process_frame
		# redimensionar pela alça
		var sz0: Vector2 = w.size
		var grip: Vector2 = w.get_global_rect().end - Vector2(4, 4)
		_mouse(grip * k, 1)
		await process_frame
		_mouse((grip + Vector2(50, 30)) * k, -1, Vector2(1, 1))
		await process_frame
		_mouse((grip + Vector2(50, 30)) * k, 0)
		await process_frame
		_ok("escala %.1f: alça redimensiona junto com o dedo (%s)" % [scale, w.size - sz0], (w.size - sz0).distance_to(Vector2(50, 30)) < 1.5)
		w.closed.emit()
		await process_frame
	print("RESULT fails=", fails)
	quit(1 if fails else 0)
