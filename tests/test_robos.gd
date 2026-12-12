extends SceneTree
## Robôs: dois robôs presos em braços de dois ossos (cinemática inversa).
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroSettings.set_value("jogo", "esconder_desktop", false)
	var d = load("res://main.tscn").instantiate()
	root.add_child(d)
	for i in 4:
		await process_frame
	var w = d._open.get("nave") if d._open.has("nave") else d.open_app("nave")
	var world = d.world
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	var m: PedroMission = world.mission
	_ok("power-up existe", PedroMission.POWERS.has("robos") and m.fire_spec.call() != null)
	m.weapon = "robos"
	_ok("tiro dos robôs", m.fire_spec().get("robots", false))
	var p := Vector2(500, 400)
	var aim := Vector2.UP
	m.time = 10.0
	var arms := m.robot_arms("", p, aim)
	_ok("dois braços", arms.size() == 2)
	var ok_len := true
	for a in arms:
		ok_len = ok_len and absf(a.elbow.distance_to(a.shoulder) - PedroMission.ROBOT_L1) < 0.5 \
			and absf(a.hand.distance_to(a.elbow) - PedroMission.ROBOT_L2) < 0.5
	_ok("ossos com o comprimento certo (IK)", ok_len)
	_ok("um de cada lado da nave", arms[0].hand.x < p.x and arms[1].hand.x > p.x)
	# parada: assenta ao lado
	for i in 60:
		m.time += 1.0 / 60.0
		arms = m.robot_arms("", p, aim)
	var rest_l: Vector2 = arms[0].hand
	_ok("parado, fica ao lado (%.0f px)" % rest_l.distance_to(p), absf(rest_l.distance_to(p) - 58.0) < 12.0)
	# andando para a direita: os robôs ficam para trás (à esquerda) e balançam
	var q := p
	for i in 20:
		m.time += 1.0 / 60.0
		q += Vector2(8, 0)
		arms = m.robot_arms("", q, aim)
	_ok("andando, ficam para trás", arms[0].hand.x - q.x < rest_l.x - p.x - 5.0 and arms[1].hand.x - q.x < 58.0 - 5.0)
	ok_len = true
	for a in arms:
		ok_len = ok_len and a.hand.distance_to(a.shoulder) <= PedroMission.ROBOT_L1 + PedroMission.ROBOT_L2 + 0.5 \
			and absf(a.elbow.distance_to(a.shoulder) - PedroMission.ROBOT_L1) < 0.5
	_ok("braço nunca estica além do alcance", ok_len)
	# virando a mira: os robôs vão para os lados da nova direção
	for i in 120:
		m.time += 1.0 / 60.0
		arms = m.robot_arms("", q, Vector2.RIGHT)
	_ok("seguem a direção da nave", arms[0].hand.y < q.y - 30.0 and arms[1].hand.y > q.y + 30.0)
	_ok("estado separado por nave", m.robot_arms("web:x", Vector2(100, 100), aim)[0].hand.distance_to(Vector2(100, 100)) < 80.0 and m._arms.has("web:x"))
	# tiro sai dos robôs também
	var n0: int = world._projectiles.size()
	world.ship_state.pos = q
	m.invuln = 99.0
	var spec := m.fire_spec()
	_ok("3 origens de tiro (nave + 2 robôs)", m.robot_positions("", q, Vector2.RIGHT).size() == 2 and spec.get("robots", false))
	_ok("imagem pronta do robô", PedroMission.robot_texture() != null and PedroMission.robot_texture().get_width() == 40)
	var fails := 0
	for l in out:
		print(l)
		if l.begins_with("FAIL"):
			fails += 1
	print("RESULT fails=%d" % fails)
	quit(1 if fails else 0)
