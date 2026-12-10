extends SceneTree
## Capturas do Gerador de Imagens (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var pkg := OS.get_temp_dir().path_join("gerador-shot.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/gerador"), pkg)
	PedroPackages.install(pkg, sha)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.refresh_apps()
	var w = d.open_app("gerador")
	w.position = Vector2(560, 120)
	w.set_window_size(Vector2(820, 700))
	await process_frame
	await process_frame
	var app = w.content
	var pals := [0, 4, 1, 3, 5, 0]
	var seeds := [314, 2718, 1618, 4669, 1414, 777]
	for i in 6:
		app.style_i = i
		app.palette_i = pals[i]
		app.generate(seeds[i], false)
		app.finish_now()
		app.image.save_png("/home/claude/shots/gerador_%d.png" % i)
	app.style_i = 0
	app.palette_i = 0
	app.generate(314, false)
	app.finish_now()
	await create_timer(0.3).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/gerador_janela.png")
	PedroPackages.uninstall("gerador")
	quit()
