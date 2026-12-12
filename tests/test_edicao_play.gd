extends SceneTree
## Edição "Nave para a Play" (PedroEdition.force): abre direto na Nave em tela
## cheia, sem ícones, barra, atualizador nem loja; instala sozinha os grupos
## que vêm no app; chat só com falas rápidas; filtro de nomes.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var had := PedroPackages.installed_version("missoes2") != ""
	if had:
		PedroPackages.uninstall("missoes2")
	PedroEdition.force = true
	_ok("edição Play ligada", PedroEdition.play())
	var d = load("res://main.tscn").instantiate()
	root.add_child(d)
	for i in 4:
		await process_frame
	_ok("Grupo 2 instalado sozinho (do próprio app)", PedroGroups.installed("missoes2"))
	_ok("sem atualizador", d.updater == null)
	_ok("sem barra de tarefas", not d._taskbar.visible and d.bar_h() == 0.0)
	_ok("sem ícones", d.icons_layer.get_child_count() == 0 and not d.icons_layer.visible)
	var w = d._open.get("nave")
	_ok("Nave aberta", w != null)
	_ok("Nave em tela cheia", w != null and w.maximized and w.size.is_equal_approx(d.size))
	_ok("sem barra de título (nem botões)", w != null and w._buttons.is_empty() and w.content.position == Vector2.ZERO and w.content.size.is_equal_approx(w.size))
	_ok("sem direcional nem botão FOGO", not d.pad_enabled())
	var title = w.content.title
	_ok("tela inicial tem botão Sair", title != null and title.quit_button != null)
	PedroEdition.ask_quit(d)
	PedroEdition.ask_quit(d)
	var dlgs = d.get_children().filter(func(c): return c is ConfirmationDialog and c.name == "SairDaNave")
	_ok("Sair pergunta antes (uma pergunta só)", dlgs.size() == 1 and dlgs[0].visible)
	if dlgs.size():
		dlgs[0].canceled.emit()
	await process_frame
	_ok("Continuar jogando fecha a pergunta", d.get_children().filter(func(c): return c is ConfirmationDialog and c.name == "SairDaNave").is_empty())
	_ok("voltar do Android não fecha direto", not quit_on_go_back)
	d.minimize_window(w)
	_ok("não minimiza", not w.minimized)
	d.toggle_maximize(w)
	_ok("não sai da tela cheia", w.maximized)
	_ok("menu do fundo não abre", (func():
		d.open_ctx_menu(Vector2(10, 10))
		return not d.ctx_menu.visible).call())
	_ok("grupos que a loja tem mas o app não trouxe não aparecem", PedroMission.known_packs().all(func(k): return Array(DirAccess.get_files_at("res://loja")).any(func(f): return f.begins_with(str(k.id) + "-") and f.ends_with(".pedroapp"))))
	var r = await PedroGroups.ensure("missoes9", d)
	_ok("nunca baixa da internet (%s)" % r, "Play Store" in str(r))

	# --- missão: sem desktop => presentes por onda
	var world: PedroWorld = d.world
	await world.start_mission(w.content, 0)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	_ok("missão conta como 'sem desktop'", world.mission != null and world.mission.no_desktop())
	world.dock_ship()
	await process_frame
	_ok("depois da missão os ícones continuam escondidos", not d.icons_layer.visible)

	# --- falas
	_ok("fala rápida passa", PedroChat.clean("Valeu!") == "Valeu!")
	_ok("texto livre não passa (nem enviado nem recebido)", PedroChat.clean("oi tudo bem") == "")

	# --- nomes
	_ok("nome comum fica", PedroPlacar.clean_name("Rolando") == "Rolando" and PedroPlacar.clean_name("Fagundes") == "Fagundes")
	_ok("palavrão vira Piloto", PedroPlacar.clean_name("p0rr4 louca") == "Piloto" and PedroPlacar.clean_name("Sr Puta") == "Piloto")
	PedroEdition.force = false
	_ok("fora da Play o texto livre volta", PedroChat.clean("oi tudo bem") == "oi tudo bem")
	_ok("fora da Play o nome não é filtrado", PedroPlacar.clean_name("p0rr4") == "p0rr4")

	if not had:
		PedroPackages.uninstall("missoes2")
	var fails := 0
	for l in out:
		print(l)
		if l.begins_with("FAIL"):
			fails += 1
	print("RESULT fails=%d" % fails)
	quit(1 if fails else 0)
