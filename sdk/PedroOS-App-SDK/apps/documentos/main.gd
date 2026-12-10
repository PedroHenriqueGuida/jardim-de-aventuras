extends VBoxContainer
## App "Documentos" (pacote da PedroStore).
## Mostra Markdown formatado (títulos, **negrito**, *itálico*, `código`, listas,
## citações, tabelas, links, linhas) e abre o texto de .docx do Word.
## "Editar" mostra o texto cru do .md; um .docx vira um .md novo ao editar
## (o .docx original não é mexido).
## World: lendo, o tiro queima um furo no papel e a palavra atingida cai em letras;
## editando, o tiro arranca a palavra do texto. Desfazer conserta os dois.

signal pedro_changed

const SAMPLE_PATH := "/Documentos/Bem-vindo.md"
const MARK_FILE := "user://app_documentos.cfg"
const PAPER := Color(0.98, 0.97, 0.93)
const INK := Color(0.13, 0.12, 0.1)

const SAMPLE := """# Bem-vindo ao Documentos

Este app mostra **Markdown** já formatado. Toque em *Editar* para ver o texto cru.

## O que funciona
- **negrito**, *itálico*, ~~riscado~~ e `código`
- listas com marcadores
  - e com recuo
1. listas numeradas
2. segundo item

> Uma citação fica assim.

| App | Abre |
|---|---|
| Documentos | .md, .docx |
| Planilha | .csv |
| Imagens | .png, .jpg |

---

Atire na página: o papel queima. **Desfazer** apaga a queimadura.
"""

var world
var window
var desktop
var fs
var current_path := ""
var editing := false
var modified := false
var holes := {}          ## caminho -> [Vector2] (furos, em coordenadas do documento)
var _undo: Array = []    ## [{"type": "hole", "path"}]
var _source := ""        ## Markdown do documento (um .docx é convertido)
var _page: Page
var _edit: TextEdit
var _edit_btn: Button
var _save_btn: Button
var _status: Label


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "documentos", "title": "Documentos", "icon_label": "Documentos",
		"size": Vector2(520, 440), "interaction": 2, "opens": ["md", "markdown", "docx"]}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var pts := PackedVector2Array([c + Vector2(-17, -22), c + Vector2(9, -22), c + Vector2(17, -14),
		c + Vector2(17, 22), c + Vector2(-17, 22)])
	ci.draw_colored_polygon(pts, Color(0.98, 0.97, 0.93))
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.35, 0.3, 0.25), 2.0)
	ci.draw_rect(Rect2(c + Vector2(-12, -14), Vector2(18, 4)), Color(0.25, 0.4, 0.75))
	for k in 4:
		ci.draw_line(c + Vector2(-12, -3 + k * 6), c + Vector2(12 - (k % 2) * 6, -3 + k * 6), Color(0.45, 0.42, 0.38), 2.0)
	ci.draw_circle(c + Vector2(8, 14), 4.0, Color(0.15, 0.1, 0.05))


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
	var b_new := _button(tools, "Novo", new_document)
	var b_open := _button(tools, "Abrir", _open_in_files)
	_edit_btn = _button(tools, "Editar", toggle_edit)
	_save_btn = _button(tools, "Salvar", save)
	b_new.tooltip_text = "Documento novo em /Documentos"
	b_open.tooltip_text = "Abre o Arquivos na pasta deste documento"
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tools.add_child(_status)

	_page = Page.new()
	_page.app = self
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_page)

	_edit = TextEdit.new()
	_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.visible = false
	_edit.text_changed.connect(_on_edit_changed)
	add_child(_edit)

	if fs:
		fs.ensure()
		_make_sample_once()
		if current_path == "" and fs.exists(SAMPLE_PATH):
			open_file(SAMPLE_PATH)
	if current_path == "":
		_source = SAMPLE
		render()


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _make_sample_once() -> void:
	var cfg := ConfigFile.new()
	cfg.load(MARK_FILE)
	if cfg.get_value("documentos", "exemplo", false):
		return
	if not fs.exists(SAMPLE_PATH):
		fs.write_text(SAMPLE_PATH, SAMPLE)
	cfg.set_value("documentos", "exemplo", true)
	cfg.save(MARK_FILE)


