extends VBoxContainer
## App "Paciência" (pacote da PedroStore): Klondike, tirando 1 carta por vez.
## Arraste cartas (ou um monte de cartas abertas) entre as colunas e para as pilhas
## de naipe; um toque numa carta manda ela para o melhor lugar possível.
## World: um tiro numa carta que pode subir para a pilha de naipe manda ela para lá;
## nas outras, a carta treme e o valor dela cai em letras. Desfazer volta qualquer jogada.

signal pedro_changed

const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const RED := Color(0.82, 0.12, 0.15)
const BLACK := Color(0.1, 0.1, 0.12)

var world
var window
var desktop
## Estado do jogo: cartas são {"r": 1..13, "s": 0..3 (♠ ♥ ♦ ♣), "up": bool}
var stock: Array = []
var waste: Array = []
var found: Array = [[], [], [], []]
var tab: Array = [[], [], [], [], [], [], []]
var moves := 0
var won := false
var _undo: Array = []
var _board: Board
var _info: Label


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "paciencia", "title": "Paciência", "icon_label": "Paciência",
		"size": Vector2(620, 460), "interaction": 2, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	for k in 3:
		var r := Rect2(c + Vector2(-20 + k * 9, -22 + k * 4), Vector2(26, 36))
		ci.draw_rect(r, Color(0.98, 0.98, 0.96))
		ci.draw_rect(r, Color(0.3, 0.3, 0.35), false, 1.5)
	draw_suit(ci, c + Vector2(5, 4), 9.0, 1)
	ci.draw_string(ThemeDB.fallback_font, c + Vector2(-1, -4), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RED)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop


# ---------------------------------------------------------------- interface

func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var bar := HBoxContainer.new()
	add_child(bar)
	var b := Button.new()
	b.text = "Novo jogo"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): new_game())
	bar.add_child(b)
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info.clip_text = true
	bar.add_child(_info)
	_board = Board.new()
	_board.app = self
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_board)
	if stock.is_empty() and waste.is_empty() and tab[0].is_empty():
		new_game()


func _refresh() -> void:
	var left: int = 52 - found.reduce(func(a, f): return a + f.size(), 0)
	_info.text = "Você venceu!  %d jogadas" % moves if won else "Jogadas %d   Faltam %d" % [moves, left]
	_board.queue_redraw()


# ---------------------------------------------------------------- regras

func new_game(seed_value := -1) -> void:
	var deck := []
	for s in 4:
		for r in range(1, 14):
			deck.append({"r": r, "s": s, "up": false})
	var rng := RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = deck[i]
		deck[i] = deck[j]
		deck[j] = t
	tab = [[], [], [], [], [], [], []]
	for c in 7:
		for k in c + 1:
			var card: Dictionary = deck.pop_back()
			card.up = k == c
			tab[c].append(card)
	stock = deck
	waste = []
	found = [[], [], [], []]
	moves = 0
	won = false
	_undo.clear()
	_refresh()


static func is_red(card: Dictionary) -> bool:
	return card.s == 1 or card.s == 2


func _snapshot() -> Dictionary:
	return {"stock": stock.duplicate(true), "waste": waste.duplicate(true), "found": found.duplicate(true),
		"tab": tab.duplicate(true), "moves": moves, "won": won}


func _restore(st: Dictionary) -> void:
	stock = st.stock
	waste = st.waste
	found = st.found
	tab = st.tab
	moves = st.moves
	won = st.won


func _commit_move() -> void:
	moves += 1
	# carta fechada que ficou no topo de uma coluna vira sozinha
	for col in tab:
		if not col.is_empty() and not col[-1].up:
			col[-1].up = true
	won = found.all(func(f): return f.size() == 13)
	pedro_changed.emit()
	if won and desktop and desktop.get("audio"):
		desktop.audio.play_event("instalar")
		if world:
			world.spawn_glyphs(_board.get_global_rect().get_center(), "VOCÊ VENCEU", Color(1, 0.85, 0.3), 26, "App:paciencia")
	_refresh()


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	_restore(_undo.pop_back())
	_refresh()


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


