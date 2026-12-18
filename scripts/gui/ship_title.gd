class_name ShipTitle
extends Control
## Tela inicial do Jardim de Aventuras: um jardim de dia (imagem pronta) com
## insetos voando, título, placar dos melhores exploradores num painel de folha,
## botão grande "Começar aventura", nome, inseto, Fases e Voo livre.
## Tudo leve: imagem pronta + StyleBoxFlat (nada de shader nem blur).

signal start_pressed
signal phases_pressed(from: Control)
signal free_pressed
signal coop_pressed(from: Control)
signal insect_pressed
signal album_pressed
signal ending_code

const CYAN := Color(0.75, 1.0, 0.6)    ## verde-claro (folha nova)
const GOLD := Color(1.0, 0.85, 0.3)

var placar: PedroPlacar
var start_button: Button
var name_edit: LineEdit
var phases_button: Button
var free_button: Button
var album_button: Button
var coop_button: Button
var quit_button: Button   ## só na Nave da Play
var insect_button: Button   ## Jardim: mostra o inseto escolhido e abre a escolha
var coop_status: Label
var _table: GridContainer
var _status: Label
var _t := 0.0
var _margin: MarginContainer
var _title: Label
var _sub: Label
var _panel: PanelContainer
var _mode := ""   ## "" | "normal" | "baixa" | "mini": quanto a tela inicial encolhe


