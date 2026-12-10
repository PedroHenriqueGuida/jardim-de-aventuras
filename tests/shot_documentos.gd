extends SceneTree
## Captura de tela do Documentos (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if PedroPackages.installed_version("documentos") == "":
		var pkg := OS.get_temp_dir().path_join("documentos-shot.pedroapp")
		var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/documentos"), pkg)
		PedroPackages.install(pkg, sha)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.refresh_apps()
	var w = d.open_app("documentos")
	w.position = Vector2(860, 60)
	w.size = Vector2(620, 700)
	await process_frame
	var app = w.content
	app.open_file("/Documentos/Bem-vindo.md")
	var nw = d.open_app("nave")
	nw.position = Vector2(140, 200)
	await process_frame
	await process_frame
	var game = nw.content
	var target: Vector2 = app._page.get_global_transform() * Vector2(90, 250)
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	game.fire()
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/documentos.png")
	PedroPackages.uninstall("documentos")
	quit()
