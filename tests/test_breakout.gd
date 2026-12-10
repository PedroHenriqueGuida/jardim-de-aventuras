extends SceneTree
## App Breakout (pacote): instala, raquete, paredes, janela como tijolo (tiro de
## verdade, 3 batidas, minimiza), ícone (1 batida, some), perder vida, fim de jogo
## devolve tudo, próxima fase, arrastar move a raquete, fechar o app devolve tudo.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _sim(app, seconds: float) -> void:
	var t := 0.0
	while t < seconds and app.state == app.State.PLAYING:
		app.step(1.0 / 120.0)
		t += 1.0 / 120.0

func _run() -> void:
	root.size = Vector2i(1280, 720)
	if PedroPackages.installed_version("breakout") != "":
		PedroPackages.uninstall("breakout")
	DirAccess.remove_absolute("user://app_breakout.cfg")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)

	var pkg := OS.get_temp_dir().path_join("breakout-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/breakout"), pkg)
	var r := PedroPackages.install(pkg, sha)
	d.refresh_apps()
	_ok("pacote Breakout instala (%s)" % r.erro, r.ok and AppRegistry.find("breakout") != null)

	var calc_w = d.open_app("calc")
	calc_w.position = Vector2(500, 120)
	await process_frame
	var w = d.open_app("breakout")
	w.position = Vector2(860, 380)
	await process_frame
	await process_frame
	var app = w.content
	_ok("desenho por cima de tudo fica na camada de efeitos", app._overlay.get_parent() == d.fx_layer)
	_ok("começa parado", app.state == app.State.OFF and app._play_btn.text == "Jogar")

	app.start_game()
	var reach: int = d.get_icons().filter(func(ic): return app._reachable(ic)).size()
	_ok("tijolos: a calculadora e os ícones (não a janela do jogo)", app.hp.has(calc_w) and not app.hp.has(w) and app.hp[calc_w] == 3 and app._left() == 1 + reach)
	_ok("bolinha presa na raquete", app.state == app.State.READY and absf(app.ball.x - app.pad_x) < 0.1)
	var a: Rect2 = app.arena()
	_ok("raquete acima da barra de tarefas", app.pad_rect().end.y < a.end.y and a.end.y == 720 - 36)

	# arrastar move a raquete (e a bolinha junto antes de lançar)
	var x0: float = app.pad_x
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	app._area._gui_input(ev)
	var mv := InputEventMouseMotion.new()
	mv.relative = Vector2(-40, 0)
	app._area._gui_input(mv)
	ev = ev.duplicate()
	ev.pressed = false
	app._area._gui_input(ev)
	var gain_big: float = app._area.drag_gain()
	_ok("arrastar move a raquete (trackpad)", gain_big > 1.5 and absf(app.pad_x - (x0 - 40.0 * gain_big)) < 0.5 and absf(app.ball.x - app.pad_x) < 0.1)
	w.set_window_size(Vector2(170, 150))
	await process_frame
	await process_frame
	_ok("janela pequena: raquete mais calma (%.2f)" % app._area.drag_gain(), app._area.drag_gain() < 1.0)
	w.set_window_size(Vector2(380, 230))
	await process_frame
	app.move_pad(-99999)
	_ok("raquete não sai da tela", app.pad_rect().position.x >= a.position.x - 0.1)

	# lançar e bater na raquete
	app.launch()
	_ok("lançar sobe", app.state == app.State.PLAYING and app.vel.y < 0)
	_ok("sai devagar (55%% da velocidade)", absf(app.vel.length() - app.speed() * 0.55) < 1.0)
	_ok("velocidade proporcional à tela", app.speed() == clampf(a.size.y * 0.5, 240.0, 480.0))
	app.ball = Vector2(640, 600)
	app.vel = Vector2(1, 0) * app.current_speed()
	_sim(app, 1.0)
	_ok("acelera aos poucos", app._ramp > 0.15 and app.vel.length() > app.speed() * 0.6 and app.vel.length() < app.speed())
	app.pad_x = 640.0
	app.ball = Vector2(640.0 + 50.0, app.pad_rect().position.y - 30)
	app.vel = Vector2(0, app.speed())
	_sim(app, 0.2)
	_ok("raquete rebate (e para a direita, porque bateu na direita)", app.vel.y < 0 and app.vel.x > 0)

	# parede
	app.ball = Vector2(a.end.x - 20, 300)
	app.vel = Vector2(app.speed(), 0)
	_sim(app, 0.1)
	_ok("parede direita rebate", app.vel.x < 0 and app.score == 0)

	# janela como tijolo
	await process_frame
	var cr: Rect2 = calc_w.get_global_rect()
	var p_before: int = d.world.projectile_count()
	app.ball = Vector2(cr.get_center().x, cr.end.y + 40)
	app.vel = Vector2(0, -app.speed())
	_sim(app, 0.2)
	_ok("bater na janela rebate e tira uma vida dela", app.vel.y > 0 and app.hp[calc_w] == 2 and app.score == 10)
	_ok("bater solta um tiro de verdade", d.world.projectile_count() > p_before)
	await create_timer(0.3).timeout
	_ok("o app atingido reagiu (estrago desfazível)", calc_w.can_undo_damage() or d.world.projectile_count() == 0)
	for i in 2:
		app._cool = 0.0
		app.ball = Vector2(cr.get_center().x, cr.end.y + 40)
		app.vel = Vector2(0, -app.speed())
		_sim(app, 0.2)
	await create_timer(0.3).timeout
	_ok("3 batidas quebram a janela (minimiza)", not app.hp.has(calc_w) and calc_w.minimized and app.score == 80)

	# ícone
	var icon = d.get_icons()[0]
	var ir: Rect2 = icon.get_global_rect()
	app._cool = 0.0
	app.ball = Vector2(ir.get_center().x, ir.position.y - app.BALL_R - 1)
	app.vel = Vector2(0, app.speed())
	_sim(app, 0.2)
	_ok("ícone quebra com 1 batida e some", not icon.visible and app.score == 100 and not app.hp.has(icon))

	# perder vida
	app.ball = Vector2(640, a.end.y - 5)
	app.pad_x = 200
	app.vel = Vector2(0, app.speed())
	_sim(app, 0.3)
	_ok("bolinha caiu: perde vida e volta à raquete", app.lives == 2 and app.state == app.State.READY)

	# fim de jogo devolve tudo e grava recorde
	app.lives = 1
	app.launch()
	app.ball = Vector2(640, a.end.y - 5)
	app.pad_x = 200
	app.vel = Vector2(0, app.speed())
	_sim(app, 0.3)
	await process_frame
	_ok("sem vidas: fim de jogo", app.state == app.State.OVER and app._play_btn.text == "Jogar de novo")
	_ok("fim de jogo devolve janela e ícone", not calc_w.minimized and calc_w.visible and icon.visible and app.broken.is_empty())
	var cfg := ConfigFile.new()
	cfg.load("user://app_breakout.cfg")
	_ok("recorde gravado", cfg.get_value("breakout", "recorde", 0) == 100 and app.best == 100)

	# próxima fase: quebrar tudo
	app.start_game()
	app.launch()
	for b in app.hp.keys():
		app.hit_brick(b, b.get_global_rect().position, Vector2.DOWN)
		if app.level == 1 and app.hp.has(b):
			app.hit_brick(b, b.get_global_rect().position, Vector2.DOWN)
			app.hit_brick(b, b.get_global_rect().position, Vector2.DOWN)
		if app.level == 2:
			break
	await create_timer(0.3).timeout
	_ok("quebrar todos os tijolos passa de fase e devolve tudo", app.level == 2 and app.state == app.State.READY and not calc_w.minimized and app.hp.has(calc_w) and app._left() == 1 + d.get_icons().filter(func(ic): return app._reachable(ic)).size())
	var s2: float = app.speed()
	app.level = 1
	_ok("fase 2 é mais rápida", s2 > app.speed())
	app.level = 2

	# faixa livre acima da raquete
	app.start_game()
	var low = d.open_app("volume")
	low.position = Vector2(560, app.safe_top() + 10)
	var tall = d.open_app("editor")
	tall.position = Vector2(900, app.safe_top() - 60)
	await process_frame
	app.start_game()
	_ok("janela inteira na faixa livre não é tijolo", not app.hp.has(low) and app.hp.has(tall))
	app.launch()
	var sc0: int = app.score
	var lr: Rect2 = low.get_global_rect()
	app.pad_x = lr.get_center().x
	app.ball = Vector2(lr.get_center().x, app.pad_rect().position.y - 10)
	app.vel = Vector2(0, -app.speed())
	_sim(app, 0.6)
	_ok("bolinha atravessa o que está perto da raquete", app.vel.y < 0 and app.score == sc0 and app.ball.y < lr.position.y)
	var tr: Rect2 = tall.get_global_rect()
	app._cool = 0.0
	app.ball = Vector2(tr.get_center().x, app.pad_rect().position.y - 10)
	app.vel = Vector2(0, -app.speed())
	_sim(app, 0.15)
	_ok("saindo da faixa por dentro da janela, atravessa até sair", app.vel.y < 0 and app.score == sc0)
	low.closed.emit()
	tall.closed.emit()
	await process_frame

	# janela fechada no meio do jogo deixa de contar
	var vol = d.open_app("volume")
	await process_frame
	app.start_game()
	var n0: int = app._left()
	vol.closed.emit()
	await process_frame
	_ok("janela fechada sai dos tijolos", app._left() == n0 - 1)

	# fechar o jogo no meio devolve tudo
	app.launch()
	var icon2 = d.get_icons()[1]
	app.hit_brick(icon2, icon2.get_global_rect().position, Vector2.DOWN)
	_ok("ícone sumiu", not icon2.visible)
	var ov = app._overlay
	w.closed.emit()
	await process_frame
	await process_frame
	_ok("fechar o jogo devolve o ícone e tira o desenho", icon2.visible and not is_instance_valid(ov))

	d.close_all()
	PedroPackages.uninstall("breakout")
	DirAccess.remove_absolute("user://app_breakout.cfg")
	print("RESULT fails=", fails)
	quit()
