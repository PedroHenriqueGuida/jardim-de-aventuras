extends SceneTree
## Armas novas (espalhado, ricochete, raio de energia, relâmpago, ajudantes,
## fragmentação), bombas e a liberação de armas a cada fase.

var fails := 0
var d
var world: PedroWorld
var game


func _initialize() -> void:
	_run.call_deferred()


func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _still(m: PedroMission, type: String, pos: Vector2) -> Dictionary:
	var e := m.spawn_enemy(type, pos)
	e.t = 1.0
	e.vel = Vector2.ZERO
	e.cool = 99.0
	e.speed = 0.0
	return e


func _run() -> void:
	root.size = Vector2i(1280, 720)
	d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	world = d.world
	var nw = d.open_app("nave")
	await _frames(2)
	game = nw.content
	DesktopIcon.force_touch = true

	# ---------- liberação por fase
	game.start_mission(0, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m: PedroMission = world.mission
	_ok("fase 1: os básicos e a bomba", m.available("triplo") and m.available("bomba") and not m.available("laser"))
	_ok("começa com 2 bombas (Aero Fighters)", m.bombs == PedroMission.START_BOMBS and m.bomb_slots().size() == 2)
	m.bombs = 0
	m.invuln = 0.0
	m.shield = false
	m.damage_player(world.ship_state.pos)
	_ok("perder vida não dá bombas novas", m.bombs == 0)
	m.invuln = 0.0
	m._give("laser")
	m._give("triplo")
	m._give("rapido")
	m.bombs = 3
	m.damage_player(world.ship_state.pos)
	_ok("perder vida zera as armas e o inventário", m.weapon == "" and m.inventory.is_empty())
	_ok("as bombas que tinha continuam", m.bombs == 3)
	m.rng.seed = 1
	var seen := {}
	for k in 300:
		m.pickups.clear()
		m.drop_power(Vector2(300, 300))
		seen[m.pickups[0].kind] = true
	_ok("fase 1 nunca solta arma futura", seen.keys().all(func(k): return int(PedroMission.POWERS[k].from) == 0))
	world.dock_ship()
	await _frames(2)

	game.start_mission(1, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	m = world.mission
	m.invuln = 999.0
	_ok("fase 2 estreia laser e espalhado", m.new_powers().has("laser") and m.new_powers().has("espalhado"))
	await create_timer(2.4).timeout
	var fresh := m.pickups.filter(func(p): return p.kind in m.new_powers())
	_ok("arma nova cai logo no começo da fase", fresh.size() == m.new_powers().size())
	_ok("faixa avisa a arma nova", m.banner_sub.begins_with("Arma nova:"))
	var area: Rect2 = world.play_area()
	var c := area.get_center()
	world.ship_state.pos = c
	m.enemies.clear()
	m.pickups.clear()
	m.shots.clear()

	# ---------- bomba
	m.bombs = 0
	m._give("bomba")
	m._give("bomba")
	_ok("bomba vai para o canto, não para o inventário", m.bombs == 2 and m.inventory.is_empty() and m.bomb_slots().size() == 2)
	var near := _still(m, "polvo", c + Vector2(120, 0))
	var far := _still(m, "polvo", c + Vector2(560, 0))
	m._shoot(c + Vector2(80, 80), Vector2(10, 0), Color.RED)
	var tap: Vector2 = m.bomb_slots()[0]
	m._last_bomb = -99.0
	var used := m.try_hud_tap(tap)
	_ok("tocar na bombinha explode", used and m.bombs == 1)
	_ok("bomba mata quem está perto", not m.enemies.has(near) and m.enemies.has(far))
	_ok("bomba apaga tiros alienígenas perto", m.shots.is_empty())
	_ok("bomba deixa a nave protegida", m.invuln > 1.0)
	_ok("tocar fora das bombinhas não usa", not m.try_hud_tap(c) and m.bombs == 1)
	for k in 10:
		m._give("bomba")
	_ok("bombas têm limite", m.bombs == PedroMission.MAX_BOMBS)
	m.invuln = 999.0
	m.enemies.clear()

	# toque de verdade pelo World na bombinha
	var ov: Control = world._overlay
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	ev.position = ov.get_global_transform().affine_inverse() * m.bomb_slots()[0]
	var b0 := m.bombs
	m._last_bomb = -99.0
	world._on_overlay_input(ev)
	_ok("toque na tela em cima da bomba usa a bomba (e não vira tiro)", m.bombs == b0 - 1 and not world._pointer_down)
	# o Godot repete o toque como clique de mouse (emulação): não pode soltar outra
	var echo := InputEventMouseButton.new()
	echo.button_index = MOUSE_BUTTON_LEFT
	echo.pressed = true
	echo.device = InputEvent.DEVICE_ID_EMULATION
	echo.position = ev.position
	world._on_overlay_input(echo)
	_ok("o clique-eco do toque não solta a segunda bomba", m.bombs == b0 - 1)
	m._last_bomb = -99.0
	var tap2: Vector2 = m.bomb_slots()[0]
	m.try_hud_tap(tap2)
	_ok("duas bombas seguidas no mesmo instante: só sai uma", not m.try_hud_tap(m.bomb_slots()[0]))
	_ok("bombinhas afastadas", m.bomb_slots().size() < 2 or m.bomb_slots()[1].x - m.bomb_slots()[0].x >= 70.0)
	m._last_bomb = -99.0

	# ---------- atirando com um dedo e tocando a bomba com outro
	m._last_bomb = -99.0
	m.bombs = 3
	var pilot := InputEventScreenTouch.new()
	pilot.index = 0
	pilot.pressed = true
	pilot.position = ov.get_global_transform().affine_inverse() * (c + Vector2(0, 150))
	world._on_overlay_input(pilot)
	_ok("dedo 1 pilota e atira", world._pointer_down)
	var bf := InputEventScreenTouch.new()
	bf.index = 1
	bf.pressed = true
	bf.position = ov.get_global_transform().affine_inverse() * m.bomb_slots()[0]
	world._on_overlay_input(bf)
	var bdrag := InputEventScreenDrag.new()
	bdrag.index = 1
	bdrag.position = bf.position + Vector2(200, -200)
	var ship_before: Vector2 = world.ship_state.pos
	world._on_overlay_input(bdrag)
	bf.pressed = false
	world._on_overlay_input(bf)
	_ok("dedo 2 soltou a bomba", m.bombs == 2)
	_ok("soltar o dedo da bomba não para o tiro", world._pointer_down)
	_ok("dedo da bomba não arrasta a nave", world.ship_state.pos == ship_before)
	pilot.pressed = false
	world._on_overlay_input(pilot)
	_ok("soltar o dedo que pilota para o tiro", not world._pointer_down)

	# ---------- espalhado
	m.weapon = ""
	m.inventory.clear()
	m._give("espalhado")
	world._projectiles.clear()
	world.ship_state.cool = 0.0
	world._pointer_down = true
	world._pointer_down_touch = true
	await _frames(2)
	world._pointer_down = false
	world._pointer_down_touch = false
	_ok("espalhado solta leque de 5", world._projectiles.size() == 5)
	_ok("espalhado tem alcance curto", world._projectiles.all(func(p): return p.life < 0.6))

	# ---------- ricochete pula de um para outro
	m.weapon = ""
	m.enemies.clear()
	world._projectiles.clear()
	var r1 := _still(m, "polvo", c + Vector2(150, 0))
	var r2 := _still(m, "polvo", c + Vector2(150, -170))
	var rp := world.spawn_projectile(game.window, c + Vector2(60, 0), Vector2(PedroWorld.BULLET_SPEED, 0))
	rp.bounce = 3
	await create_timer(0.7).timeout
	_ok("ricochete acerta o primeiro e pula para o segundo", r1.hp < r1.maxhp and r2.hp < r2.maxhp)
	m.enemies.clear()
	world._projectiles.clear()
	var wall := world.spawn_projectile(game.window, Vector2(area.end.x - 20.0, c.y), Vector2(PedroWorld.BULLET_SPEED, 0))
	wall.bounce = 2
	await create_timer(0.12).timeout
	_ok("ricochete quica na borda da tela", world._projectiles.has(wall) and wall.vel.x < 0.0)

	# ---------- fragmentação
	world._projectiles.clear()
	var f1 := _still(m, "polvo", c + Vector2(150, 0))
	var fp := world.spawn_projectile(game.window, c + Vector2(80, 0), Vector2(PedroWorld.BULLET_SPEED, 0))
	fp.frag = true
	await create_timer(0.15).timeout
	var minis := world._projectiles.filter(func(p): return p.get("mini", false)).size()
	_ok("fragmentação estoura em estilhaços (%d)" % minis, minis >= 4)
	_ok("estilhaços não acertam o mesmo de novo", f1.hp == f1.maxhp - 1)
	m.enemies.clear()

	# ---------- raio de energia
	world._projectiles.clear()
	m.weapon = ""
	m._give("feixe")
	var b1 := _still(m, "polvo", c + Vector2(0, -150))
	var b2 := _still(m, "polvo", c + Vector2(0, -300))
	world.ship_state.pos = c
	world.ship_state.aim = Vector2.UP
	world._pointer_down = true
	world._pointer_down_touch = true
	await create_timer(0.45).timeout
	world._pointer_down = false
	world._pointer_down_touch = false
	_ok("raio de energia não solta tiros", world._projectiles.is_empty())
	_ok("raio atinge todos na linha", (not m.enemies.has(b1) or b1.hp < b1.maxhp) and (not m.enemies.has(b2) or b2.hp < b2.maxhp))
	await create_timer(0.2).timeout
	_ok("tirou o dedo, o raio apaga", not m.beam_on())
	m.enemies.clear()

	# ---------- relâmpago
	m.weapon = ""
	m._give("relampago")
	var chain := []
	for k in 4:
		chain.append(_still(m, "polvo", c + Vector2(140 + k * 120, 40)))
	m.fire_bolt(c, Vector2.RIGHT)
	var hurt := chain.filter(func(e): return e.hp < e.maxhp).size()
	_ok("relâmpago pula entre vários (%d)" % hurt, hurt == 4)
	_ok("relâmpago aparece na tela", m.bolts.size() == 1)
	m.enemies.clear()
	m.fire_bolt(c, Vector2.RIGHT)
	_ok("sem alvo vira só uma faísca", m.bolts.size() == 2)

	# ---------- ajudantes
	m.weapon = ""
	m._give("ajudantes")
	_still(m, "polvo", c + Vector2(0, -250))
	world._projectiles.clear()
	world.ship_state.cool = 0.0
	world._pointer_down = true
	world._pointer_down_touch = true
	await _frames(2)
	world._pointer_down = false
	world._pointer_down_touch = false
	_ok("ajudantes atiram junto (3 tiros)", world._projectiles.size() == 3)
	_ok("dois drones girando", m.drone_positions(c).size() == 2)

	# ---------- bombas passam de fase
	m.bombs = 3
	m.enemies.clear()
	m._win()
	_ok("bombas vão para a próxima fase", int(m.carry.bombas) == 3)
	world.dock_ship()
	print("RESULT fails=%d" % fails)
	quit()
