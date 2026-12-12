extends SceneTree
## Apertar o botão "Jogar junto" da tela inicial abre a tela das salas.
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
	game.title.coop_button.pressed.emit()
	await create_timer(0.5).timeout
	print("BOTAO tela_aberta=", game.lobby.visible)
	game.lobby._home.get_child(2).pressed.emit()   # Criar sala
	await create_timer(0.6).timeout
	print("BOTAO sala=", d.world.coop.code)
	quit()
