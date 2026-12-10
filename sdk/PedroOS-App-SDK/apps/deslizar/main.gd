extends VBoxContainer
## App "Slide Puzzle" (pacote da PedroStore): o clássico quebra-cabeça de deslizar.
## Toque numa peça na mesma linha ou coluna do espaço vazio: ela (e as do caminho)
## deslizam.
## Fases com imagens (praia, gelo, mapas de Portugal, Brasil e do mundo, fundo do mar,
## espaço, alienígenas), de 3×3 a 6×6; resolver libera a próxima. Modo Livre: só
## números, cada peça com a cor do lugar certo (resolvido, vira um degradê).
## As imagens ficam em fases/*.webp (geradas por tools/gerar_fases_slide.py).
## World: um tiro empurra a peça atingida (se ela pode andar); desfazer volta.

signal pedro_changed

const SIZES := [3, 4, 5]
const BEST_FILE := "user://app_deslizar.cfg"
const FASES := [
	{"id": "praia", "nome": "Praia", "n": 3},
	{"id": "gelo", "nome": "Lugar gelado", "n": 3},
	{"id": "portugal", "nome": "Mapa: Portugal", "n": 4},
	{"id": "mar", "nome": "Fundo do mar", "n": 4},
	{"id": "brasil", "nome": "Mapa: Brasil", "n": 4},
	{"id": "espaco", "nome": "Espaço sideral", "n": 5},
	{"id": "aliens", "nome": "Alienígenas", "n": 5},
	{"id": "mundo", "nome": "Mapa: O mundo", "n": 6},
]

var world
var window
var desktop
var n := 4
var tiles: Array = []        ## tiles[i] = número da peça na casa i (0 = vazio)
var moves := 0
var solved := false
var best := {}
var mode := "menu"           ## "menu" (escolher fase), "fase" ou "livre"
var fase := 0
var unlocked := 1            ## quantas fases já liberadas
var fase_best := {}          ## id da fase -> menos jogadas
var show_numbers := true
var show_preview := false
var _tex_cache := {}
var _undo: Array = []
var _anim := {}              ## peça -> posição desenhada (animação)
var _board: Board
var _info: Label
var _size_btn: Button


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "deslizar", "title": "Slide Puzzle", "icon_label": "Slide Puzzle",
		"size": Vector2(400, 460), "interaction": 2, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var nums := [1, 2, 3, 4, 5, 6, 7, 8, 0]
	for i in 9:
		if nums[i] == 0:
			continue
		var r := Rect2(c + Vector2(-21 + (i % 3) * 14, -21 + (i / 3) * 14), Vector2(13, 13))
		ci.draw_rect(r, tile_color(nums[i], 3))
	ci.draw_rect(Rect2(c - Vector2(22, 22), Vector2(44, 44)), Color(0.85, 0.88, 0.95), false, 1.5)


## Cor da peça pelo lugar certo dela (degradê em diagonal).
static func tile_color(num: int, size_n: int) -> Color:
	var i := num - 1
	var t := (float(i % size_n) + float(i / size_n)) / float(2 * (size_n - 1))
	return Color.from_hsv(lerpf(0.55, 0.95, t), 0.6, 0.9)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop


# ---------------------------------------------------------------- interface

func _ready() -> void:
	var cfg := ConfigFile.new()
	cfg.load(BEST_FILE)
	best = cfg.get_value("deslizar", "recordes", {})
	unlocked = int(cfg.get_value("deslizar", "liberadas", 1))
	fase_best = cfg.get_value("deslizar", "recordes_fases", {})
	add_theme_constant_override("separation", 4)
	var bar := HBoxContainer.new()
	add_child(bar)
	_bar_button(bar, "Fases", open_menu)
	_bar_button(bar, "Embaralhar", reshuffle)
	_size_btn = _bar_button(bar, "", func(): new_game(SIZES[(SIZES.find(n) + 1) % SIZES.size()]))
	_view_btn = _bar_button(bar, "Ver", toggle_preview)
	_num_btn = _bar_button(bar, "Nº", toggle_numbers)
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info.clip_text = true
	bar.add_child(_info)
	_board = Board.new()
	_board.app = self
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_board)
	if tiles.is_empty():
		new_game(n)
		mode = "menu"
	_refresh()


