extends SceneTree
## Gerador de Imagens (pacote): estilos, cores, salvar em /Imagens, tiro muta, desfazer.

var fails := 0
var d

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _variety(img: Image) -> int:
	var seen := {}
	for y in range(0, img.get_height(), 7):
		for x in range(0, img.get_width(), 7):
			seen[img.get_pixel(x, y).to_html(false).substr(0, 4)] = true
	return seen.size()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	var id := "gerador"
	if PedroPackages.installed_version(id) != "":
		PedroPackages.uninstall(id)
	var pkg := OS.get_temp_dir().path_join("gerador-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/gerador"), pkg)
	var r := PedroPackages.install(pkg, sha)
	_ok("instala (%s)" % r.erro, r.ok)
	d.refresh_apps()
	var w = d.open_app(id)
	_ok("abre", w != null)
	w.position = Vector2(600, 80)
	w.set_window_size(Vector2(600, 520))
	await process_frame
	await process_frame
	var app = w.content
	# gera aos poucos sozinho
	app.generate(42)
	await create_timer(0.3).timeout
	_ok("gera progressivamente (linha %d)" % app.row, app.row > 0)
	var guard := 0
	while not app.is_ready() and guard < 400:
		await process_frame
		guard += 1
	_ok("termina sozinho", app.is_ready())

	var imgs := {}
	for i in app.STYLES.size():
		app.style_i = i
		var t0 := Time.get_ticks_msec()
		app.generate(1000 + i)
		app.finish_now()
		var ms := Time.get_ticks_msec() - t0
		var v := _variety(app.image)
		_ok("estilo %s tem detalhe (%d tons, %d ms)" % [app.style_id(), v, ms], v > 25)
		imgs[app.style_id()] = app.image.get_data()
	_ok("6 estilos diferentes entre si", imgs.values().map(func(b): return hash(b)).reduce(func(acc, h): return acc if acc.has(h) else acc + [h], []).size() == 6)

	# mesma semente = mesma imagem; cores trocam sem trocar o desenho
	app.style_i = 0
	app.palette_i = 0
	app.generate(7)
	app.finish_now()
	var a1: PackedByteArray = app.image.get_data()
	app.generate(7)
	app.finish_now()
	_ok("mesma semente repete a imagem", app.image.get_data() == a1)
	app.next_palette()
	app.finish_now()
	_ok("Cores troca a paleta e mantém a semente", app.seed == 7 and app.palette_i == 1 and app.image.get_data() != a1)
	_ok("Gerar guarda a anterior no desfazer", app.pedro_can_undo())
	app.pedro_undo()
	_ok("desfazer volta a imagem anterior", app.image.get_data() == a1 and app.palette_i == 0)
	app.next_style()
	_ok("Estilo avança", app.style_i == 1)
	app.finish_now()

	# salvar em /Imagens
	var path: String = app.save_image()
	_ok("salva em /Imagens (%s)" % path, path.begins_with("/Imagens/") and PedroFS.exists(path))
	var back := Image.load_from_file(PedroFS.real(path))
	_ok("arquivo salvo é a imagem", back != null and back.get_width() == app.W and back.get_height() == app.H)
	_ok("rótulo mostra onde salvou", app._info.text.contains("/Imagens/"))

	# tiro do World muta a imagem
	var nw = d.open_app("nave")
	nw.position = Vector2(20, 200)
	await process_frame
	await process_frame
	var game = nw.content
	var before: PackedByteArray = app.image.get_data()
	var target: Vector2 = app._view.image_rect_global().get_center()
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	game.fire()
	await create_timer(1.2).timeout
	_ok("tiro muta a imagem", app.image.get_data() != before)
	app.pedro_undo()
	_ok("desfazer conserta a mutação", app.image.get_data() == before)
	_ok("tiro fora da imagem não muta", not app.accepts_world_hit(app._view.get_global_rect().position + Vector2(1, 1)) or app._view.image_rect().position == Vector2.ZERO)

	# sessão
	var st: Dictionary = JSON.parse_string(JSON.stringify(app.pedro_save_state()))
	var img_s: PackedByteArray = app.image.get_data()
	app.generate(999)
	app.finish_now()
	app.pedro_load_state(st)
	app.finish_now()
	_ok("sessão restaura estilo, cores e semente", app.image.get_data() == img_s)

	PedroFS.remove(path)
	d.close_all()
	PedroPackages.uninstall(id)
	print("RESULT fails=", fails)
	quit(1 if fails else 0)
