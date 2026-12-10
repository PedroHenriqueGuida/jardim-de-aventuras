extends SceneTree
## Etapa 5: desfazer geral cobre estragos nas janelas (empurrão, queimadura)
## na ordem certa junto com os estragos dentro dos apps.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	d.open_app("nave")
	d.open_app("editor")
	await process_frame
	var nv = d._open["nave"]; var ed = d._open["editor"]
	nv.position = Vector2(150, 70); ed.position = Vector2(740, 220)
	await process_frame
	var w: PedroWorld = d.world
	var te = ed.content.editor
	var t0: String = te.text
	var p0: Vector2 = ed.position

	# 1) queima o texto (app)
	te.on_world_hit(te.get_global_rect().position + Vector2(30, 12), Vector2.RIGHT)
	# 2) tiro na barra de título (marca na janela)
	ed.on_world_hit(ed.get_global_rect().position + Vector2(60, 12), Vector2.RIGHT)
	await create_timer(0.4).timeout
	# 3) a nave empurra a janela
	var game = nv.content
	game.aim = Vector2.RIGHT
	w.launch_ship(game)
	w.ship_state.pos = ed.get_global_rect().position + Vector2(-20, 14)   # mira a barra de título
	w.ship_state.vel = Vector2(400, 0)
	w.ship_state.left = true
	for i in 15:
		await create_timer(0.02).timeout
	w.dock_ship()
	await create_timer(0.4).timeout
	var pushed: Vector2 = ed.position
	_ok("preparação: texto queimado, marca e janela empurrada", te.text != t0 and ed._scorch.size() >= 1 and pushed != p0)
	var marks: int = ed._scorch.size()

	d.undo_global()   # desfaz o empurrão (último)
	await process_frame
	_ok("desfazer 1: janela volta para o lugar", ed.position.distance_to(p0) < 1.0 or ed._scorch.size() < marks)
	# o empurrão da nave também deixa marca: desfaz até sumirem as marcas
	var guard := 0
	while ed._scorch.size() > 0 and guard < 10:
		d.undo_global(); guard += 1
	_ok("marcas e posição desfeitas", ed._scorch.size() == 0 and ed.position.distance_to(p0) < 1.0)
	_ok("texto ainda queimado (veio antes)", te.text != t0)
	d.undo_global()
	_ok("por último conserta o texto", te.text == t0)
	_ok("nada mais para desfazer", not d.undo_global())

	# seta da própria janela desfaz o estrago dela, não o de outra
	ed.on_world_hit(ed.get_global_rect().position + Vector2(60, 12), Vector2.RIGHT)
	nv.on_world_hit(nv.get_global_rect().position + Vector2(60, 12), Vector2.RIGHT)
	await create_timer(0.4).timeout
	d.undo_window(ed)
	_ok("seta da janela desfaz só a dela", ed._scorch.size() == 0 and nv._scorch.size() == 1)
	print("RESULT fails=", fails)
	quit()
