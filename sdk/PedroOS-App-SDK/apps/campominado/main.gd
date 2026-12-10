extends VBoxContainer
## App "Campo Minado" (pacote da PedroStore).
## Toque abre a casa; bandeira com toque longo, botão direito ou o modo Bandeira.
## Tocar num número já aberto com as bandeiras certas em volta abre os vizinhos.
## A primeira casa nunca tem mina. World: um tiro numa casa abre ela; se for mina,
## a explosão acontece no desktop. Desfazer volta qualquer jogada (até a da mina).

signal pedro_changed

const LEVELS := [["Fácil", 9, 9, 10], ["Médio", 16, 16, 40], ["Difícil", 30, 16, 99]]
const NUM_COLORS := [Color(0, 0, 0), Color(0.15, 0.35, 0.95), Color(0.1, 0.55, 0.15), Color(0.85, 0.15, 0.15),
	Color(0.15, 0.1, 0.6), Color(0.55, 0.1, 0.1), Color(0.1, 0.5, 0.55), Color(0.1, 0.1, 0.1), Color(0.45, 0.45, 0.45)]
const LONG_PRESS := 0.45

var world
var window
var desktop
var level := 0
var cols := 9
var rows := 9
var mine_count := 10
var mines: Array = []      ## bool por casa (índice = y * cols + x)
var opened: Array = []
var flags: Array = []
var started := false       ## minas já colocadas (depois da 1ª casa)
var lost := false
var won := false
var boom_cell := -1
var elapsed := 0.0
var flag_mode := false
var _undo: Array = []
var _board: Board
var _info: Label
var _level_btn: Button
var _flag_btn: Button


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "campominado", "title": "Campo Minado", "icon_label": "Campo Minado",
		"size": Vector2(420, 480), "interaction": 2, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	for y in 3:
		for x in 3:
			var r := Rect2(c + Vector2(-21 + x * 14, -21 + y * 14), Vector2(13, 13))
			ci.draw_rect(r, Color(0.75, 0.78, 0.82) if (x + y) % 2 == 0 else Color(0.62, 0.66, 0.72))
	ci.draw_circle(c + Vector2(0, 0), 6.0, Color(0.1, 0.1, 0.12))
	for k in 4:
		var d := Vector2.from_angle(k * PI / 4.0) * 9.0
		ci.draw_line(c - d, c + d, Color(0.1, 0.1, 0.12), 2.0)
	ci.draw_circle(c + Vector2(-2, -2), 1.8, Color(1, 1, 1))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(10, -19), c + Vector2(19, -15), c + Vector2(10, -11)]), Color(0.9, 0.15, 0.1))
	ci.draw_line(c + Vector2(10, -19), c + Vector2(10, -6), Color(0.1, 0.1, 0.1), 1.5)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop


# ---------------------------------------------------------------- interface

func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var bar := HBoxContainer.new()
	add_child(bar)
	_button(bar, "Novo", func(): new_game(level))
	_level_btn = _button(bar, "", func(): new_game((level + 1) % LEVELS.size()))
	_flag_btn = _button(bar, "", func(): set_flag_mode(not flag_mode))
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info.clip_text = true
	bar.add_child(_info)
	_board = Board.new()
	_board.app = self
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_board)
	if mines.is_empty():
		new_game(level)


