extends SceneTree
## Etapa 4: World 2.0 — política NONE/LOCAL/WORLD, camadas, asteroides e nave livre.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _shoot(game, target: Vector2) -> void:
	var src: Vector2 = game.get_global_transform() * game.ship
	game.aim = (target - src).normalized()
	game.fire()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	d.open_app("nave").content.set_free_mode(true)   # voo livre dentro da janela
	d.open_app("editor")
	await process_frame
	var nv = d._open["nave"]; var ed = d._open["editor"]
	nv.position = Vector2(150, 70); ed.position = Vector2(740, 220)
	await process_frame
	var w: PedroWorld = d.world
	var game = nv.content
	var te = ed.content.editor
	var aim_pt: Vector2 = te.get_global_rect().position + Vector2(40, 12)

	# --- política
	ed.interaction = PedroWorld.Interaction.NONE
	var t0: String = te.text
	_shoot(game, aim_pt)
	await create_timer(0.9).timeout
	_ok("NONE: tiro passa por cima", te.text == t0)
	ed.interaction = PedroWorld.Interaction.LOCAL
	_shoot(game, aim_pt)
	await create_timer(0.9).timeout
	_ok("LOCAL: tiro de outro app passa", te.text == t0)
	ed.cycle_interaction()
	_ok("etiqueta alterna LOCAL -> WORLD", ed.interaction == PedroWorld.Interaction.WORLD)
	_shoot(game, aim_pt)
	await create_timer(0.9).timeout
	_ok("WORLD: tiro atinge", te.text != t0)

	# --- camadas
	te.undo()
	t0 = te.text
	ed.world_mask = PedroWorld.LAYER_ALL & ~PedroWorld.LAYER_BULLET
	_shoot(game, aim_pt)
	await create_timer(0.9).timeout
	_ok("camada: janela sem LAYER_BULLET ignora tiros", te.text == t0)
	ed.world_mask = PedroWorld.LAYER_ALL

	# --- asteroide caindo no editor
	var top: Vector2 = Vector2(te.get_global_rect().position.x + 30, -20)
	var t1: String = te.text
	var mod_before = ed.position
	w.spawn_asteroid(top, 20.0, Vector2(0, 150))
	var hit := false
	for i in 120:
		await create_timer(0.02).timeout
		if te.text != t1 or ed.position != mod_before: hit = true
		if w.rock_count() == 0: break
	_ok("asteroide cai e atinge o editor", hit and w.rock_count() == 0)

	# --- tiro quebra asteroide grande em dois
	var rp := Vector2(560, 250)
	w.spawn_asteroid(rp, 20.0, Vector2.ZERO)
	_shoot(game, rp)
	var split := false
	for i in 30:
		await create_timer(0.02).timeout
		if w.rock_count() == 2: split = true; break
	_ok("tiro parte asteroide grande em 2", split)

	# --- nave livre
	nv.position = Vector2(100, 70)
	game.ship = game.size / 2
	game.aim = Vector2.RIGHT
	w.launch_ship(game)
	_ok("nave sai da janela", w.is_ship_flying() and game.in_world)
	# leva a nave até a borda esquerda do editor, indo para a direita
	var ed_pos_before: Vector2 = ed.position
	w.ship_state.pos = ed.get_global_rect().position + Vector2(-20, 150)
	w.ship_state.vel = Vector2(400, 0)
	w.ship_state.left = true
	for i in 20:
		await create_timer(0.02).timeout
	_ok("nave bate no editor e empurra a janela", ed.position.x > ed_pos_before.x)
	_ok("nave quica para trás", w.ship_state.vel.x < 0)
	# volta para casa
	w.ship_state.pos = nv.get_global_rect().get_center()
	w.ship_state.vel = Vector2.ZERO
	await create_timer(0.05).timeout
	_ok("nave entra na própria janela e volta para casa", not w.is_ship_flying() and not game.in_world)

	# --- asteroide derruba a nave
	w.launch_ship(game)
	w.ship_state.pos = Vector2(640, 600)
	w.ship_state.vel = Vector2.ZERO
	w.ship_state.left = true
	w.spawn_asteroid(Vector2(640, 560), 14.0, Vector2(0, 200))
	await create_timer(0.3).timeout
	_ok("asteroide atinge a nave e ela volta para casa", not w.is_ship_flying())
	print("RESULT fails=", fails)
	quit()