static func glass(alpha := 0.12, radius := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.2, 0.08, 0.45 + alpha * 1.5)   # folha escura: o texto aparece sobre o céu claro
	sb.border_color = Color(0.8, 1.0, 0.7, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Letra "gorda" para os botões (a fonte padrão engrossada): no celular a
## letra fina sumia. Uma só para todos.
static var _bold: FontVariation


static func bold_font() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.7
	return _bold


## Tamanho da letra dos botões pequenos (no toque, maior: dá para ler no celular).
static func small_font_size() -> int:
	return 21 if DisplayServer.is_touchscreen_available() else 18


## Botão: fundo bem escuro da cor do botão (o texto branco aparece sobre
## qualquer fundo); a cor fica mais forte no hover e no toque.
static func style_button(b: Button, col: Color, big := false) -> void:
	var radius := 16 if big else 10
	for st in [["normal", 0.16, 0.8], ["hover", 0.28, 1.0], ["pressed", 0.42, 1.0], ["focus", 0.16, 0.8], ["disabled", 0.06, 0.3]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col.darkened(0.15 if big else 0.62 - st[1] * 0.4), 1.0 if big else 0.9)
		sb.border_color = Color(col, st[2])
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(radius)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 7
		sb.content_margin_bottom = 7
		if big:   # um brilho por baixo que não custa nada (sombra da própria StyleBox)
			sb.shadow_color = Color(col, 0.22 if st[0] == "normal" else 0.35)
			sb.shadow_size = 8
		b.add_theme_stylebox_override(st[0], sb)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_font_override("font", bold_font())
	b.add_theme_font_size_override("font_size", 24 if big else small_font_size())
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.03, 0.9))
	if not big:
		b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 44.0)
	b.focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var garden := GardenScene.new()   # o jardim com insetos voando, atrás de tudo
	add_child(garden)
	garden.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_margin = margin
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_on_resized)
	# se nem encolhida couber (janela muito baixa), a tela rola
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(sc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(col)

	var title := Label.new()
	_title = title
	title.text = "JARDIM DE AVENTURAS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.25))
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.32, 0.08))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.3))
	title.add_theme_constant_override("shadow_offset_y", 4)
	col.add_child(title)
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	title.gui_input.connect(_on_title_input)
	var sub := Label.new()
	_sub = sub
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	sub.add_theme_constant_override("outline_size", 5)
	sub.add_theme_color_override("font_outline_color", Color(0.1, 0.3, 0.12, 0.85))
	col.add_child(sub)
	_refresh_sub()

	# placar num painel de vidro
	var panel := PanelContainer.new()
	_panel = panel
	panel.add_theme_stylebox_override("panel", glass())
	# espaço livre no meio: é por onde os insetos passeiam
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.custom_minimum_size = Vector2(560, 132)
	col.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	panel.add_child(pv)
	var head := HBoxContainer.new()
	pv.add_child(head)
	var ht := Label.new()
	ht.text = "MELHORES EXPLORADORES"
	ht.add_theme_font_size_override("font_size", 14)
	ht.add_theme_color_override("font_color", GOLD)
	ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ht)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 11)
	_status.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	head.add_child(_status)
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.15)
	line.custom_minimum_size = Vector2(0, 1)
	pv.add_child(line)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(scroll)
	_table = GridContainer.new()
	_table.columns = 4
	_table.add_theme_constant_override("h_separation", 12)
	_table.add_theme_constant_override("v_separation", 2)
	_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_table)

	start_button = Button.new()
	start_button.text = "COMEÇAR AVENTURA"
	start_button.custom_minimum_size = Vector2(0, 68)
	style_button(start_button, Color(1.0, 0.8, 0.2), true)
	# letra escura e "gorda" (contorno da mesma cor) sobre o amarelo: lê de longe
	var ink := Color(0.12, 0.26, 0.05)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		start_button.add_theme_color_override(k, ink)
	start_button.add_theme_color_override("font_outline_color", ink)
	start_button.add_theme_constant_override("outline_size", 3)
	start_button.add_theme_font_size_override("font_size", 28)
	start_button.pressed.connect(func(): start_pressed.emit())
	col.add_child(start_button)

	# jogar em dupla (Wi-Fi ou internet)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	col.add_child(crow)
	coop_button = Button.new()
	coop_button.text = "Jogar junto"
	style_button(coop_button, Color(1.0, 0.65, 0.3))
	coop_button.pressed.connect(func(): coop_pressed.emit(coop_button))
	crow.add_child(coop_button)
	coop_status = Label.new()
	coop_status.add_theme_font_size_override("font_size", 17)
	coop_status.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	coop_status.add_theme_constant_override("outline_size", 4)
	coop_status.add_theme_color_override("font_outline_color", Color(0.1, 0.3, 0.12, 0.85))
	coop_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# uma linha só, cortada com "…": texto quebrado em linhas numa caixa ainda
	# sem largura (logo ao abrir) ficava altíssimo e empurrava os botões de
	# baixo para fora da janela até redimensionar
	coop_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	coop_status.clip_text = true
	coop_status.text = "Com alguém no mesmo Wi-Fi ou pela internet."
	crow.add_child(coop_status)
	if PedroEdition.play() and not OS.has_feature("web"):   # app próprio, sem barra de título: sair fica aqui (no navegador, fecha-se a aba)
		quit_button = Button.new()
		quit_button.text = "Sair"
		quit_button.custom_minimum_size.x = 80.0
		style_button(quit_button, Color(1.0, 0.5, 0.5))
		quit_button.pressed.connect(func(): PedroEdition.ask_quit(get_tree().root))
		crow.add_child(quit_button)

	# nome: campo grande e claro (no fundo escuro ninguém via que era para escrever)
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 10)
	col.add_child(nrow)
	var pl := Label.new()
	pl.text = "Seu nome:"
	pl.add_theme_font_override("font", bold_font())
	pl.add_theme_font_size_override("font_size", 22)
	pl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	pl.add_theme_constant_override("outline_size", 6)
	pl.add_theme_color_override("font_outline_color", Color(0.08, 0.25, 0.08, 0.95))
	nrow.add_child(pl)
	name_edit = LineEdit.new()
	var nm := PedroPlacar.pilot_name()
	name_edit.text = "" if nm == "Piloto" else nm   # sem nome: aparece o convite
	name_edit.placeholder_text = "Toque aqui e digite seu nome"
	name_edit.max_length = PedroPlacar.MAX_NAME
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in [["normal", Color(1.0, 0.78, 0.25)], ["focus", Color(1.0, 0.95, 0.4)]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.98, 0.9, 0.96)
		sb.border_color = st[1]
		sb.set_border_width_all(4 if st[0] == "focus" else 3)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.shadow_color = Color(1.0, 0.85, 0.3, 0.35)
		sb.shadow_size = 6
		name_edit.add_theme_stylebox_override(st[0], sb)
	name_edit.add_theme_font_override("font", bold_font())
	name_edit.add_theme_font_size_override("font_size", 24)
	name_edit.add_theme_color_override("font_color", Color(0.1, 0.25, 0.06))
	name_edit.add_theme_color_override("font_placeholder_color", Color(0.35, 0.45, 0.3, 0.85))
	name_edit.add_theme_color_override("caret_color", Color(0.1, 0.25, 0.06))
	name_edit.text_changed.connect(func(t): PedroPlacar.set_pilot_name(t))
	name_edit.text_submitted.connect(func(_t): name_edit.release_focus())
	nrow.add_child(name_edit)

	# inseto, fases e voo livre: botões largos (fáceis de acertar com o dedo)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	insect_button = Button.new()
	style_button(insect_button, Color(0.45, 0.95, 0.45))
	insect_button.pressed.connect(func(): insect_pressed.emit())
	row.add_child(insect_button)
	refresh_insect()
	phases_button = Button.new()
	phases_button.text = "Fases"
	style_button(phases_button, CYAN)
	phases_button.pressed.connect(func(): phases_pressed.emit(phases_button))
	row.add_child(phases_button)
	free_button = Button.new()
	free_button.text = "Voo livre"
	style_button(free_button, Color(0.8, 0.7, 1.0))
	free_button.pressed.connect(func(): free_pressed.emit())
	row.add_child(free_button)
	album_button = Button.new()
	album_button.text = "Álbum"
	style_button(album_button, Color(1.0, 0.85, 0.4))
	album_button.pressed.connect(func(): album_pressed.emit())
	row.add_child(album_button)
	for b in [insect_button, phases_button, free_button, album_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_on_resized.call_deferred()
	if placar:
		placar.updated.connect(_fill)
		_fill(placar.rows, placar.online)


## Telas pequenas (celular no navegador): a janela da Nave fica baixa e a tela
## inicial não cabia — os botões de baixo ficavam cortados. Agora ela encolhe:
## "baixa" = título menor, sem subtítulo, botão grande mais baixo; "mini" = sem
## o placar. Ainda assim não coube: rola.
var _taps: Array = []

## Segredo: 7 toques no título em 3 s pedem o código do modo de teste.
func _on_title_input(ev: InputEvent) -> void:
	var tap: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if not tap:
		return
	var now := Time.get_ticks_msec() / 1000.0
	_taps.append(now)
	_taps = _taps.filter(func(t): return now - t < 3.0)
	if _taps.size() >= 7:
		_taps.clear()
		_ask_test_code()


func _ask_test_code() -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Código"
	dlg.ok_button_text = "OK"
	dlg.cancel_button_text = "Cancelar"
	var le := LineEdit.new()
	le.secret = true
	le.custom_minimum_size = Vector2(220, 0)
	dlg.add_child(le)
	add_child(dlg)
	var used := [false]
	var done := func():
		if used[0]:
			return
		used[0] = true
		var code := le.text
		var ok := PedroMission.toggle_test_mode(code)
		dlg.queue_free()
		if ok:
			_refresh_sub()
		elif PedroMission.is_ending_code(code):
			ending_code.emit()   # código do final: mostra o final do jogo
	dlg.confirmed.connect(done)
	le.text_submitted.connect(func(_t): dlg.hide(); done.call())
	dlg.canceled.connect(dlg.queue_free)
	dlg.popup_centered()
	le.grab_focus()


func refresh_insect() -> void:
	if insect_button:
		insect_button.text = "Inseto: " + str(InsectArt.info(InsectArt.current()).name)


func _refresh_sub() -> void:
	var base := "Sobreviva no jardim: formigas, vespas, besouros e pássaros"
	_sub.text = base + ("  •  modo teste: todas as fases abertas" if PedroMission.test_mode() else "")


func _on_resized() -> void:
	if _margin == null:
		return
	_margin.size = size
	var h := size.y
	var mode := "normal" if h >= 380.0 else ("baixa" if h >= 210.0 else "mini")
	if mode == _mode or h <= 1.0:
		return
	_mode = mode
	var small := mode != "normal"
	_title.add_theme_font_size_override("font_size", 30 if small else 44)
	_sub.visible = not small
	_panel.visible = mode != "mini"
	start_button.custom_minimum_size.y = 56.0 if small else 68.0
	start_button.add_theme_font_size_override("font_size", 24 if small else 28)
	# botões e o campo do nome altos e com letra grande (dedo no celular)
	var bh := 52.0 if small else 58.0
	for b in [coop_button, insect_button, phases_button, free_button, album_button, quit_button, name_edit]:
		if b:
			b.custom_minimum_size.y = bh
	for b in [coop_button, insect_button, phases_button, free_button, album_button, quit_button]:
		if b:
			b.add_theme_font_size_override("font_size", 23 if small else 25)
	coop_button.custom_minimum_size.x = 190.0
	for side in ["top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, 6 if small else 14)


func _fill(rows: Array, online: bool) -> void:
	if not is_instance_valid(_table):
		return
	for c in _table.get_children():
		_table.remove_child(c)
		c.queue_free()
	_status.text = "online" if online else ("neste aparelho" if not PedroPlacar.is_configured() else "neste aparelho (sem conexão)")
	if rows.is_empty():
		_cell("", Color.WHITE)
		_cell("Ninguém ainda. Seja o primeiro!", Color(1, 1, 1, 0.55))
		_cell("", Color.WHITE)
		_cell("", Color.WHITE)
		return
	var me := PedroPlacar.pilot_name()
	for i in rows.size():
		var r: Dictionary = rows[i]
		var medal: Color = [GOLD, Color(0.85, 0.9, 1.0), Color(1.0, 0.65, 0.4)][i] if i < 3 else Color(1, 1, 1, 0.75)
		var mine := str(r.get("nome", "")) == me
		_cell("%dº" % (i + 1), medal)
		_cell(str(r.get("nome", "?")), CYAN if mine else Color(1, 1, 1, 0.9), true)
		_cell(str(r.get("fase", "")), Color(1, 1, 1, 0.45), true)
		_cell(str(int(r.get("pontos", 0))), medal, false, true)


func _cell(text: String, col: Color, expand := false, right := false) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", col)
	if expand:   # nome e fase podem ser longos: cortam, mas com uma largura mínima
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.custom_minimum_size.x = 60.0
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if right:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_table.add_child(l)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	# o botão grande "respira" devagar (só modulate, nada de redesenho caro)
	var k := 0.5 + 0.5 * sin(_t * 2.6)
	start_button.self_modulate = Color(1, 1, 1).lerp(Color(1.1, 1.1, 1.0), k)
