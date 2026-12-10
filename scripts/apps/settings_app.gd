class_name SettingsApp
extends VBoxContainer
## App "Configurações": tudo o que dá para ajustar no PedroOS, em quatro seções.
##   Aparência — tema de cores, papel de parede (cores do tema, 5 animados,
##               imagens de /Imagens, importar), escala da tela.
##   Som       — volume geral, abertura ao ligar, atraso do som, mixer.
##   Controles — controle na tela, arrastar, arrumar ícones.
##   Sistema   — versão, atualização automática, espaço, apps, desligar.
## Cada ajuste chama a mesma função do desktop que o menu usa (nada duplicado).

const SECTIONS := ["Aparência", "Som", "Controles", "Sistema"]
const IMAGES_DIR := "/Imagens"

var desktop
var section := "Aparência"
var _tabs: HBoxContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _dialog: FileDialog


static func app_info() -> Dictionary:
	return {"id": "config", "title": "Configurações", "icon_label": "Configurações",
		"size": Vector2(560, 520), "interaction": PedroWorld.Interaction.LOCAL}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var col := Color(0.8, 0.85, 0.95)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		ci.draw_colored_polygon(PackedVector2Array([c + d * 14 + n * 5, c + d * 22 + n * 4, c + d * 22 - n * 4, c + d * 14 - n * 5]), col)
	PedroDraw.dot(ci, c, 16.0, col)
	PedroDraw.dot(ci, c, 7.0, Color(0.15, 0.2, 0.35))


func pedro_init(_world, _window, p_desktop) -> void:
	desktop = p_desktop


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 4)
	add_child(_tabs)
	for s in SECTIONS:
		var b := Button.new()
		b.text = s
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(show_section.bind(s))
		_tabs.add_child(b)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	_scroll.add_child(_body)
	show_section(section)


func show_section(s: String) -> void:
	if not s in SECTIONS:
		return
	section = s
	if _body == null:
		return   # ainda não montou: _ready mostra esta seção
	for b in _tabs.get_children():
		b.button_pressed = b.text == s
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	match s:
		"Aparência":
			_build_appearance()
		"Som":
			_build_sound()
		"Controles":
			_build_controls()
		"Sistema":
			_build_system()
	_scroll.scroll_vertical = 0


## Reconstrói a seção atual (depois de mudar algo).
func refresh() -> void:
	var y := _scroll.scroll_vertical
	show_section(section)
	_scroll.set_deferred("scroll_vertical", y)


# ---------------------------------------------------------------- pecinhas

func _title(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color(0.6, 0.8, 1.0))
	_body.add_child(l)


func _note(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 13)
	l.modulate = Color(1, 1, 1, 0.7)
	_body.add_child(l)
	return l


## Fileira de opções; a escolhida fica marcada.
func _choices(options: Array, current, on_pick: Callable) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	for o in options:
		var b := Button.new()
		b.text = o[1]
		b.toggle_mode = true
		b.button_pressed = o[0] == current
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			on_pick.call(o[0])
			refresh())
		row.add_child(b)
	_body.add_child(row)
	return row


