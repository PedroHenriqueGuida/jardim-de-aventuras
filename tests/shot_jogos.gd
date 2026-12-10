extends SceneTree
## Capturas dos joguinhos (não é teste).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var ids := ["paciencia", "campominado", "deslizar", "quebracabeca", "memoria"]
	for id in ids:
		if PedroPackages.installed_version(id) != "":
			PedroPackages.uninstall(id)
		var pkg := OS.get_temp_dir().path_join(id + "-shot.pedroapp")
		var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/" + id), pkg)
		PedroPackages.install(pkg, sha)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.refresh_apps()
	var p = d.open_app("paciencia")
	p.position = Vector2(330, 20)
	p.set_window_size(Vector2(700, 560))
	p.content.new_game(3)
	var q = d.open_app("quebracabeca")
	q.position = Vector2(1050, 20)
	q.set_window_size(Vector2(820, 600))
	q.content.count_i = 1
	q.content.new_game(5)
	await process_frame
	await process_frame
	var qb = q.content._board
	for i in [0, 1, 4, 5, 8]:
		var bf = q.content._snap_entry(i)
		q.content.pieces[i].pos = qb.correct_frac(i)
		q.content.drop_piece(i, bf)
	var m = d.open_app("campominado")
	m.position = Vector2(1500, 640)
	m.set_window_size(Vector2(420, 400))
	await process_frame
	await process_frame
	m.content.place_mines(40, 9)
	m.content.reveal(40)
	m.content.toggle_flag(m.content.mines.find(true))
	await create_timer(0.4).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/jogos_1.png")
	d.close_all()
	await process_frame
	var s = d.open_app("deslizar")
	s.position = Vector2(330, 60)
	s.set_window_size(Vector2(460, 520))
	s.content.new_game(4, 2)
	var me = d.open_app("memoria")
	me.position = Vector2(820, 60)
	me.set_window_size(Vector2(560, 520))
	me.content.new_game(1, 3)
	me.content.flip(0)
	for k in range(1, me.content.cards.size()):
		if me.content.cards[k] == me.content.cards[0]:
			me.content.flip(k)
	me.content.flip(5)
	await create_timer(0.6).timeout
	root.get_texture().get_image().save_png("/home/claude/shots/jogos_2.png")
	for id in ids:
		PedroPackages.uninstall(id)
	quit()
