extends SceneTree
## Captura de tela do Breakout (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if PedroPackages.installed_version("breakout") == "":
		var pkg := OS.get_temp_dir().path_join("breakout-shot.pedroapp")
		var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/breakout"), pkg)
		PedroPackages.install(pkg, sha)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.refresh_apps()
	var c = d.open_app("calc")
	c.position = Vector2(820, 90)
	var e = d.open_app("editor")
	e.position = Vector2(380, 120)
	var m = d.open_app("musica")
	m.position = Vector2(1300, 140)
	var w = d.open_app("breakout")
	w.position = Vector2(1440, 560)
	await process_frame
	await process_frame
	var app = w.content
	app.start_game()
	app.pad_x = 1000
	app.move_pad(0)
	app.launch()
	app.vel = Vector2.from_angle(deg_to_rad(-75)) * app.speed()
	await create_timer(2.4).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/breakout.png")
	d.close_all()
	PedroPackages.uninstall("breakout")
	quit()