func _button(text: String, cb: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	(parent if parent else _body).add_child(b)
	return b


func _toggle(text: String, on: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(v):
		cb.call(v)
		refresh.call_deferred())
	_body.add_child(c)
	return c


# ---------------------------------------------------------------- Aparência

func _build_appearance() -> void:
	_title("Papel de parede")
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	var cur: Dictionary = desktop.wallpaper.spec if desktop else {"tipo": "tema"}
	var specs: Array = [{"tipo": "tema"}]
	for a in PedroWallpaper.ANIMATED:
		specs.append({"tipo": "animado", "valor": a[0]})
	for p in (desktop.wallpaper_images() if desktop else []):
		specs.append({"tipo": "imagem", "valor": p})
	for sp in specs:
		var t := WallThumb.new()
		t.spec = sp
		t.selected = sp.get("tipo") == cur.get("tipo") and sp.get("valor", "") == cur.get("valor", "")
		t.pressed.connect(func():
			pick_wallpaper(sp))
		grid.add_child(t)
	_button("Importar imagem do aparelho...", import_image)
	_note("Imagens da pasta /Imagens aparecem aqui (as do Gerador de Imagens também). Toque e segure no fundo do desktop para trocar rápido.")

	_title("Tema de cores")
	var themes := []
	for n in PedroTheme.names():
		themes.append([n, n])
	_choices(themes, PedroTheme.current, func(n): desktop.set_color_theme(n))

	_title("Tamanho da tela (escala)")
	var scales := []
	for k in PedroSettings.SCALES:
		scales.append([k, "%d%%" % roundi(k * 100.0)])
	_choices(scales, desktop.ui_scale if desktop else 1.0, func(k): desktop.set_ui_scale(k))


func pick_wallpaper(sp: Dictionary) -> void:
	if desktop:
		desktop.set_wallpaper(sp)
	refresh()


func import_image() -> void:
	var exts := PackedStringArray(PedroWallpaper.IMAGE_EXTS)
	if desktop and desktop.has_method("import_from_device") and desktop.import_from_device(IMAGES_DIR, exts, "image/*", _after_import):
		return
	if _dialog == null:
		_dialog = FileDialog.new()
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_dialog.use_native_dialog = OS.get_name() == "Android"
		_dialog.title = "Escolher imagem para o papel de parede"
		_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Imagens ; image/*"])
		_dialog.file_selected.connect(func(p): import_files(PackedStringArray([p])))
		add_child(_dialog)
	var start := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if start == "" or not DirAccess.dir_exists_absolute(start):
		start = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	_dialog.current_dir = start
	_dialog.popup_centered_ratio(0.8)


## Copia imagens do aparelho para /Imagens e põe a primeira de papel de parede.
func import_files(paths: PackedStringArray) -> int:
	var got := []
	for p in paths:
		var dest := PedroFS.import_external(p, IMAGES_DIR, PackedStringArray(PedroWallpaper.IMAGE_EXTS))
		if dest != "":
			got.append(dest)
	return _after_import(got)


func _after_import(got: Array) -> int:
	if not got.is_empty():
		pick_wallpaper({"tipo": "imagem", "valor": got[0]})
	else:
		PedroAudio.play_event("erro")
	return got.size()


# ---------------------------------------------------------------- Som

func _build_sound() -> void:
	_title("Volume geral")
	var row := HBoxContainer.new()
	_body.add_child(row)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(160, 28)
	var val := Label.new()
	val.custom_minimum_size = Vector2(48, 0)
	var audio: PedroAudio = desktop.audio if desktop and desktop.get("audio") else PedroAudio.instance
	slider.value = audio.get_volume("Master") if audio else 80.0
	val.text = "%d%%" % int(slider.value)
	slider.value_changed.connect(func(v):
		if audio:
			audio.set_volume("Master", v)
		val.text = "%d%%" % int(v))
	row.add_child(slider)
	row.add_child(val)
	_button("Abrir o mixer (volume por app)", func(): desktop.open_app("volume"))

	_title("Abertura")
	_toggle("Mostrar a abertura ao ligar", PedroSettings.get_value("ui", "abertura", true),
		func(v): PedroSettings.set_value("ui", "abertura", v))
	var delays := []
	for dl in BootScreen.DELAYS:
		delays.append([dl, (String.num(dl, 2) + " s").replace(".", ",")])
	_note("Atraso do som na abertura (se a música chega atrasada no seu aparelho):")
	_choices(delays, BootScreen.manual_delay(), func(dl): PedroSettings.set_value("som", "atraso", dl))
	_button("Ver a abertura agora", func(): desktop.show_boot_now())


# ---------------------------------------------------------------- Controles

func _build_controls() -> void:
	_title("Controle na tela (direcional e FOGO)")
	_choices([["auto", "Automático"], ["ligado", "Sempre"], ["desligado", "Nunca"]],
		desktop.pad_mode if desktop else "auto", func(m): desktop.set_pad_mode(m))
	_note("Automático: aparece em telas de toque quando um jogo pede. Com a nave voando, o dedo arrasta a nave de qualquer lugar da tela.")
	_title("Jogos: zoom na missão")
	_choices(PedroWorld.MISSION_ZOOMS, PedroWorld.mission_zoom_setting(), func(k): PedroSettings.set_value("jogo", "zoom_missao", k))
	_note("Automático = do aparelho (este é %s: %d%%). Também dá para mudar durante a missão no botão Ajustes." % [PedroSettings.device_kind(), roundi(PedroSettings.default_scale() * 100.0)])
	_title("Jogos: tamanho do placar")
	_choices(PedroWorld.HUD_SIZES, PedroWorld.hud_size(), func(k): PedroSettings.set_value("jogo", "placar", k))
	_note("Pontos, vidas, inventário e bombas. Cresce até onde cabe na tela.")
	_title("Jogos: sombra da nave e dos alienígenas")
	_choices(PedroShadow.LEVELS.map(func(l): return [l[0], l[1]]), PedroShadow.strength, func(k): PedroShadow.set_strength(k))
	_note("Uma sombra macia embaixo da nave, dos inimigos e dos tiros, para não se misturarem com o fundo.")
	_title("Ícones")
	_button("Arrumar ícones (posição padrão)", func(): desktop.reset_icon_positions())
	_note("Arraste um ícone para mudar de lugar. Toque e segure no fundo do desktop (ou botão direito) para o menu do desktop.")


# ---------------------------------------------------------------- Sistema

func _build_system() -> void:
	_title("PedroOS %s" % PedroUpdate.VERSION)
	var where: String = {"Android": "Android", "Windows": "Windows", "Web": "navegador", "Linux": "Linux"}.get(OS.get_name(), OS.get_name())
	_note("Rodando no %s • Godot %s • %d apps (%d da PedroStore)" % [where, Engine.get_version_info().string,
		AppRegistry.all().size(), AppRegistry.all().size() - AppRegistry.APPS.size()])
	_note("Arquivos do PedroOS: %s" % _human(folder_size("/")))

	_title("Atualização")
	_toggle("Atualizar automaticamente", PedroUpdate.auto(), func(v): PedroUpdate.set_auto(v))
	if desktop and desktop.updater:
		_button("Procurar atualização agora", func(): desktop.updater.check(true))
		if desktop.updater.message != "":
			_note(desktop.updater.message)

	_title("Janelas e energia")
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	_body.add_child(row)
	_button("Fechar todas as janelas", func(): desktop.close_all(), row)
	_button("Desligar", func(): desktop.shutdown(), row)


## Tamanho de uma pasta do PedroFS (com subpastas), em bytes.
static func folder_size(dir: String) -> int:
	var total := 0
	for it in PedroFS.list(dir):
		var p: String = PedroFS.join(dir, it.name)
		if it.is_dir:
			total += folder_size(p)
		else:
			var f := FileAccess.open(PedroFS.real(p), FileAccess.READ)
			if f:
				total += f.get_length()
	return total


static func _human(n: int) -> String:
	if n < 1024:
		return "%d bytes" % n
	if n < 1024 * 1024:
		return ("%.1f KB" % (n / 1024.0)).replace(".", ",")
	return ("%.1f MB" % (n / 1048576.0)).replace(".", ",")


# ---------------------------------------------------------------- miniatura do papel de parede

class WallThumb extends Button:
	const SIZE := Vector2(132, 84)
	var spec := {}
	var selected := false
	var _tex: Texture2D

	func _ready() -> void:
		custom_minimum_size = SIZE + Vector2(0, 20)
		focus_mode = Control.FOCUS_NONE
		flat = true
		if spec.get("tipo") == "imagem":
			var img := PedroWallpaper.load_image(spec.get("valor", ""))
			if img:
				var k := maxf(SIZE.x / img.get_width(), SIZE.y / img.get_height())
				img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_BILINEAR)
				_tex = ImageTexture.create_from_image(img)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, SIZE)
		match spec.get("tipo", "tema"):
			"tema":
				_grad(r, PedroTheme.c("bg_top"), PedroTheme.c("bg_bottom"))
			"animado":
				_draw_anim(r, spec.get("valor", ""))
			"imagem":
				if _tex:
					var ts := _tex.get_size()
					draw_texture_rect_region(_tex, r, Rect2((ts - SIZE) / 2.0, SIZE))
				else:
					draw_rect(r, Color(0.2, 0.2, 0.2))
		draw_rect(r, Color(0.45, 0.8, 1.0) if selected else Color(1, 1, 1, 0.25), false, 3.0 if selected else 1.0)
		var label := PedroWallpaper.label_of(spec)
		draw_string(ThemeDB.fallback_font, Vector2(0, SIZE.y + 15), label, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 12,
			Color(0.6, 0.85, 1.0) if selected else Color(1, 1, 1, 0.85))

	func _grad(r: Rect2, a: Color, b: Color) -> void:
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([a, a, b, b]))

	## Retratinho de cada cenário animado.
	func _draw_anim(r: Rect2, th: String) -> void:
		var s := r.size
		match th:
			"pantano":
				_grad(r, Color(0.02, 0.07, 0.04), Color(0.09, 0.22, 0.08))
				PedroDraw.dot(self, Vector2(s.x * 0.75, s.y * 0.3), 13, Color(0.62, 0.95, 0.35))
				draw_colored_polygon(PackedVector2Array([Vector2(0, s.y), Vector2(0, s.y * 0.6), Vector2(s.x * 0.3, s.y * 0.5), Vector2(s.x * 0.6, s.y * 0.65), Vector2(s.x, s.y * 0.55), s]), Color(0.05, 0.15, 0.06))
				for x in [0.2, 0.45, 0.8]:
					draw_line(Vector2(s.x * x, 0), Vector2(s.x * x, s.y * 0.3), Color(0.2, 0.6, 0.15), 2.0)
			"nebulosa":
				_grad(r, Color(0.05, 0.01, 0.1), Color(0.14, 0.03, 0.2))
				PedroDraw.dot(self, Vector2(s.x * 0.35, s.y * 0.45), 30, Color(0.7, 0.2, 0.9, 0.25))
				PedroDraw.dot(self, Vector2(s.x * 0.7, s.y * 0.6), 26, Color(0.95, 0.3, 0.6, 0.2))
				PedroDraw.dot(self, Vector2(s.x * 0.72, s.y * 0.35), 7, Color(0.75, 0.7, 0.85, 0.5))
				PedroDraw.dot(self, Vector2(s.x * 0.73, s.y * 0.36), 3, Color(0.6, 0.25, 0.55))
			"frota":
				_grad(r, Color(0.0, 0.02, 0.07), Color(0.02, 0.07, 0.16))
				PedroDraw.dot(self, Vector2(s.x * 0.3, s.y * 0.4), 16, Color(0.15, 0.42, 0.62))
				draw_arc(Vector2(s.x * 0.3, s.y * 0.4), 28, 0.3, 2.8, 16, Color(0.6, 0.95, 1.0, 0.6), 2.0)
				for i in 6:
					var y := s.y * (0.15 + i * 0.13)
					draw_line(Vector2(s.x * (0.5 + 0.07 * i), y), Vector2(s.x * (0.62 + 0.07 * i), y), Color(0.75, 0.95, 1.0, 0.6), 1.0)
			"abismo":
				_grad(r, Color(0.08, 0.02, 0.12), Color(0.02, 0.01, 0.05))
				for i in 7:
					var x := s.x * (0.08 + i * 0.14)
					draw_line(Vector2(x, s.y), Vector2(x + 6, s.y * (0.35 + 0.08 * (i % 3))), Color(0.3, 0.06, 0.3), 3.0)
				PedroDraw.dot(self, Vector2(s.x * 0.6, s.y * 0.3), 8, Color(0.95, 0.55, 1.0, 0.4))
			"cristal":
				_grad(r, Color(0.02, 0.03, 0.1), Color(0.1, 0.12, 0.25))
				draw_line(Vector2(0, s.y * 0.25), Vector2(s.x, s.y * 0.2), Color(0.4, 1.0, 0.85, 0.35), 6.0)
				for i in 6:
					var x := s.x * (0.1 + i * 0.16)
					draw_colored_polygon(PackedVector2Array([Vector2(x - 9, s.y), Vector2(x, s.y * (0.4 + 0.1 * (i % 2))), Vector2(x + 9, s.y)]), Color(0.4, 0.5, 0.85))
