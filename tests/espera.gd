extends SceneTree
## A tela de espera aparece no mesmo instante (antes de preparar a fase e antes de voltar ao menu).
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
	var w = d.world
	game.start_missions()
	await RenderingServer.frame_post_draw
	print("ESPERA primeiro_quadro cobre=", w.cover_visible(), " missao=", w.mission != null)
	root.get_texture().get_image().save_png("/home/claude/shots/espera_1.png")
	for k in 6:
		await RenderingServer.frame_post_draw
	print("ESPERA depois cobre=", w.cover_visible(), " missao=", w.mission != null, " carregando=", w.mission.loading)
	root.get_texture().get_image().save_png("/home/claude/shots/espera_2.png")
	await create_timer(4.0).timeout
	w.exit_mission()
	await RenderingServer.frame_post_draw
	print("SAIR primeiro_quadro cobre=", w.cover_visible(), " missao=", w.mission != null)
	root.get_texture().get_image().save_png("/home/claude/shots/espera_3.png")
	await create_timer(1.0).timeout
	print("SAIR depois cobre=", w.cover_visible(), " missao=", w.mission != null)
	root.get_texture().get_image().save_png("/home/claude/shots/espera_4.png")
	quit()
