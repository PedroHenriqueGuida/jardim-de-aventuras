class_name AlbumScreen
extends Control
## Álbum dos Insetos: grade com todos os bichos do jogo. Os já derrotados
## aparecem com a imagem e o nome; os outros ficam escuros, com "???".
## Tocando num bicho abre o cartão com a curiosidade.
## Tudo aqui são controles prontos e imagens prontas (nada desenhado por quadro).

signal closed
signal ending_pressed

var _detail: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size.x < 2.0:   # em cima de um CanvasLayer: ocupa a tela toda
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.16, 0.08, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 16
	col.offset_right = -16
	col.offset_top = 12
	col.offset_bottom = -12
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	# cabeçalho
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	var title := Label.new()
	title.text = "Álbum dos Insetos"
	_style_label(title, 34, Color(1.0, 0.92, 0.45))
	top.add_child(title)
	var cnt := Label.new()
	cnt.text = "%d de %d" % [InsectAlbum.count(), InsectAlbum.DATA.size()]
	_style_label(cnt, 22, Color(0.85, 1.0, 0.8))
	cnt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(cnt)
	if InsectAlbum.finished() and not has_meta("sem_final"):
		var fin := Button.new()
		fin.text = "Ver o final"
		ShipTitle.style_button(fin, Color(1.0, 0.75, 0.4))
		fin.custom_minimum_size = Vector2(150, 52)
		fin.add_theme_font_size_override("font_size", 22)
		fin.pressed.connect(func(): ending_pressed.emit())
		top.add_child(fin)
	var close := Button.new()
	close.text = "Fechar"
	ShipTitle.style_button(close, Color(1.0, 0.55, 0.5))
	close.custom_minimum_size = Vector2(130, 52)
	close.add_theme_font_size_override("font_size", 22)
	close.pressed.connect(_close)
	top.add_child(close)
	# grade
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	var fit := func():
		grid.columns = maxi(3, int((scroll.size.x - 10.0) / 150.0))
	scroll.resized.connect(fit)
	fit.call_deferred()
	for type in InsectAlbum.DATA:
		grid.add_child(_card(type))


func _style_label(l: Label, fs: int, c: Color) -> void:
	l.add_theme_font_override("font", ShipTitle.bold_font())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.03, 0.95))


func _card(type: String) -> Control:
	var known := InsectAlbum.seen(type)
	var boss := _is_boss(type)
	var b := Button.new()
	b.custom_minimum_size = Vector2(140, 150)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.28, 0.14, 0.9) if known else Color(0.08, 0.14, 0.09, 0.9)
	sb.border_color = Color(1.0, 0.82, 0.3) if boss and known else Color(0.4, 0.65, 0.4, 0.8)
	sb.set_border_width_all(4 if boss and known else 2)
	sb.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = sb.bg_color.lightened(0.12)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var img := TextureRect.new()
	img.texture = InsectAlbum.icon(type)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not known:
		img.modulate = Color(0, 0, 0, 0.6)   # silhueta
	v.add_child(img)
	var nm := Label.new()
	nm.text = InsectAlbum.DATA[type][0] if known else "???"
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(nm, 15, Color(1, 1, 1) if known else Color(0.6, 0.7, 0.6))
	v.add_child(nm)
	b.pressed.connect(_open.bind(type))
	return b


static func _is_boss(type: String) -> bool:
	for lv in PedroMission.LEVELS:
		if lv.get("boss", "") == type:
			return true
	return false


## Fase onde o bicho aparece primeiro.
static func _where(type: String) -> String:
	for lv in PedroMission.LEVELS:
		if lv.get("boss", "") == type:
			return "%s (chefão)" % lv.name
		for wv in lv.get("waves", []):
			for k in range(0, wv.size(), 2):
				if wv[k] == type:
					return lv.name
	return ""


func _open(type: String) -> void:
	if _detail:
		_detail.queue_free()
	var known := InsectAlbum.seen(type)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_detail = shade
	var pan := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.24, 0.12, 0.98)
	sb.border_color = Color(1.0, 0.82, 0.3)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	pan.add_theme_stylebox_override("panel", sb)
	pan.set_anchors_preset(Control.PRESET_CENTER)
	pan.custom_minimum_size = Vector2(minf(560.0, size.x - 40.0), 0)
	pan.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pan.grow_vertical = Control.GROW_DIRECTION_BOTH
	shade.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pan.add_child(v)
	var img := TextureRect.new()
	img.texture = InsectAlbum.icon(type)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size = Vector2(0, minf(200.0, size.y * 0.32))
	if not known:
		img.modulate = Color(0, 0, 0, 0.6)
	v.add_child(img)
	var nm := Label.new()
	nm.text = InsectAlbum.DATA[type][0] if known else "???"
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(nm, 30, Color(1.0, 0.92, 0.45))
	v.add_child(nm)
	var txt := Label.new()
	txt.text = InsectAlbum.DATA[type][1] if known else "Você ainda não derrotou este bicho. Ele aparece em: %s." % _where(type)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(txt, 22, Color(1, 1, 1))
	v.add_child(txt)
	if known:
		var wh := Label.new()
		wh.text = "Fase: " + _where(type)
		wh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(wh, 16, Color(0.75, 0.95, 0.75))
		v.add_child(wh)
	var ok := Button.new()
	ok.text = "Voltar"
	ShipTitle.style_button(ok, Color(0.45, 0.95, 0.45))
	ok.custom_minimum_size = Vector2(0, 52)
	ok.add_theme_font_size_override("font_size", 22)
	ok.pressed.connect(func():
		shade.queue_free()
		_detail = null)
	v.add_child(ok)
	shade.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			shade.queue_free()
			_detail = null)


func _close() -> void:
	closed.emit()
	queue_free()
