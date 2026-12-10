extends VBoxContainer
## App "PedroShell" (pacote da PedroStore): o terminal do PedroOS.
## Comandos em português (os nomes clássicos também funcionam): ajuda, ls, cd, pwd,
## ver/cat, criarpasta/mkdir, toque/touch, eco/echo (com > e >>), renomear/mv,
## apagar/rm (vai para /Lixeira), lixeira, esvaziar, abrir, apps, executar, calc,
## data, som, atirar, asteroide, historico, limpar, sair.
## World: um tiro corrompe os caracteres da linha atingida (e eles caem); desfazer
## conserta. Desfazer também desfaz apagar e renomear.

signal pedro_changed

const TRASH := "/Lixeira"
const MAX_LINES := 300
const C_TEXT := Color(0.75, 0.95, 0.75)
const C_PROMPT := Color(0.45, 0.8, 1.0)
const C_ERR := Color(1.0, 0.45, 0.4)
const C_DIM := Color(0.55, 0.62, 0.55)
const C_DIR := Color(0.95, 0.85, 0.4)
const EVENTS := ["ligar", "abrir_janela", "fechar_janela", "aviso", "erro", "desligar",
	"minimizar", "maximizar", "instalar", "conectar"]
const NOISE := ["░", "▒", "▓", "█", "#", "%", "&", "@"]

## comando -> [função, descrição]; apelidos apontam para o mesmo comando
const HELP := [
	["ajuda", "lista os comandos"],
	["ls [pasta]", "mostra o que tem na pasta"],
	["cd pasta", "entra na pasta (.. volta)"],
	["pwd", "mostra onde você está"],
	["ver arquivo", "mostra o texto do arquivo (cat)"],
	["criarpasta nome", "cria uma pasta (mkdir)"],
	["toque arquivo", "cria um arquivo vazio (touch)"],
	["eco texto [> arq]", "escreve na tela ou num arquivo (>> acrescenta)"],
	["renomear de para", "renomeia ou move (mv)"],
	["apagar arquivo", "manda para a Lixeira (rm); desfazer traz de volta"],
	["lixeira", "mostra a Lixeira"],
	["esvaziar sim", "apaga a Lixeira de vez"],
	["abrir arquivo", "abre no app certo"],
	["apps", "lista os apps instalados"],
	["executar app", "abre um app pelo nome (run)"],
	["calc conta", "faz uma conta: calc (2+3)*4^2"],
	["data", "data e hora"],
	["som [evento]", "toca um som do tema"],
	["atirar [graus] [n]", "dispara do terminal (0 = direita, 90 = cima)"],
	["asteroide [n]", "solta asteroides no desktop"],
	["historico", "comandos anteriores"],
	["limpar", "limpa a tela (clear)"],
	["sair", "fecha o terminal (exit)"],
]
const ALIASES := {"help": "ajuda", "?": "ajuda", "lista": "ls", "dir": "ls", "onde": "pwd",
	"cat": "ver", "mkdir": "criarpasta", "touch": "toque", "echo": "eco", "mv": "renomear",
	"rm": "apagar", "del": "apagar", "open": "abrir", "run": "executar", "date": "data",
	"sound": "som", "fire": "atirar", "fogo": "atirar", "rock": "asteroide", "history": "historico",
	"clear": "limpar", "cls": "limpar", "exit": "sair", "=": "calc"}

var world
var window
var desktop
var fs
var cwd := "/Documentos"
var history: Array = []
var _hist_i := -1
var _undo: Array = []
var _term: Term
var _input: LineEdit
var _prompt: Label


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "shell", "title": "PedroShell", "icon_label": "PedroShell",
		"size": Vector2(560, 380), "interaction": 2, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var r := Rect2(c - Vector2(22, 18), Vector2(44, 36))
	ci.draw_rect(r, Color(0.06, 0.08, 0.07))
	ci.draw_rect(Rect2(r.position, Vector2(44, 6)), Color(0.3, 0.35, 0.32))
	ci.draw_rect(r, Color(0.45, 0.8, 0.5), false, 2.0)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-14, -4), c + Vector2(-7, 2), c + Vector2(-14, 8)]), Color(0.45, 1.0, 0.55), 2.5)
	ci.draw_line(c + Vector2(-3, 9), c + Vector2(10, 9), Color(0.45, 1.0, 0.55), 2.5)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop
	fs = p_desktop.fs if p_desktop and p_desktop.get("fs") else null


