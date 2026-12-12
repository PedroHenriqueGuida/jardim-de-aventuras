extends SceneTree
## Ao apertar VOAR! na escolha do inseto, o aviso aparece antes de travar.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.pick_insect(game.start_missions)
	await create_timer(1.0).timeout
	game.picker._confirm()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/home/claude/shots/picker_carregando.png")
	await create_timer(1.5).timeout
	print("MISSAO=", d.world.mission != null)
	root.get_texture().get_image().save_png("/home/claude/shots/picker_depois.png")
	quit()
