extends SceneTree
## Os 5 joguinhos (pacotes): instalam, regras, tiro do World, desfazer, sessão.

var fails := 0
var d

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _install(id: String) -> void:
	if PedroPackages.installed_version(id) != "":
		PedroPackages.uninstall(id)
	var pkg := OS.get_temp_dir().path_join(id + "-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/" + id), pkg)
	var r := PedroPackages.install(pkg, sha)
	_ok("%s instala (%s)" % [id, r.erro], r.ok)

func _open(id: String):
	d.refresh_apps()
	var w = d.open_app(id)
	w.position = Vector2(560, 80)
	w.set_window_size(Vector2(640, 560))
	await process_frame
	await process_frame
	return w

func _shoot_at(global_pt: Vector2, wait := 1.0) -> void:
	var nw = d.get_app_content("nave")
	if nw == null:
		var w = d.open_app("nave")
		w.position = Vector2(30, 200)
		await process_frame
		nw = w.content
	nw.aim = (global_pt - nw.get_global_transform() * nw.ship).normalized()
	nw.fire()
	await create_timer(wait).timeout

func _session(app) -> Dictionary:
	return JSON.parse_string(JSON.stringify(app.pedro_save_state()))

func _run() -> void:
	root.size = Vector2i(1280, 720)
	d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)
	DirAccess.remove_absolute("user://app_deslizar.cfg")
	for id in ["paciencia", "campominado", "deslizar", "quebracabeca", "memoria"]:
		_install(id)
	d.refresh_apps()
	_ok("ícones dos 5 jogos no desktop", ["paciencia", "campominado", "deslizar", "quebracabeca", "memoria"].all(func(id): return d.get_icons().any(func(ic): return ic.app_id == id)))

	# ------------------------------------------------ Paciência
	var w = await _open("paciencia")
	var p = w.content
	p.new_game(7)
	_ok("paciência: 28 cartas nas colunas e 24 no monte", p.tab.reduce(func(a, c): return a + c.size(), 0) == 28 and p.stock.size() == 24)
	_ok("paciência: só a última de cada coluna aberta", p.tab.all(func(c): return c[-1].up and c.slice(0, c.size() - 1).all(func(x): return not x.up)))
	p.draw_stock()
	_ok("paciência: tocar no monte vira uma carta", p.waste.size() == 1 and p.waste[0].up and p.stock.size() == 23)
	p.pedro_undo()
	_ok("paciência: desfazer devolve a carta ao monte", p.waste.is_empty() and p.stock.size() == 24)
	# monta uma situação conhecida
	p.tab = [[{"r": 1, "s": 1, "up": true}], [{"r": 5, "s": 3, "up": false}, {"r": 7, "s": 0, "up": true}], [{"r": 6, "s": 2, "up": true}], [], [], [], [{"r": 13, "s": 0, "up": true}]]
	p.stock = []
	p.waste = [{"r": 2, "s": 1, "up": true}]
	p.found = [[], [], [], []]
	p._undo.clear()
	p._refresh()
	_ok("paciência: toque no Ás manda para a pilha de naipe", p.auto_move({"kind": "tab", "i": 0, "j": 0}) and p.found.any(func(f): return f.size() == 1))
	_ok("paciência: 2 de copas segue o Ás", p.auto_move({"kind": "waste"}) and p.found.any(func(f): return f.size() == 2))
	_ok("paciência: 6 vermelho vai no 7 preto e a carta de baixo vira", p.try_move({"kind": "tab", "i": 2, "j": 0}, {"kind": "tab", "i": 1}) and p.tab[1].size() == 3)
	_ok("paciência: jogada inválida recusada", not p.try_move({"kind": "tab", "i": 6, "j": 0}, {"kind": "tab", "i": 1}))
	p.try_move({"kind": "tab", "i": 1, "j": 1}, {"kind": "tab", "i": 3})
	_ok("paciência: monte (7 e 6) vai para coluna vazia? não (só rei)", p.tab[3].is_empty())
	_ok("paciência: rei vai para coluna vazia", p.try_move({"kind": "tab", "i": 6, "j": 0}, {"kind": "tab", "i": 3}))
	var u_before: int = p._undo.size()
	p.pedro_undo()
	_ok("paciência: desfazer volta o rei", p.tab[6].size() == 1 and p._undo.size() == u_before - 1)
	# tiro: carta que pode subir sobe
	p.tab[0] = [{"r": 3, "s": 1, "up": true}]
	p._refresh()
	await process_frame
	var b = p._board
	b._layout()
	var target: Vector2 = b.get_global_transform() * (b.tab_pos(0, 0) + Vector2(b.cw, b.ch) / 2.0)
	await _shoot_at(target)
	_ok("paciência: tiro no 3 de copas manda para a pilha", p.found.any(func(f): return f.size() == 3) and p.tab[0].is_empty())
	var st: Dictionary = _session(p)
	p.new_game(1)
	p.pedro_load_state(st)
	_ok("paciência: sessão", p.found.any(func(f): return f.size() == 3) and p.tab[1].size() == 3)
	w.closed.emit()

	# ------------------------------------------------ Campo Minado
	w = await _open("campominado")
	var m = w.content
	m.new_game(0)
	m.place_mines(40, 5)
	m.reveal(40)
	_ok("campo minado: 10 minas, nenhuma perto da primeira casa", m.mines.count(true) == 10 and not m.mines[40] and m.neighbors(40).all(func(n): return not m.mines[n]))
	_ok("campo minado: casa zero abre a área em volta", m.opened.count(true) > 1 and not m.lost)
	var mine: int = m.mines.find(true)
	m.toggle_flag(mine)
	_ok("campo minado: bandeira", m.flags[mine])
	m.reveal(mine)
	_ok("campo minado: casa com bandeira não abre", not m.opened[mine])
	m.toggle_flag(mine)
	m.reveal(mine)
	_ok("campo minado: pisar na mina perde", m.lost and m.boom_cell == mine)
	m.pedro_undo()
	_ok("campo minado: desfazer volta de antes da mina", not m.lost and not m.opened[mine])
	# chord: número com bandeiras certas abre vizinhos
	m.new_game(0)
	m.mines.fill(false)
	m.mines[0] = true
	m.started = true
	m.opened[1] = true
	m.flags[0] = true
	m.chord(1)
	_ok("campo minado: número com bandeira certa abre vizinhos", m.opened[2] and m.opened[10])
	# vitória
	m.new_game(0)
	m.mines.fill(false)
	for k in 10:
		m.mines[80 - k] = true
	m.started = true
	m.reveal(0)
	_ok("campo minado: abrir tudo sem mina vence e marca as minas", m.won and m.flags.count(true) == 10)
	# modo bandeira e toque longo
	m.new_game(0)
	m.set_flag_mode(true)
	m.tap(5)
	_ok("campo minado: modo bandeira põe bandeira no toque", m.flags[5] and not m.opened[5])
	m.set_flag_mode(false)
	# tiro abre a casa
	m.new_game(0)
	await process_frame
	var mb = m._board
	await _shoot_at(mb.cell_global_center(0))
	_ok("campo minado: tiro abre uma casa", m.opened.count(true) >= 1)
	st = _session(m)
	var opened_n: int = m.opened.count(true)
	m.new_game(1)
	m.pedro_load_state(st)
	_ok("campo minado: sessão", m.level == 0 and m.opened.count(true) == opened_n)
	w.closed.emit()

	# ------------------------------------------------ Slide Puzzle
	w = await _open("deslizar")
	var s = w.content
	s.new_game(3, 11)
	_ok("slide: embaralhado e com 8 peças", not s.is_solved() and s.tiles.count(0) == 1 and s.tiles.size() == 9)
	s.tiles = [1, 2, 3, 4, 5, 6, 7, 0, 8]
	s.solved = false
	s._undo.clear()
	_ok("slide: peça longe do vazio não anda", not s.slide(0))
	_ok("slide: peça ao lado do vazio anda e resolve", s.slide(8) and s.solved and s.moves == 1)
	s.pedro_undo()
	_ok("slide: desfazer", s.tiles == [1, 2, 3, 4, 5, 6, 7, 0, 8] and not s.solved)
	s.tiles = [0, 1, 2, 3, 4, 5, 6, 7, 8]
	s.slide(2)
	_ok("slide: toque longe na mesma linha empurra a linha toda", s.tiles.slice(0, 3) == [1, 2, 0])
	s.new_game(4, 3)
	await process_frame
	var sb = s._board
	var gap: int = s.tiles.find(0)
	var near: int = s._adjacent(gap)[0]
	var cs: float = sb.cell_size()
	var tgt: Vector2 = sb.get_global_transform() * (sb.origin() + Vector2(near % 4, near / 4) * cs + Vector2(cs, cs) / 2.0)
	await _shoot_at(tgt)
	_ok("slide: tiro empurra a peça", s.tiles[near] == 0 and s.moves == 1)
	st = _session(s)
	var tiles_saved: Array = s.tiles.duplicate()
	s.new_game(3)
	s.pedro_load_state(st)
	_ok("slide: sessão", s.n == 4 and s.tiles == tiles_saved)
	w.closed.emit()

	# fases com imagens
	w = await _open("deslizar")
	s = w.content
	_ok("slide: abre na tela de fases, só a 1ª liberada", s.mode == "menu" and s.unlocked == 1)
	var all_tex := true
	for f in s.FASES:
		var t: Texture2D = s.fase_texture(f.id)
		if t == null or t.get_width() != 720:
			all_tex = false
	_ok("slide: as 8 imagens das fases carregam do pacote", all_tex and s.FASES.size() == 8)
	_ok("slide: fase bloqueada não abre", not s.start_fase(1))
	var sbm = s._board
	await process_frame
	var cards: Array = sbm.menu_cards()
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = cards[3].get_center()
	sbm._gui_input(tap)
	_ok("slide: tocar numa fase bloqueada avisa e não abre", s.mode == "menu" and sbm._locked_flash.has(3))
	tap.position = cards[0].get_center()
	sbm._gui_input(tap)
	_ok("slide: tocar na fase 1 abre a Praia 3×3 com imagem", s.mode == "fase" and s.fase == 0 and s.n == 3 and s.current_texture() != null)
	s.tiles = [1, 2, 3, 4, 5, 6, 7, 0, 8]
	s.solved = false
	s.moves = 0
	s.slide(8)
	_ok("slide: resolver a fase libera a próxima e guarda o recorde", s.solved and s.unlocked == 2 and int(s.fase_best["praia"]) == 1)
	s.next_after_win()
	_ok("slide: depois de resolver, toque vai para a fase 2 (Lugar gelado)", s.mode == "fase" and s.fase == 1 and not s.solved)
	st = _session(s)
	s.open_menu()
	s.pedro_load_state(st)
	_ok("slide: sessão lembra a fase", s.mode == "fase" and s.fase == 1)
	var cfg := ConfigFile.new()
	cfg.load("user://app_deslizar.cfg")
	_ok("slide: progresso salvo", int(cfg.get_value("deslizar", "liberadas", 0)) == 2)
	s.unlocked = 8
	_ok("slide: última fase é o mundo 6×6", s.start_fase(7) and s.n == 6 and s.tiles.size() == 36)
	s.toggle_numbers()
	_ok("slide: botão Nº esconde os números", not s.show_numbers)
	w.closed.emit()
	DirAccess.remove_absolute("user://app_deslizar.cfg")

	# ------------------------------------------------ Quebra-cabeça
	w = await _open("quebracabeca")
	var q = w.content
	q.count_i = 0
	q.new_game(9)
	await process_frame
	_ok("quebra-cabeça: desenho do PedroOS gerado", q.tex != null and q._img.get_width() == 800)
	_ok("quebra-cabeça: 9 peças (3×3) espalhadas", q.pieces.size() == q.cols * q.rows and q.cols * q.rows == 9 and q.pieces.all(func(p): return p.pos.x >= 0))
	var signs_ok := true
	for i in 9:
		var sg: Array = q.signs_of(i)
		var r: int = i / q.cols
		var c: int = i % q.cols
		if (r == 0) != (sg[0] == 0) or (c == q.cols - 1) != (sg[1] == 0):
			signs_ok = false
		if c < q.cols - 1 and sg[1] != -q.signs_of(i + 1)[3]:
			signs_ok = false
	_ok("quebra-cabeça: encaixes batem (saliência de um = reentrância do vizinho)", signs_ok)
	var poly: PackedVector2Array = q.piece_polygon(Vector2(100, 100), [1, -1, 1, -1])
	_ok("quebra-cabeça: polígono da peça se desenha (triangula)", Geometry2D.triangulate_polygon(poly).size() > 0)
	# arrastar até perto do lugar certo encaixa
	var qb = q._board
	var i0: int = 4
	var before: Dictionary = q._snap_entry(i0)
	q.pieces[i0].pos = qb.correct_frac(i0) + qb.piece_frac() * 0.1
	q.drop_piece(i0, before)
	_ok("quebra-cabeça: solta perto do lugar e encaixa", q.pieces[i0].placed and q.pieces[i0].pos == qb.correct_frac(i0))
	q.pedro_undo()
	_ok("quebra-cabeça: desfazer desencaixa", not q.pieces[i0].placed)
	# completar tudo
	for i in 9:
		var bf: Dictionary = q._snap_entry(i)
		q.pieces[i].pos = qb.correct_frac(i)
		q.drop_piece(i, bf)
	_ok("quebra-cabeça: completo", q.won)
	# tiro arranca uma peça encaixada
	await process_frame
	var center_i := 4
	var pc: Vector2 = qb.get_global_transform() * ((qb.correct_frac(center_i) + qb.piece_frac() / 2.0) * qb.size)
	await _shoot_at(pc)
	_ok("quebra-cabeça: tiro arranca a peça", not q.won and q.pieces.filter(func(p): return not p.placed).size() == 1)
	q.pedro_undo()
	_ok("quebra-cabeça: desfazer devolve a peça", q.won or q.pieces.all(func(p): return p.placed))
	# imagem da pasta /Imagens
	var media := ProjectSettings.globalize_path("res://tests/media/")
	var png := ""
	for f in DirAccess.get_files_at(media):
		if f.get_extension() == "png":
			png = f
	PedroFS.write_bytes("/Imagens/qc_teste.png", FileAccess.get_file_as_bytes(media + png))
	_ok("quebra-cabeça: oferece imagens da pasta", q.image_options().has("/Imagens/qc_teste.png"))
	q.image_src = "/Imagens/qc_teste.png"
	q.new_game(3)
	_ok("quebra-cabeça: usa a imagem escolhida", q.image_src == "/Imagens/qc_teste.png" and q._img.get_width() != 800)
	st = _session(q)
	q.image_src = "pedroos"
	q.new_game(4)
	q.pedro_load_state(st)
	_ok("quebra-cabeça: sessão", q.image_src == "/Imagens/qc_teste.png" and q.pieces.size() == st.pieces.size())
	PedroFS.remove("/Imagens/qc_teste.png")
	w.closed.emit()

	# ------------------------------------------------ Memória
	w = await _open("memoria")
	var me = w.content
	me.new_game(0, 4)
	_ok("memória: 16 cartas, 8 pares", me.cards.size() == 16 and me.cards.all(func(f): return me.cards.count(f) == 2))
	var a: int = 0
	var pair: int = -1
	var other: int = -1
	for k in range(1, 16):
		if me.cards[k] == me.cards[0]:
			pair = k
		elif other < 0:
			other = k
	me.flip(a)
	me.flip(other)
	_ok("memória: par errado conta tentativa e fica aberto um instante", me.tries == 1 and me.open.size() == 2)
	await create_timer(1.0).timeout
	_ok("memória: depois vira de volta", me.open.is_empty() and not me.found[a])
	me.flip(a)
	me.flip(pair)
	_ok("memória: par certo fica aberto", me.found[a] and me.found[pair] and me.tries == 2)
	me.pedro_undo()
	_ok("memória: desfazer volta a última tentativa", not me.found[a] and me.tries == 1)
	await process_frame
	var mbo = me._board
	var cs2: Vector2 = mbo.cell()
	var tgt2: Vector2 = mbo.get_global_transform() * (mbo.origin() + Vector2(3, 3) * cs2 + cs2 / 2.0)
	await _shoot_at(tgt2, 0.6)
	_ok("memória: tiro espia uma carta", not me._peek.is_empty())
	st = _session(me)
	me.new_game(1)
	me.pedro_load_state(st)
	_ok("memória: sessão", me.cards.size() == 16 and me.tries == 1)
	w.closed.emit()

	d.close_all()
	for id in ["paciencia", "campominado", "deslizar", "quebracabeca", "memoria"]:
		PedroPackages.uninstall(id)
	print("RESULT fails=", fails)
	quit()
