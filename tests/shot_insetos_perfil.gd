extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(900, 300)
	var n := Node2D.new()
	var bg := ColorRect.new(); bg.color = Color(0.25, 0.45, 0.3); bg.size = Vector2(900, 300)
	root.add_child(bg)
	root.add_child(n)
	n.draw.connect(func():
		var t := 0.13
		for i in 4:
			var id: String = InsectArt.LIST[i].id
			InsectArt.draw(n, id, Vector2(110 + i * 220, 80), Vector2.RIGHT, t, 3.0)
			InsectArt.draw(n, id, Vector2(110 + i * 220, 220), Vector2(-1, 0.3), t + 0.04, 3.0))
	await process_frame
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("/home/claude/shots/insetos_perfil.png")
	quit()