func _update_title() -> void:
	if window:
		var name := current_path.get_file() if current_path != "" else "sem nome"
		window.title = "Documentos - " + ("*" if modified else "") + name
		window.queue_redraw()
		window.state_changed.emit()
	_edit_btn.text = "Ver" if editing else "Editar"
	_save_btn.disabled = not modified and not editing


# ---------------------------------------------------------------- abrir / salvar

func open_file(path: String) -> void:
	if fs == null or not fs.exists(path):
		return
	if path.get_extension().to_lower() == "docx":
		var md := docx_to_markdown(fs.read_bytes(path))
		_source = md if md != "" else "# Não consegui ler este .docx\n\nO arquivo pode estar corrompido ou protegido."
		_status.text = "Só leitura: Editar cria um .md"
	else:
		_source = fs.read_text(path)
		_status.text = ""
	current_path = path
	modified = false
	editing = false
	_edit.visible = false
	_page.visible = true
	render()
	_page.scroll_to_line(0)
	_update_title()


func is_docx() -> bool:
	return current_path.get_extension().to_lower() == "docx"


func toggle_edit() -> void:
	if editing:
		_source = _edit.text
		editing = false
		_edit.visible = false
		_page.visible = true
		render()
	else:
		if is_docx() and fs:
			# editar um .docx: vira um .md novo ao lado, o original fica intacto
			var dir := current_path.get_base_dir()
			current_path = fs.join(dir, fs.unique_name(dir, current_path.get_file().get_basename(), ".md"))
			modified = true
			_status.text = "Editando uma cópia em .md"
		editing = true
		_edit.text = _source
		_edit.clear_undo_history()
		_edit.visible = true
		_page.visible = false
	_update_title()


func _on_edit_changed() -> void:
	if not modified:
		modified = true
		_update_title()
	pedro_changed.emit()


func save() -> bool:
	if fs == null:
		return false
	if editing:
		_source = _edit.text
	if current_path == "" or is_docx():
		var dir := "/Documentos" if current_path == "" else current_path.get_base_dir()
		var base := "documento" if current_path == "" else current_path.get_file().get_basename()
		current_path = fs.join(dir, fs.unique_name(dir, base, ".md"))
	var ok: bool = fs.write_text(current_path, _source)
	if ok:
		modified = false
	_status.text = ("Salvo: " + current_path.get_file()) if ok else "Não consegui salvar"
	if desktop and desktop.get("audio"):
		desktop.audio.play_event("aviso" if ok else "erro")
	_update_title()
	return ok


func new_document() -> void:
	current_path = fs.join("/Documentos", fs.unique_name("/Documentos", "documento", ".md")) if fs else ""
	_source = "# Título\n\n"
	modified = true
	editing = false
	toggle_edit()
	_edit.set_caret_line(0)
	_edit.select(0, 2, 0, 8)
	_status.text = ""


func _open_in_files() -> void:
	if desktop:
		desktop.open_app("arquivos")
		var files = desktop.get_app_content("arquivos")
		if files:
			files.go_to(current_path.get_base_dir() if current_path != "" else "/Documentos")


func on_file_renamed(old_path: String, new_path: String) -> void:
	if current_path == old_path:
		current_path = new_path
		if holes.has(old_path):
			holes[new_path] = holes[old_path]
			holes.erase(old_path)
		_update_title()


func _on_link(meta: Variant) -> void:
	var url := str(meta)
	if url.begins_with("http://") or url.begins_with("https://"):
		OS.shell_open(url)
	elif desktop and fs:
		var p: String = url if url.begins_with("/") else fs.join(current_path.get_base_dir(), url)
		if fs.exists(p):
			desktop.open_file(p)
		else:
			_status.text = "Não achei " + url


# ---------------------------------------------------------------- desenho do texto

func render() -> void:
	_page.text = md_to_bbcode(_source)
	_page.burns.queue_redraw()


