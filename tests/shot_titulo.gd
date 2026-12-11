extends SceneTree
## Captura a tela inicial (deitada e em pé).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	for sz in [Vector2i(1280, 720), Vector2i(844, 390)]:
		root.size = sz
		var d = load("res://main.tscn").instantiate()
		d.restore_session = false
		d.show_boot = false
		root.add_child(d)
		await create_timer(1.5).timeout
		root.get_texture().get_image().save_png("/home/claude/shots/titulo_%d.png" % sz.x)
		d.queue_free()
		await create_timer(0.3).timeout
	quit()
