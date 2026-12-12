extends SceneTree
## Troca de arma pelo inventário: tocar numa guardada troca (a outra fica
## pausada com o tempo que tinha); tocar na ativa volta ao tiro normal e
## guarda todas; morrer perde tudo; teclas 1..6 e Q no PC.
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
	m.state = "wave"
	m._give("triplo")
	m._give("laser")
	m._give("escudo")
	m._give("rapido")
	_ok("começa com a 1ª e guarda as outras", m.weapon == "triplo" and m.inventory == ["laser", "rapido"] and m.shield)
	m.weapon_t = 5.0
	_ok("escolher o laser (posição 0)", m.select_weapon(0) and m.weapon == "laser" and is_equal_approx(m.weapon_t, 10.0))
	_ok("o triplo volta pausado no lugar, com 5 s", m.inventory[0] == "triplo" and is_equal_approx(float(m.inv_t[0]), 5.0))
	m.weapon_t = 3.0
	m.select_weapon(0)
	_ok("voltar ao triplo continua de onde parou", m.weapon == "triplo" and is_equal_approx(m.weapon_t, 5.0) and m.inventory[0] == "laser" and is_equal_approx(float(m.inv_t[0]), 3.0))
	_ok("tocar na ativa: tiro normal e guarda todas", m.select_weapon(-1) and m.weapon == "" and m.hold_normal and m.inventory[0] == "triplo")
	m._give("teleguiado")
	_ok("no tiro normal, a arma nova vai para o inventário", m.weapon == "" and m.inventory.has("teleguiado"))
	m._tick_weapon(30.0)
	_ok("no tiro normal o tempo das guardadas não corre", m.weapon == "" and is_equal_approx(float(m.inv_t[0]), 5.0))
	_ok("tecla 2 = a 2ª arma guardada (laser)", m.select_weapon_key(2) and m.weapon == "laser" and not m.hold_normal)
	var esc := m.inventory.find("escudo")
	_ok("escudo não se escolhe", esc == -1 or not m.select_weapon(esc))
	# toque no ícone: acha o centro do 1º guardado e toca lá
	var area: Rect2 = world.play_area()
	var k := m.hud_scales(area.size).x
	var origin: Vector2 = world.fx_layer.get_global_rect().position
	var al := Rect2((area.position - origin) / k, area.size / k)
	var lay := m._inv_layout(m._inv_right(al))
	var first = lay.filter(func(s): return s[2] is int and m.inventory[s[2]] != "escudo")[0]
	var want: String = m.inventory[first[2]]
	var gpt: Vector2 = first[0] * k + origin
	_ok("toque no ícone troca a arma (%s)" % want, m.try_hud_tap(gpt) and m.weapon == want)
	var act = lay.filter(func(s): return str(s[2]) == "arma")[0]
	_ok("toque na ativa volta ao normal", m.try_hud_tap(act[0] * k + origin) and m.weapon == "")
	_ok("toque longe do inventário não é do HUD", not m.try_inventory_tap(area.get_center()))
	# no celular: ícones maiores e o dedo pode cair um pouco abaixo/ao lado
	DesktopIcon.force_touch = true
	m.select_weapon(0)
	var lay2 := m._inv_layout(m._inv_right(al))
	var act2 = lay2.filter(func(s): return str(s[2]) == "arma")[0]
	_ok("no toque o ícone ativo é maior (%.0f)" % act2[1], float(act2[1]) >= 22.0)
	var st2 = lay2.filter(func(s): return s[2] is int and m.inventory[s[2]] != "escudo")[0]
	var want2: String = m.inventory[st2[2]]
	var below: Vector2 = (st2[0] + Vector2(4, float(st2[1]) + 18.0)) * k + origin
	_ok("dedo um pouco abaixo do ícone ainda troca (%s)" % want2, m.try_hud_tap(below) and m.weapon == want2)
	DesktopIcon.force_touch = false
	_ok("inventário e tempos andam juntos", m.inventory.size() == m.inv_t.size())
	# morrer perde tudo
	m.select_weapon(0)
	m.shield = false
	m.invuln = 0.0
	m.damage_player(world.ship_state.pos)
	_ok("morreu: perde todas as armas e fica no tiro normal", m.weapon == "" and m.inventory.is_empty() and m.inv_t.is_empty() and not m.hold_normal)
	m._give("rapido")
	_ok("depois de morrer, a próxima arma entra direto", m.weapon == "rapido")
	var fails := 0
	for l in out:
		print(l)
		if l.begins_with("FAIL"):
			fails += 1
	print("RESULT fails=%d" % fails)
	quit(1 if fails else 0)