## Markdown -> BBCode do RichTextLabel.
static func md_to_bbcode(md: String) -> String:
	var out := PackedStringArray()
	var lines := md.replace("\r\n", "\n").split("\n")
	var i := 0
	var re_head := RegEx.create_from_string("^(#{1,6})\\s+(.*?)\\s*#*\\s*$")
	var re_ul := RegEx.create_from_string("^(\\s*)[-*+]\\s+(.*)$")
	var re_ol := RegEx.create_from_string("^(\\s*)(\\d+)[.)]\\s+(.*)$")
	var re_hr := RegEx.create_from_string("^\\s*([-*_])(\\s*\\1){2,}\\s*$")
	var re_sep := RegEx.create_from_string("^\\s*\\|?\\s*:?-{2,}:?\\s*(\\|\\s*:?-{2,}:?\\s*)*\\|?\\s*$")
	var sizes := [26, 21, 18, 16, 15, 14]
	while i < lines.size():
		var line: String = lines[i]
		if line.strip_edges().begins_with("```"):
			var code := PackedStringArray()
			i += 1
			while i < lines.size() and not lines[i].strip_edges().begins_with("```"):
				code.append(lines[i].replace("[", "[lb]"))
				i += 1
			out.append("[bgcolor=#ebe7dc][code]" + "\n".join(code) + "[/code][/bgcolor]")
			i += 1
			continue
		if line.strip_edges().begins_with("|") and i + 1 < lines.size() and re_sep.search(lines[i + 1]):
			var rows := [_cells(line)]
			i += 2
			while i < lines.size() and lines[i].strip_edges().begins_with("|"):
				rows.append(_cells(lines[i]))
				i += 1
			var n: int = rows[0].size()
			var t := "[table=%d]" % n
			for r in rows.size():
				for c in n:
					var txt: String = rows[r][c] if c < rows[r].size() else ""
					var inner := inline(txt)
					if r == 0:
						inner = "[b]" + inner + "[/b]"
					t += "[cell bg=%s padding=4,2,4,2]%s[/cell]" % ["#e4dfd2" if r == 0 else ("#f4f1e8" if r % 2 == 0 else "#fbf9f3"), inner]
			out.append(t + "[/table]")
			continue
		var m := re_head.search(line)
		if m:
			var lvl := m.get_string(1).length()
			out.append("[font_size=%d][b]%s[/b][/font_size]" % [sizes[lvl - 1], inline(m.get_string(2))])
		elif re_hr.search(line):
			out.append("[center][color=#b5ad9c]────────────────────[/color][/center]")
		elif line.begins_with(">"):
			out.append("[indent][color=#6b6457][i]%s[/i][/color][/indent]" % inline(line.substr(1).strip_edges()))
		elif re_ul.search(line):
			m = re_ul.search(line)
			out.append(_indent(m.get_string(1), "•  " + inline(m.get_string(2))))
		elif re_ol.search(line):
			m = re_ol.search(line)
			out.append(_indent(m.get_string(1), m.get_string(2) + ".  " + inline(m.get_string(3))))
		else:
			out.append(inline(line))
		i += 1
	return "\n".join(out)


static func _indent(spaces: String, body: String) -> String:
	var lvl := 1 + spaces.replace("\t", "  ").length() / 2
	return "[indent]".repeat(lvl) + body + "[/indent]".repeat(lvl)


static func _cells(line: String) -> Array:
	var s := line.strip_edges()
	if s.begins_with("|"):
		s = s.substr(1)
	if s.ends_with("|"):
		s = s.left(-1)
	var out := []
	for c in s.split("|"):
		out.append(c.strip_edges())
	return out