## Toque no monte: vira uma carta (ou devolve o descarte ao monte).
func draw_stock() -> void:
	if stock.is_empty() and waste.is_empty():
		return
	_undo.append(_snapshot())
	if stock.is_empty():
		while not waste.is_empty():
			var c: Dictionary = waste.pop_back()
			c.up = false
			stock.append(c)
	else:
		var c: Dictionary = stock.pop_back()
		c.up = true
		waste.append(c)
	_click()
	_commit_move()


func can_found(card: Dictionary, f: int) -> bool:
	var pile: Array = found[f]
	if pile.is_empty():
		return card.r == 1
	return pile[-1].s == card.s and pile[-1].r == card.r - 1


func can_tab(card: Dictionary, c: int) -> bool:
	var col: Array = tab[c]
	if col.is_empty():
		return card.r == 13
	var top: Dictionary = col[-1]
	return top.up and is_red(top) != is_red(card) and top.r == card.r + 1


## Cartas que saem de uma origem: {"kind": "waste"|"found"|"tab", "i": pilha, "j": índice}
func cards_from(src: Dictionary) -> Array:
	match src.kind:
		"waste":
			return [waste[-1]] if not waste.is_empty() else []
		"found":
			return [found[src.i][-1]] if not found[src.i].is_empty() else []
		"tab":
			var col: Array = tab[src.i]
			if src.j < 0 or src.j >= col.size() or not col[src.j].up:
				return []
			return col.slice(src.j)
	return []


func _remove_from(src: Dictionary, n: int) -> void:
	var pile: Array = waste if src.kind == "waste" else (found[src.i] if src.kind == "found" else tab[src.i])
	for k in n:
		pile.pop_back()


## Tenta mover; dst = {"kind": "found"|"tab", "i": n}. true se moveu.
func try_move(src: Dictionary, dst: Dictionary) -> bool:
	var cards := cards_from(src)
	if cards.is_empty():
		return false
	if dst.kind == src.kind and dst.i == src.get("i", -1):
		return false
	var ok := false
	if dst.kind == "found":
		ok = cards.size() == 1 and can_found(cards[0], dst.i)
	elif dst.kind == "tab":
		ok = can_tab(cards[0], dst.i)
	if not ok:
		return false
	_undo.append(_snapshot())
	_remove_from(src, cards.size())
	var target: Array = found[dst.i] if dst.kind == "found" else tab[dst.i]
	for c in cards:
		target.append(c)
	_click()
	_commit_move()
	return true


## Toque numa carta: pilha de naipe se der; senão a primeira coluna que aceita.
func auto_move(src: Dictionary) -> bool:
	var cards := cards_from(src)
	if cards.is_empty():
		return false
	if cards.size() == 1 and src.kind != "found":
		for f in 4:
			if can_found(cards[0], f):
				return try_move(src, {"kind": "found", "i": f})
	for c in 7:
		if src.kind == "tab" and src.i == c:
			continue
		# rei não sai de uma coluna (que ficaria vazia) para outra vazia
		if cards[0].r == 13 and tab[c].is_empty() and src.kind == "tab" and src.j == 0:
			continue
		if can_tab(cards[0], c):
			return try_move(src, {"kind": "tab", "i": c})
	return false


func _click() -> void:
	if desktop and desktop.get("audio"):
		desktop.audio.play("clique", Vector2.INF, "App:paciencia", randf_range(0.9, 1.2), -8.0)


