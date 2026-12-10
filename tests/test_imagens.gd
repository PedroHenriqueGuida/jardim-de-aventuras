extends SceneTree
## App Imagens (pacote): instala pelo pacote, grade, abrir, zoom, girar, tiro
## trinca o vidro, desfazer, importar, abrir pelo Arquivos, sessão.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	# começa limpo: sem o app, sem imagens, sem a marca do exemplo
	if PedroPackages.installed_version("imagens") != "":
		PedroPackages.uninstall("imagens")
	PedroFS.remove("/Imagens")
	DirAccess.remove_absolute("user://app_imagens.cfg")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)

	var pkg := OS.get_temp_dir().path_join("imagens-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/imagens"), pkg)
	var r := PedroPackages.install(pkg, sha)
	d.refresh_apps()
	_ok("pacote Imagens instala (%s)" % r.erro, r.ok and AppRegistry.find("imagens") != null)
	_ok("abre png/jpg/webp/bmp/svg", AppRegistry.app_for_extension("jpg").app_info().id == "imagens" and AppRegistry.app_for_extension("svg").app_info().id == "imagens")

	var w = d.open_app("imagens")
	await process_frame
	var app = w.content
	_ok("primeira vez: imagem de exemplo em /Imagens", PedroFS.exists("/Imagens/Exemplo PedroOS.png") and app.files.size() == 1)
	_ok("grade com miniatura", app._grid.get_child_count() == 1 and app._grid.get_child(0).texture_normal != null)

	# importar (como se viesse do celular)
	var src := PackedStringArray()
	for f in ["foto_teste.jpg", "desenho_teste.png", "icone_teste.svg", "teste_la.mp3"]:
		src.append(ProjectSettings.globalize_path("res://tests/media/" + f))
	_ok("importa 3 imagens e ignora o mp3", app.import_files(src) == 3 and app.files.size() == 4)

	# visualizador
	w.position = Vector2(700, 150)
	app.open_file("/Imagens/foto_teste.jpg")
	await process_frame
	await process_frame
	_ok("abre a foto (%s)" % app._title.text.strip_edges(), app._viewer.visible and app.image_size() == Vector2(320, 200))
	var z0: float = app.effective_zoom()
	app.zoom_by(1.25)
	_ok("zoom +", absf(app.effective_zoom() - z0 * 1.25) < 0.01 and not app.fit)
	app.rotate_right()
	_ok("girar", app.rotation_steps == 1)
	app.rotation_steps = 0
	app.fit = true
	app.step(1)
	_ok("próxima imagem", app.current != "/Imagens/foto_teste.jpg")
	app.open_file("/Imagens/foto_teste.jpg")
	await process_frame

	# tiro da nave no meio da imagem
	var nw = d.open_app("nave")
	nw.position = Vector2(100, 120)
	await process_frame
	var game = nw.content
	var target: Vector2 = app._viewer.get_global_rect().get_center()
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	game.fire()
	await create_timer(1.0).timeout
	_ok("tiro trinca o vidro na imagem", app.cracks.get("/Imagens/foto_teste.jpg", []).size() == 1)
	var hit_px: Vector2 = app.cracks["/Imagens/foto_teste.jpg"][0].at
	# o tiro vem da esquerda: trinca onde ele ENTRA na foto, na altura do centro
	_ok("trinca onde o tiro entra na foto (%s)" % str(hit_px.round()), Rect2(0, 0, 320, 200).has_point(hit_px) and absf(hit_px.y - 100) < 30 and hit_px.x < 40)
	d.undo_global()
	_ok("desfazer geral conserta o vidro", app.cracks["/Imagens/foto_teste.jpg"].is_empty())

	# abrir pelo Arquivos
	app.show_grid()
	d.open_file("/Imagens/icone_teste.svg")
	await process_frame
	_ok("tocar num .svg no Arquivos abre no Imagens", app.current == "/Imagens/icone_teste.svg" and app._viewer.visible)

	# sessão
	app.rotate_right()
	var st: Dictionary = app.pedro_save_state()
	app.show_grid()
	app.pedro_load_state(st)
	_ok("sessão volta na mesma imagem e giro", app.current == "/Imagens/icone_teste.svg" and app.rotation_steps == 1)

	# remover
	d.close_all()
	PedroPackages.uninstall("imagens")
	d.refresh_apps()
	_ok("remover: some do desktop", AppRegistry.find("imagens") == null)
	print("RESULT fails=", fails)
	quit()
