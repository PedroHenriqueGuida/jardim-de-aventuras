extends SceneTree
## Capturas: Configurações, menu do desktop e papel de parede (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var saved = PedroSettings.get_value("ui", "papel", {"tipo": "tema"})
	PedroSettings.set_value("ui", "papel", {"tipo": "tema"})
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var w = d.open_settings()
	w.position = Vector2(520, 60)
	await create_timer(0.5).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/config_aparencia.png")
	d.set_wallpaper({"tipo": "animado", "valor": "abismo"})
	w.content.show_section("Sistema")
	await create_timer(1.5).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/config_sistema.png")
	w.closed.emit()
	await process_frame
	d.open_ctx_menu(Vector2(700, 260))
	await create_timer(0.4).timeout
	d._ctx_wall.popup(Rect2i(Vector2i(d.ctx_menu.position) + Vector2i(d.ctx_menu.size.x, 0), Vector2i.ZERO))
	await create_timer(0.4).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/menu_desktop.png")
	PedroSettings.set_value("ui", "papel", saved)
	quit()