## Negrito, itálico, riscado, código e links dentro de uma linha.
static func inline(t: String) -> String:
	var keep := []
	# código e links saem antes (o que está dentro deles não é formatado)
	var re_code := RegEx.create_from_string("`([^`]+)`")
	var re_link := RegEx.create_from_string("\\[([^\\]]+)\\]\\(([^)\\s]+)\\)")
	for pass_i in 2:
		var re: RegEx = re_code if pass_i == 0 else re_link
		var m := re.search(t)
		while m:
			var rep: String
			if pass_i == 0:
				rep = "[bgcolor=#ebe7dc][code]%s[/code][/bgcolor]" % m.get_string(1).replace("[", "[lb]")
			else:
				rep = "[color=#2f62b5][url=%s]%s[/url][/color]" % [m.get_string(2).replace("]", ""), m.get_string(1).replace("[", "[lb]")]
			keep.append(rep)
			t = t.substr(0, m.get_start()) + "\u0001%d\u0001" % (keep.size() - 1) + t.substr(m.get_end())
			m = re.search(t)
	t = t.replace("[", "[lb]")
	t = RegEx.create_from_string("\\*\\*(.+?)\\*\\*").sub(t, "[b]$1[/b]", true)
	t = RegEx.create_from_string("(?<![\\w])__(.+?)__(?![\\w])").sub(t, "[b]$1[/b]", true)
	t = RegEx.create_from_string("(?<![*\\w])\\*(?!\\s)(.+?)(?<!\\s)\\*(?![*\\w])").sub(t, "[i]$1[/i]", true)
	t = RegEx.create_from_string("(?<![\\w])_(?!\\s)(.+?)(?<!\\s)_(?![\\w])").sub(t, "[i]$1[/i]", true)
	t = RegEx.create_from_string("~~(.+?)~~").sub(t, "[s]$1[/s]", true)
	for k in keep.size():
		t = t.replace("\u0001%d\u0001" % k, keep[k])
	return t


# ---------------------------------------------------------------- .docx

## Texto de um .docx (Word) como Markdown: títulos, negrito, itálico, listas e tabelas.
static func docx_to_markdown(bytes: PackedByteArray) -> String:
	if bytes.is_empty():
		return ""
	var tmp := OS.get_temp_dir().path_join("pedro_docx_%d.zip" % Time.get_ticks_usec())
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_buffer(bytes)
	f.close()
	var zip := ZIPReader.new()
	if zip.open(tmp) != OK:
		DirAccess.remove_absolute(tmp)
		return ""
	var xml := zip.read_file("word/document.xml")
	zip.close()
	DirAccess.remove_absolute(tmp)
	if xml.is_empty():
		return ""
	var p := XMLParser.new()
	if p.open_buffer(xml) != OK:
		return ""
	var out := PackedStringArray()
	var runs := []            # [texto, negrito, itálico]
	var style := ""
	var listed := false
	var bold := false
	var ital := false
	var in_t := false
	var in_p := false
	var tables := []          # pilha de tabelas: cada uma é [linhas]; linha = [células]
	var cell := ""
	while p.read() == OK:
		var t := p.get_node_type()
		if t == XMLParser.NODE_ELEMENT:
			var n := p.get_node_name()
			match n:
				"w:p":
					in_p = true
					runs = []
					style = ""
					listed = false
					if p.is_empty():
						_end_paragraph(out, tables, runs, style, listed)
						in_p = false
				"w:pStyle":
					style = p.get_named_attribute_value_safe("w:val").to_lower()
				"w:numPr":
					listed = true
				"w:r":
					bold = false
					ital = false
				"w:b":
					bold = _on(p)
				"w:i":
					ital = _on(p)
				"w:t":
					in_t = not p.is_empty()
				"w:tab":
					if in_p:
						runs.append(["\t", false, false])
				"w:br":
					if in_p:
						runs.append([" ", false, false])
				"w:tbl":
					if tables.is_empty() and not out.is_empty() and out[-1] != "":
						out.append("")
					tables.append([])
				"w:tr":
					if not tables.is_empty():
						tables[-1].append([])
				"w:tc":
					if not tables.is_empty() and not tables[-1].is_empty():
						tables[-1][-1].append("")
		elif t == XMLParser.NODE_TEXT and in_t:
			runs.append([_unescape(p.get_node_data()), bold, ital])
		elif t == XMLParser.NODE_ELEMENT_END:
			match p.get_node_name():
				"w:t":
					in_t = false
				"w:p":
					_end_paragraph(out, tables, runs, style, listed)
					in_p = false
				"w:tbl":
					var rows: Array = tables.pop_back()
					var md := _table_md(rows)
					if tables.is_empty():
						out.append(md)
					else:
						_add_to_cell(tables, md.replace("\n", " "))
	var text := "\n".join(out).strip_edges()
	return text + "\n" if text != "" else ""


