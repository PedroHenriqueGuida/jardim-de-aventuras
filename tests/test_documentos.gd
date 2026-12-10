extends SceneTree
## App Documentos (pacote): instala, Markdown -> formatado, .docx -> texto, editar,
## salvar, abrir pelo Arquivos, tiro queima o papel / arranca palavra, desfazer, sessão.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	if PedroPackages.installed_version("documentos") != "":
		PedroPackages.uninstall("documentos")
	for f in ["/Documentos/Bem-vindo.md", "/Documentos/teste.docx", "/Documentos/teste.md", "/Documentos/notas.md"]:
		PedroFS.remove(f)
	DirAccess.remove_absolute("user://app_documentos.cfg")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)

	_ok("sem o app, .md abre no Editor", AppRegistry.app_for_extension("md").app_info().id == "editor")
	var pkg := OS.get_temp_dir().path_join("documentos-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/documentos"), pkg)
	var r := PedroPackages.install(pkg, sha)
	d.refresh_apps()
	_ok("pacote Documentos instala (%s)" % r.erro, r.ok and AppRegistry.find("documentos") != null)
	_ok("com o app, .md e .docx abrem nele", AppRegistry.app_for_extension("md").app_info().id == "documentos" and AppRegistry.app_for_extension("docx").app_info().id == "documentos")

	var w = d.open_app("documentos")
	w.position = Vector2(640, 120)
	w.size = Vector2(560, 480)
	await process_frame
	await process_frame
	var app = w.content
	_ok("primeira vez cria Bem-vindo.md e abre", PedroFS.exists("/Documentos/Bem-vindo.md") and app.current_path == "/Documentos/Bem-vindo.md")
	var shown: String = app._page.get_parsed_text()
	_ok("Markdown aparece sem os símbolos", shown.contains("Bem-vindo ao Documentos") and not shown.contains("# Bem") and not shown.contains("**"))
	_ok("tabela aparece", shown.contains("Planilha") and shown.contains(".csv"))

	# conversor
	var bb: String = app.md_to_bbcode("## Título\nTexto **forte** e *leve* e `x[1]` e [site](https://a.b)\n- item\n  - sub\n1. um\n> cita\n---")
	_ok("título com tamanho", bb.contains("[font_size=21][b]Título[/b][/font_size]"))
	_ok("negrito e itálico", bb.contains("[b]forte[/b]") and bb.contains("[i]leve[/i]"))
	_ok("código protege colchete", bb.contains("[code]x[lb]1][/code]"))
	_ok("link", bb.contains("[url=https://a.b]site[/url]"))
	_ok("lista com recuo", bb.contains("[indent]•  item[/indent]") and bb.contains("[indent][indent]•  sub"))
	_ok("lista numerada, citação, linha", bb.contains("1.  um") and bb.contains("[i]cita[/i]") and bb.contains("────"))
	_ok("asterisco solto não vira itálico", not app.md_to_bbcode("2 * 3 = 6").contains("[i]"))
	_ok("colchete do texto não vira tag", app.md_to_bbcode("[color=red]oi").begins_with("[lb]color"))

	# .docx
	var docx_src := ProjectSettings.globalize_path("res://tests/media/teste_documento.docx")
	PedroFS.write_bytes("/Documentos/teste.docx", FileAccess.get_file_as_bytes(docx_src))
	var md: String = app.docx_to_markdown(PedroFS.read_bytes("/Documentos/teste.docx"))
	print("--- docx como md ---\n", md, "---")
	_ok("docx: título", md.begins_with("# Relatório da Nave"))
	_ok("docx: negrito, itálico e símbolos", md.contains("**negrito**") and md.contains("*itálico*") and md.contains("& símbolos <ok>."))
	_ok("docx: listas", md.contains("- primeiro item") and md.contains("1. passo um"))
	_ok("docx: tabela", md.contains("| Nome | Pontos |") and md.contains("| Pedro | 42 |"))
	_ok("docx estragado não trava", app.docx_to_markdown(PackedByteArray([1, 2, 3])) == "")

	d.open_file("/Documentos/teste.docx")
	await process_frame
	_ok("tocar num .docx no Arquivos abre formatado", app.current_path == "/Documentos/teste.docx" and app._page.get_parsed_text().contains("Relatório da Nave") and not app._page.get_parsed_text().contains("**"))
	app.toggle_edit()
	_ok("editar um .docx vira cópia .md", app.editing and app.current_path == "/Documentos/teste.md" and app._edit.text.contains("**negrito**"))
	app._edit.text += "\nLinha nova"
	app._edit.text_changed.emit()
	_ok("salvar grava o .md e mantém o .docx", app.save() and PedroFS.read_text("/Documentos/teste.md").ends_with("Linha nova") and PedroFS.exists("/Documentos/teste.docx"))
	app.toggle_edit()
	_ok("Ver volta formatado", not app.editing and app._page.get_parsed_text().contains("Linha nova"))

	# tiro lendo: queima o papel
	PedroFS.write_text("/Documentos/notas.md", "# Notas\n\n" + "Palavra alvo aqui no meio do texto.\n\n".repeat(12))
	app.open_file("/Documentos/notas.md")
	await process_frame
	await process_frame
	var nw = d.open_app("nave")
	nw.position = Vector2(40, 160)
	await process_frame
	var game = nw.content
	var target: Vector2 = app._page.get_global_rect().get_center()
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	game.fire()
	await create_timer(1.2).timeout
	_ok("tiro queima um furo no papel", app.holes.get("/Documentos/notas.md", []).size() == 1)
	var wd: String = app._page.word_at(Vector2(60, 70))
	_ok("acha a palavra sob o ponto (%s)" % wd, wd != "" and not wd.contains(" "))
	d.undo_global()
	_ok("desfazer geral apaga a queimadura", app.holes["/Documentos/notas.md"].is_empty())

	# tiro editando: arranca uma palavra
	app.toggle_edit()
	await process_frame
	await process_frame
	var before: String = app._edit.text
	var tgt2: Vector2 = app._edit.get_global_rect().get_center()
	game.aim = (tgt2 - game.get_global_transform() * game.ship).normalized()
	game.fire()
	await create_timer(1.2).timeout
	_ok("tiro editando arranca uma palavra", app._edit.text.length() < before.length())
	d.undo_global()
	_ok("desfazer devolve a palavra", app._edit.text == before)
	app.toggle_edit()

	# sessão
	app.burn_at(app._page.get_global_rect().get_center())
	var st: Dictionary = JSON.parse_string(JSON.stringify(app.pedro_save_state()))
	app.holes = {}
	app.open_file("/Documentos/Bem-vindo.md")
	app.pedro_load_state(st)
	_ok("sessão volta arquivo e furo", app.current_path == "/Documentos/notas.md" and app.holes.get("/Documentos/notas.md", []).size() == 1)
	d.file_renamed("/Documentos/notas.md", "/Documentos/notas2.md")
	_ok("renomear segue o arquivo e os furos", app.current_path == "/Documentos/notas2.md" and app.holes.has("/Documentos/notas2.md"))

	# remover
	d.close_all()
	PedroPackages.uninstall("documentos")
	d.refresh_apps()
	_ok("remover: .md volta para o Editor", AppRegistry.find("documentos") == null and AppRegistry.app_for_extension("md").app_info().id == "editor")
	for f in ["/Documentos/teste.docx", "/Documentos/teste.md", "/Documentos/notas.md"]:
		PedroFS.remove(f)
	print("RESULT fails=", fails)
	quit()