func _button(bar: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	bar.add_child(b)
	return b


func set_flag_mode(on: bool) -> void:
	flag_mode = on
	_refresh()


func _process(delta: float) -> void:
	if started and not lost and not won:
		elapsed += delta
		if Engine.get_process_frames() % 20 == 0:
			_refresh()


func _refresh() -> void:
	_level_btn.text = LEVELS[level][0]
	_flag_btn.text = "Bandeira: " + ("sim" if flag_mode else "não")
	var state := "BOOM! Desfazer volta" if lost else ("Você venceu!" if won else "Minas %d" % (mine_count - flags.count(true)))
	_info.text = "%s   %d s" % [state, int(elapsed)]
	_board.queue_redraw()


# ---------------------------------------------------------------- regras

func new_game(lv: int) -> void:
	level = lv
	cols = LEVELS[lv][1]
	rows = LEVELS[lv][2]
	mine_count = LEVELS[lv][3]
	var n := cols * rows
	mines = []
	opened = []
	flags = []
	mines.resize(n)
	opened.resize(n)
	flags.resize(n)
	mines.fill(false)
	opened.fill(false)
	flags.fill(false)
	started = false
	lost = false
	won = false
	boom_cell = -1
	elapsed = 0.0
	_undo.clear()
	if _board:
		_refresh()


func idx(x: int, y: int) -> int:
	return y * cols + x


func neighbors(i: int) -> Array:
	var out := []
	var x := i % cols
	var y := i / cols
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var nx: int = x + dx
			var ny: int = y + dy
			if nx >= 0 and ny >= 0 and nx < cols and ny < rows:
				out.append(idx(nx, ny))
	return out


func count_around(i: int) -> int:
	return neighbors(i).filter(func(n): return mines[n]).size()


## Coloca as minas longe da primeira casa aberta (ela e os vizinhos ficam livres).
func place_mines(safe: int, rng_seed := -1) -> void:
	var rng := RandomNumberGenerator.new()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	var forbidden := neighbors(safe)
	forbidden.append(safe)
	var free := []
	for i in cols * rows:
		if not i in forbidden:
			free.append(i)
	for k in mine_count:
		var j := rng.randi_range(k, free.size() - 1)
		var t = free[k]
		free[k] = free[j]
		free[j] = t
		mines[free[k]] = true
	started = true


func _snapshot() -> Dictionary:
	return {"mines": mines.duplicate(), "opened": opened.duplicate(), "flags": flags.duplicate(),
		"started": started, "lost": lost, "won": won, "boom": boom_cell}


func _restore(st: Dictionary) -> void:
	mines = st.mines
	opened = st.opened
	flags = st.flags
	started = st.started
	lost = st.lost
	won = st.won
	boom_cell = st.boom


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	_restore(_undo.pop_back())
	_refresh()


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


## Toque numa casa (já resolvendo modo bandeira e número aberto).
func tap(i: int, global_pt := Vector2.INF) -> void:
	if lost or won:
		return
	if flag_mode and not opened[i]:
		toggle_flag(i)
	elif opened[i]:
		chord(i, global_pt)
	else:
		reveal(i, global_pt)


func toggle_flag(i: int) -> void:
	if opened[i] or lost or won:
		return
	_undo.append(_snapshot())
	flags[i] = not flags[i]
	_sound("clique", 1.4)
	pedro_changed.emit()
	_refresh()


func reveal(i: int, global_pt := Vector2.INF) -> void:
	if opened[i] or flags[i] or lost or won:
		return
	_undo.append(_snapshot())
	if not started:
		place_mines(i)
	_open_cell(i, global_pt)
	pedro_changed.emit()
	_refresh()


## Número aberto com as bandeiras certas em volta: abre os vizinhos.
func chord(i: int, global_pt := Vector2.INF) -> void:
	var around := neighbors(i)
	if around.filter(func(n): return flags[n]).size() != count_around(i):
		return
	var todo := around.filter(func(n): return not opened[n] and not flags[n])
	if todo.is_empty():
		return
	_undo.append(_snapshot())
	for n in todo:
		if lost:
			break
		_open_cell(n, global_pt)
	pedro_changed.emit()
	_refresh()


func _open_cell(i: int, global_pt: Vector2) -> void:
	if mines[i]:
		opened[i] = true
		lost = true
		boom_cell = i
		var p: Vector2 = global_pt if global_pt != Vector2.INF else _board.cell_global_center(i)
		if world:
			world.spawn_explosion(p, 1.4)
		if desktop and desktop.get("audio"):
			desktop.audio.play_event("erro")
		return
	# abre a casa e, se for zero, as vizinhas (sem recursão profunda)
	var queue := [i]
	while not queue.is_empty():
		var c: int = queue.pop_back()
		if opened[c] or flags[c]:
			continue
		opened[c] = true
		if count_around(c) == 0:
			for n in neighbors(c):
				if not opened[n] and not mines[n]:
					queue.append(n)
	_sound("clique", 1.0)
	var closed := 0
	for k in cols * rows:
		if not opened[k]:
			closed += 1
	if closed == mine_count:
		won = true
		for k in cols * rows:
			if mines[k]:
				flags[k] = true
		if desktop and desktop.get("audio"):
			desktop.audio.play_event("instalar")
		if world:
			world.spawn_glyphs(_board.get_global_rect().get_center(), "VOCÊ VENCEU", Color(1, 0.85, 0.3), 24, "App:campominado")


func _sound(name: String, pitch: float) -> void:
	if desktop and desktop.get("audio"):
		desktop.audio.play(name, Vector2.INF, "App:campominado", pitch, -8.0)


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	var st := _snapshot()
	st.level = level
	st.elapsed = elapsed
	st.flag_mode = flag_mode
	return st


func pedro_load_state(st: Dictionary) -> void:
	if not st.has("mines"):
		return
	new_game(int(st.get("level", 0)))
	var to_bools := func(a: Array) -> Array:
		return a.map(func(v): return bool(v))
	if st.mines.size() == cols * rows:
		mines = to_bools.call(st.mines)
		opened = to_bools.call(st.opened)
		flags = to_bools.call(st.flags)
		started = bool(st.started)
		lost = bool(st.lost)
		won = bool(st.won)
		boom_cell = int(st.boom)
		elapsed = float(st.get("elapsed", 0.0))
	flag_mode = bool(st.get("flag_mode", false))
	_refresh()


# ---------------------------------------------------------------- o tabuleiro

class Board extends Control:
	var app
	var _down := false
	var _down_cell := -1
	var _down_t := 0.0
	var _long_done := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func cell_size() -> float:
		return floorf(minf(size.x / app.cols, size.y / app.rows))

	func origin() -> Vector2:
		var cs := cell_size()
		return ((size - Vector2(app.cols, app.rows) * cs) / 2.0).floor()

	func cell_at(p: Vector2) -> int:
		var cs := cell_size()
		if cs <= 0:
			return -1
		var q := (p - origin()) / cs
		var x := int(floor(q.x))
		var y := int(floor(q.y))
		if x < 0 or y < 0 or x >= app.cols or y >= app.rows:
			return -1
		return app.idx(x, y)

	func cell_global_center(i: int) -> Vector2:
		var cs := cell_size()
		var p := origin() + Vector2(i % app.cols, i / app.cols) * cs + Vector2(cs, cs) / 2.0
		return get_global_transform() * p

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			var i := cell_at(event.position)
			if i >= 0:
				app.toggle_flag(i)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_down = true
				_down_cell = cell_at(event.position)
				_down_t = 0.0
				_long_done = false
			elif _down:
				_down = false
				var i := cell_at(event.position)
				if not _long_done and i >= 0 and i == _down_cell:
					app.tap(i, get_global_transform() * event.position)
			accept_event()
		elif event is InputEventMouseMotion and _down:
			if cell_at(event.position) != _down_cell:
				_down_cell = -1

	func _process(delta: float) -> void:
		# toque longo = bandeira (o arco amarelo mostra o tempo)
		if _down:
			queue_redraw()
		if _down and not _long_done and _down_cell >= 0:
			_down_t += delta
			if _down_t >= app.LONG_PRESS:
				_long_done = true
				app.toggle_flag(_down_cell)

	func accepts_world_hit(global_pt: Vector2) -> bool:
		return cell_at(get_global_transform().affine_inverse() * global_pt) >= 0

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		var i := cell_at(get_global_transform().affine_inverse() * global_pt)
		if i >= 0 and not app.opened[i]:
			if app.flags[i]:
				app.toggle_flag(i)     # o tiro arranca a bandeira
			else:
				app.reveal(i, global_pt)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.22, 0.26))
		var cs := cell_size()
		var o := origin()
		var font := ThemeDB.fallback_font
		for y in app.rows:
			for x in app.cols:
				var i: int = app.idx(x, y)
				var r := Rect2(o + Vector2(x, y) * cs, Vector2(cs, cs))
				var show_mine: bool = app.mines[i] and (app.lost or app.opened[i])
				if app.opened[i] or show_mine:
					draw_rect(r, Color(0.86, 0.88, 0.9) if i != app.boom_cell else Color(0.95, 0.3, 0.25))
					draw_rect(r, Color(0.7, 0.72, 0.76), false, 1.0)
					if app.mines[i]:
						_draw_mine(r.get_center(), cs * 0.3)
					else:
						var n: int = app.count_around(i)
						if n > 0:
							draw_string(font, Vector2(r.position.x, r.position.y + cs * 0.75), str(n), HORIZONTAL_ALIGNMENT_CENTER, cs, int(cs * 0.62), app.NUM_COLORS[n])
				else:
					draw_rect(r, Color(0.62, 0.68, 0.78) if (x + y) % 2 == 0 else Color(0.56, 0.62, 0.72))
					draw_line(r.position, r.position + Vector2(cs, 0), Color(1, 1, 1, 0.35))
					draw_line(r.position, r.position + Vector2(0, cs), Color(1, 1, 1, 0.35))
					if app.flags[i]:
						var c := r.get_center()
						if app.lost and not app.mines[i]:
							draw_line(c - Vector2(cs, cs) * 0.3, c + Vector2(cs, cs) * 0.3, Color(0.8, 0.1, 0.1), 2.0)
						draw_line(c + Vector2(-cs * 0.12, -cs * 0.3), c + Vector2(-cs * 0.12, cs * 0.3), Color(0.1, 0.1, 0.1), 2.0)
						draw_colored_polygon(PackedVector2Array([c + Vector2(-cs * 0.12, -cs * 0.3), c + Vector2(cs * 0.28, -cs * 0.15), c + Vector2(-cs * 0.12, 0)]), Color(0.9, 0.12, 0.1))
		if _down and not _long_done and _down_cell >= 0 and _down_t > 0.15:
			var c := o + Vector2(_down_cell % app.cols, _down_cell / app.cols) * cs + Vector2(cs, cs) / 2.0
			draw_arc(c, cs * 0.45, -PI / 2, -PI / 2 + TAU * minf(1.0, _down_t / app.LONG_PRESS), 24, Color(1, 0.9, 0.3), 2.0)

	func _draw_mine(c: Vector2, r: float) -> void:
		draw_circle(c, r, Color(0.08, 0.08, 0.1))
		for k in 4:
			var d := Vector2.from_angle(k * PI / 4.0) * r * 1.45
			draw_line(c - d, c + d, Color(0.08, 0.08, 0.1), 2.0)
		draw_circle(c + Vector2(-r, -r) * 0.35, r * 0.25, Color(1, 1, 1))
