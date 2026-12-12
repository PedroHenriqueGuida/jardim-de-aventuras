extends SceneTree
## Joga, sai pelo botão Sair, escolhe de novo e entra: o fundo tem que estar lá.
func _initialize() -> void:
	_run.call_deferred()
func _snap(n: String) -> void:
	root.get_texture().get_image().save_png("/home/claude/shots/%s.png" % n)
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
	game.start_mission(0, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	await create_timer(5.0).timeout
	_snap("v1")
	d.world.dock_ship()
	await create_timer(2.0).timeout
	_snap("v1_fora")
	game.start_mission(0, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	await create_timer(5.0).timeout
	_snap("v2")
	var bg = d.mission_bg
	print("FUNDO visivel=%s alpha=%.2f level=%d camadas=%d janela_vis=%s" % [bg.visible, bg.alpha, bg.level, bg.layer_count(), game.window.visible])
	quit()
