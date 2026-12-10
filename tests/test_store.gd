extends SceneTree
## Etapa 9: pacotes .pedroapp, PedroStore, instalação manual, permissões, remover.
## Fases (processos separados, como reiniciar o PedroOS):
##   -- 1  instala e testa tudo   |   -- 2  depois de reiniciar   |   -- 3  depois de remover

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _rm_tree(p: String) -> void:
	var d := DirAccess.open(p)
	if d == null: return
	for f in d.get_files(): DirAccess.remove_absolute(p.path_join(f))
	for s in d.get_directories(): _rm_tree(p.path_join(s))
	DirAccess.remove_absolute(p)

func _desktop():
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	return d

## Pacote de teste feito na hora (para casos de erro e permissões).
func _make_pkg(id: String, extra: Dictionary, out: String) -> String:
	var dir := OS.get_temp_dir().path_join("pedroapp_" + id)
	DirAccess.make_dir_recursive_absolute(dir)
	var m := {"id": id, "nome": id.capitalize(), "versao": "1.0", "autor": "teste", "descricao": "",
		"godot": "%d.%d" % [Engine.get_version_info().major, Engine.get_version_info().minor],
		"principal": "res://apps/%s/main.gd" % id, "permissoes": []}
	m.merge(extra, true)
	var f := FileAccess.open(dir.path_join("app.json"), FileAccess.WRITE); f.store_string(JSON.stringify(m)); f.close()
	f = FileAccess.open(dir.path_join("main.gd"), FileAccess.WRITE)
	f.store_string('extends Control\nstatic func app_info() -> Dictionary:\n\treturn {"id": "%s", "title": "%s", "size": Vector2(300, 200), "interaction": 2}\nstatic func draw_icon(ci: CanvasItem, c: Vector2) -> void:\n\tci.draw_circle(c, 15, Color.ORANGE)\n' % [id, id.capitalize()])
	f.close()
	return PedroPackages.build_package(dir, out)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var phase := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "1"
	if phase == "1":
		await _phase1()
	elif phase == "2":
		await _phase2()
	else:
		await _phase3()
	print("RESULT fails=", fails)
	quit()

