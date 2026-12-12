extends SceneTree
## Capturas: fase bônus, power-ups e Grupo 2 (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var pkg := OS.get_temp_dir().path_join("missoes2-shot.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/missoes2"), pkg)
	PedroPackages.install(pkg, sha)
	var saved = PedroSettings.get_value("nave", "missao_liberada", 1)
	PedroSettings.set_value("nave", "missao_liberada", 11)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.refresh_apps()
	var w = d.open_app("nave")
	w.position = Vector2(1180, 640)
	await process_frame
	DesktopIcon.force_touch = true
	var game = w.content
	var area: Rect2 = d.world.play_area()
	# bônus
	game.start_mission(5, 7)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	var m: PedroMission = d.world.mission
	m.invuln = 9999
	await create_timer(5.5).timeout
	for i in 3:
		var dn := m.spawn_enemy(["donut", "cupcake", "jujuba"][i], area.get_center() + Vector2(-200 + i * 200, -60))
		dn.t = 1.0
	await create_timer(0.3).timeout
	var e0: Dictionary = m.enemies[0]
	while m.enemies.has(e0):
		m.hit_enemy(e0.pos, Vector2.RIGHT)
	d.world.ship_state.pos = area.get_center() + Vector2(0, 200)
	await create_timer(0.4).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/m2_bonus.png")
	# power-ups no chão + laser
	m.pickups.clear()
	var x := area.position.x + 260
	for k in ["triplo", "rapido", "laser", "teleguiado", "escudo", "vida"]:
		m.spawn_pickup(k, Vector2(x, area.position.y + 140), 0, Vector2(0.01, 0))
		x += 70
	m._give("escudo")
	m._give("triplo")
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/m2_powerups.png")
	# Grupo 2: cada fase com onda 3 e depois o chefão
	for lv in range(6, 11):
		m.start(d.world, game, lv, 30 + lv)
		m.invuln = 9999
		await create_timer(2.0).timeout
		m._spawn_wave(2)
		d.world.ship_state.pos = area.get_center() + Vector2(-100, 150)
		await create_timer(2.5).timeout
		m._spawn_boss()
		await create_timer(2.2).timeout
		root.get_texture().get_image().save_png("/home/claude/shots/m2_fase_%d.png" % lv)
	PedroSettings.set_value("nave", "missao_liberada", saved)
	PedroPackages.uninstall("missoes2")
	quit()
