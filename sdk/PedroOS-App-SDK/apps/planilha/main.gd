extends VBoxContainer
## App "Planilha" (pacote da PedroStore).
## Grade A..Z × 1..200, barra de fórmula, fórmulas no jeito do Excel em português:
##   =A1+B2*2   =SOMA(A1:A10)   =MÉDIA(B1:B5; 10)   =MÍN(...)  =MÁX(...)
##   =CONT(A1:A9)   =SE(A1>10; "sim"; "não")   potência com ^, decimal com vírgula.
## Abre e salva CSV separado por ";" (guarda as fórmulas).
## World: um tiro numa célula embaralha o conteúdo dela (e o valor antigo cai em
## letras); desfazer conserta.

signal pedro_changed

const COLS := 26
const ROWS := 200
const DEFAULT_PATH := "/Documentos/planilha.csv"
const FUNCS := ["SOMA", "MÉDIA", "MEDIA", "MÍN", "MIN", "MÁX", "MAX", "CONT", "SE"]

var world
var window
var desktop
var fs
var cells := {}              ## "A1" -> texto digitado (número, texto ou fórmula "=...")
var current_path := DEFAULT_PATH
var sel := Vector2i(0, 0)    ## coluna, linha (0 = A / 1)
var _cache := {}             ## valores calculados nesta rodada
var _undo: Array = []        ## [{"cell", "old"}]
var _grid: SheetGrid
var _ref: Label
var _bar: LineEdit
var _status: Label


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "planilha", "title": "Planilha", "icon_label": "Planilha",
		"size": Vector2(560, 400), "interaction": 2, "opens": ["csv"]}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var r := Rect2(c - Vector2(22, 22), Vector2(44, 44))
	ci.draw_rect(r, Color(0.95, 0.97, 0.95))
	ci.draw_rect(Rect2(r.position, Vector2(44, 10)), Color(0.2, 0.6, 0.35))
	for k in range(1, 4):
		ci.draw_line(r.position + Vector2(0, 10 + k * 8.5), r.position + Vector2(44, 10 + k * 8.5), Color(0.6, 0.7, 0.6), 1.0)
		ci.draw_line(r.position + Vector2(k * 11, 10), r.position + Vector2(k * 11, 44), Color(0.6, 0.7, 0.6), 1.0)
	ci.draw_rect(r, Color(0.2, 0.5, 0.3), false, 2.0)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop
	fs = p_desktop.fs if p_desktop and p_desktop.get("fs") else null


# ---------------------------------------------------------------- interface

