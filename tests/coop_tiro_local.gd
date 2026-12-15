extends SceneTree
## Jogo em grupo:
## 1) o tiro do próprio inseto do convidado não volta para ele (ele desenha na hora);
## 2) convidado sem notícias por 5 s: inseto protegido e parado, não sai da sala;
##    depois de 30 s sai.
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
	var co = w.coop
	co.open_room("wifi", true)
	for id in ["web:ana", "web:bia"]:
		co._add_player(id, id.substr(4))
		co.players[id].last_recv = 9e15
	w.start_mission(game, 0, 3)
	await create_timer(2.5).timeout
	var a: Rect2 = w.play_area()
	for k in 20:
		await process_frame
		for id in co.players:
			co.players[id].last_recv = co._now()
			co.players[id].pos = a.position + a.size * Vector2(0.4, 0.6)
		co.players["web:ana"].fire = true
	var base: Dictionary = co.snapshot()
	var total: int = (base.p as PackedFloat32Array).size() / 5
	var to_ana: Dictionary = co.for_player(base, "web:ana")
	var to_bia: Dictionary = co.for_player(base, "web:bia")
	print("tiros no anfitrião=", total, " vão para Ana=", (to_ana.p as PackedFloat32Array).size() / 5, " para Bia=", (to_bia.p as PackedFloat32Array).size() / 5, " _po vazou=", to_ana.has("_po"))
	# Ana some
	co.players["web:ana"].last_recv = co._now()
	await create_timer(5.0).timeout
	print("Ana 5 s sem notícias: na sala=", co.players.has("web:ana"), " protegida=", float(w.mission.kits["web:ana"].invuln) > 0.0, " atirando=", co.players["web:ana"].fire)
	co.players["web:ana"].last_recv = co._now() - 29.0
	await create_timer(1.5).timeout
	print("Ana 30 s sem notícias: na sala=", co.players.has("web:ana"))
	quit()
