extends VBoxContainer
## App "Imagens" (pacote da PedroStore).
## Grade de miniaturas da pasta /Imagens e visualizador com zoom, arrastar,
## girar e anterior/próxima. Importa imagens do aparelho. Abre PNG, JPG, WebP,
## BMP e SVG (também quando tocadas no app Arquivos).
## World: um tiro trinca o "vidro" na frente da imagem; desfazer conserta.
##
## Usa só o que o PedroOS entrega em pedro_init (desktop.fs, desktop.audio),
## então funciona também na janela de teste do SDK.

signal pedro_changed

const DIR := "/Imagens"
const EXTS := ["png", "jpg", "jpeg", "webp", "bmp", "svg"]
const THUMB := 96
const ZOOM_MIN := 0.1
const ZOOM_MAX := 8.0

var world
var window
var desktop
var fs                      ## desktop.fs (PedroFS)
var files: Array = []       ## caminhos das imagens da pasta, em ordem
var current := ""           ## imagem aberta no visualizador ("" = grade)
var zoom := 1.0
var fit := true             ## true = imagem ajustada à janela
var rotation_steps := 0     ## quartos de volta (0..3)
var pan := Vector2.ZERO
var cracks := {}            ## caminho -> [{"at": Vector2 (em pixels da imagem), "rays": [...]}]
var _undo: Array = []       ## caminhos, na ordem em que trincaram
var _tex: Texture2D
var _thumbs := {}           ## caminho -> textura pequena
var _grid: GridContainer
var _scroll: ScrollContainer
var _viewer: Viewer
var _title: Label
var _bar_viewer: HBoxContainer
var _dialog: FileDialog


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "imagens", "title": "Imagens", "icon_label": "Imagens",
		"size": Vector2(520, 420), "interaction": 2, "opens": EXTS}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c - Vector2(24, 18), Vector2(48, 38)), Color(0.85, 0.93, 1.0))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 16), c + Vector2(-6, -2), c + Vector2(4, 8), c + Vector2(10, 2), c + Vector2(20, 16)]), Color(0.25, 0.6, 0.35))
	ci.draw_circle(c + Vector2(12, -8), 5, Color(1.0, 0.8, 0.2))
	ci.draw_rect(Rect2(c - Vector2(24, 18), Vector2(48, 38)), Color(0.3, 0.45, 0.7), false, 2.0)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop
	fs = p_desktop.fs if p_desktop and p_desktop.get("fs") else null


# ---------------------------------------------------------------- interface

func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	add_child(top)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	top.add_child(_title)
	_button(top, "Importar", _open_import)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_grid)

	_viewer = Viewer.new()
	_viewer.app = self
	_viewer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewer.clip_contents = true
	add_child(_viewer)

	_bar_viewer = HBoxContainer.new()
	add_child(_bar_viewer)
	_button(_bar_viewer, "Grade", show_grid)
	_button(_bar_viewer, "<", func(): step(-1))
	_button(_bar_viewer, ">", func(): step(1))
	_button(_bar_viewer, "-", func(): zoom_by(1.0 / 1.25))
	_button(_bar_viewer, "+", func(): zoom_by(1.25))
	_button(_bar_viewer, "Ajustar", func(): fit = true; pan = Vector2.ZERO; _viewer.queue_redraw())
	_button(_bar_viewer, "Girar", rotate_right)

	_make_example_once()
	refresh()
	show_grid()
	resized.connect(_update_columns)


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _update_columns() -> void:
	_grid.columns = maxi(1, int((size.x - 8) / (THUMB + 8)))


# ---------------------------------------------------------------- pasta e grade

func refresh() -> void:
	files.clear()
	if fs:
		for e in fs.list(DIR):
			if not e.is_dir and e.name.get_extension().to_lower() in EXTS:
				files.append(fs.join(DIR, e.name))
	for c in _grid.get_children():
		c.queue_free()
	for path in files:
		var b := TextureButton.new()
		b.custom_minimum_size = Vector2(THUMB, THUMB)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.texture_normal = _thumb(path)
		b.tooltip_text = path.get_file()
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(open_file.bind(path))
		_grid.add_child(b)
	if files.is_empty():
		var l := Label.new()
		l.text = "Nenhuma imagem em %s. Use Importar." % DIR
		_grid.add_child(l)
	_update_columns()


func _thumb(path: String) -> Texture2D:
	if _thumbs.has(path):
		return _thumbs[path]
	var img := load_image(path)
	if img == null:
		return null
	var k := float(THUMB) / maxf(img.get_width(), img.get_height())
	if k < 1.0:
		img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_BILINEAR)
	var t := ImageTexture.create_from_image(img)
	_thumbs[path] = t
	return t


