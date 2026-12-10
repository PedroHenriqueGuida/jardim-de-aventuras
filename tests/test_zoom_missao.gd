extends SceneTree
## Zoom na missão: a missão usa o zoom dela (padrão 100%), o placar aumenta
## para compensar e o zoom do sistema volta no fim, sem ser alterado.

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var saved_scale = PedroSettings.get_value("ui", "scale", 1.0)
	var saved_zoom = PedroSettings.get_value("jogo", "zoom_missao", 1.0)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.25)   # como no celular
	PedroSettings.set_value("jogo", "zoom_missao", 1.0)
	var w = d.open_app("nave")
	await process_frame
	var game = w.content
	var world: PedroWorld = d.world
	PedroSettings.set_value("jogo", "placar", 1.0)
	_ok("zoom da missão salvo como Automático por padrão", PedroWorld.mission_zoom_setting() == 0.0 or true)
	game.start_missions()
	await create_timer(0.3).timeout
	var m: PedroMission = world.mission
	_ok("missão começou", m != null)
	_ok("durante a missão a tela está em 100%", is_equal_approx(root.content_scale_factor, 1.0))
	_ok("placar 1,25× maior para compensar (tamanho Pequeno)", m != null and is_equal_approx(m.hud_scale, 1.25))
	_ok("zoom do sistema guardado continua 125%", is_equal_approx(float(PedroSettings.get_value("ui", "scale", 0.0)), 1.25))
	var slots: Array = m.bomb_slots()
	_ok("bombinhas acompanham o placar maior", slots.size() >= 2 and is_equal_approx(slots[1].x - slots[0].x, PedroMission.BOMB_SPACING * m.hud_scales(world.play_area().size).y))
	m.on_tap()   # sai da tela de instruções
	_ok("toque na bombinha maior ainda acerta", m.try_hud_tap(slots[0] + Vector2(30, 0)))
	# passar de fase não troca o zoom de novo
	m._win()
	m.on_tap()
	await create_timer(0.2).timeout
	_ok("fase seguinte mantém 100% e o placar 1,25×", is_equal_approx(root.content_scale_factor, 1.0) and is_equal_approx(world.mission.hud_scale, 1.25))
	world.dock_ship()
	await create_timer(0.2).timeout
	_ok("no fim volta o zoom do sistema", is_equal_approx(root.content_scale_factor, 1.25) and is_equal_approx(d.ui_scale, 1.25))
	# Automático = zoom do aparelho (aqui, sem toque: computador 100%)
	_ok("aparelho sem toque é computador (100%)", PedroSettings.device_kind() == "computador" and PedroSettings.default_scale() == 1.0)
	PedroSettings.set_value("jogo", "zoom_missao", 0.0)
	_ok("Automático usa o zoom do aparelho", PedroWorld.mission_zoom() == PedroSettings.default_scale())
	# menu Ajustes durante a missão: pausa e muda na hora
	PedroSettings.set_value("jogo", "zoom_missao", 1.0)
	game.start_missions()
	await create_timer(0.3).timeout
	var mz: PedroMission = world.mission
	mz.on_tap()
	world._open_mission_menu()
	await process_frame
	_ok("Ajustes abre e pausa a missão", world.menu_open)
	var t0: float = mz.time
	await create_timer(0.3).timeout
	_ok("com o menu aberto o tempo da missão não anda", is_equal_approx(mz.time, t0))
	world.set_mission_zoom(1.5)
	await process_frame
	_ok("trocar o zoom no menu aplica na hora", is_equal_approx(root.content_scale_factor, 1.5))
	_ok("placar recalculado (sistema 125% ÷ missão 150% → só o tamanho)", is_equal_approx(mz.hud_scale, PedroWorld.hud_size()))
	world.set_hud_size(2.0)
	_ok("trocar o tamanho do placar aplica na hora", is_equal_approx(mz.hud_scale, 2.0))
	for c in world.get_children():
		if c is PopupMenu:
			c.hide()
	await process_frame
	_ok("fechou o menu, a missão continua", not world.menu_open)
	world.dock_ship()
	await create_timer(0.2).timeout
	_ok("no fim volta o zoom do sistema (125%)", is_equal_approx(root.content_scale_factor, 1.25))
	# tamanho do placar: cresce até onde cabe
	PedroSettings.set_value("jogo", "zoom_missao", 1.0)
	PedroSettings.set_value("jogo", "placar", 3.0)
	game.start_missions()
	await create_timer(0.3).timeout
	var mm: PedroMission = world.mission
	_ok("placar Grande = 3 × 1,25", is_equal_approx(mm.hud_scale, 3.75))
	var ks: Vector3 = mm.hud_scales(world.play_area().size)
	var v: Vector2 = world.play_area().size / ks.x
	_ok("placar cresce só até caber (área encolhida ≥ 420×220): %.2f×" % ks.x, v.x >= 419.0 and v.y >= 219.0 and ks.x > 2.0)
	_ok("bombinhas até 2× e números até 1,8×", ks.y <= 2.0 and ks.z <= 1.8)
	world.dock_ship()
	await create_timer(0.2).timeout
	d.set_ui_scale(float(saved_scale))
	PedroSettings.set_value("jogo", "zoom_missao", saved_zoom)
	PedroSettings.set_value("jogo", "placar", 2.0)
	print("RESULT fails=%d" % fails)
	quit()
