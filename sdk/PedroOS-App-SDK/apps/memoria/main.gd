extends VBoxContainer
## App "Jogo da Memória" (pacote da PedroStore).
## Vire duas cartas: se forem iguais ficam abertas; se não, viram de volta.
## Figuras desenhadas (formas e cores). World: um tiro numa carta fechada espia ela
## por um instante; desfazer volta a última tentativa.

signal pedro_changed

const SIZES := [[4, 4], [6, 4], [6, 6]]
const SHAPES := 9
const COLORS := [Color(0.95, 0.35, 0.35), Color(0.3, 0.65, 0.95), Color(0.35, 0.8, 0.45), Color(0.98, 0.78, 0.25)]
const PEEK_TIME := 1.0
const MISS_TIME := 0.8
const BEST_FILE := "user://app_memoria.cfg"

var world
var window
var desktop
var size_i := 0
var cols := 4
var rows := 4
var cards: Array = []        ## figura de cada carta (pares)
var found: Array = []        ## bool: par achado
var open: Array = []         ## cartas viradas agora (0, 1 ou 2 índices)
var tries := 0
var won := false
var best := {}
var _miss_t := 0.0
var _peek := {}              ## carta -> tempo de espiada
var _undo: Array = []
var _board: Board
var _info: Label
var _size_btn: Button


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "memoria", "title": "Jogo da Memória", "icon_label": "Memória",
		"size": Vector2(460, 440), "interaction": 2, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	for k in 4:
		var r := Rect2(c + Vector2(-21 + (k % 2) * 22, -21 + (k / 2) * 22), Vector2(20, 20))
		var up := k == 0 or k == 3
		ci.draw_rect(r, Color(0.98, 0.97, 0.93) if up else Color(0.35, 0.3, 0.7))
		if up:
			draw_figure(ci, r.get_center(), 7.0, 1)
		ci.draw_rect(r, Color(0.2, 0.2, 0.3), false, 1.0)


## Figura f: forma (f % SHAPES) e cor (f / SHAPES).
static func draw_figure(ci: CanvasItem, c: Vector2, r: float, f: int) -> void:
	var col: Color = COLORS[(f / SHAPES) % COLORS.size()]
	match f % SHAPES:
		0:
			ci.draw_circle(c, r, col)
		1:
			ci.draw_rect(Rect2(c - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), col)
		2:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)]), col)
		3:
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * (r if k % 2 == 0 else r * 0.45))
			ci.draw_colored_polygon(pts, col)
		4:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.75, 0), c + Vector2(0, r), c + Vector2(-r * 0.75, 0)]), col)
		5:
			var hx := PackedVector2Array()
			for k in 6:
				hx.append(c + Vector2.from_angle(k * PI / 3) * r)
			ci.draw_colored_polygon(hx, col)
		6:
			ci.draw_rect(Rect2(c - Vector2(r, r * 0.3), Vector2(r * 2, r * 0.6)), col)
			ci.draw_rect(Rect2(c - Vector2(r * 0.3, r), Vector2(r * 0.6, r * 2)), col)
		7:
			ci.draw_circle(c, r, col)
			ci.draw_circle(c + Vector2(r * 0.45, -r * 0.2), r * 0.85, Color(0.98, 0.97, 0.93))
		8:
			ci.draw_circle(c + Vector2(-r * 0.45, -r * 0.2), r * 0.52, col)
			ci.draw_circle(c + Vector2(r * 0.45, -r * 0.2), r * 0.52, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.95, -r * 0.05), c + Vector2(r * 0.95, -r * 0.05), c + Vector2(0, r * 0.95)]), col)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop


# ---------------------------------------------------------------- interface

func _ready() -> void:
	var cfg := ConfigFile.new()
	cfg.load(BEST_FILE)
	best = cfg.get_value("memoria", "recordes", {})
	add_theme_constant_override("separation", 4)
	var bar := HBoxContainer.new()
	add_child(bar)
	var b := Button.new()
	b.text = "Novo"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): new_game(size_i))
	bar.add_child(b)
	_size_btn = Button.new()
	_size_btn.focus_mode = Control.FOCUS_NONE
	_size_btn.pressed.connect(func(): new_game((size_i + 1) % SIZES.size()))
	bar.add_child(_size_btn)
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info.clip_text = true
	bar.add_child(_info)
	_board = Board.new()
	_board.app = self
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_board)
	if cards.is_empty():
		new_game(size_i)


func _refresh() -> void:
	_size_btn.text = "%d cartas" % (cols * rows)
	var key := str(cols * rows)
	var rec: String = (" · recorde %d" % int(best[key])) if best.has(key) else ""
	_info.text = ("Achou tudo em %d tentativas!" % tries if won else "Tentativas %d" % tries) + rec
	_board.queue_redraw()


# ---------------------------------------------------------------- regras