static func _on(p: XMLParser) -> bool:
	var v := p.get_named_attribute_value_safe("w:val").to_lower()
	return v not in ["0", "false", "off"]


static func _unescape(s: String) -> String:
	return s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&apos;", "'").replace("&amp;", "&")


static func _end_paragraph(out: PackedStringArray, tables: Array, runs: Array, style: String, listed: bool) -> void:
	# junta os pedaços com o mesmo estilo antes de pôr ** e *
	var merged := []
	for r in runs:
		if not merged.is_empty() and merged[-1][1] == r[1] and merged[-1][2] == r[2]:
			merged[-1][0] += r[0]
		else:
			merged.append(r.duplicate())
	var text := ""
	for r in merged:
		var s: String = r[0]
		var core := s.strip_edges()
		if core == "" or (not r[1] and not r[2]):
			text += s
			continue
		var mark: String = ("**" if r[1] else "") + ("*" if r[2] else "")
		var lead := s.substr(0, s.find(core))
		var trail := s.substr(s.find(core) + core.length())
		text += lead + mark + core + mark.reverse() + trail
	if not tables.is_empty():
		_add_to_cell(tables, text.strip_edges())
		return
	var level := 0
	var m := RegEx.create_from_string("(heading|ttulo|titulo|título)\\s*(\\d)").search(style)
	if m:
		level = clampi(int(m.get_string(2)), 1, 6)
	elif style == "title" or style == "ttulo" or style == "titulo" or style == "título":
		level = 1
	elif style.begins_with("subtitle") or style.begins_with("subttulo"):
		level = 2
	if text.strip_edges() == "":
		if not out.is_empty() and out[-1] != "":
			out.append("")
		return
	if level > 0:
		out.append("#".repeat(level) + " " + text.strip_edges().replace("**", ""))
		out.append("")
	elif listed or style.contains("list") or style.contains("lista"):
		var numbered := style.contains("number") or style.contains("numer")
		out.append(("1. " if numbered else "- ") + text.strip_edges())
	else:
		out.append(text)
		out.append("")


static func _add_to_cell(tables: Array, text: String) -> void:
	var rows: Array = tables[-1]
	if rows.is_empty() or rows[-1].is_empty():
		return
	var cur: String = rows[-1][-1]
	rows[-1][-1] = (cur + " " + text).strip_edges() if cur != "" else text


static func _table_md(rows: Array) -> String:
	if rows.is_empty():
		return ""
	var n := 0
	for r in rows:
		n = maxi(n, r.size())
	var lines := []
	for i in rows.size():
		var cells := []
		for c in n:
			cells.append(str(rows[i][c]).replace("|", "/") if c < rows[i].size() else "")
		lines.append("| " + " | ".join(cells) + " |")
		if i == 0:
			lines.append("|" + "---|".repeat(n))
	return "\n".join(lines) + "\n"


# ---------------------------------------------------------------- World

## Lendo: o tiro queima um furo; a palavra atingida cai em letras.
func burn_at(global_pt: Vector2) -> void:
	var local: Vector2 = _page.get_global_transform().affine_inverse() * global_pt
	var doc := local + Vector2(0, _page.scroll_y())
	var word := _page.word_at(local)
	if not holes.has(current_path):
		holes[current_path] = []
	holes[current_path].append(doc)
	_undo.append({"type": "hole", "path": current_path})
	pedro_changed.emit()
	_page.burns.queue_redraw()
	if world and word != "":
		world.spawn_glyphs(global_pt, word, Color(0.35, 0.25, 0.15), 18, "App:documentos")


