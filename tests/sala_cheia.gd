extends SceneTree
## Sala de espera cheia (5 pessoas, internet): "Sair da sala" e "VOAR!" à vista.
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
	var co = d.world.coop
	co.open_room("internet", false)
	for i in 4:
		co._add_player("web:t%d" % i, ["Ana", "Bia", "Caio", "Davi"][i])
		co.players["web:t%d" % i].last_recv = 9e15
	game.lobby.open()
	game.lobby.set_status("Ana entrou na sala.")
	await create_timer(0.8).timeout
	root.get_texture().get_image().save_png("/tmp/cmp/sala_cheia.png")
	var vr: Rect2 = root.get_visible_rect()
	print("sair à vista=", vr.encloses(game.lobby._back_btn.get_global_rect()), " voar à vista=", vr.encloses(game.lobby._fly_btn.get_global_rect()))
	quit()
