extends VBoxContainer
## App "Quebra-cabeça" (pacote da PedroStore): peças com encaixe de verdade.
## Imagem: o desenho do PedroOS (gerado aqui mesmo) ou qualquer imagem da pasta
## /Imagens. De 9 a 36 peças. Arraste as peças para o quadro; perto do lugar certo
## elas encaixam sozinhas e ficam presas.
## World: um tiro arranca a peça atingida (mesmo encaixada) e empurra ela; desfazer devolve.

signal pedro_changed

const COUNTS := [9, 16, 25, 36]
const IMG_DIR := "/Imagens"
const EXTS := ["png", "jpg", "jpeg", "webp", "bmp", "svg"]
const SNAP := 0.3                 ## distância para encaixar (fração da peça)
## Forma do encaixe: (posição ao longo da borda, altura para fora), em frações
const TAB := [Vector2(0, 0), Vector2(0.35, 0), Vector2(0.39, 0.06), Vector2(0.36, 0.15), Vector2(0.35, 0.25),
	Vector2(0.42, 0.33), Vector2(0.5, 0.35), Vector2(0.58, 0.33), Vector2(0.65, 0.25), Vector2(0.64, 0.15),
	Vector2(0.61, 0.06), Vector2(0.65, 0), Vector2(1, 0)]

var world
var window
var desktop
var fs
var image_src := "pedroos"        ## "pedroos" ou caminho em /Imagens
var count_i := 1
var cols := 4
var rows := 4
var vsign: Array = []             ## vsign[r][c]: borda direita da peça (r,c): +1 sai, -1 entra
var hsign: Array = []             ## hsign[r][c]: borda de baixo da peça (r,c)
var pieces: Array = []            ## {"pos": Vector2 (fração do tabuleiro, canto da peça), "placed": bool}
var order: Array = []             ## ordem de desenho (último = por cima)
var moves := 0
var won := false
var show_ghost := false
var tex: Texture2D
var _img: Image
var _undo: Array = []
var _board: Board
var _info: Label
var _count_btn: Button
var _img_btn: Button


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "quebracabeca", "title": "Quebra-cabeça", "icon_label": "Quebra-cabeça",
		"size": Vector2(640, 480), "interaction": 2, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var base := Rect2(c - Vector2(16, 16), Vector2(32, 32))
	var poly := piece_polygon(Vector2(32, 32), [1, 1, -1, -1])
	var pts := PackedVector2Array()
	for p in poly:
		pts.append(base.position + p)
	ci.draw_colored_polygon(pts, Color(0.35, 0.7, 0.95))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0.1, 0.2, 0.35), 1.5)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop
	fs = p_desktop.fs if p_desktop and p_desktop.get("fs") else null


# ---------------------------------------------------------------- a forma da peça

## Polígono de uma peça de tamanho sz; signs = [cima, direita, baixo, esquerda]
## (+1 encaixe para fora, -1 para dentro, 0 borda reta). Sentido horário.
static func piece_polygon(sz: Vector2, signs: Array) -> PackedVector2Array:
	var corners := [Vector2(0, 0), Vector2(sz.x, 0), sz, Vector2(0, sz.y)]
	var k := minf(sz.x, sz.y)
	var out := PackedVector2Array()
	for e in 4:
		var a: Vector2 = corners[e]
		var b: Vector2 = corners[(e + 1) % 4]
		out.append(a)
		if signs[e] == 0:
			continue
		var d := b - a
		var nrm: Vector2 = Vector2(d.y, -d.x).normalized() * signs[e]     # para fora da peça
		var ctrl := []
		for t in TAB:
			ctrl.append(a + d * t.x + nrm * t.y * k)
		# curva suave (Catmull-Rom) pelos pontos do molde, sem repetir as pontas
		for i in range(1, ctrl.size() - 1):
			var p0: Vector2 = ctrl[i - 1]
			var p1: Vector2 = ctrl[i]
			var p2: Vector2 = ctrl[i + 1]
			var p3: Vector2 = ctrl[mini(i + 2, ctrl.size() - 1)]
			for s in 4:
				var u := s / 4.0
				out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u * u * u))
	return out