func _phase1() -> void:
	_rm_tree("user://apps")
	PedroSettings.set_value("loja", "catalogo", StoreApp.LOCAL_CATALOG)   # sem depender da internet
	var d = await _desktop()
	var tmp := OS.get_temp_dir()

	# validação
	_ok("sem app.json: recusa", PedroPackages.validate({}) != "")
	_make_pkg("editor", {}, tmp.path_join("x1.pedroapp"))
	_ok("id de app do sistema: recusa", PedroPackages.install(tmp.path_join("x1.pedroapp")).erro.contains("sistema"))
	_make_pkg("velho", {"godot": "3.5"}, tmp.path_join("x2.pedroapp"))
	_ok("Godot de outra versão: recusa", PedroPackages.install(tmp.path_join("x2.pedroapp")).erro.contains("Godot"))
	_make_pkg("fora", {"principal": "res://scripts/core/desktop.gd"}, tmp.path_join("x3.pedroapp"))
	_ok("script fora da pasta do app: recusa", not PedroPackages.install(tmp.path_join("x3.pedroapp")).ok)
	_ok("sha256 errado: recusa", PedroPackages.install("res://loja/tinta-1.0.pedroapp", "00").erro.contains("sha256"))

	# loja
	var sw = d.open_app("loja")
	await process_frame
	var store = sw.content
	_ok("PedroStore lista os apps do catálogo (Tinta primeiro)", store.catalog.size() >= 2 and store.list.get_item_text(store._ids.find("tinta")).begins_with("Tinta"))
	_ok("mostra as permissões", store._details.text.contains("World") and store._action.text == "Instalar")
	var icons0: int = d.get_icons().size()
	store._on_action()
	await process_frame
	_ok("instalou: %s" % store._status.text, store._status.text.begins_with("Instalado"))
	_ok("ícone novo no desktop", d.get_icons().size() == icons0 + 1)
	_ok("no menu e com canal de som", d._menu.get_item_text(d._menu.get_item_index(d.Menu.APP_BASE + AppRegistry.all().size() - 1)) == "Abrir Tinta" and AudioServer.get_bus_index("App:tinta") != -1)
	_ok("loja marca [instalado]", store.list.get_item_text(store._ids.find("tinta")).contains("[instalado]") and store._action.disabled)

	# usar a Tinta: World + desfazer
	d.open_app("nave")
	var tw = d.open_app("tinta")
	await process_frame
	var nv = d._open["nave"]
	nv.position = Vector2(100, 60); tw.position = Vector2(760, 200)
	await process_frame
	_ok("Tinta com permissão world fica em WORLD", tw.interaction == PedroWorld.Interaction.WORLD and not tw.interaction_locked)
	var game = nv.content
	var target: Vector2 = tw.content.get_global_rect().get_center()
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	game.fire()
	await create_timer(0.9).timeout
	_ok("tiro deixou mancha de tinta", tw.content.strokes.size() == 1 and tw.content.strokes[0].has("splat"))
	d.undo_global()
	_ok("desfazer geral tira a mancha", tw.content.strokes.is_empty())

	# instalação manual pelo Arquivos + permissão travada
	_make_pkg("carimbo", {}, ProjectSettings.globalize_path(PedroFS.real("/Documentos/carimbo.pedroapp")))
	var fw = d.open_app("arquivos")
	fw.content.go_to("/Documentos")
	var idx := -1
	for i in fw.content.list.item_count:
		var e = fw.content.list.get_item_metadata(i)
		if e and e.name == "carimbo.pedroapp": idx = i
	fw.content._open_index(idx)
	await process_frame
	_ok("tocar no .pedroapp abre a loja com aviso", store._local_pkg != "" and store._details.text.contains("confia") and store._action.text == "Instalar")
	store._on_action()
	await process_frame
	var cw = d.open_app("carimbo")
	await process_frame
	_ok("app sem permissão world: NONE e travado", cw != null and cw.interaction == PedroWorld.Interaction.NONE and cw.interaction_locked)
	cw.cycle_interaction()
	_ok("etiqueta não muda", cw.interaction == PedroWorld.Interaction.NONE)

	# remover e reinstalar na mesma sessão
	var n: int = d.get_icons().size()
	PedroPackages.uninstall("carimbo")
	d.refresh_apps()
	await process_frame
	_ok("remover: ícone some e janela fecha", d.get_icons().size() == n - 1 and not d._open.has("carimbo"))
	_ok("reinstalar na mesma sessão funciona", PedroPackages.install(PedroFS.real("/Documentos/carimbo.pedroapp")).ok and AppRegistry.find("carimbo") != null)
	PedroPackages.uninstall("carimbo")
	PedroFS.remove("/Documentos/carimbo.pedroapp")
	d.close_all()
	d.save_session()

func _phase2() -> void:
	var d = await _desktop()
	_ok("depois de reiniciar a Tinta continua instalada", AppRegistry.find("tinta") != null and d.package_errors.is_empty())
	_ok("carimbo removido não volta", AppRegistry.find("carimbo") == null)
	var tw = d.open_app("tinta")
	await process_frame
	_ok("Tinta abre depois de reiniciar", tw != null and tw.content.has_method("on_world_hit"))
	d.close_all()
	var store = d.open_app("loja").content
	store._on_remove()
	_ok("remover pela loja", AppRegistry.find("tinta") == null and store._status.text.begins_with("Removido"))
	d.close_all()

func _phase3() -> void:
	var d = await _desktop()
	_ok("Tinta não volta após remover", AppRegistry.find("tinta") == null)
	PedroSettings.set_value("loja", "catalogo", StoreApp.DEFAULT_CATALOG)
	_ok("arquivos do pacote apagados", not FileAccess.file_exists("user://apps/tinta/1.0.pck"))
	d.close_all()
