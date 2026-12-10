extends SceneTree
## Ao abrir a Nave, todos os botões da tela inicial cabem na janela (sem
## redimensionar), também em tela pequena (zoom grande).
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	# zoom grande = tela pequena (celular no navegador): a janela fica baixa
	for sz in [1.0, 1.75, 2.0, 2.25, 2.6]:
		root.size = Vector2i(1280, 720)
		var d = load("res://main.tscn").instantiate()
		d.restore_session = false
		d.show_boot = false
		root.add_child(d)
		await process_frame
		d.set_ui_scale(sz, false)
		await process_frame
		var w = d.open_app("nave")
		for i in 4:
			await process_frame
		var t = w.content.title
		var box: Rect2 = w.get_global_rect()
		for b in [t.start_button, t.coop_button, t.phases_button, t.free_button, t.name_edit]:
			var r: Rect2 = b.get_global_rect()
			_ok("%s: '%s' dentro da janela (%s em %s)" % [sz, b.get("text"), r, box], b.is_visible_in_tree() and box.encloses(r) and r.size.y > 10)
		t.coop_status.text = "Chamando alguém com um nome bem comprido que não cabe nesta linha de jeito nenhum..."
		await process_frame
		await process_frame
		_ok("%s: texto comprido não empurra os botões" % sz, box.encloses(t.free_button.get_global_rect()))
		d.set_ui_scale(1.0, false)
		d.queue_free()
		await process_frame
	for l in out: print(l)
	print("RESULT fails=%d" % out.filter(func(l): return l.begins_with("FAIL")).size())
	quit()