# ---------------------------------------------------------------- interface

func _ready() -> void:
	add_theme_constant_override("separation", 0)
	_term = Term.new()
	_term.app = self
	_term.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_term)

	var bar := HBoxContainer.new()
	var bg := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.11, 0.1)
	sb.content_margin_left = 6
	bg.add_theme_stylebox_override("panel", sb)
	bg.add_child(bar)
	add_child(bg)
	_prompt = Label.new()
	_prompt.add_theme_color_override("font_color", C_PROMPT)
	_prompt.add_theme_font_override("font", _term.font)
	bar.add_child(_prompt)
	_input = LineEdit.new()
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.add_theme_font_override("font", _term.font)
	_input.add_theme_color_override("font_color", C_TEXT)
	_input.placeholder_text = "digite ajuda"
	_input.flat = true
	_input.keep_editing_on_text_submit = true
	_input.text_submitted.connect(func(t): run(t))
	_input.gui_input.connect(_on_input_key)
	bar.add_child(_input)
	# no celular não tem setas nem Tab no teclado: botões
	for item in [["↑", func(): history_step(-1)], ["↓", func(): history_step(1)], ["Tab", complete]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(item[1])
		bar.add_child(b)
	_update_prompt()
	if fs:
		fs.ensure()
	if _term.lines.is_empty():
		out("PedroShell 1.0 — digite [ajuda] para ver os comandos.", C_DIM)


func on_window_focused() -> void:
	_input.grab_focus()


func _on_input_key(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_UP:
				history_step(-1)
				_input.accept_event()
			KEY_DOWN:
				history_step(1)
				_input.accept_event()
			KEY_TAB:
				complete()
				_input.accept_event()


func _update_prompt() -> void:
	_prompt.text = "pedro:%s$ " % cwd


func out(text: String, color := C_TEXT) -> void:
	for l in text.split("\n"):
		_term.add_line(l, color)


func err(text: String) -> void:
	out(text, C_ERR)
	if desktop and desktop.get("audio"):
		desktop.audio.play("bip", Vector2.INF, "App:shell", 0.6, -8.0)


func history_step(d: int) -> void:
	if history.is_empty():
		return
	_hist_i = clampi((_hist_i if _hist_i >= 0 else history.size()) + d, 0, history.size())
	_input.text = history[_hist_i] if _hist_i < history.size() else ""
	_input.caret_column = _input.text.length()


# ---------------------------------------------------------------- caminhos e argumentos

## Caminho do PedroOS a partir da pasta atual (aceita "..", "." e "~" = /Documentos).
func resolve(p: String) -> String:
	if p == "~" or p.begins_with("~/"):
		p = "/Documentos" + p.substr(1)
	var parts: Array = [] if p.begins_with("/") else Array(cwd.split("/", false))
	for s in p.split("/", false):
		if s == "..":
			if not parts.is_empty():
				parts.pop_back()
		elif s != ".":
			parts.append(s)
	return "/" + "/".join(parts)


## Separa palavras respeitando aspas: abrir "minha nota.txt"
static func split_args(line: String) -> Array:
	var res := []
	var cur := ""
	var quote := ""
	var has := false
	for ch in line:
		if quote != "":
			if ch == quote:
				quote = ""
			else:
				cur += ch
		elif ch == "\"" or ch == "'":
			quote = ch
			has = true
		elif ch == " " or ch == "\t":
			if cur != "" or has:
				res.append(cur)
			cur = ""
			has = false
		else:
			cur += ch
	if cur != "" or has:
		res.append(cur)
	return res


# ---------------------------------------------------------------- comandos

func run(line: String) -> void:
	var t := line.strip_edges()
	_input.text = ""
	_hist_i = -1
	out(_prompt.text + t, C_PROMPT)
	if t == "":
		return
	if history.is_empty() or history[-1] != t:
		history.append(t)
		if history.size() > 50:
			history.pop_front()
	var args := split_args(t)
	if args.is_empty():
		return
	var cmd: String = args.pop_front().to_lower()
	cmd = ALIASES.get(cmd, cmd)
	if not has_method("_c_" + cmd):
		err("comando desconhecido: %s (digite ajuda)" % cmd)
		return
	if fs == null and cmd in ["ls", "cd", "ver", "criarpasta", "toque", "renomear", "apagar", "lixeira", "esvaziar", "abrir"]:
		err("sem acesso aos arquivos")
		return
	call("_c_" + cmd, args)


func _c_ajuda(_a: Array) -> void:
	for h in HELP:
		out("  %-20s %s" % [h[0], h[1]])
	out("Apelidos: ls cat mkdir touch echo mv rm open run clear exit. Desfazer conserta tiros, apagar e renomear.", C_DIM)


func _c_pwd(_a: Array) -> void:
	out(cwd)


func _c_ls(a: Array) -> void:
	var p: String = resolve(a[0]) if not a.is_empty() else cwd
	if not fs.exists(p):
		err("não existe: " + p)
		return
	if not fs.is_dir(p):
		out(p.get_file())
		return
	var items: Array = fs.list(p)
	if items.is_empty():
		out("(vazia)", C_DIM)
	for e in items:
		if e.is_dir:
			out("  %s/" % e.name, C_DIR)
		else:
			var size: int = fs.read_bytes(fs.join(p, e.name)).size()
			out("  %-28s %s" % [e.name, _human(size)])


static func _human(n: int) -> String:
	if n < 1024:
		return "%d B" % n
	if n < 1024 * 1024:
		return "%.1f KB" % (n / 1024.0)
	return "%.1f MB" % (n / 1048576.0)


func _c_cd(a: Array) -> void:
	var p: String = resolve(a[0]) if not a.is_empty() else "/Documentos"
	if not fs.is_dir(p):
		err("não é uma pasta: " + p)
		return
	cwd = p
	_update_prompt()
	pedro_changed.emit()


func _c_ver(a: Array) -> void:
	if a.is_empty():
		err("uso: ver arquivo")
		return
	var p := resolve(a[0])
	if not fs.exists(p) or fs.is_dir(p):
		err("arquivo não existe: " + p)
		return
	var bytes: PackedByteArray = fs.read_bytes(p)
	var text := bytes.get_string_from_utf8()
	if bytes.size() > 0 and (text == "" or bytes.has(0)):
		out("(arquivo binário, %s — use abrir)" % _human(bytes.size()), C_DIM)
		return
	var lines := text.split("\n")
	for i in mini(lines.size(), 200):
		out(lines[i])
	if lines.size() > 200:
		out("... mais %d linhas (use abrir)" % (lines.size() - 200), C_DIM)


func _c_criarpasta(a: Array) -> void:
	if a.is_empty():
		err("uso: criarpasta nome")
		return
	for n in a:
		var p := resolve(n)
		if fs.exists(p):
			err("já existe: " + p)
		elif fs.make_dir(p):
			out("criada " + p, C_DIM)
		else:
			err("não consegui criar " + p)


func _c_toque(a: Array) -> void:
	if a.is_empty():
		err("uso: toque arquivo")
		return
	for n in a:
		var p := resolve(n)
		if not fs.exists(p):
			fs.write_text(p, "")


func _c_eco(a: Array) -> void:
	var i := a.find(">>")
	var append := i >= 0
	if i < 0:
		i = a.find(">")
	if i < 0:
		out(" ".join(a))
		return
	if i + 1 >= a.size():
		err("faltou o arquivo depois de >")
		return
	var p := resolve(a[i + 1])
	if fs.is_dir(p):
		err("é uma pasta: " + p)
		return
	var text := " ".join(a.slice(0, i)) + "\n"
	if append and fs.exists(p):
		text = fs.read_text(p) + text
	if not fs.write_text(p, text):
		err("não consegui escrever em " + p)


## Move de verdade (arquivo ou pasta). "" ou o motivo.
func _move(src: String, dest: String) -> String:
	if src == "/" or not fs.exists(src):
		return "não existe: " + src
	if fs.exists(dest):
		return "já existe: " + dest
	if (dest + "/").begins_with(src + "/"):
		return "não dá para mover uma pasta para dentro dela mesma"
	DirAccess.make_dir_recursive_absolute(fs.real(fs.parent(dest)))
	if DirAccess.rename_absolute(fs.real(src), fs.real(dest)) != OK:
		return "não consegui mover"
	if desktop and desktop.has_method("file_renamed"):
		desktop.file_renamed(src, dest)
	return ""


func _c_renomear(a: Array) -> void:
	if a.size() < 2:
		err("uso: renomear de para")
		return
	var src := resolve(a[0])
	var dest := resolve(a[1])
	if fs.is_dir(dest):
		dest = fs.join(dest, src.get_file())
	var why: String = fs.name_problem(dest.get_file())
	if why == "":
		why = _move(src, dest)
	if why != "":
		err(why)
		return
	_undo.append({"type": "mover", "de": src, "para": dest})
	pedro_changed.emit()
	out("%s -> %s" % [src, dest], C_DIM)


func _c_apagar(a: Array) -> void:
	if a.is_empty():
		err("uso: apagar arquivo")
		return
	for n in a:
		var p := resolve(n)
		if p == "/" or p == TRASH or ["/Documentos", "/Imagens", "/Música"].has(p):
			err("não posso apagar " + p)
			continue
		if p.begins_with(TRASH + "/"):
			err("já está na Lixeira (use esvaziar sim)")
			continue
		fs.make_dir(TRASH)
		var dest: String = fs.join(TRASH, fs.unique_name(TRASH, p.get_file().get_basename(), ("." + p.get_extension()) if p.get_extension() != "" else ""))
		var why := _move(p, dest)
		if why != "":
			err(why)
			continue
		_undo.append({"type": "mover", "de": p, "para": dest})
		pedro_changed.emit()
		out("%s foi para a Lixeira (desfazer traz de volta)" % p, C_DIM)


func _c_lixeira(_a: Array) -> void:
	if not fs.exists(TRASH) or fs.list(TRASH).is_empty():
		out("Lixeira vazia", C_DIM)
		return
	_c_ls([TRASH])


func _c_esvaziar(a: Array) -> void:
	if a.is_empty() or a[0].to_lower() != "sim":
		out("Isso apaga de vez o que está na Lixeira. Para confirmar: esvaziar sim", C_DIM)
		return
	var n := 0
	if fs.exists(TRASH):
		for e in fs.list(TRASH):
			if fs.remove(fs.join(TRASH, e.name)):
				n += 1
	# o que estava na Lixeira não tem mais volta
	_undo = _undo.filter(func(u): return u.type != "mover" or not u.para.begins_with(TRASH + "/"))
	out("Lixeira esvaziada (%d itens)" % n, C_DIM)


func _c_abrir(a: Array) -> void:
	if a.is_empty():
		err("uso: abrir arquivo")
		return
	var p := resolve(a[0])
	if not fs.exists(p):
		err("não existe: " + p)
	elif fs.is_dir(p):
		desktop.open_app("arquivos")
		var files = desktop.get_app_content("arquivos")
		if files:
			files.go_to(p)
	elif not desktop.open_file(p):
		err("nenhum app abre ." + p.get_extension())


func _app_list() -> Array:
	var res := []
	if desktop and desktop.has_method("get_icons"):
		for icon in desktop.get_icons():
			res.append([icon.app_id, icon.title])
	return res


func _c_apps(_a: Array) -> void:
	for x in _app_list():
		out("  %-12s %s" % x)


func _c_executar(a: Array) -> void:
	if a.is_empty():
		err("uso: executar app (veja apps)")
		return
	var want: String = " ".join(a).to_lower()
	for x in _app_list():
		if x[0].to_lower() == want or x[1].to_lower() == want:
			desktop.open_app(x[0])
			return
	err("app não encontrado: " + want)


## Conta: decimal com vírgula, ^ para potência, funções do Godot (sqrt, sin...).
static func calc(expr: String) -> Variant:
	var e := RegEx.create_from_string("(\\d),(\\d)").sub(expr, "$1.$2", true).replace("^", "**").replace("×", "*").replace("÷", "/")
	e = RegEx.create_from_string("(?<![\\d.\\w])(\\d+)(?![\\d.])").sub(e, "$1.0", true)
	var x := Expression.new()
	if x.parse(e) != OK:
		return null
	var r: Variant = x.execute([], null, false)
	if x.has_execute_failed() or not (r is float or r is int):
		return null
	return float(r)


static func fmt(f: float) -> String:
	if is_inf(f) or is_nan(f):
		return "divisão por zero"
	if is_equal_approx(f, roundf(f)) and absf(f) < 1e15:
		return str(int(roundf(f)))
	return String.num(f, 6).replace(".", ",")


func _c_calc(a: Array) -> void:
	var r: Variant = calc(" ".join(a))
	if r == null:
		err("não entendi a conta")
	else:
		out("= " + fmt(r))


func _c_data(_a: Array) -> void:
	var d := Time.get_datetime_dict_from_system()
	var dias := ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"]
	out("%s, %02d/%02d/%d %02d:%02d" % [dias[d.weekday], d.day, d.month, d.year, d.hour, d.minute])


func _c_som(a: Array) -> void:
	if a.is_empty() or not EVENTS.has(a[0]):
		out("eventos: " + ", ".join(EVENTS), C_DIM)
		return
	if desktop and desktop.get("audio"):
		desktop.audio.play_event(a[0])


func _c_atirar(a: Array) -> void:
	if world == null:
		err("sem World")
		return
	var deg: float = float(a[0].replace(",", ".")) if not a.is_empty() and a[0].replace(",", ".").is_valid_float() else 0.0
	var n: int = clampi(int(a[1]) if a.size() > 1 and a[1].is_valid_int() else 1, 1, 12)
	var dir := Vector2(cos(deg_to_rad(deg)), -sin(deg_to_rad(deg)))
	var from: Vector2 = window.get_global_rect().get_center() if window else get_global_rect().get_center()
	for i in n:
		var spread := dir.rotated(deg_to_rad((i - (n - 1) / 2.0) * 6.0))
		world.spawn_projectile(window, from, spread * 900.0)
	out("pew" + "!".repeat(n), C_DIM)


func _c_asteroide(a: Array) -> void:
	if world == null:
		err("sem World")
		return
	var n: int = clampi(int(a[0]) if not a.is_empty() and a[0].is_valid_int() else 1, 1, 6)
	for i in n:
		world.spawn_asteroid()
	out("%d asteroide%s a caminho" % [n, "s" if n > 1 else ""], C_DIM)


func _c_historico(_a: Array) -> void:
	for i in history.size():
		out("  %3d  %s" % [i + 1, history[i]], C_DIM)


func _c_limpar(_a: Array) -> void:
	_term.lines.clear()
	_term.scroll = 0.0
	_term.queue_redraw()


func _c_sair(_a: Array) -> void:
	if window:
		window.closed.emit()


## Completa a última palavra: nome de comando ou de arquivo da pasta.
func complete() -> void:
	var t := _input.text
	var cut := t.rfind(" ") + 1
	var word := t.substr(cut)
	var options := []
	if cut == 0:
		for h in HELP:
			var c: String = h[0].split(" ")[0]
			if c.begins_with(word.to_lower()):
				options.append(c + " ")
	elif fs:
		var base := word.substr(0, word.rfind("/") + 1)
		var dir := resolve(base) if base != "" else cwd
		var stem := word.substr(base.length()).to_lower()
		for e in fs.list(dir):
			if e.name.to_lower().begins_with(stem):
				var n: String = base + e.name + ("/" if e.is_dir else " ")
				options.append("\"%s" % n if n.contains(" ") and not n.ends_with(" ") else n)
	if options.size() == 1:
		_input.text = t.substr(0, cut) + options[0]
	elif options.size() > 1:
		var common: String = options[0]
		for o in options:
			while not o.begins_with(common):
				common = common.left(-1)
		_input.text = t.substr(0, cut) + common
		out("  ".join(options), C_DIM)
	_input.caret_column = _input.text.length()
	_input.grab_focus()


# ---------------------------------------------------------------- World e desfazer

## Tiro numa linha: os caracteres perto do ponto viram ruído e caem.
func corrupt_at(global_pt: Vector2) -> void:
	var local: Vector2 = _term.get_global_transform().affine_inverse() * global_pt
	var hit := _term.line_col_at(local)
	if hit.x < 0:
		return
	var line: Array = _term.lines[hit.x]
	var old: String = line[0]
	var chars := Array(old.split("")) if old != "" else []
	while chars.size() < hit.y + 3:
		chars.append(" ")
	var fell := ""
	for c in range(maxi(0, hit.y - 3), mini(chars.size(), hit.y + 4)):
		if chars[c] != " ":
			fell += chars[c]
		chars[c] = NOISE.pick_random()
	line[0] = "".join(chars).rstrip(" ")
	_undo.append({"type": "linha", "linha": line, "antes": old})
	pedro_changed.emit()
	_term.queue_redraw()
	if world and fell != "":
		world.spawn_glyphs(global_pt, fell, C_TEXT, 16, "App:shell")


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	var u: Dictionary = _undo.pop_back()
	match u.type:
		"linha":
			u.linha[0] = u.antes
			_term.queue_redraw()
		"mover":
			var why := _move(u.para, u.de)
			if why == "":
				out("desfeito: %s voltou" % u.de, C_DIM)
			else:
				err("não deu para desfazer: " + why)


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


func pedro_save_state() -> Dictionary:
	var ls := []
	for l in _term.lines.slice(maxi(0, _term.lines.size() - 150)):
		ls.append([l[0], l[1].to_html(false)])
	return {"pasta": cwd, "historico": history, "linhas": ls}


func pedro_load_state(st: Dictionary) -> void:
	var p: String = st.get("pasta", "/Documentos")
	cwd = p if fs and fs.is_dir(p) else "/Documentos"
	history = Array(st.get("historico", []))
	_term.lines.clear()
	for l in st.get("linhas", []):
		_term.lines.append([str(l[0]), Color.html(str(l[1]))])
	_undo.clear()
	_update_prompt()
	_term.follow_bottom()


# ---------------------------------------------------------------- a tela do terminal

class Term extends Control:
	const FS := 14
	const PAD := 6.0
	var app
	var lines: Array = []       ## [texto, cor]
	var scroll := 0.0
	var font: Font
	var _down := false
	var _moved := 0.0

	func _init() -> void:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["monospace", "Droid Sans Mono", "DejaVu Sans Mono", "Consolas", "Courier New"])
		font = f
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP

	func char_w() -> float:
		return font.get_char_size(77, FS).x

	func line_h() -> float:
		return font.get_height(FS) + 2.0

	func cols() -> int:
		return maxi(20, int((size.x - PAD * 2) / char_w())) if size.x > 60 else 64

	func add_line(text: String, color: Color) -> void:
		var at_bottom := scroll >= max_scroll() - 2.0
		var c := cols()
		var t := text
		while t.length() > c:
			lines.append([t.left(c), color])
			t = t.substr(c)
		lines.append([t, color])
		while lines.size() > MAX_LINES:
			lines.pop_front()
		if at_bottom:
			follow_bottom()
		queue_redraw()

	func max_scroll() -> float:
		return maxf(0.0, lines.size() * line_h() + PAD * 2 - size.y)

	func follow_bottom() -> void:
		scroll = max_scroll()
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			follow_bottom()

	## (linha, coluna) sob um ponto local; (-1, -1) se não tem linha ali.
	func line_col_at(local: Vector2) -> Vector2i:
		var l := int((local.y + scroll - PAD) / line_h())
		if l < 0 or l >= lines.size():
			return Vector2i(-1, -1)
		return Vector2i(l, maxi(0, int((local.x - PAD) / char_w())))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_down = event.pressed
				_moved = 0.0
				if not event.pressed:
					app._input.grab_focus()
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				scroll = clampf(scroll + line_h() * 3 * (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, max_scroll())
				queue_redraw()
		elif event is InputEventMouseMotion and _down:
			_moved += absf(event.relative.y)
			if _moved > 6:
				scroll = clampf(scroll - event.relative.y, 0, max_scroll())
				queue_redraw()

	func accepts_world_hit(global_pt: Vector2) -> bool:
		return line_col_at(get_global_transform().affine_inverse() * global_pt).x >= 0

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		app.corrupt_at(global_pt)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.05))
		var lh := line_h()
		var first := maxi(0, int((scroll - PAD) / lh))
		var asc := font.get_ascent(FS)
		for i in range(first, mini(lines.size(), first + int(size.y / lh) + 2)):
			var y := PAD + i * lh - scroll
			draw_string(font, Vector2(PAD, y + asc), lines[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, FS, lines[i][1])
		if max_scroll() > 0:
			var h := maxf(20.0, size.y * size.y / (lines.size() * lh + PAD * 2))
			var y0 := (size.y - h) * scroll / max_scroll()
			draw_rect(Rect2(size.x - 4, y0, 3, h), Color(0.45, 0.8, 0.5, 0.4))
