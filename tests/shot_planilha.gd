extends SceneTree
## Captura de tela da Planilha (não é teste): xvfb-run ... -s res://tests/shot_planilha.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if PedroPackages.installed_version("planilha") == "":
		var pkg := OS.get_temp_dir().path_join("planilha-shot.pedroapp")
		var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/planilha"), pkg)
		PedroPackages.install(pkg, sha)
	PedroFS.remove("/Documentos/planilha.csv")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.refresh_apps()
	var w = d.open_app("planilha")
	w.position = Vector2(820, 150)
	await process_frame
	var app = w.content
	app.select(Vector2i(3, 5))
	var nw = d.open_app("nave")
	nw.position = Vector2(140, 200)
	await process_frame
	var game = nw.content
	var grid = app._grid
	var target: Vector2 = grid.get_global_transform() * Vector2(grid.HW + 20, grid.RH * 2.5)
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	game.fire()
	await create_timer(1.05).timeout
	app.select(Vector2i(3, 5))
	await create_timer(0.25).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/planilha.png")
	PedroPackages.uninstall("planilha")
	quit()
