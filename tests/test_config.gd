extends SceneTree
## Configurações, papel de parede e menu do desktop.

var fails := 0
var d

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _click(pos: Vector2, button := MOUSE_BUTTON_LEFT, pressed := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)

func _texts(m: PopupMenu) -> Array:
	var out := []
	for i in m.item_count:
		out.append(m.get_item_text(i))
	return out

func _new_desktop():
	var nd = load("res://main.tscn").instantiate()
	nd.restore_session = false
	nd.show_boot = false
	root.add_child(nd)
	await process_frame
	nd.set_ui_scale(1.0)
	return nd

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var saved_wall = PedroSettings.get_value("ui", "papel", {"tipo": "tema"})
	var saved_theme = PedroSettings.get_value("ui", "theme", "Noite")
	PedroSettings.set_value("ui", "papel", {"tipo": "tema"})
	d = await _new_desktop()

	# --- menu iniciar
	d._fill_menu()
	var items := _texts(d._menu)
	_ok("menu iniciar tem Configurações", "Configurações" in items)
	_ok("ajustes antigos foram para Ajustes rápidos", "Ajustes rápidos" in items and "Tema: " + PedroTheme.current in _texts(d._quick))
	d._on_menu(d.Menu.SETTINGS)
	await process_frame
	var w = d._open.get("config")
	_ok("app Configurações abre", w != null)
	var app = w.content
	_ok("começa em Aparência", app.section == "Aparência")
	for s in app.SECTIONS:
		app.show_section(s)
		await process_frame
		_ok("seção %s monta" % s, app._body.get_child_count() > 2)

	# --- papel de parede animado
	app.show_section("Aparência")
	await process_frame
	var thumbs: Array = app._body.get_child(1).get_children()
	_ok("miniaturas: tema + 5 animados (%d)" % thumbs.size(), thumbs.size() >= 6)
	thumbs[2].pressed.emit()   # Nebulosa
	await create_timer(1.0).timeout
	_ok("papel animado aplicado", d.wallpaper.spec.tipo == "animado" and d.wallpaper.spec.valor == "nebulosa")
	_ok("cenário animado aparece", d.wallpaper.anim.visible and d.wallpaper.anim.current_theme() == "nebulosa")
	_ok("papel guardado", PedroSettings.get_value("ui", "papel", {}).get("valor", "") == "nebulosa")

	# --- imagem de /Imagens
	if not PedroFS.exists("/Imagens"):
		PedroFS.make_dir("/Imagens")
	var img := Image.create(64, 40, false, Image.FORMAT_RGB8)
	img.fill(Color(0.9, 0.4, 0.1))
	var ipath := "/Imagens/teste papel.png"
	img.save_png(PedroFS.real(ipath))
	app.refresh()
	await process_frame
	thumbs = app._body.get_child(1).get_children()
	var found = null
	for t in thumbs:
		if t.spec.get("valor", "") == ipath:
			found = t
	_ok("imagem de /Imagens aparece nas opções", found != null)
	found.pressed.emit()
	await process_frame
	_ok("imagem vira papel de parede", d.wallpaper.spec.tipo == "imagem" and d.wallpaper.texture != null and not d.wallpaper.anim.visible)
	_ok("imagem importada vira papel", app._after_import([ipath]) == 1 and d.wallpaper.spec.valor == ipath)
	_ok("imagem que não existe volta para o tema", not d.set_wallpaper({"tipo": "imagem", "valor": "/Imagens/nao existe.png"}) and d.wallpaper.spec.tipo == "tema")
	d.set_wallpaper({"tipo": "imagem", "valor": ipath})

	# --- volta depois de religar
	var d2 = await _new_desktop()
	_ok("papel de parede volta ao religar", d2.wallpaper.spec.get("valor", "") == ipath and d2.wallpaper.texture != null)
	d2.queue_free()
	await process_frame

	# --- tema, escala, controle, volume
	app.show_section("Aparência")
	await process_frame
	var theme_row = app._body.get_child(5)
	for b in theme_row.get_children():
		if b.text == "Aurora":
			b.pressed.emit()
	_ok("tema escolhido", PedroTheme.current == "Aurora")
	app.show_section("Controles")
	await process_frame
	for b in app._body.get_child(1).get_children():
		if b.text == "Nunca":
			b.pressed.emit()
	_ok("controle na tela escolhido", d.pad_mode == "desligado")
	for c in app._body.get_children():
		if c is HFlowContainer:
			for b in c.get_children():
				if b.text == "Forte":
					b.pressed.emit()
	_ok("sombra dos jogos ajustável", PedroShadow.strength == 1.0 and float(PedroSettings.get_value("jogo", "sombra", 0)) == 1.0)
	PedroShadow.set_strength(0.75)
	d.set_pad_mode("auto")
	app.show_section("Som")
	await process_frame
	var slider: HSlider = app._body.get_child(1).get_child(0)
	var vol0: float = d.audio.get_volume("Master")
	slider.value = 37
	_ok("volume geral", d.audio.get_volume("Master") == 37.0)
	slider.value = vol0
	app.show_section("Sistema")
	await process_frame
	var sys_txt := ""
	for c in app._body.get_children():
		if c is Label:
			sys_txt += c.text + " | "
	_ok("sistema mostra versão (%s)" % sys_txt.substr(0, 80), sys_txt.contains(PedroUpdate.VERSION))
	w.closed.emit()
	await process_frame

	# --- menu do desktop
	var empty := Vector2(700, 300)
	_click(empty, MOUSE_BUTTON_RIGHT, true)
	_click(empty, MOUSE_BUTTON_RIGHT, false)
	await process_frame
	_ok("botão direito no fundo abre o menu do desktop", d.ctx_menu.visible)
	var ctx := _texts(d.ctx_menu)
	_ok("menu do desktop tem os itens (%s)" % [ctx], "Papel de parede" in ctx and "Configurações" in ctx and "Novo arquivo de texto" in ctx and "Abrir Arquivos" in ctx and "Sobre o PedroOS" in ctx)
	_ok("terminal: abrir ou instalar", "Abrir terminal" in ctx or "Instalar terminal (PedroStore)" in ctx)
	_ok("submenu de papel de parede", d._ctx_wall.item_count >= 8 and d._ctx_wall.get_item_text(1) == "Pântano (animado)")
	d.ctx_menu.hide()
	# toque longo
	_click(empty, MOUSE_BUTTON_LEFT, true)
	await create_timer(0.75).timeout
	_ok("dedo parado no fundo abre o menu", d.ctx_menu.visible)
	_click(empty, MOUSE_BUTTON_LEFT, false)
	d.ctx_menu.hide()
	await process_frame
	_click(empty, MOUSE_BUTTON_LEFT, true)
	await create_timer(0.2).timeout
	var mm := InputEventMouseMotion.new()
	mm.position = empty + Vector2(60, 0)
	mm.global_position = mm.position
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(mm)
	await create_timer(0.7).timeout
	_ok("arrastar não abre o menu", not d.ctx_menu.visible)
	_click(empty + Vector2(60, 0), MOUSE_BUTTON_LEFT, false)
	await process_frame
	# ações
	d._on_ctx(d.Ctx.WALL_ANIM + 4)
	_ok("menu troca para Cristal animado", d.wallpaper.spec.get("valor", "") == "cristal")
	d._on_ctx(d.Ctx.WALL_THEME)
	_ok("menu volta para cores do tema", d.wallpaper.spec.tipo == "tema")
	var path: String = d.new_text_file()
	await process_frame
	_ok("novo arquivo de texto criado e aberto", PedroFS.exists(path) and d._open.has("editor"))
	d._on_ctx(d.Ctx.ABOUT)
	await process_frame
	_ok("Sobre abre Configurações em Sistema", d._open.has("config") and d._open["config"].content.section == "Sistema")
	d._on_ctx(d.Ctx.FILES)
	await process_frame
	_ok("Abrir Arquivos", d._open.has("arquivos"))

	PedroFS.remove(path)
	PedroFS.remove(ipath)
	d.set_color_theme(saved_theme)
	PedroSettings.set_value("ui", "papel", saved_wall)
	print("RESULT fails=", fails)
	quit(1 if fails else 0)