func signs_of(i: int) -> Array:
	var r := i / cols
	var c := i % cols
	return [
		0 if r == 0 else -int(hsign[r - 1][c]),
		0 if c == cols - 1 else int(vsign[r][c]),
		0 if r == rows - 1 else int(hsign[r][c]),
		0 if c == 0 else -int(vsign[r][c - 1]),
	]


# ---------------------------------------------------------------- interface

func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var bar := HBoxContainer.new()
	add_child(bar)
	_button(bar, "Novo", func(): new_game())
	_img_btn = _button(bar, "Imagem", next_image)
	_count_btn = _button(bar, "", cycle_count)
	_button(bar, "Ver imagem", toggle_ghost)
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info.clip_text = true
	bar.add_child(_info)
	_board = Board.new()
	_board.app = self
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_board)
	if pieces.is_empty():
		new_game()


func _button(bar: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	bar.add_child(b)
	return b


func _refresh() -> void:
	_count_btn.text = "%d peças" % (cols * rows)
	var left := pieces.filter(func(p): return not p.placed).size()
	_info.text = "Completo! %d jogadas" % moves if won else "Faltam %d" % left
	_board.queue_redraw()


## Imagens disponíveis: o desenho do PedroOS e as da pasta /Imagens.
func image_options() -> Array:
	var out := ["pedroos"]
	if fs and fs.exists(IMG_DIR):
		for e in fs.list(IMG_DIR):
			if not e.is_dir and e.name.get_extension().to_lower() in EXTS:
				out.append(fs.join(IMG_DIR, e.name))
	return out


func cycle_count() -> void:
	count_i = (count_i + 1) % COUNTS.size()
	new_game()


func toggle_ghost() -> void:
	show_ghost = not show_ghost
	_refresh()


func next_image() -> void:
	var opts := image_options()
	image_src = opts[(opts.find(image_src) + 1) % opts.size()]
	new_game()


func _load_image() -> void:
	_img = null
	if image_src != "pedroos" and fs and fs.exists(image_src):
		var im := Image.new()
		if im.load(fs.real(image_src)) == OK and im.get_width() > 8:
			var big := maxi(im.get_width(), im.get_height())
			if big > 1024:
				im.resize(int(im.get_width() * 1024.0 / big), int(im.get_height() * 1024.0 / big), Image.INTERPOLATE_BILINEAR)
			_img = im
	if _img == null:
		image_src = "pedroos"
		_img = make_pedroos_image(800, 600)
	tex = ImageTexture.create_from_image(_img)


func aspect() -> float:
	return float(_img.get_width()) / float(_img.get_height()) if _img else 4.0 / 3.0


# ---------------------------------------------------------------- jogo

func new_game(rng_seed := -1) -> void:
	_load_image()
	var n: int = COUNTS[count_i]
	cols = maxi(2, int(round(sqrt(n * aspect()))))
	rows = maxi(2, int(round(float(n) / cols)))
	var rng := RandomNumberGenerator.new()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	vsign = []
	hsign = []
	for r in rows:
		var vr := []
		var hr := []
		for c in cols:
			vr.append(1 if rng.randf() < 0.5 else -1)
			hr.append(1 if rng.randf() < 0.5 else -1)
		vsign.append(vr)
		hsign.append(hr)
	pieces = []
	order = []
	for i in cols * rows:
		pieces.append({"pos": Vector2(-1, -1), "placed": false})
		order.append(i)
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	moves = 0
	won = false
	_undo.clear()
	_scatter_rng = rng
	if _board:
		_board.ensure_scattered()
		_refresh()


var _scatter_rng: RandomNumberGenerator


func _snap_entry(i: int) -> Dictionary:
	return {"i": i, "pos": pieces[i].pos, "placed": pieces[i].placed, "moves": moves}


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	var u: Dictionary = _undo.pop_back()
	pieces[u.i].pos = u.pos
	pieces[u.i].placed = u.placed
	moves = u.moves
	won = false
	_refresh()


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


## Peça solta depois de arrastar: perto do lugar certo, encaixa.
func drop_piece(i: int, before: Dictionary) -> void:
	_undo.append(before)
	moves += 1
	var correct := _board.correct_frac(i)
	var tol := _board.piece_frac() * SNAP
	var d: Vector2 = (pieces[i].pos - correct).abs()
	if d.x <= tol.x and d.y <= tol.y:
		pieces[i].pos = correct
		pieces[i].placed = true
		order.erase(i)
		order.push_front(i)              # encaixadas ficam por baixo
		_sound("bip", 1.6)
		if pieces.all(func(p): return p.placed):
			won = true
			if desktop and desktop.get("audio"):
				desktop.audio.play_event("instalar")
			if world:
				world.spawn_glyphs(_board.get_global_rect().get_center(), "COMPLETO", Color(1, 0.85, 0.3), 24, "App:quebracabeca")
	else:
		_sound("clique", 1.1)
	pedro_changed.emit()
	_refresh()


## Tiro: arranca e empurra a peça.
func knock(i: int, dir: Vector2) -> void:
	_undo.append(_snap_entry(i))
	pieces[i].placed = false
	won = false
	var pf := _board.piece_frac()
	var push := dir.normalized() * Vector2(pf.x, pf.y) * 1.6
	pieces[i].pos = (pieces[i].pos + push).clamp(Vector2.ZERO, Vector2.ONE - pf)
	order.erase(i)
	order.append(i)
	_sound("impacto", 1.2)
	pedro_changed.emit()
	_refresh()


func _sound(name: String, pitch: float) -> void:
	if desktop and desktop.get("audio"):
		desktop.audio.play(name, Vector2.INF, "App:quebracabeca", pitch, -8.0)


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	var ps := []
	for p in pieces:
		ps.append([p.pos.x, p.pos.y, p.placed])
	return {"img": image_src, "count": count_i, "cols": cols, "rows": rows, "v": vsign, "h": hsign,
		"pieces": ps, "order": order, "moves": moves, "won": won}


func pedro_load_state(st: Dictionary) -> void:
	var ps: Array = st.get("pieces", [])
	var c := int(st.get("cols", 0))
	var r := int(st.get("rows", 0))
	if ps.size() != c * r or c < 2:
		return
	image_src = str(st.get("img", "pedroos"))
	count_i = int(st.get("count", 1))
	_load_image()
	cols = c
	rows = r
	vsign = (st.v as Array).map(func(row): return (row as Array).map(func(v): return int(v)))
	hsign = (st.h as Array).map(func(row): return (row as Array).map(func(v): return int(v)))
	pieces = []
	for p in ps:
		pieces.append({"pos": Vector2(float(p[0]), float(p[1])), "placed": bool(p[2])})
	order = (st.order as Array).map(func(v): return int(v))
	moves = int(st.get("moves", 0))
	won = bool(st.get("won", false))
	_undo.clear()
	_refresh()


# ---------------------------------------------------------------- o desenho do PedroOS

## Céu de fim de tarde com estrelas, sol, montanhas, chão quadriculado e a nave.
static func make_pedroos_image(w: int, h: int) -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var horizon := int(h * 0.64)
	for y in range(0, horizon, 2):
		var t := float(y) / horizon
		im.fill_rect(Rect2i(0, y, w, 2), Color(0.06, 0.07, 0.24).lerp(Color(0.95, 0.45, 0.5), pow(t, 1.6)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for k in 140:
		var x := rng.randi_range(0, w - 3)
		var y := rng.randi_range(0, int(horizon * 0.55))
		var s := 1 if rng.randf() < 0.8 else 2
		im.fill_rect(Rect2i(x, y, s, s), Color(1, 1, 1, rng.randf_range(0.5, 1.0)))
	# sol com faixas
	var sc := Vector2i(int(w * 0.66), int(h * 0.46))
	var sr := int(h * 0.17)
	for dy in range(-sr, sr):
		var half := int(sqrt(float(sr * sr - dy * dy)))
		var y := sc.y + dy
		if dy > sr * 0.15 and (dy / 7) % 2 == 0:
			continue
		var t := float(dy + sr) / (2 * sr)
		im.fill_rect(Rect2i(sc.x - half, y, half * 2, 1), Color(1.0, 0.92, 0.35).lerp(Color(1.0, 0.35, 0.45), t))
	# montanhas (duas camadas)
	for layer in 2:
		var col := Color(0.32, 0.16, 0.42) if layer == 0 else Color(0.16, 0.08, 0.26)
		var base := horizon - (int(h * 0.14) if layer == 0 else int(h * 0.06))
		for x in range(0, w, 2):
			var fx := float(x) / w
			var top := base - int(h * (0.08 + 0.06 * layer) * (0.6 * sin(fx * (9.0 + layer * 5.0) + layer) + 0.4 * sin(fx * 23.0 + layer * 2.0)) + h * 0.04)
			im.fill_rect(Rect2i(x, top, 2, horizon - top), col)
	# chão quadriculado em perspectiva
	im.fill_rect(Rect2i(0, horizon, w, h - horizon), Color(0.07, 0.03, 0.14))
	var vp := Vector2(w * 0.5, horizon)
	for k in range(-14, 15):
		var bottom := Vector2(w * 0.5 + k * w * 0.11, h)
		for s in 220:
			var p := vp.lerp(bottom, s / 220.0)
			if p.x >= 0 and p.x < w and p.y < h:
				im.fill_rect(Rect2i(int(p.x), int(p.y), 2, 1), Color(0.95, 0.35, 0.75))
	var yy := 0.0
	var gap := 3.0
	while horizon + yy < h:
		im.fill_rect(Rect2i(0, int(horizon + yy), w, 1), Color(0.95, 0.35, 0.75))
		gap *= 1.35
		yy += gap
	# nave do PedroOS
	var nc := Vector2(w * 0.3, h * 0.3)
	var ns := h * 0.09
	for dy in range(int(-ns), int(ns * 0.8)):
		var t := (dy + ns) / (ns * 1.8)
		var half := int(ns * 0.75 * t)
		im.fill_rect(Rect2i(int(nc.x) - half, int(nc.y) + dy, half * 2 + 1, 1), Color(0.55, 0.9, 1.0))
	im.fill_rect(Rect2i(int(nc.x) - int(ns * 0.2), int(nc.y + ns * 0.8), int(ns * 0.4), int(ns * 0.35)), Color(1.0, 0.7, 0.2))
	# tiro e asteroide
	for k in 30:
		im.fill_rect(Rect2i(int(nc.x + ns + k * 4), int(nc.y - ns * 0.5 - k * 2), 3, 3), Color(1, 0.9, 0.4, 1.0 - k / 30.0))
	var ac := Vector2i(int(w * 0.5), int(h * 0.12))
	var ar := int(h * 0.045)
	for dy in range(-ar, ar):
		var half := int(sqrt(float(ar * ar - dy * dy)))
		im.fill_rect(Rect2i(ac.x - half, ac.y + dy, half * 2, 1), Color(0.55, 0.5, 0.48))
	return im


# ---------------------------------------------------------------- o tabuleiro

class Board extends Control:
	var app
	var _drag := -1
	var _grab := Vector2.ZERO
	var _before: Dictionary = {}
	var _moved := false
	var _poly_cache := {}
	var _cache_size := Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		resized.connect(func(): _poly_cache.clear(); ensure_scattered())

	## Quadro onde a imagem se monta (no meio do tabuleiro).
	func frame() -> Rect2:
		var a: float = app.aspect()
		var h := minf(size.y * 0.74, size.x * 0.56 / a)
		var w := h * a
		return Rect2((size - Vector2(w, h)) / 2.0, Vector2(w, h))

	func piece_px() -> Vector2:
		var f := frame()
		return Vector2(f.size.x / app.cols, f.size.y / app.rows)

	func piece_frac() -> Vector2:
		return piece_px() / size if size.x > 0 and size.y > 0 else Vector2(0.1, 0.1)

	func correct_frac(i: int) -> Vector2:
		var f := frame()
		var pp := piece_px()
		return (f.position + Vector2(i % app.cols, i / app.cols) * pp) / size

	## Espalha as peças ainda sem lugar (fora do quadro, se couber).
	func ensure_scattered() -> void:
		if size.x < 40 or size.y < 40 or app.pieces.is_empty():
			return
		var rng: RandomNumberGenerator = app._scatter_rng if app._scatter_rng else RandomNumberGenerator.new()
		var pf := piece_frac()
		var fr := frame()
		var fr_frac := Rect2(fr.position / size, fr.size / size).grow(-0.02)
		for p in app.pieces:
			if p.pos.x >= 0:
				continue
			var best := Vector2(rng.randf() * (1 - pf.x), rng.randf() * (1 - pf.y))
			for tries in 40:
				var cand := Vector2(rng.randf() * (1 - pf.x), rng.randf() * (1 - pf.y))
				if not Rect2(cand, pf).intersects(fr_frac):
					best = cand
					break
			p.pos = best
		queue_redraw()

	func poly(i: int) -> PackedVector2Array:
		if _cache_size != size:
			_poly_cache.clear()
			_cache_size = size
		if not _poly_cache.has(i):
			_poly_cache[i] = app.piece_polygon(piece_px(), app.signs_of(i))
		return _poly_cache[i]

	func piece_at(p: Vector2, include_placed := false) -> int:
		for k in range(app.order.size() - 1, -1, -1):
			var i: int = app.order[k]
			if app.pieces[i].placed and not include_placed:
				continue
			var local: Vector2 = p - app.pieces[i].pos * size
			if Geometry2D.is_point_in_polygon(local, poly(i)):
				return i
		return -1

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_drag = piece_at(event.position)
				if _drag >= 0:
					_grab = event.position - app.pieces[_drag].pos * size
					_before = app._snap_entry(_drag)
					_moved = false
					app.order.erase(_drag)
					app.order.append(_drag)
					queue_redraw()
			elif _drag >= 0:
				if _moved:
					app.drop_piece(_drag, _before)
				_drag = -1
			accept_event()
		elif event is InputEventMouseMotion and _drag >= 0:
			var pf := piece_frac()
			app.pieces[_drag].pos = ((event.position - _grab) / size).clamp(Vector2.ZERO, Vector2.ONE - pf)
			_moved = true
			queue_redraw()
			accept_event()

	func accepts_world_hit(global_pt: Vector2) -> bool:
		return piece_at(get_global_transform().affine_inverse() * global_pt, true) >= 0

	func on_world_hit(global_pt: Vector2, dir: Vector2) -> void:
		var i := piece_at(get_global_transform().affine_inverse() * global_pt, true)
		if i >= 0:
			app.knock(i, dir)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.14, 0.12))
		var fr := frame()
		draw_rect(fr.grow(4), Color(0.08, 0.07, 0.06))
		draw_rect(fr, Color(0.24, 0.21, 0.18))
		if app.show_ghost and app.tex:
			draw_texture_rect(app.tex, fr, false, Color(1, 1, 1, 0.3))
		var pp := piece_px()
		for i in app.order:
			var p: Dictionary = app.pieces[i]
			if p.pos.x < 0:
				continue
			var origin: Vector2 = p.pos * size
			var base := Vector2(i % app.cols, i / app.cols) * pp
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			for q in poly(i):
				pts.append(origin + q)
				uvs.append((base + q) / fr.size)
			if not p.placed:
				var shadow := PackedVector2Array()
				for q in pts:
					shadow.append(q + Vector2(3, 4))
				draw_colored_polygon(shadow, Color(0, 0, 0, 0.35))
			draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, app.tex)
			var outline := pts.duplicate()
			outline.append(pts[0])
			draw_polyline(outline, Color(0, 0, 0, 0.25 if p.placed else 0.55), 1.0 if p.placed else 1.5, true)