func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var tools := HBoxContainer.new()
	add_child(tools)
	for item in [["Novo", new_sheet], ["Abrir", _open_in_files], ["Salvar", save]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(item[1])
		tools.add_child(b)
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tools.add_child(_status)

	var fbar := HBoxContainer.new()
	add_child(fbar)
	_ref = Label.new()
	_ref.custom_minimum_size = Vector2(44, 0)
	fbar.add_child(_ref)
	_bar = LineEdit.new()
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.placeholder_text = "valor ou fórmula, ex.: =SOMA(A1:A5)"
	_bar.text_submitted.connect(func(t): commit(t); move_selection(Vector2i(0, 1)))
	fbar.add_child(_bar)
	var ok := Button.new()
	ok.text = "OK"
	ok.focus_mode = Control.FOCUS_NONE
	ok.pressed.connect(func(): commit(_bar.text))
	fbar.add_child(ok)

	_grid = SheetGrid.new()
	_grid.app = self
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.clip_contents = true
	add_child(_grid)

	if fs and fs.exists(current_path):
		open_file(current_path)
	else:
		_load_example()
	select(Vector2i(0, 0))


func _update_title() -> void:
	if window:
		window.title = "Planilha - " + current_path.get_file()
		window.queue_redraw()
		window.state_changed.emit()


# ---------------------------------------------------------------- células

static func col_name(c: int) -> String:
	return char(65 + c)


static func key(c: int, r: int) -> String:
	return "%s%d" % [col_name(c), r + 1]


## "B12" -> Vector2i(1, 11); Vector2i(-1, -1) se não for uma célula.
static func parse_key(k: String) -> Vector2i:
	var re := RegEx.create_from_string("^([A-Z])([0-9]{1,3})$")
	var m := re.search(k.to_upper())
	if m == null:
		return Vector2i(-1, -1)
	var r := int(m.get_string(2)) - 1
	if r < 0 or r >= ROWS:
		return Vector2i(-1, -1)
	return Vector2i(m.get_string(1).unicode_at(0) - 65, r)


func raw(k: String) -> String:
	return cells.get(k, "")


func select(p: Vector2i) -> void:
	sel = Vector2i(clampi(p.x, 0, COLS - 1), clampi(p.y, 0, ROWS - 1))
	_ref.text = key(sel.x, sel.y)
	_bar.text = raw(key(sel.x, sel.y))
	_grid.ensure_visible(sel)
	_grid.queue_redraw()


func move_selection(d: Vector2i) -> void:
	select(sel + d)


## Grava o texto na célula selecionada (entra no desfazer).
func commit(text: String) -> void:
	set_cell(key(sel.x, sel.y), text)


func set_cell(k: String, text: String, remember := true) -> void:
	var old := raw(k)
	if old == text:
		return
	if remember:
		_undo.append({"cell": k, "old": old})
		pedro_changed.emit()
	if text == "":
		cells.erase(k)
	else:
		cells[k] = text
	recalc()
	if k == key(sel.x, sel.y):
		_bar.text = text


func recalc() -> void:
	_cache.clear()
	_grid.queue_redraw()


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	var u: Dictionary = _undo.pop_back()
	set_cell(u.cell, u.old, false)
	_grid.queue_redraw()


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


# ---------------------------------------------------------------- cálculo

## Valor de uma célula: float, String (texto) ou String começando com "#" (erro).
func value(k: String, stack := []) -> Variant:
	if _cache.has(k):
		return _cache[k]
	if k in stack:
		return "#CICLO"
	var t := raw(k).strip_edges()
	var v: Variant
	if t == "":
		v = 0.0
	elif t.begins_with("="):
		v = _formula(t.substr(1), stack + [k])
	else:
		var n: Variant = _number(t)
		v = n if n != null else t
	_cache[k] = v
	return v


## Número escrito do jeito brasileiro ou não ("3,5", "1.000,5", "2.5", "-4"); null se não for.
static func _number(t: String) -> Variant:
	var s := t.strip_edges().replace(" ", "")
	if s.contains(","):
		s = s.replace(".", "").replace(",", ".")
	return float(s) if s.is_valid_float() else null


func _formula(expr: String, stack: Array) -> Variant:
	var e := expr.strip_edges()
	# texto entre aspas: guardado à parte para não ser mexido
	var strings := []
	var rs := RegEx.create_from_string("\"([^\"]*)\"")
	for m in rs.search_all(e):
		strings.append(m.get_string(1))
	var i := 0
	while rs.search(e):
		var m := rs.search(e)
		e = e.substr(0, m.get_start()) + "§%d§" % i + e.substr(m.get_end())
		i += 1
	e = e.to_upper()
	# uma célula só: =A1 devolve o valor dela (até texto)
	if parse_key(e) != Vector2i(-1, -1):
		return value(e, stack)
	# funções, de dentro para fora
	var rf := RegEx.create_from_string("(SOMA|MÉDIA|MEDIA|MÍN|MIN|MÁX|MAX|CONT|SE)\\(([^()]*)\\)")
	var guard := 0
	while guard < 100:
		guard += 1
		var m := rf.search(e)
		if m == null:
			break
		var r: Variant = _call(m.get_string(1), m.get_string(2), stack, strings)
		if r is String and r.begins_with("#"):
			return r
		e = e.substr(0, m.get_start()) + _lit(r, strings) + e.substr(m.get_end())
	var res: Variant = _arith(e, stack, strings)
	return res


## Valor -> pedaço de expressão (número vira literal, texto vira §n§).
static func _lit(v: Variant, strings: Array) -> String:
	if v is float or v is int:
		strings.append(float(v))      # número guardado à parte: sem parênteses soltos na fórmula
		return "¤%d¤" % (strings.size() - 1)
	strings.append(str(v))
	return "§%d§" % (strings.size() - 1)


func _call(fname: String, args_text: String, stack: Array, strings: Array) -> Variant:
	var args := args_text.split(";")
	if fname == "SE":
		if args.size() < 2:
			return "#ERRO"
		var cond: Variant = _arith(args[0], stack, strings)
		if cond is String:
			return cond if cond.begins_with("#") else "#VALOR"
		var pick: String = args[1] if cond != 0.0 else (args[2] if args.size() > 2 else "0")
		return _arith(pick, stack, strings)
	var nums := []
	for a in args:
		a = a.strip_edges()
		if a == "":
			continue
		var rng := _range(a)
		if not rng.is_empty():
			for k in rng:
				var v: Variant = value(k, stack)
				if v is String and v.begins_with("#"):
					return v
				if (v is float) and raw(k).strip_edges() != "":
					nums.append(v)
		else:
			var v: Variant = _arith(a, stack, strings)
			if v is String and v.begins_with("#"):
				return v
			if v is float:
				nums.append(v)
	match fname:
		"SOMA":
			return nums.reduce(func(s, x): return s + x, 0.0)
		"MÉDIA", "MEDIA":
			return "#DIV/0" if nums.is_empty() else nums.reduce(func(s, x): return s + x, 0.0) / nums.size()
		"MÍN", "MIN":
			return 0.0 if nums.is_empty() else nums.min()
		"MÁX", "MAX":
			return 0.0 if nums.is_empty() else nums.max()
		"CONT":
			return float(nums.size())
	return "#ERRO"


## "A1:B3" -> ["A1","A2","A3","B1",...]; [] se não for intervalo.
func _range(t: String) -> Array:
	var parts := t.strip_edges().split(":")
	if parts.size() != 2:
		return []
	var a := parse_key(parts[0].strip_edges())
	var b := parse_key(parts[1].strip_edges())
	if a.x < 0 or b.x < 0:
		return []
	var out := []
	for c in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for r in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			out.append(key(c, r))
	return out


## Conta com +, -, *, /, ^, comparações e referências a células.
func _arith(t: String, stack: Array, strings: Array) -> Variant:
	var e := t.strip_edges()
	if e == "":
		return 0.0
	var ms := RegEx.create_from_string("^[§¤](\\d+)[§¤]$").search(e)
	if ms:
		return strings[int(ms.get_string(1))]
	# números guardados -> literais
	var rn := RegEx.create_from_string("¤(\\d+)¤")
	var mn := rn.search(e)
	while mn:
		e = e.substr(0, mn.get_start()) + "(%s)" % str(float(strings[int(mn.get_string(1))])) + e.substr(mn.get_end())
		mn = rn.search(e)
	# células -> valores
	var rr := RegEx.create_from_string("(?<![A-Z0-9_§¤])([A-Z])([0-9]{1,3})(?![0-9A-Z_])")
	var out := ""
	var last := 0
	for m in rr.search_all(e):
		var k := m.get_string(0)
		if parse_key(k).x < 0:
			return "#REF"
		var v: Variant = value(k, stack)
		if v is String:
			if v.begins_with("#"):
				return v
			out += e.substr(last, m.get_start() - last) + _lit(v, strings)
		else:
			out += e.substr(last, m.get_start() - last) + "(%s)" % str(float(v))
		last = m.get_end()
	e = out + e.substr(last)
	# texto puro com comparação de igualdade ("sim" = "sim") não é suportado: só números
	if e.contains("§"):
		return "#VALOR"
	e = RegEx.create_from_string("(\\d),(\\d)").sub(e, "$1.$2", true)   # 3,5 -> 3.5
	e = e.replace("^", "**").replace("<>", "!=")
	e = RegEx.create_from_string("(?<![<>!=])=(?!=)").sub(e, "==", true)
	e = RegEx.create_from_string("(?<![\\d.])(\\d+)(?![\\d.])").sub(e, "$1.0", true)
	if RegEx.create_from_string("[A-Z_]").search(e):
		return "#NOME"
	var x := Expression.new()
	if x.parse(e) != OK:
		return "#ERRO"
	var r: Variant = x.execute()
	if x.has_execute_failed():
		return "#ERRO"
	if r is bool:
		return 1.0 if r else 0.0
	if not (r is float or r is int):
		return "#ERRO"
	if is_inf(float(r)) or is_nan(float(r)):
		return "#DIV/0"
	return float(r)


## Texto que aparece na célula.
func display(k: String) -> String:
	if raw(k) == "":
		return ""
	var v: Variant = value(k)
	if v is float:
		return format_number(v)
	return str(v)


static func format_number(f: float) -> String:
	if is_equal_approx(f, roundf(f)) and absf(f) < 1e15:
		return str(int(roundf(f)))
	var s := String.num(f, 4)
	return s.replace(".", ",")


# ---------------------------------------------------------------- World

## Tiro numa célula: o conteúdo é embaralhado e o valor antigo cai em letras.
func hit_cell(p: Vector2i, global_pt: Vector2) -> void:
	select(p)
	var k := key(p.x, p.y)
	var old := raw(k)
	var shown := display(k)
	var chars := Array(old.split("")) if old != "" else ["#"]
	var mixed := old
	for tries in 6:
		chars.shuffle()
		mixed = "".join(chars)
		if mixed != old:
			break
	if old == "":
		mixed = "*"
	set_cell(k, mixed)
	if world and shown != "":
		world.spawn_glyphs(global_pt, shown, Color(0.4, 0.9, 0.5), 18, "App:planilha")
	elif desktop and desktop.get("audio"):
		desktop.audio.play("bip", global_pt, "App:planilha", 0.8, -6.0)


# ---------------------------------------------------------------- arquivos (CSV ;)

static func to_csv(data: Dictionary) -> String:
	var max_c := -1
	var max_r := -1
	for k in data:
		var p := parse_key(k)
		max_c = maxi(max_c, p.x)
		max_r = maxi(max_r, p.y)
	var lines := []
	for r in max_r + 1:
		var row := []
		for c in max_c + 1:
			var t: String = data.get(key(c, r), "")
			if t.contains(";") or t.contains("\"") or t.contains("\n"):
				t = "\"" + t.replace("\"", "\"\"") + "\""
			row.append(t)
		lines.append(";".join(row))
	return "\n".join(lines) + ("\n" if not lines.is_empty() else "")


static func from_csv(text: String) -> Dictionary:
	var out := {}
	var r := 0
	var c := 0
	var field := ""
	var quoted := false
	var i := 0
	var sep := ";" if text.count(";") >= text.count(",") else ","   # aceita CSV com vírgula também
	while i < text.length():
		var ch := text[i]
		if quoted:
			if ch == "\"":
				if i + 1 < text.length() and text[i + 1] == "\"":
					field += "\""
					i += 1
				else:
					quoted = false
			else:
				field += ch
		elif ch == "\"":
			quoted = true
		elif ch == sep or ch == "\n" or ch == "\r":
			if ch == "\r" and i + 1 < text.length() and text[i + 1] == "\n":
				i += 1
			if field != "" and c < COLS and r < ROWS:
				out[key(c, r)] = field
			field = ""
			if ch == sep:
				c += 1
			else:
				c = 0
				r += 1
		else:
			field += ch
		i += 1
	if field != "" and c < COLS and r < ROWS:
		out[key(c, r)] = field
	return out


func open_file(path: String) -> void:
	if fs == null:
		return
	cells = from_csv(fs.read_text(path))
	current_path = path
	_undo.clear()
	recalc()
	select(Vector2i(0, 0))
	_update_title()
	_status.text = ""


func save() -> bool:
	if fs == null:
		return false
	var ok: bool = fs.write_text(current_path, to_csv(cells))
	_status.text = "Salvo em " + current_path if ok else "Não consegui salvar"
	if desktop and desktop.get("audio"):
		desktop.audio.play_event("aviso" if ok else "erro")
	return ok


func new_sheet() -> void:
	if fs:
		current_path = fs.join("/Documentos", fs.unique_name("/Documentos", "planilha", ".csv"))
	for k in cells.keys():
		_undo.append({"cell": k, "old": cells[k]})
	cells.clear()
	pedro_changed.emit()
	recalc()
	select(Vector2i(0, 0))
	_update_title()


func _open_in_files() -> void:
	if desktop:
		desktop.open_app("arquivos")
		var files = desktop.get_app_content("arquivos")
		if files:
			files.go_to(current_path.get_base_dir())


func on_file_renamed(old_path: String, new_path: String) -> void:
	if current_path == old_path:
		current_path = new_path
		_update_title()


func pedro_save_state() -> Dictionary:
	return {"path": current_path, "cells": cells, "sel": [sel.x, sel.y], "rolagem": [_grid.scroll.x, _grid.scroll.y]}


func pedro_load_state(st: Dictionary) -> void:
	current_path = st.get("path", DEFAULT_PATH)
	cells = {}
	var saved: Dictionary = st.get("cells", {})
	for k in saved:
		if parse_key(k).x >= 0:
			cells[k] = str(saved[k])
	var s: Array = st.get("sel", [0, 0])
	var sc: Array = st.get("rolagem", [0, 0])
	_grid.scroll = Vector2(sc[0], sc[1])
	_undo.clear()
	recalc()
	select(Vector2i(int(s[0]), int(s[1])))
	_update_title()


func _load_example() -> void:
	cells = {"A1": "Item", "B1": "Qtd", "C1": "Preço", "D1": "Total",
		"A2": "Café", "B2": "2", "C2": "3,50", "D2": "=B2*C2",
		"A3": "Pão", "B3": "6", "C3": "0,40", "D3": "=B3*C3",
		"A4": "Leite", "B4": "1", "C4": "1,20", "D4": "=B4*C4",
		"A6": "Soma", "D6": "=SOMA(D2:D4)",
		"A7": "Média", "D7": "=MÉDIA(D2:D4)",
		"A8": "Caro?", "D8": "=SE(D6>10; \"sim\"; \"não\")"}
	_update_title()


# ---------------------------------------------------------------- a grade

class SheetGrid extends Control:
	const CW := 78.0      ## largura da coluna
	const RH := 26.0      ## altura da linha
	const HW := 38.0      ## largura do cabeçalho das linhas

	var app
	var scroll := Vector2.ZERO
	var _press := Vector2.ZERO
	var _dragged := false
	var _down := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func cell_at(local: Vector2) -> Vector2i:
		if local.x < HW or local.y < RH:
			return Vector2i(-1, -1)
		var c := int((local.x - HW + scroll.x) / CW)
		var r := int((local.y - RH + scroll.y) / RH)
		if c >= app.COLS or r >= app.ROWS:
			return Vector2i(-1, -1)
		return Vector2i(c, r)

	func max_scroll() -> Vector2:
		return Vector2(maxf(0, app.COLS * CW - (size.x - HW)), maxf(0, app.ROWS * RH - (size.y - RH)))

	func ensure_visible(p: Vector2i) -> void:
		if size.x <= HW + CW or size.y <= RH * 2:
			return   # ainda sem tamanho (janela abrindo): não rola
		var x0 := p.x * CW
		var y0 := p.y * RH
		if x0 < scroll.x:
			scroll.x = x0
		elif x0 + CW > scroll.x + size.x - HW:
			scroll.x = x0 + CW - (size.x - HW)
		if y0 < scroll.y:
			scroll.y = y0
		elif y0 + RH > scroll.y + size.y - RH:
			scroll.y = y0 + RH - (size.y - RH)
		scroll = scroll.clamp(Vector2.ZERO, max_scroll())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					_down = true
					_dragged = false
					_press = event.position
				else:
					_down = false
					if not _dragged:
						var p := cell_at(event.position)
						if p.x >= 0:
							app.select(p)
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
				scroll.y += RH * 3 * (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
				scroll = scroll.clamp(Vector2.ZERO, max_scroll())
				queue_redraw()
		elif event is InputEventMouseMotion and _down:
			if _press.distance_to(event.position) > 8:
				_dragged = true
			if _dragged:
				scroll = (scroll - event.relative).clamp(Vector2.ZERO, max_scroll())
				queue_redraw()

	## Tiro do World: embaralha a célula atingida.
	func accepts_world_hit(global_pt: Vector2) -> bool:
		return cell_at(get_global_transform().affine_inverse() * global_pt).x >= 0

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		var p := cell_at(get_global_transform().affine_inverse() * global_pt)
		if p.x >= 0:
			app.hit_cell(p, global_pt)

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var fsz := 13
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.99, 0.99, 0.98))
		var c0 := int(scroll.x / CW)
		var r0 := int(scroll.y / RH)
		var cols_vis := int((size.x - HW) / CW) + 2
		var rows_vis := int((size.y - RH) / RH) + 2
		var line := Color(0.82, 0.84, 0.82)
		var ink := Color(0.1, 0.12, 0.1)
		# células
		for r in range(r0, mini(r0 + rows_vis, app.ROWS)):
			var y := RH + r * RH - scroll.y
			for c in range(c0, mini(c0 + cols_vis, app.COLS)):
				var x := HW + c * CW - scroll.x
				var k: String = app.key(c, r)
				var t: String = app.display(k)
				if t != "":
					var v: Variant = app.value(k)
					var col := ink
					var align := HORIZONTAL_ALIGNMENT_LEFT
					if v is float:
						align = HORIZONTAL_ALIGNMENT_RIGHT
					elif t.begins_with("#"):
						col = Color(0.8, 0.15, 0.1)
					draw_string(font, Vector2(x + 4, y + RH * 0.68), t, align, CW - 8, fsz, col)
				draw_line(Vector2(x, y + RH), Vector2(x + CW, y + RH), line)
				draw_line(Vector2(x + CW, y), Vector2(x + CW, y + RH), line)
		# seleção
		var sx: float = HW + app.sel.x * CW - scroll.x
		var sy: float = RH + app.sel.y * RH - scroll.y
		draw_rect(Rect2(sx, sy, CW, RH), Color(0.2, 0.5, 0.95, 0.12))
		draw_rect(Rect2(sx, sy, CW, RH), Color(0.2, 0.5, 0.95), false, 2.0)
		# cabeçalhos
		var head := Color(0.9, 0.92, 0.9)
		draw_rect(Rect2(0, 0, size.x, RH), head)
		draw_rect(Rect2(0, 0, HW, size.y), head)
		for c in range(c0, mini(c0 + cols_vis, app.COLS)):
			var x := HW + c * CW - scroll.x
			if x + CW < HW:
				continue
			var on: bool = c == app.sel.x
			draw_string(font, Vector2(x, RH * 0.68), app.col_name(c), HORIZONTAL_ALIGNMENT_CENTER, CW, fsz, Color(0.2, 0.45, 0.9) if on else Color(0.35, 0.4, 0.35))
			draw_line(Vector2(x + CW, 0), Vector2(x + CW, RH), line)
		for r in range(r0, mini(r0 + rows_vis, app.ROWS)):
			var y := RH + r * RH - scroll.y
			if y + RH < RH:
				continue
			var on: bool = r == app.sel.y
			draw_string(font, Vector2(0, y + RH * 0.68), str(r + 1), HORIZONTAL_ALIGNMENT_CENTER, HW, fsz - 1, Color(0.2, 0.45, 0.9) if on else Color(0.35, 0.4, 0.35))
			draw_line(Vector2(0, y + RH), Vector2(HW, y + RH), line)
		draw_rect(Rect2(0, 0, HW, RH), head)
		draw_line(Vector2(HW, 0), Vector2(HW, size.y), Color(0.6, 0.65, 0.6))
		draw_line(Vector2(0, RH), Vector2(size.x, RH), Color(0.6, 0.65, 0.6))