var _view_btn: Button
var _num_btn: Button


func _bar_button(bar: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	bar.add_child(b)
	return b


func _refresh() -> void:
	_size_btn.text = "%d×%d" % [n, n]
	_size_btn.visible = mode == "livre"
	_view_btn.visible = mode == "fase"
	_num_btn.visible = mode == "fase"
	_view_btn.text = "Esconder" if show_preview else "Ver"
	_num_btn.text = "Nº" if show_numbers else "Sem nº"
	if mode == "menu":
		_info.text = "Escolha uma fase (%d de %d liberadas)" % [unlocked, FASES.size()]
	elif mode == "fase":
		var f: Dictionary = FASES[fase]
		var rec: String = (" · recorde %d" % int(fase_best[f.id])) if fase_best.has(f.id) else ""
		_info.text = ("%s: resolvido em %d!" % [f.nome, moves] if solved else "%s · %d jogadas" % [f.nome, moves]) + rec
	else:
		var rec: String = (" · recorde %d" % int(best[str(n)])) if best.has(str(n)) else ""
		_info.text = ("Resolvido em %d jogadas!" % moves if solved else "Jogadas %d" % moves) + rec
	_board.queue_redraw()


# ---------------------------------------------------------------- fases

## Textura da imagem de uma fase (fases/<id>.webp dentro do pacote).
func fase_texture(id: String) -> Texture2D:
	if _tex_cache.has(id):
		return _tex_cache[id]
	var path: String = (get_script().resource_path.get_base_dir()).path_join("fases/%s.webp" % id)
	var bytes := FileAccess.get_file_as_bytes(path)
	var tex: Texture2D = null
	if not bytes.is_empty():
		var im := Image.new()
		if im.load_webp_from_buffer(bytes) == OK:
			tex = ImageTexture.create_from_image(im)
	_tex_cache[id] = tex
	return tex


func current_texture() -> Texture2D:
	return fase_texture(FASES[fase].id) if mode == "fase" else null


func open_menu() -> void:
	mode = "menu"
	show_preview = false
	_refresh()


func start_fase(i: int, rng_seed := -1) -> bool:
	if i < 0 or i >= FASES.size() or i >= unlocked:
		return false
	fase = i
	mode = "fase"
	show_preview = false
	new_game(FASES[i].n, rng_seed, true)
	return true


func reshuffle() -> void:
	if mode == "fase":
		start_fase(fase)
	elif mode == "livre":
		new_game(n)


func toggle_preview() -> void:
	show_preview = not show_preview
	_refresh()


func toggle_numbers() -> void:
	show_numbers = not show_numbers
	_refresh()


## Toque depois de resolver uma fase: vai para a próxima (ou volta às fases).
func next_after_win() -> void:
	if mode == "fase" and fase + 1 < FASES.size() and fase + 1 < unlocked:
		start_fase(fase + 1)
	else:
		open_menu()


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.load(BEST_FILE)
	cfg.set_value("deslizar", "recordes", best)
	cfg.set_value("deslizar", "liberadas", unlocked)
	cfg.set_value("deslizar", "recordes_fases", fase_best)
	cfg.save(BEST_FILE)


# ---------------------------------------------------------------- regras

## Embaralha com jogadas válidas a partir do resolvido (sempre tem solução).
func new_game(size_n: int, rng_seed := -1, keep_mode := false) -> void:
	if not keep_mode:
		mode = "livre"
	n = size_n
	tiles = []
	for i in n * n - 1:
		tiles.append(i + 1)
	tiles.append(0)
	var rng := RandomNumberGenerator.new()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	var last := -1
	for k in 60 * n * n:
		var gap := tiles.find(0)
		var options := _adjacent(gap).filter(func(c): return c != last)
		var pick: int = options[rng.randi_range(0, options.size() - 1)]
		tiles[gap] = tiles[pick]
		tiles[pick] = 0
		last = gap
	if is_solved():
		new_game(size_n, rng_seed + 1 if rng_seed >= 0 else -1, true)
		return
	moves = 0
	solved = false
	_undo.clear()
	_anim.clear()
	if _board:
		_refresh()


func _adjacent(c: int) -> Array:
	var out := []
	var x := c % n
	var y := c / n
	if x > 0: out.append(c - 1)
	if x < n - 1: out.append(c + 1)
	if y > 0: out.append(c - n)
	if y < n - 1: out.append(c + n)
	return out


func is_solved() -> bool:
	for i in n * n - 1:
		if tiles[i] != i + 1:
			return false
	return true


## Peças que andam se a casa c for tocada (mesma linha/coluna do vazio), do vazio até c.
func can_slide(c: int) -> bool:
	var gap := tiles.find(0)
	return c != gap and (c % n == gap % n or c / n == gap / n)


## Toque na casa c: desliza a linha de peças até o vazio.
func slide(c: int) -> bool:
	if solved or not can_slide(c):
		return false
	_undo.append({"tiles": tiles.duplicate(), "moves": moves})
	var gap := tiles.find(0)
	var step := (1 if c > gap else -1) * (1 if c / n == gap / n else n)
	var cur := gap
	while cur != c:
		var nxt := cur + step
		tiles[cur] = tiles[nxt]
		tiles[nxt] = 0
		cur = nxt
	moves += 1
	_sound("clique", randf_range(1.0, 1.25))
	if is_solved():
		solved = true
		if mode == "fase":
			var fid: String = FASES[fase].id
			if not fase_best.has(fid) or moves < int(fase_best[fid]):
				fase_best[fid] = moves
			unlocked = maxi(unlocked, mini(fase + 2, FASES.size()))
		elif not best.has(str(n)) or moves < int(best[str(n)]):
			best[str(n)] = moves
		_save_progress()
		if desktop and desktop.get("audio"):
			desktop.audio.play_event("instalar")
		if world:
			world.spawn_glyphs(_board.get_global_rect().get_center(), "RESOLVIDO", Color(1, 0.85, 0.3), 24, "App:deslizar")
	pedro_changed.emit()
	_refresh()
	return true


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	var u: Dictionary = _undo.pop_back()
	tiles = u.tiles
	moves = u.moves
	solved = false
	_refresh()


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


func _sound(name: String, pitch: float) -> void:
	if desktop and desktop.get("audio"):
		desktop.audio.play(name, Vector2.INF, "App:deslizar", pitch, -8.0)


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	return {"n": n, "tiles": tiles, "moves": moves, "solved": solved, "modo": mode, "fase": fase, "numeros": show_numbers}


func pedro_load_state(st: Dictionary) -> void:
	var t: Array = st.get("tiles", [])
	var sn := int(st.get("n", 4))
	if t.size() != sn * sn:
		return
	n = sn
	tiles = t.map(func(v): return int(v))
	moves = int(st.get("moves", 0))
	solved = bool(st.get("solved", false))
	mode = str(st.get("modo", "livre"))
	fase = clampi(int(st.get("fase", 0)), 0, FASES.size() - 1)
	show_numbers = bool(st.get("numeros", true))
	if mode == "fase" and FASES[fase].n != n:
		mode = "livre"
	_undo.clear()
	_anim.clear()
	_refresh()


# ---------------------------------------------------------------- o tabuleiro

class Board extends Control:
	var app
	var _shake := {}     ## casa -> tempo restante

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func cell_size() -> float:
		return floorf(minf(size.x, size.y) / app.n)

	func origin() -> Vector2:
		return ((size - Vector2.ONE * cell_size() * app.n) / 2.0).floor()

	func cell_at(p: Vector2) -> int:
		var cs := cell_size()
		var q := (p - origin()) / cs
		if q.x < 0 or q.y < 0 or q.x >= app.n or q.y >= app.n:
			return -1
		return int(q.y) * app.n + int(q.x)

	var _locked_flash := {}   ## fase bloqueada tocada -> tempo

	## Cartões da tela de fases: as fases e o modo Livre.
	func menu_cards() -> Array:
		var count: int = app.FASES.size() + 1
		var cols := 3 if size.x < size.y * 1.4 else (4 if count > 6 else 3)
		cols = 3 if size.x < 420 else maxi(cols, 3)
		var rows := int(ceil(count / float(cols)))
		var cw := size.x / cols
		var ch := size.y / rows
		var out := []
		for i in count:
			out.append(Rect2(Vector2(i % cols * cw, i / cols * ch), Vector2(cw, ch)).grow(-6))
		return out

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if app.mode == "menu":
				var cards := menu_cards()
				for i in cards.size():
					if cards[i].has_point(event.position):
						if i == app.FASES.size():
							app.new_game(app.n if app.n <= 5 else 4)
						elif not app.start_fase(i):
							_locked_flash[i] = 0.5
				accept_event()
				return
			if app.solved and app.mode == "fase":
				app.next_after_win()
				accept_event()
				return
			var c := cell_at(event.position)
			if c >= 0 and not app.slide(c):
				_shake[c] = 0.3
			accept_event()

	func accepts_world_hit(global_pt: Vector2) -> bool:
		if app.mode == "menu":
			return false
		var c := cell_at(get_global_transform().affine_inverse() * global_pt)
		return c >= 0 and app.tiles[c] != 0

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		var c := cell_at(get_global_transform().affine_inverse() * global_pt)
		if c >= 0 and not app.slide(c):
			_shake[c] = 0.4
			if app.world:
				app.world.spawn_glyphs(global_pt, str(app.tiles[c]), Color(1, 1, 1), 18, "App:deslizar")

	func _process(delta: float) -> void:
		var busy := false
		var cs := cell_size()
		for i in app.tiles.size():
			var num: int = app.tiles[i]
			if num == 0:
				continue
			var target := Vector2(i % app.n, i / app.n) * cs
			var cur: Vector2 = app._anim.get(num, target)
			var nxt := cur.lerp(target, minf(1.0, delta * 18.0))
			if nxt.distance_to(target) < 0.5:
				nxt = target
			else:
				busy = true
			app._anim[num] = nxt
		for k in _shake.keys():
			_shake[k] -= delta
			busy = true
			if _shake[k] <= 0:
				_shake.erase(k)
		for k in _locked_flash.keys():
			_locked_flash[k] -= delta
			busy = true
			if _locked_flash[k] <= 0:
				_locked_flash.erase(k)
		if busy:
			queue_redraw()

	func _draw_menu() -> void:
		var font := ThemeDB.fallback_font
		var cards := menu_cards()
		for i in cards.size():
			var r: Rect2 = cards[i]
			var is_free: bool = i == app.FASES.size()
			var locked: bool = not is_free and i >= app.unlocked
			draw_rect(r, Color(0.2, 0.22, 0.3))
			var thumb := Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, r.size.y - 40))
			var side := minf(thumb.size.x, thumb.size.y)
			thumb = Rect2(thumb.position + Vector2((thumb.size.x - side) / 2.0, 0), Vector2(side, side))
			if is_free:
				for k in 9:
					var tr := Rect2(thumb.position + Vector2(k % 3, k / 3) * side / 3.0, Vector2.ONE * side / 3.0).grow(-2)
					if k < 8:
						draw_rect(tr, app.tile_color(k + 1, 3))
						draw_string(font, Vector2(tr.position.x, tr.position.y + tr.size.y * 0.7), str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, int(tr.size.y * 0.5), Color.WHITE)
			else:
				var tex: Texture2D = app.fase_texture(app.FASES[i].id)
				if tex:
					draw_texture_rect(tex, thumb, false, Color(0.35, 0.35, 0.4) if locked else Color.WHITE)
				if locked:
					var c := thumb.get_center()
					var s := side * 0.16
					draw_arc(c - Vector2(0, s * 0.6), s * 0.7, PI, TAU, 16, Color(0.9, 0.9, 0.95), 4.0)
					draw_rect(Rect2(c - Vector2(s, s * 0.6), Vector2(s * 2, s * 1.6)), Color(0.9, 0.9, 0.95))
					draw_circle(c + Vector2(0, s * 0.2), s * 0.22, Color(0.2, 0.22, 0.3))
			var title: String = "Livre (números)" if is_free else "%d. %s" % [i + 1, app.FASES[i].nome]
			var sub: String = "3×3 a 5×5" if is_free else "%d×%d" % [app.FASES[i].n, app.FASES[i].n]
			if not is_free and app.fase_best.has(app.FASES[i].id):
				sub += "  ✓ %d" % int(app.fase_best[app.FASES[i].id])
			var col := Color(1, 0.5, 0.5) if _locked_flash.has(i) else Color(0.92, 0.94, 1.0)
			draw_string(font, Vector2(r.position.x, r.end.y - 22), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, col)
			draw_string(font, Vector2(r.position.x, r.end.y - 6), "Resolva a anterior" if _locked_flash.has(i) else sub, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color(0.65, 0.7, 0.85))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.13, 0.18))
		if app.mode == "menu":
			_draw_menu()
			return
		var tex: Texture2D = app.current_texture()
		var cs := cell_size()
		var o := origin()
		draw_rect(Rect2(o - Vector2(4, 4), Vector2.ONE * cs * app.n + Vector2(8, 8)), Color(0.06, 0.07, 0.1))
		var font := ThemeDB.fallback_font
		for i in app.tiles.size():
			var num: int = app.tiles[i]
			if num == 0:
				continue
			var p: Vector2 = o + app._anim.get(num, Vector2(i % app.n, i / app.n) * cs)
			if _shake.has(i):
				p.x += sin(_shake[i] * 60.0) * 3.0
			var right_place: bool = num == i + 1
			if tex:
				# pedaço da imagem que é dessa peça; resolvido, sem bordas (vira a imagem)
				var r := Rect2(p, Vector2(cs, cs)) if app.solved else Rect2(p + Vector2(1, 1), Vector2(cs - 2, cs - 2))
				var ts: Vector2 = tex.get_size() / app.n
				var src := Rect2(Vector2((num - 1) % app.n, (num - 1) / app.n) * ts, ts)
				draw_texture_rect_region(tex, r, src)
				if not app.solved:
					draw_rect(r, Color(1, 1, 1, 0.8) if right_place else Color(0, 0, 0, 0.45), false, 1.5)
					if app.show_numbers:
						var bs := maxf(14.0, cs * 0.26)
						draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(bs, bs)), Color(0, 0, 0, 0.55))
						draw_string(font, Vector2(r.position.x + 3, r.position.y + 3 + bs * 0.78), str(num), HORIZONTAL_ALIGNMENT_CENTER, bs, int(bs * 0.7), Color.WHITE)
				continue
			var r := Rect2(p + Vector2(2, 2), Vector2(cs - 4, cs - 4))
			var col: Color = app.tile_color(num, app.n)
			if app.solved:
				col = col.lightened(0.15)
			draw_rect(r, col)
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.12)), Color(1, 1, 1, 0.22))
			draw_rect(r, Color(1, 1, 1, 0.85) if right_place else Color(0, 0, 0, 0.35), false, 2.0)
			draw_string(font, Vector2(r.position.x, r.position.y + cs * 0.62), str(num), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(cs * 0.38), Color(1, 1, 1))
		if tex and app.solved:
			# a última peça (a que faltava) aparece e a imagem fica completa
			var last: int = app.n * app.n - 1
			var ts2: Vector2 = tex.get_size() / app.n
			draw_texture_rect_region(tex, Rect2(o + Vector2(last % app.n, last / app.n) * cs, Vector2(cs, cs)), Rect2(Vector2(last % app.n, last / app.n) * ts2, ts2))
			var msg := "Toque para a próxima fase" if app.fase + 1 < app.FASES.size() else "Você completou todas as fases!"
			var band := Rect2(o + Vector2(0, cs * app.n - 36), Vector2(cs * app.n, 36))
			draw_rect(band, Color(0, 0, 0, 0.6))
			draw_string(font, Vector2(band.position.x, band.position.y + 25), msg, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, 16, Color(1, 0.9, 0.4))
		if tex and app.show_preview:
			draw_texture_rect(tex, Rect2(o, Vector2.ONE * cs * app.n), false)
			draw_rect(Rect2(o, Vector2.ONE * cs * app.n), Color(1, 0.9, 0.4), false, 3.0)