## Editando: o tiro arranca a palavra do texto (o desfazer do editor devolve).
func shoot_editor(global_pt: Vector2) -> void:
	var local: Vector2 = _edit.get_global_transform().affine_inverse() * global_pt
	var lc := _edit.get_line_column_at_pos(Vector2i(local), false)
	if lc.y < 0:
		return
	# linha em branco: procura a linha com texto mais perto (acima/abaixo)
	var row := -1
	for d in [0, -1, 1, -2, 2, -3, 3]:
		var l: int = lc.y + d
		if l >= 0 and l < _edit.get_line_count() and _edit.get_line(l).strip_edges() != "":
			row = l
			break
	if row < 0:
		return
	var line := _edit.get_line(row)
	var a := clampi(lc.x, 0, line.length() - 1)
	while a > 0 and line[a] == " ":
		a -= 1
	while a < line.length() - 1 and line[a] == " ":
		a += 1
	var b := a
	while a > 0 and line[a - 1] != " ":
		a -= 1
	while b < line.length() and line[b] != " ":
		b += 1
	if a == b:
		return
	var word := line.substr(a, b - a)
	_edit.begin_complex_operation()
	_edit.select(row, a, row, b)
	_edit.delete_selection()
	_edit.end_complex_operation()
	if world:
		world.spawn_glyphs(global_pt, word, Color(0.35, 0.25, 0.15), 18, "App:documentos")


func accepts_world_hit(global_pt: Vector2) -> bool:
	return editing and _edit.get_global_rect().has_point(global_pt)


func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
	if editing:
		shoot_editor(global_pt)


func pedro_undo() -> void:
	if editing and _edit.has_undo():
		_edit.undo()
		return
	if _undo.is_empty():
		return
	var u: Dictionary = _undo.pop_back()
	var list: Array = holes.get(u.path, [])
	if not list.is_empty():
		list.pop_back()
	_page.burns.queue_redraw()


func pedro_can_undo() -> bool:
	return (editing and _edit.has_undo()) or not _undo.is_empty()


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	var h := {}
	for k in holes:
		var arr := []
		for v in holes[k]:
			arr.append([v.x, v.y])
		if not arr.is_empty():
			h[k] = arr
	var st := {"path": current_path, "editando": editing, "rolagem": _page.scroll_y(), "furos": h}
	if modified:
		st["texto"] = _edit.text if editing else _source
	return st


func pedro_load_state(st: Dictionary) -> void:
	var path: String = st.get("path", "")
	if path != "" and fs and fs.exists(path):
		open_file(path)
	elif st.has("texto"):
		current_path = path
	holes = {}
	var h: Dictionary = st.get("furos", {})
	for k in h:
		holes[k] = []
		for v in h[k]:
			holes[k].append(Vector2(v[0], v[1]))
	if st.has("texto"):
		_source = st["texto"]
		modified = true
		render()
	if st.get("editando", false):
		var keep_path := current_path
		toggle_edit()
		current_path = keep_path
		_edit.text = _source
	_update_title()
	var y: float = st.get("rolagem", 0.0)
	_page.set_scroll_later(y)


# ---------------------------------------------------------------- a página

