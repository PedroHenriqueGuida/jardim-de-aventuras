extends SceneTree
## Capturas das fases do Slide Puzzle (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if PedroPackages.installed_version("deslizar") != "":
		PedroPackages.uninstall("deslizar")
	var pkg := OS.get_temp_dir().path_join("deslizar-shot.pedroapp")
	PedroPackages.install(pkg if false else pkg, "") if false else null
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/deslizar"), pkg)
	PedroPackages.install(pkg, sha)
	DirAccess.remove_absolute("user://app_deslizar.cfg")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.refresh_apps()
	var a = d.open_app("deslizar")
	a.position = Vector2(300, 30)
	a.set_window_size(Vector2(560, 600))
	var b = d.open_app("deslizar")
	await process_frame
	await process_frame
	var s1 = a.content
	s1.unlocked = 5
	s1.fase_best = {"praia": 23, "gelo": 41, "portugal": 120, "mar": 98}
	s1.open_menu()
	await process_frame
	root.get_texture().get_image().save_png("/home/claude/shots/fases_menu.png")
	s1.start_fase(4, 3)
	a.position = Vector2(300, 30)
	var w2 = d.open_app("deslizar")
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/fases_jogo.png")
	s1.unlocked = 8
	s1.start_fase(5, 1)
	var t := []
	for i in 24: t.append(i + 1)
	t.append(0)
	s1.tiles = t
	s1.tiles[23] = 0
	s1.tiles[24] = 24
	s1.solved = false
	s1.slide(24)
	await create_timer(0.6).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/fases_resolvida.png")
	PedroPackages.uninstall("deslizar")
	DirAccess.remove_absolute("user://app_deslizar.cfg")
	quit()
