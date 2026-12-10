extends SceneTree
## Loja online: baixa a lista do GitHub (PedroStore), baixa o pacote, confere o
## sha256 e instala. Sem internet, cai para a lista local.
## (No ambiente de testes com proxy, use o argumento -- proxy host porta.)

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var args := OS.get_cmdline_user_args()
	PedroSettings.set_value("loja", "catalogo", StoreApp.DEFAULT_CATALOG)
	if PedroPackages.installed_version("tinta") != "":
		PedroPackages.uninstall("tinta")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var sw = d.open_app("loja")
	var store = sw.content
	if args.size() >= 3 and args[0] == "proxy":
		store._http.set_http_proxy(args[1], int(args[2]))
		store._http.set_https_proxy(args[1], int(args[2]))
		store.load_catalog()
	for i in 100:
		await create_timer(0.1).timeout
		if not store.catalog.is_empty() or store.offline: break
	_ok("lista baixada do GitHub (online)", not store.offline and store.catalog.size() >= 1 and store._source.text.contains("online"))
	store.select_app("tinta")
	store._on_action()
	for i in 150:
		await create_timer(0.1).timeout
		if store._status.text.begins_with("Instalado") or store._status.text.begins_with("Não") or store._status.text.begins_with("Falha"): break
	_ok("pacote baixado do GitHub, sha256 conferido e instalado (%s)" % store._status.text, store._status.text.begins_with("Instalado") and AppRegistry.find("tinta") != null)
	PedroPackages.uninstall("tinta")
	d.refresh_apps()

	# Imagens, também do GitHub
	if PedroPackages.installed_version("imagens") != "":
		PedroPackages.uninstall("imagens")
	var idx: int = store._ids.find("imagens")
	_ok("loja online tem o Imagens", idx >= 0)
	store.select_app("imagens")
	store._on_action()
	for i in 150:
		await create_timer(0.1).timeout
		if store._status.text.begins_with("Instalado") or store._status.text.begins_with("Não") or store._status.text.begins_with("Falha"): break
	_ok("Imagens baixado do GitHub e instalado (%s)" % store._status.text, store._status.text.begins_with("Instalado") and AppRegistry.find("imagens") != null)
	PedroPackages.uninstall("imagens")
	d.refresh_apps()

	# sem internet: endereço que não existe -> lista local
	store.catalog_url = "https://pedroos.invalid/index.json"
	store.load_catalog()
	for i in 100:
		await create_timer(0.1).timeout
		if store.offline: break
	_ok("sem conexão usa a lista que vem com o PedroOS", store.offline and store.catalog.size() >= 1 and store._status.text.contains("Sem conexão"))
	d.close_all()
	print("RESULT fails=", fails)
	quit()