func new_game(si: int, rng_seed := -1) -> void:
	size_i = si
	cols = SIZES[si][0]
	rows = SIZES[si][1]
	var pairs := cols * rows / 2
	var rng := RandomNumberGenerator.new()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	var figures := range(SHAPES * COLORS.size())
	for i in range(figures.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = figures[i]
		figures[i] = figures[j]
		figures[j] = t
	cards = []
	for k in pairs:
		cards.append(figures[k])
		cards.append(figures[k])
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = cards[i]
		cards[i] = cards[j]
		cards[j] = t
	found = []
	found.resize(cards.size())
	found.fill(false)
	open = []
	tries = 0
	won = false
	_miss_t = 0.0
	_peek.clear()
	_undo.clear()
	if _board:
		_refresh()


func is_face_up(i: int) -> bool:
	return found[i] or i in open or _peek.has(i)


## Toque numa carta.
func flip(i: int) -> bool:
	if won or found[i] or i in open:
		return false
	if open.size() == 2:
		_close_miss()          # tocou antes de as duas erradas virarem: vira já
	if open.is_empty():
		_undo.append({"found": found.duplicate(), "tries": tries})
	open.append(i)
	_peek.erase(i)
	_sound("clique", 1.3)
	if open.size() == 2:
		tries += 1
		if cards[open[0]] == cards[open[1]]:
			found[open[0]] = true
			found[open[1]] = true
			open = []
			_sound("bip", 1.5)
			if found.all(func(v): return v):
				_win()
		else:
			_miss_t = MISS_TIME
		pedro_changed.emit()
	_refresh()
	return true


func _close_miss() -> void:
	open = []
	_miss_t = 0.0
	_refresh()


func _win() -> void:
	won = true
	var key := str(cols * rows)
	if not best.has(key) or tries < int(best[key]):
		best[key] = tries
		var cfg := ConfigFile.new()
		cfg.load(BEST_FILE)
		cfg.set_value("memoria", "recordes", best)
		cfg.save(BEST_FILE)
	if desktop and desktop.get("audio"):
		desktop.audio.play_event("instalar")
	if world:
		world.spawn_glyphs(_board.get_global_rect().get_center(), "PARABÉNS", Color(1, 0.85, 0.3), 24, "App:memoria")


func _process(delta: float) -> void:
	if _miss_t > 0.0:
		_miss_t -= delta
		if _miss_t <= 0.0:
			_close_miss()
	var changed := false
	for k in _peek.keys():
		_peek[k] -= delta
		if _peek[k] <= 0.0:
			_peek.erase(k)
			changed = true
	if changed:
		_refresh()


## Tiro: espia a carta por um instante.
func peek(i: int) -> void:
	if found[i] or i in open:
		return
	_peek[i] = PEEK_TIME
	_refresh()


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	var u: Dictionary = _undo.pop_back()
	found = u.found
	tries = u.tries
	open = []
	_miss_t = 0.0
	won = false
	_refresh()


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


func _sound(name: String, pitch: float) -> void:
	if desktop and desktop.get("audio"):
		desktop.audio.play(name, Vector2.INF, "App:memoria", pitch, -8.0)


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	return {"size": size_i, "cards": cards, "found": found, "tries": tries, "won": won}


func pedro_load_state(st: Dictionary) -> void:
	var si := int(st.get("size", 0))
	var c: Array = st.get("cards", [])
	if c.size() != SIZES[si][0] * SIZES[si][1]:
		return
	new_game(si)
	cards = c.map(func(v): return int(v))
	found = (st.get("found", []) as Array).map(func(v): return bool(v))
	tries = int(st.get("tries", 0))
	won = bool(st.get("won", false))
	_refresh()


# ---------------------------------------------------------------- a mesa

class Board extends Control:
	var app

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func cell() -> Vector2:
		var s := minf(size.x / app.cols, size.y / app.rows / 1.0)
		return Vector2(s, s)

	func origin() -> Vector2:
		return ((size - cell() * Vector2(app.cols, app.rows)) / 2.0).floor()

	func card_at(p: Vector2) -> int:
		var q := (p - origin()) / cell()
		if q.x < 0 or q.y < 0 or q.x >= app.cols or q.y >= app.rows:
			return -1
		return int(q.y) * app.cols + int(q.x)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var i := card_at(event.position)
			if i >= 0:
				app.flip(i)
			accept_event()

	func accepts_world_hit(global_pt: Vector2) -> bool:
		var i := card_at(get_global_transform().affine_inverse() * global_pt)
		return i >= 0 and not app.found[i]

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		var i := card_at(get_global_transform().affine_inverse() * global_pt)
		if i >= 0:
			app.peek(i)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.14, 0.12, 0.22))
		var cs := cell()
		var o := origin()
		for i in app.cards.size():
			var r := Rect2(o + Vector2(i % app.cols, i / app.cols) * cs, cs).grow(-cs.x * 0.06)
			if app.is_face_up(i):
				draw_rect(r, Color(0.98, 0.97, 0.93) if not app.found[i] else Color(0.9, 0.97, 0.9))
				app.draw_figure(self, r.get_center(), r.size.x * 0.3, app.cards[i])
				if app._peek.has(i):
					draw_rect(r, Color(1, 0.85, 0.3), false, 3.0)
			else:
				draw_rect(r, Color(0.35, 0.3, 0.7))
				draw_rect(r.grow(-r.size.x * 0.1), Color(0.45, 0.4, 0.82), false, 2.0)
				draw_circle(r.get_center(), r.size.x * 0.1, Color(0.6, 0.55, 0.95))
			draw_rect(r, Color(0.1, 0.1, 0.15, 0.6), false, 1.0)
