extends SceneTree
## Colisão dos ícones do desktop: só o desenho conta (não o nome nem o vazio).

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
	await process_frame
	var icon: DesktopIcon = d.get_icons()[0]
	var t := icon.get_global_transform()
	var art := t * DesktopIcon.ART_CENTER
	_ok("centro do desenho acerta", icon.hits(art))
	_ok("nome embaixo não acerta", not icon.hits(t * Vector2(48, 80)))
	_ok("canto vazio do ícone não acerta", not icon.hits(t * Vector2(4, 4)))
	_ok("lado vazio do ícone não acerta", not icon.hits(t * Vector2(90, 40)))
	var w: PedroWorld = d.world
	_ok("World: nome do ícone é vazio para o tiro", w.hit_test(t * Vector2(48, 80), null, PedroWorld.LAYER_BULLET).kind == "none")
	_ok("World: desenho do ícone é acerto", w.hit_test(art, null, PedroWorld.LAYER_BULLET).kind == "icon")
	# girado (ele gira quando leva tiro): o desenho continua sendo o alvo
	icon.rotation = 0.8
	await process_frame
	t = icon.get_global_transform()
	_ok("girado: centro do desenho ainda acerta", icon.hits(t * DesktopIcon.ART_CENTER))
	_ok("girado: nome não acerta", not icon.hits(t * Vector2(48, 82)))
	icon.rotation = 0.0
	# um tiro que passa raspando pelo nome segue em frente
	var y: float = (icon.get_global_transform() * Vector2(0, 80)).y
	var x0: float = icon.get_global_rect().position.x - 40.0
	var p := w.spawn_projectile(null, Vector2(x0, y), Vector2(PedroWorld.BULLET_SPEED, 0))
	await create_timer(0.25).timeout
	_ok("tiro passa pelo nome do ícone sem bater", w._projectiles.has(p) and p.pos.x > icon.get_global_rect().end.x)
	print("RESULT fails=%d" % fails)
	quit()