class Page extends RichTextLabel:
	var app
	var burns: Burns
	var _down := false
	var _moved := 0.0
	var _pending_scroll := -1.0

	func _ready() -> void:
		bbcode_enabled = true
		scroll_active = true
		selection_enabled = false
		context_menu_enabled = false
		add_theme_color_override("default_color", INK)
		add_theme_font_size_override("normal_font_size", 15)
		add_theme_font_size_override("bold_font_size", 15)
		add_theme_font_size_override("italics_font_size", 15)
		add_theme_font_size_override("bold_italics_font_size", 15)
		add_theme_font_size_override("mono_font_size", 14)
		var base := ThemeDB.fallback_font
		var b := FontVariation.new()
		b.base_font = base
		b.variation_embolden = 0.9
		var it := FontVariation.new()
		it.base_font = base
		it.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.22, 1), Vector2.ZERO)
		var bi := FontVariation.new()
		bi.base_font = base
		bi.variation_embolden = 0.9
		bi.variation_transform = it.variation_transform
		var mono := SystemFont.new()
		mono.font_names = PackedStringArray(["monospace", "Droid Sans Mono", "Courier New"])
		add_theme_font_override("bold_font", b)
		add_theme_font_override("italics_font", it)
		add_theme_font_override("bold_italics_font", bi)
		add_theme_font_override("mono_font", mono)
		var sb := StyleBoxFlat.new()
		sb.bg_color = PAPER
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		add_theme_stylebox_override("normal", sb)
		meta_clicked.connect(func(m): app._on_link(m))
		burns = Burns.new()
		burns.page = self
		burns.mouse_filter = Control.MOUSE_FILTER_IGNORE
		burns.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(burns)
		get_v_scroll_bar().value_changed.connect(func(_v): burns.queue_redraw())
		finished.connect(_apply_pending)

	func scroll_y() -> float:
		return get_v_scroll_bar().value

	func set_scroll_later(y: float) -> void:
		_pending_scroll = y
		_apply_pending.call_deferred()

	func _apply_pending() -> void:
		if _pending_scroll >= 0.0 and is_finished():
			get_v_scroll_bar().value = _pending_scroll
			if absf(get_v_scroll_bar().value - _pending_scroll) < 1.0:
				_pending_scroll = -1.0

	## Arrastar com o dedo rola a página (o RichTextLabel só rola com a roda).
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_down = event.pressed
			_moved = 0.0
		elif event is InputEventMouseMotion and _down:
			_moved += absf(event.relative.y)
			if _moved > 6.0:
				get_v_scroll_bar().value -= event.relative.y
				accept_event()

	## Palavra sob um ponto (aproximada pela linha e pela largura dela).
	func word_at(local: Vector2) -> String:
		var y := local.y + scroll_y() - get_theme_stylebox("normal").content_margin_top
		var line := -1
		for l in get_line_count():
			if get_line_offset(l) <= y:
				line = l
			else:
				break
		if line < 0:
			return ""
		var rng := get_line_range(line)
		var txt := get_parsed_text()
		var s := txt.substr(rng.x, maxi(0, rng.y - rng.x)).replace("\n", " ")
		if s.strip_edges() == "":
			return ""
		var w := maxf(1.0, float(get_line_width(line)))
		var x := local.x - get_theme_stylebox("normal").content_margin_left
		var i := clampi(int(s.length() * x / w), 0, s.length() - 1)
		var a := i
		var b := i
		while a > 0 and s[a - 1] != " ":
			a -= 1
		while b < s.length() and s[b] != " ":
			b += 1
		var word := s.substr(a, b - a).strip_edges()
		if word == "":
			word = s.strip_edges().split(" ")[0]
		return word

	func accepts_world_hit(_pt: Vector2) -> bool:
		return is_visible_in_tree()

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		app.burn_at(global_pt)


class Burns extends Control:
	var page

	func _draw() -> void:
		var list: Array = page.app.holes.get(page.app.current_path, [])
		var sy: float = page.scroll_y()
		for k in list.size():
			var c: Vector2 = list[k] - Vector2(0, sy)
			if c.y < -40 or c.y > size.y + 40:
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = int(list[k].x * 131 + list[k].y * 17) + k
			var ring := PackedVector2Array()
			var hole := PackedVector2Array()
			var r0 := rng.randf_range(11.0, 15.0)
			for a in 18:
				var ang := TAU * a / 18.0
				var r := r0 * rng.randf_range(0.75, 1.25)
				hole.append(c + Vector2.from_angle(ang) * r)
				ring.append(c + Vector2.from_angle(ang) * (r + rng.randf_range(5.0, 9.0)))
			draw_colored_polygon(ring, Color(0.45, 0.3, 0.15, 0.55))
			var mid := PackedVector2Array()
			for v in hole.size():
				mid.append(c + (hole[v] - c) * 1.18)
			draw_colored_polygon(mid, Color(0.2, 0.12, 0.05, 0.9))
			draw_colored_polygon(hole, Color(0.05, 0.04, 0.06))
			for v in hole.size():
				if v % 3 == 0:
					draw_circle(hole[v], 1.6, Color(1.0, 0.55, 0.15, 0.9))