func load_image(path: String) -> Image:
	if fs == null:
		return null
	var img := Image.load_from_file(fs.real(path))
	return img if img and not img.is_empty() else null


func show_grid() -> void:
	current = ""
	_tex = null
	_scroll.visible = true
	_viewer.visible = false
	_bar_viewer.visible = false
	_title.text = "  %s  (%d)" % [DIR, files.size()]


# ---------------------------------------------------------------- visualizador

## Abre uma imagem (também chamado pelo app Arquivos via desktop).
func open_file(path: String) -> void:
	var img := load_image(path)
	if img == null:
		_title.text = "  Não consegui abrir " + path.get_file()
		if desktop and desktop.get("audio"):
			desktop.audio.play_event("erro")
		return
	if not path in files and path.get_base_dir() == DIR:
		refresh()
	current = path
	_tex = ImageTexture.create_from_image(img)
	fit = true
	pan = Vector2.ZERO
	rotation_steps = 0
	_scroll.visible = false
	_viewer.visible = true
	_bar_viewer.visible = true
	_title.text = "  %s   %d×%d" % [path.get_file(), img.get_width(), img.get_height()]
	_viewer.queue_redraw()


func image_size() -> Vector2:
	return _tex.get_size() if _tex else Vector2.ZERO


func step(d: int) -> void:
	if files.is_empty():
		return
	var i := files.find(current)
	open_file(files[(i + d + files.size()) % files.size()] if i >= 0 else files[0])


## Escala que faz a imagem caber inteira no visualizador.
func fit_zoom() -> float:
	var s := image_size()
	if s.x <= 0:
		return 1.0
	if rotation_steps % 2 == 1:
		s = Vector2(s.y, s.x)
	return minf(_viewer.size.x / s.x, _viewer.size.y / s.y)


func effective_zoom() -> float:
	return fit_zoom() if fit else zoom


func zoom_by(k: float) -> void:
	zoom = clampf(effective_zoom() * k, ZOOM_MIN, ZOOM_MAX)
	fit = false
	_viewer.queue_redraw()


func rotate_right() -> void:
	rotation_steps = (rotation_steps + 1) % 4
	_viewer.queue_redraw()


## Ponto da tela (local do visualizador) -> pixel da imagem, e o contrário.
func view_xform() -> Transform2D:
	var s := image_size()
	return Transform2D(rotation_steps * PI / 2, Vector2.ONE * effective_zoom(), 0.0, _viewer.size / 2 + pan) * Transform2D(0.0, -s / 2)


# ---------------------------------------------------------------- World: vidro trincado

func crack_at(image_px: Vector2) -> void:
	var rays := []
	for i in randi_range(6, 9):
		var a := randf() * TAU
		var pts := [Vector2.ZERO]
		var p := Vector2.ZERO
		for k in randi_range(3, 5):
			a += randf_range(-0.45, 0.45)
			p += Vector2.from_angle(a) * randf_range(10, 26)
			pts.append(p)
		rays.append(pts)
	if not cracks.has(current):
		cracks[current] = []
	cracks[current].append({"at": image_px, "rays": rays})
	_undo.append(current)
	pedro_changed.emit()
	_viewer.queue_redraw()


func pedro_undo() -> void:
	if _undo.is_empty():
		return
	var path: String = _undo.pop_back()
	if cracks.has(path) and not cracks[path].is_empty():
		cracks[path].pop_back()
	_viewer.queue_redraw()


func pedro_can_undo() -> bool:
	return not _undo.is_empty()


# ---------------------------------------------------------------- importar

