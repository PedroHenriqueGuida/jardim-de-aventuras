extends SceneTree
## Ícones do desktop nunca ficam um em cima do outro: com muitos apps e zoom grande
## eles diminuem até caber; o que não couber vai para as casas embaixo do controle.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _overlaps(d) -> int:
	var n := 0
	var ics = d.get_icons()
	for i in ics.size():
		for j in range(i + 1, ics.size()):
			if ics[i].get_global_rect().grow(-1).intersects(ics[j].get_global_rect().grow(-1)):
				n += 1
	return n

func _inside(d) -> bool:
	var a: Rect2 = d.work_area()
	for ic in d.get_icons():
		if not a.grow(1).encloses(ic.get_global_rect()):
			return false
	return true

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var ids := ["tinta", "imagens", "planilha", "documentos", "shell", "breakout"]
	for id in ids:
		if PedroPackages.installed_version(id) != "": PedroPackages.uninstall(id)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_pad_mode("ligado")
	d.set_ui_scale(1.0)
	await process_frame
	for id in ids:
		var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://loja/index.json"))
		var f := ""
		for a in cat.apps:
			if a.id == id:
				f = "res://loja/" + a.pacote
		PedroPackages.install(ProjectSettings.globalize_path(f), "")
		d.refresh_apps()
	await process_frame
	_ok("ícones dos apps da loja + os de fábrica", d.get_icons().size() == AppRegistry.all().size() and ids.all(func(i): return AppRegistry.find(i) != null))
	var last_k := 2.0
	for sc in [1.0, 1.5, 2.0, 2.5, 3.0]:
		d.set_ui_scale(sc)
		await process_frame
		await process_frame
		var k: float = d.get_icons()[0].base_scale
		_ok("zoom %d%%: nenhum ícone em cima de outro (tamanho %.2f)" % [sc * 100, k], _overlaps(d) == 0)
		_ok("zoom %d%%: todos dentro da área" % (sc * 100), _inside(d))
		_ok("zoom %d%%: quanto maior o zoom, menor (ou igual) o ícone" % (sc * 100), k <= last_k)
		last_k = k
	d.set_ui_scale(1.0)
	await process_frame
	await process_frame
	_ok("zoom normal: tamanho cheio", d.get_icons()[0].base_scale == 1.0)
	# o tiro no ícone diminuído volta ao tamanho dele, não ao cheio
	d.set_ui_scale(3.0)
	await process_frame
	await process_frame
	var ic = d.get_icons()[3]
	var k3: float = ic.base_scale
	ic.on_world_hit(ic.get_global_rect().get_center(), Vector2.RIGHT)
	await create_timer(1.0).timeout
	_ok("ícone atingido volta ao tamanho diminuído", is_equal_approx(ic.scale.x, k3) and k3 < 1.0)
	d.set_ui_scale(1.0)
	d.set_pad_mode("auto")
	await process_frame
	await process_frame

	# arrastar ícones
	d.reset_icon_positions()
	await process_frame
	var ics: Array = d.get_icons()
	var a = ics[0]
	var b = ics[5]
	var a_pos: Vector2 = a.position
	var b_pos: Vector2 = b.position
	var far: String = d._icon_cells.free[-1]
	var far_pos: Vector2 = d._icon_cells.pos[far]
	_ok("existe casa vazia no fim da grade", not ics.any(func(ic): return ic.position.distance_to(far_pos) < 1.0))
	# arrasto de verdade com eventos (mouse): aperta, anda, solta
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	Input.warp_mouse(a.get_global_rect().get_center())
	a._gui_input(press)
	a._press_global = a.get_global_rect().get_center()
	a._grab = a._press_global - a.global_position
	var target: Vector2 = d.icons_layer.get_global_transform() * (far_pos + DesktopIcon.SIZE / 2.0)
	# o arrasto segue o mouse; aqui movemos direto o ponto "do mouse"
	a.global_position = target - a._grab
	a.dragging = true
	a._pressed = true
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT
	rel.pressed = false
	a._gui_input(rel)
	await process_frame
	_ok("soltar numa casa vazia: o ícone fica lá", a.position.distance_to(far_pos) < 1.0)
	_ok("posição gravada nas configurações", PedroSettings.get_value("ui", "icones", {}).has(a.app_id))
	# soltar em cima de outro: troca
	d.icon_dropped(a, b.get_global_rect().get_center())
	await process_frame
	_ok("soltar em cima de outro ícone: os dois trocam", a.position.distance_to(b_pos) < 1.0 and b.position.distance_to(far_pos) < 1.0)
	# continua depois de reabrir o PedroOS
	var saved_a: Vector2 = a.position
	var saved_b: Vector2 = b.position
	var a_id: String = a.app_id
	var b_id: String = b.app_id
	d.queue_free()
	await process_frame
	var d2 = load("res://main.tscn").instantiate()
	d2.restore_session = false
	d2.show_boot = false
	root.add_child(d2)
	await process_frame
	await process_frame
	var a2 = d2.get_icons().filter(func(ic): return ic.app_id == a_id)[0]
	var b2 = d2.get_icons().filter(func(ic): return ic.app_id == b_id)[0]
	_ok("depois de reabrir, os ícones estão onde a pessoa deixou", a2.position.distance_to(saved_a) < 1.0 and b2.position.distance_to(saved_b) < 1.0)
	_ok("nenhum ícone em cima de outro depois de arrastar", _overlaps(d2) == 0)
	d2._on_menu(d2.Menu.ICONS_RESET)
	await process_frame
	_ok("Arrumar ícones volta ao automático", PedroSettings.get_value("ui", "icones", {}).is_empty() and a2.position.distance_to(a_pos) < 1.0)
	# toque: abre ao soltar, não ao encostar; arrastar não abre
	DesktopIcon.force_touch = true
	var opened := []
	a2.opened.connect(func(id): opened.append(id))
	a2._gui_input(press)
	_ok("toque: encostar não abre", opened.is_empty())
	a2._gui_input(rel)
	_ok("toque: soltar sem arrastar abre", opened == [a_id])
	a2._gui_input(press)
	a2.dragging = true
	a2._gui_input(rel)
	_ok("toque: arrastar e soltar não abre", opened.size() == 1)
	DesktopIcon.force_touch = false
	d2.close_all()
	await process_frame
	for id in ids:
		PedroPackages.uninstall(id)
	print("RESULT fails=", fails)
	quit()
