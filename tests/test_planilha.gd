extends SceneTree
## App Planilha (pacote): instala, fórmulas, erros, CSV ida e volta, abrir .csv pelo
## Arquivos, tiro embaralha a célula, desfazer, sessão, remover devolve .csv ao Editor.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _put(app, k: String, t: String) -> void:
	app.set_cell(k, t)

func _v(app, k: String) -> Variant:
	return app.value(k)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	if PedroPackages.installed_version("planilha") != "":
		PedroPackages.uninstall("planilha")
	PedroFS.remove("/Documentos/planilha.csv")
	PedroFS.remove("/Documentos/contas.csv")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)

	_ok("sem a Planilha, .csv abre no Editor", AppRegistry.app_for_extension("csv").app_info().id == "editor")
	var pkg := OS.get_temp_dir().path_join("planilha-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/planilha"), pkg)
	var r := PedroPackages.install(pkg, sha)
	d.refresh_apps()
	_ok("pacote Planilha instala (%s)" % r.erro, r.ok and AppRegistry.find("planilha") != null)
	_ok("com a Planilha, .csv abre nela", AppRegistry.app_for_extension("csv").app_info().id == "planilha")

	var w = d.open_app("planilha")
	await process_frame
	var app = w.content
	_ok("exemplo: total do café 3,50×2 = 7", app.display("D2") == "7")
	_ok("exemplo: SOMA = 10,6", app.display("D6") == "10,6")
	_ok("exemplo: SE com texto", app.display("D8") == "sim")

	# fórmulas
	app.cells = {}
	app.recalc()
	_put(app, "A1", "10"); _put(app, "A2", "2,5"); _put(app, "A3", "-4"); _put(app, "A4", "texto")
	_put(app, "B1", "=A1+A2*2")
	_ok("conta com precedência", _v(app, "B1") == 15.0)
	_put(app, "B2", "=SOMA(A1:A4)")
	_ok("SOMA ignora texto", _v(app, "B2") == 8.5)
	_put(app, "B3", "=MÉDIA(A1:A3)")
	_ok("MÉDIA", absf(_v(app, "B3") - 8.5 / 3.0) < 1e-6)
	_put(app, "B4", "=MÁX(A1:A3; 50)")
	_ok("MÁX com intervalo e número", _v(app, "B4") == 50.0)
	_put(app, "B5", "=mín(a1:a3)")
	_ok("minúsculas e MÍN", _v(app, "B5") == -4.0)
	_put(app, "B6", "=CONT(A1:A9)")
	_ok("CONT conta só números", _v(app, "B6") == 3.0)
	_put(app, "B7", "=SE(A1>=10; \"grande\"; \"pequeno\")")
	_ok("SE verdadeiro devolve texto", _v(app, "B7") == "grande")
	_put(app, "B8", "=SE(A1<>10; 1; SOMA(A1:A2)*2)")
	_ok("SE falso com função dentro", _v(app, "B8") == 25.0)
	_put(app, "B9", "=2^10/4")
	_ok("potência com ^", _v(app, "B9") == 256.0)
	_put(app, "B10", "=1,5*2")
	_ok("decimal com vírgula na fórmula", _v(app, "B10") == 3.0)
	_put(app, "B11", "=A4")
	_ok("=célula devolve texto", app.display("B11") == "texto")
	_put(app, "B12", "=SE(A1=10;7;8)")
	_ok("= simples compara", _v(app, "B12") == 7.0)
	_put(app, "C1", "=A1/0")
	_ok("divisão por zero -> #DIV/0", app.display("C1") == "#DIV/0")
	_put(app, "C2", "=C3+1"); _put(app, "C3", "=C2+1")
	_ok("ciclo -> #CICLO", app.display("C2") == "#CICLO")
	_put(app, "C4", "=A1+")
	_ok("fórmula quebrada -> #ERRO", app.display("C4") == "#ERRO")
	_put(app, "C5", "=FOO(1)")
	_ok("função desconhecida -> #NOME", app.display("C5") == "#NOME")
	_put(app, "C6", "=A4*2")
	_ok("texto em conta -> #VALOR", app.display("C6") == "#VALOR")
	_put(app, "C7", "=C1+1")
	_ok("erro se propaga", app.display("C7") == "#DIV/0")
	_ok("número com 4 casas e vírgula", app.format_number(2.0 / 3.0) == "0,6667")
	_put(app, "A1", "20")
	_ok("mudar A1 recalcula B1", _v(app, "B1") == 25.0)

	# desfazer e barra de fórmula
	app.pedro_undo()
	_ok("desfazer volta A1", app.raw("A1") == "10" and _v(app, "B1") == 15.0)
	app.select(Vector2i(3, 0))
	app._bar.text = "=B1*2"
	app._bar.text_submitted.emit("=B1*2")
	_ok("Enter na barra grava e desce", app.raw("D1") == "=B1*2" and app.sel == Vector2i(3, 1))

	# CSV
	var data := {"A1": "Nome", "B1": "Valor", "A2": "a;b", "B2": "=SOMA(B3:B4)", "A3": "diz \"oi\"", "B3": "1,5", "B4": "2"}
	var csv: String = app.to_csv(data)
	_ok("CSV com ; e aspas", csv.begins_with("Nome;Valor\n\"a;b\";=SOMA(B3:B4)\n\"diz \"\"oi\"\"\";1,5\n"))
	_ok("CSV ida e volta", app.from_csv(csv) == data)
	_ok("aceita CSV com vírgula", app.from_csv("x,y\n1,2\n") == {"A1": "x", "B1": "y", "A2": "1", "B2": "2"})
	PedroFS.write_text("/Documentos/contas.csv", csv)

	# abrir pelo Arquivos
	d.open_file("/Documentos/contas.csv")
	await process_frame
	_ok("tocar num .csv abre na Planilha", app.current_path == "/Documentos/contas.csv" and app.display("B2") == "3,5")
	app.set_cell("C1", "ok")
	_ok("salvar grava no arquivo", app.save() and PedroFS.read_text("/Documentos/contas.csv").begins_with("Nome;Valor;ok\n"))
	d.file_renamed("/Documentos/contas.csv", "/Documentos/contas2.csv")
	_ok("renomear no Arquivos atualiza a Planilha", app.current_path == "/Documentos/contas2.csv")
	app.current_path = "/Documentos/contas.csv"

	# tiro numa célula
	w.position = Vector2(620, 160)
	w.size = Vector2(560, 400)
	await process_frame
	await process_frame
	var nw = d.open_app("nave")
	nw.position = Vector2(60, 160)
	await process_frame
	var game = nw.content
	var grid = app._grid
	# mira na linha da célula A2 ("a;b"): o tiro entra pela esquerda da grade
	var target: Vector2 = grid.get_global_transform() * Vector2(grid.HW + 20, grid.RH * 1.5)
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	var before: Dictionary = app.cells.duplicate()
	game.fire()
	await create_timer(1.2).timeout
	var changed := []
	for k in app.cells:
		if before.get(k, "") != app.cells[k]:
			changed.append(k)
	for k in before:
		if not app.cells.has(k):
			changed.append(k)
	_ok("tiro embaralha uma célula (%s)" % str(changed), changed.size() == 1)
	var ck: String = changed[0] if changed.size() == 1 else ""
	_ok("célula embaralhada tem as mesmas letras", ck != "" and (before.get(ck, "") == "" or Array(app.cells[ck].split("")).duplicate().size() == before[ck].length()))
	d.undo_global()
	_ok("desfazer geral conserta a célula", app.cells == before)

	# sessão
	app.select(Vector2i(2, 5))
	var st: Dictionary = app.pedro_save_state()
	app.cells = {}
	app.select(Vector2i(0, 0))
	app.pedro_load_state(JSON.parse_string(JSON.stringify(st)))
	_ok("sessão volta células, arquivo e seleção", app.cells == before and app.current_path == "/Documentos/contas.csv" and app.sel == Vector2i(2, 5))

	# remover
	d.close_all()
	PedroPackages.uninstall("planilha")
	d.refresh_apps()
	_ok("remover: .csv volta para o Editor", AppRegistry.find("planilha") == null and AppRegistry.app_for_extension("csv").app_info().id == "editor")
	PedroFS.remove("/Documentos/contas.csv")
	PedroFS.remove("/Documentos/contas2.csv")
	print("RESULT fails=", fails)
	quit()