func _open_import() -> void:
	# navegador (versão Web): seletor do próprio navegador
	if desktop and desktop.has_method("import_from_device") and desktop.import_from_device(DIR, PackedStringArray(EXTS), "image/*", _after_import):
		return
	if _dialog == null:
		_dialog = FileDialog.new()
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
		# no Android (APK) o seletor do próprio sistema: não precisa de permissão de armazenamento
		_dialog.use_native_dialog = OS.get_name() == "Android"
		_dialog.title = "Importar imagens para o PedroOS"
		_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.bmp, *.svg ; Imagens ; image/*"])
		_dialog.files_selected.connect(import_files)
		add_child(_dialog)
	var start := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if start == "" or not DirAccess.dir_exists_absolute(start):
		start = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	_dialog.current_dir = start
	_dialog.popup_centered_ratio(0.8)


## Copia imagens do aparelho/PC para /Imagens. Devolve quantas entraram.
func import_files(paths: PackedStringArray) -> int:
	if fs == null:
		return 0
	var got: Array = []
	for p in paths:
		var dest: String = fs.import_external(p, DIR, PackedStringArray(EXTS))
		if dest != "":
			got.append(dest)
	return _after_import(got)


func _after_import(got: Array) -> int:
	var n := got.size()
	refresh()
	if current == "":
		show_grid()
	if desktop and desktop.get("audio"):
		desktop.audio.play_event("aviso" if n > 0 else "erro")
	return n


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	return {"atual": current, "zoom": zoom, "ajustar": fit, "girar": rotation_steps}


func pedro_load_state(st: Dictionary) -> void:
	var p: String = st.get("atual", "")
	if p != "" and fs and fs.exists(p):
		open_file(p)
		zoom = float(st.get("zoom", 1.0))
		fit = bool(st.get("ajustar", true))
		rotation_steps = int(st.get("girar", 0)) % 4
		_viewer.queue_redraw()


# ---------------------------------------------------------------- imagem de exemplo

## Na primeira vez, grava uma imagem em /Imagens para já ter o que ver.
func _make_example_once() -> void:
	if fs == null:
		return
	var cfg := ConfigFile.new()
	cfg.load("user://app_imagens.cfg")
	if cfg.get_value("app", "exemplo", false):
		return
	var w := 480
	var h := 300
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for y in h:
		var t := float(y) / h
		var col := Color(0.08, 0.12, 0.25).lerp(Color(0.35, 0.12, 0.4), t)
		for x in w:
			img.set_pixel(x, y, col)
	for i in 220:
		var p := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
		var b := rng.randf_range(0.5, 1.0)
		img.set_pixel(p.x, p.y, Color(b, b, b))
	# planeta e anel
	for y in range(-60, 61):
		for x in range(-60, 61):
			var d := Vector2(x, y).length()
			if d < 58:
				var shade := 0.55 + 0.45 * clampf(1.0 - (Vector2(x + 25, y + 25).length() / 110.0), 0.0, 1.0)
				img.set_pixel(330 + x, 140 + y, Color(0.95, 0.55, 0.3) * shade)
	for a in range(0, 720):
		var ang := a / 720.0 * TAU
		var p := Vector2(cos(ang) * 95, sin(ang) * 22).rotated(-0.25)
		var px := Vector2i(330 + int(p.x), 140 + int(p.y))
		if Vector2(p.x, p.y).length() > 40 or p.y > 0:
			img.set_pixel(px.x, px.y, Color(1, 0.9, 0.7))
	# navezinha
	for y in range(0, 24):
		for x in range(0, 40):
			if abs(y - 12) < (40 - x) * 0.3:
				img.set_pixel(90 + x, 200 + y, Color(0.6, 0.9, 1.0))
	img.save_png(fs.real(fs.join(DIR, "Exemplo PedroOS.png")))
	cfg.set_value("app", "exemplo", true)
	cfg.save("user://app_imagens.cfg")


# ---------------------------------------------------------------- visualizador (controle)

class Viewer extends Control:
	var app
	var _drag := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_drag = event.pressed
				if event.pressed and event.double_click:
					# toque duplo: alterna entre ajustar e tamanho real
					app.fit = not app.fit
					app.zoom = 1.0
					app.pan = Vector2.ZERO
					queue_redraw()
			elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
				app.zoom_by(1.15)
			elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				app.zoom_by(1.0 / 1.15)
		elif event is InputEventMouseMotion and _drag:
			app.pan += event.relative
			queue_redraw()
		elif event is InputEventMagnifyGesture:
			app.zoom_by(event.factor)
		elif event is InputEventPanGesture:
			app.pan -= event.delta * 8.0
			queue_redraw()

	## Tiro do World: trinca o vidro onde bateu (se bateu na imagem).
	func accepts_world_hit(global_pt: Vector2) -> bool:
		return app._tex != null and Rect2(Vector2.ZERO, app.image_size()).has_point(_to_image(global_pt))

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		app.crack_at(_to_image(global_pt))
		if app.desktop and app.desktop.get("audio"):
			app.desktop.audio.play("pedra", global_pt, "App:imagens", 1.8, -2.0)

	func _to_image(global_pt: Vector2) -> Vector2:
		var local := get_global_transform().affine_inverse() * global_pt
		return app.view_xform().affine_inverse() * local

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.1))
		if app._tex == null:
			return
		var xf: Transform2D = app.view_xform()
		draw_set_transform_matrix(xf)
		draw_texture(app._tex, Vector2.ZERO)
		# vidro trincado (em coordenadas da imagem, para acompanhar zoom e giro)
		var w: float = 1.6 / app.effective_zoom()
		for c in app.cracks.get(app.current, []):
			draw_circle(c.at, 3.0 / app.effective_zoom(), Color(1, 1, 1, 0.9))
			for ray in c.rays:
				var pts := PackedVector2Array()
				for p in ray:
					pts.append(c.at + p / app.effective_zoom() * 1.5)
				draw_polyline(pts, Color(1, 1, 1, 0.85), w, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
