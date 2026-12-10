extends SceneTree
## Captura de tela do PedroShell (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if PedroPackages.installed_version("shell") == "":
		var pkg := OS.get_temp_dir().path_join("shell-shot.pedroapp")
		var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/shell"), pkg)
		PedroPackages.install(pkg, sha)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.refresh_apps()
	var w = d.open_app("shell")
	w.position = Vector2(900, 80)
	w.size = Vector2(640, 600)
	await process_frame
	await process_frame
	var app = w.content
	for c in ["ls", "cd ..", "ls Documentos", "calc (2+3)*4^2", "data", "eco olá > /Documentos/oi.txt", "ver /Documentos/oi.txt", "rm /Documentos/oi.txt", "atirar 170 3"]:
		app.run(c)
	var nw = d.open_app("nave")
	nw.position = Vector2(140, 200)
	await process_frame
	await process_frame
	var game = nw.content
	var target: Vector2 = app._term.get_global_transform() * Vector2(80, app._term.size.y * 0.55)
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	await create_timer(0.6).timeout
	game.fire()
	await create_timer(0.95).timeout
	app._input.text = "lixeira"
	root.get_texture().get_image().save_png("/home/claude/shots/shell.png")
	PedroPackages.uninstall("shell")
	PedroFS.remove("/Lixeira")
	quit()
