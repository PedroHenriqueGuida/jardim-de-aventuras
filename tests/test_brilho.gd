extends SceneTree
## Brilho aditivo: um lote só para tiros, explosões, bombas e chefão;
## desliga pelo ajuste e no modo leve.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	PedroEdition.force = true
	var d = load("res://main.tscn").instantiate()
	root.add_child(d)
	for i in 4:
		await process_frame
	var world = d.world
	world.auto_light = false
	world.set_glow(true)
	var w = d._open.get("nave")
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	var gm: MultiMesh = world._glow_batch.multimesh
	_ok("lote usa mistura aditiva", world._glow_batch.material is CanvasItemMaterial and world._glow_batch.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD)
	var c: Vector2 = world.fx_layer.get_global_rect().get_center()
	world.mission.invuln = 99.0
	world.spawn_explosion(c, 1.0)
	world.mission.shots.append({"pos": c, "vel": Vector2.ZERO, "r": 5.0, "life": 6.0, "color": Color.RED})
	world.mission.bomb_fx.append({"pos": c, "t": 0.0})
	world._fill_batches()
	var base: int = world.mission.shots.size() + world._projectiles.size() + world._explosions.size() * 2 + world.mission.bomb_fx.size()
	_ok("halos: tiros + 2 por explosão + bomba (%d)" % gm.visible_instance_count, gm.visible_instance_count == base and base >= 4)
	world.mission.state = "boss_dying"
	world._fill_batches()
	_ok("chefão explodindo: +1 clarão", gm.visible_instance_count == base + 1)
	world.mission.state = "wave"
	world.set_glow(false)
	world._fill_batches()
	_ok("ajuste desligado: nenhum halo", gm.visible_instance_count == 0)
	_ok("ajuste salvo", PedroSettings.get_value("jogo", "brilho", true) == false)
	world.set_glow(true)
	world.light_mode = true
	world._fill_batches()
	_ok("modo leve: nenhum halo", gm.visible_instance_count == 0)
	world.light_mode = false
	var fails := 0
	for l in out:
		print(l)
		if l.begins_with("FAIL"):
			fails += 1
	print("RESULT fails=%d" % fails)
	quit(1 if fails else 0)
