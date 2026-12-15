extends SceneTree
## Jogar junto: rodinha girando com o aviso enquanto procura a sala e enquanto espera começar.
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
	game.lobby.open()
	co.join_code("abelha 52")
	await create_timer(0.7).timeout
	print("procurando: rodinha=", game.lobby._spin.visible, " aviso=", game.lobby._status.text)
	root.get_texture().get_image().get_region(Rect2i(300, 380, 680, 340)).save_png("/tmp/cmp/spin1.png")
	co._seek = ""
	co.role = "guest"
	co.peer = "web:x"
	co.partner_name = "Pedro"
	co._last_recv = co._now() + 100
	co.lobby = {"pl": [["Ana", "abelha", 1, false]], "gnome": "Grupo 1", "code": "ABELHA52", "via": "wifi", "srv": true, "sn": "Redmi"}
	await create_timer(0.7).timeout
	print("esperando: rodinha=", game.lobby._spin.visible, " aviso=", game.lobby._status.text)
	root.get_texture().get_image().get_region(Rect2i(300, 380, 680, 340)).save_png("/tmp/cmp/spin2.png")
	quit()