## Tiro numa carta.
func shoot_card(src: Dictionary, global_pt: Vector2) -> void:
	var cards := cards_from(src)
	if src.kind == "stock":
		draw_stock()
		return
	if cards.size() == 1 and src.kind != "found":
		for f in 4:
			if can_found(cards[0], f):
				try_move(src, {"kind": "found", "i": f})
				return
	var card = cards[0] if not cards.is_empty() else null
	if card == null and src.kind == "tab" and src.j >= 0 and src.j < tab[src.i].size():
		card = tab[src.i][src.j]
	_board.shake(global_pt)
	if world and card != null and card.up:
		world.spawn_glyphs(global_pt, RANKS[card.r - 1], RED if is_red(card) else Color(0.9, 0.9, 0.95), 18, "App:paciencia")


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	return _snapshot()


func pedro_load_state(st: Dictionary) -> void:
	if not st.has("tab"):
		return
	var fix := func(arr: Array) -> Array:
		var out := []
		for c in arr:
			out.append({"r": int(c.r), "s": int(c.s), "up": bool(c.up)})
		return out
	stock = fix.call(st.stock)
	waste = fix.call(st.waste)
	found = []
	for f in st.found:
		found.append(fix.call(f))
	tab = []
	for c in st.tab:
		tab.append(fix.call(c))
	moves = int(st.get("moves", 0))
	won = bool(st.get("won", false))
	_undo.clear()
	_refresh()


# ---------------------------------------------------------------- desenho dos naipes

## Naipe desenhado (a fonte padrão não tem ♠♥♦♣): 0 ♠, 1 ♥, 2 ♦, 3 ♣.
static func draw_suit(ci: CanvasItem, c: Vector2, r: float, s: int) -> void:
	var col := RED if s == 1 or s == 2 else BLACK
	match s:
		1:
			ci.draw_circle(c + Vector2(-r * 0.45, -r * 0.2), r * 0.52, col)
			ci.draw_circle(c + Vector2(r * 0.45, -r * 0.2), r * 0.52, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.95, -r * 0.05), c + Vector2(r * 0.95, -r * 0.05), c + Vector2(0, r * 0.95)]), col)
		2:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0), c + Vector2(0, r), c + Vector2(-r * 0.7, 0)]), col)
		0:
			ci.draw_circle(c + Vector2(-r * 0.45, r * 0.15), r * 0.5, col)
			ci.draw_circle(c + Vector2(r * 0.45, r * 0.15), r * 0.5, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.93, r * 0.05), c + Vector2(r * 0.93, r * 0.05), c + Vector2(0, -r)]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.3), c + Vector2(r * 0.35, r), c + Vector2(-r * 0.35, r)]), col)
		3:
			ci.draw_circle(c + Vector2(0, -r * 0.45), r * 0.42, col)
			ci.draw_circle(c + Vector2(-r * 0.47, r * 0.15), r * 0.42, col)
			ci.draw_circle(c + Vector2(r * 0.47, r * 0.15), r * 0.42, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 0), c + Vector2(r * 0.35, r), c + Vector2(-r * 0.35, r)]), col)


# ---------------------------------------------------------------- a mesa

class Board extends Control:
	var app
	var cw := 60.0
	var ch := 84.0
	var gap := 8.0
	var _drag: Dictionary = {}       ## {"src", "cards", "grab", "pos"}
	var _press := Vector2.ZERO
	var _press_src: Dictionary = {}
	var _down := false
	var _shake_pt := Vector2.INF
	var _shake_t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true

	func _layout() -> void:
		cw = minf((size.x - gap * 8) / 7.0, (size.y - gap * 3) / 4.6 / 1.4)
		cw = maxf(cw, 24.0)
		ch = cw * 1.4

	func slot_pos(i: int) -> Vector2:
		return Vector2(gap + i * (cw + gap), gap)

	## posição da carta j da coluna c
	func tab_pos(c: int, j: int) -> Vector2:
		var col: Array = app.tab[c]
		var y := gap * 2 + ch
		var down_step := ch * 0.16
		var up_step := ch * 0.28
		var need := 0.0
		for k in col.size() - 1:
			need += up_step if col[k].up else down_step
		var room := size.y - y - ch - gap
		var squeeze := 1.0 if need <= room or need <= 0.0 else room / need
		for k in j:
			y += (up_step if col[k].up else down_step) * squeeze
		return Vector2(gap + c * (cw + gap), y)

	## O que está sob o ponto (local): origem de arrasto/toque.
	func hit(p: Vector2) -> Dictionary:
		if Rect2(slot_pos(0), Vector2(cw, ch)).has_point(p):
			return {"kind": "stock"}
		if Rect2(slot_pos(1), Vector2(cw, ch)).has_point(p) and not app.waste.is_empty():
			return {"kind": "waste"}
		for f in 4:
			if Rect2(slot_pos(3 + f), Vector2(cw, ch)).has_point(p) and not app.found[f].is_empty():
				return {"kind": "found", "i": f}
		for c in 7:
			var col: Array = app.tab[c]
			for j in range(col.size() - 1, -1, -1):
				if Rect2(tab_pos(c, j), Vector2(cw, ch)).has_point(p):
					return {"kind": "tab", "i": c, "j": j}
		return {}

	## Onde soltar: pilha de naipe ou coluna mais perto do centro da carta arrastada.
	func drop_target(center: Vector2) -> Dictionary:
		for f in 4:
			if Rect2(slot_pos(3 + f), Vector2(cw, ch)).grow(cw * 0.3).has_point(center):
				return {"kind": "found", "i": f}
		var best := -1
		var bd := INF
		for c in 7:
			var x := gap + c * (cw + gap) + cw / 2.0
			var d := absf(center.x - x)
			if d < bd and center.y > gap + ch * 0.5:
				bd = d
				best = c
		if best >= 0 and bd < cw:
			return {"kind": "tab", "i": best}
		return {}

	func _gui_input(event: InputEvent) -> void:
		_layout()
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_down = true
				_press = event.position
				_press_src = hit(event.position)
				_drag = {}
			elif _down:
				_down = false
				if not _drag.is_empty():
					var center: Vector2 = _drag.pos + Vector2(cw, ch) / 2.0
					var dst := drop_target(center)
					if dst.is_empty() or not app.try_move(_drag.src, dst):
						pass
					_drag = {}
					queue_redraw()
				elif not _press_src.is_empty():
					if _press_src.kind == "stock":
						app.draw_stock()
					else:
						app.auto_move(_press_src)
			accept_event()
		elif event is InputEventMouseMotion and _down:
			if _drag.is_empty() and not _press_src.is_empty() and _press_src.kind != "stock" and event.position.distance_to(_press) > 8:
				var cards: Array = app.cards_from(_press_src)
				if not cards.is_empty():
					var origin := _card_origin(_press_src)
					_drag = {"src": _press_src, "cards": cards, "grab": _press - origin, "pos": origin}
			if not _drag.is_empty():
				_drag.pos = event.position - _drag.grab
				queue_redraw()
			accept_event()

	func _card_origin(src: Dictionary) -> Vector2:
		match src.kind:
			"waste":
				return slot_pos(1)
			"found":
				return slot_pos(3 + src.i)
			"tab":
				return tab_pos(src.i, src.j)
		return Vector2.ZERO

	func shake(global_pt: Vector2) -> void:
		_shake_pt = get_global_transform().affine_inverse() * global_pt
		_shake_t = 0.4

	func _process(delta: float) -> void:
		if _shake_t > 0.0:
			_shake_t -= delta
			queue_redraw()

	func accepts_world_hit(global_pt: Vector2) -> bool:
		_layout()
		return not hit(get_global_transform().affine_inverse() * global_pt).is_empty()

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		_layout()
		var src := hit(get_global_transform().affine_inverse() * global_pt)
		if not src.is_empty():
			app.shoot_card(src, global_pt)

	# -------- desenho

	func _draw() -> void:
		_layout()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.42, 0.22))
		var dragging: Array = _drag.get("cards", [])
		# monte
		if app.stock.is_empty():
			_draw_slot(slot_pos(0), "↺")
		else:
			_draw_back(slot_pos(0))
		# descarte
		if app.waste.is_empty():
			_draw_slot(slot_pos(1), "")
		else:
			var show: int = app.waste.size() - (1 if not dragging.is_empty() and _drag.src.kind == "waste" else 0)
			if show > 0:
				_draw_card(slot_pos(1), app.waste[show - 1])
			else:
				_draw_slot(slot_pos(1), "")
		# pilhas de naipe
		for f in 4:
			var pile: Array = app.found[f]
			var show: int = pile.size() - (1 if not dragging.is_empty() and _drag.src.kind == "found" and _drag.src.i == f else 0)
			if show > 0:
				_draw_card(slot_pos(3 + f), pile[show - 1])
			else:
				_draw_slot(slot_pos(3 + f), "A")
		# colunas
		for c in 7:
			var col: Array = app.tab[c]
			if col.is_empty():
				_draw_slot(tab_pos(c, 0), "K")
			var stop: int = col.size()
			if not dragging.is_empty() and _drag.src.kind == "tab" and _drag.src.i == c:
				stop = _drag.src.j
			for j in stop:
				var p := tab_pos(c, j)
				if _shake_t > 0.0 and Rect2(p, Vector2(cw, ch)).has_point(_shake_pt) and j == stop - 1:
					p += Vector2(sin(_shake_t * 60.0) * 4.0, 0)
				if col[j].up:
					_draw_card(p, col[j])
				else:
					_draw_back(p)
		# cartas sendo arrastadas
		for k in dragging.size():
			_draw_card(_drag.pos + Vector2(0, k * ch * 0.28), dragging[k], true)

	func _draw_slot(p: Vector2, label: String) -> void:
		var r := Rect2(p, Vector2(cw, ch))
		draw_rect(r, Color(0, 0, 0, 0.18))
		draw_rect(r, Color(1, 1, 1, 0.25), false, 1.5)
		if label != "":
			draw_string(ThemeDB.fallback_font, Vector2(p.x, p.y + ch * 0.6), label, HORIZONTAL_ALIGNMENT_CENTER, cw, int(cw * 0.4), Color(1, 1, 1, 0.3))

	func _draw_back(p: Vector2) -> void:
		var r := Rect2(p, Vector2(cw, ch))
		draw_rect(r, Color(0.16, 0.25, 0.55))
		draw_rect(r.grow(-3), Color(0.26, 0.38, 0.75))
		for k in 4:
			draw_line(r.position + Vector2(4, 6 + k * ch * 0.24), r.position + Vector2(cw - 4, 6 + k * ch * 0.24 + ch * 0.12), Color(1, 1, 1, 0.15), 1.0)
		draw_rect(r, Color(1, 1, 1, 0.8), false, 1.0)

	func _draw_card(p: Vector2, card: Dictionary, lifted := false) -> void:
		var r := Rect2(p, Vector2(cw, ch))
		if lifted:
			draw_rect(Rect2(p + Vector2(3, 4), r.size), Color(0, 0, 0, 0.3))
		draw_rect(r, Color(0.99, 0.99, 0.97))
		draw_rect(r, Color(0.35, 0.35, 0.4), false, 1.0)
		var col: Color = RED if app.is_red(card) else BLACK
		var fs := int(maxf(10.0, cw * 0.28))
		draw_string(ThemeDB.fallback_font, p + Vector2(3, fs), RANKS[card.r - 1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		app.draw_suit(self, p + Vector2(cw - cw * 0.2, cw * 0.2), cw * 0.13, card.s)
		app.draw_suit(self, p + Vector2(cw / 2.0, ch * 0.62), cw * 0.26, card.s)
