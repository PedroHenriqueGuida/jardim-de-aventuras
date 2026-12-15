class_name ServerPanel
extends CanvasLayer
## Painel do celular "Só servidor": este aparelho não joga, só cuida da
## partida e manda tudo para os outros. Mostra o código da sala, a fase, os
## jogadores (vidas, pontos, ligação), como o servidor está indo e o que
## aconteceu; dá para escrever recados (aparecem grandes na tela de todos).
##
## Enquanto o painel está na tela, a fase NÃO é desenhada (cenário e bichos
## escondidos) e o jogo roda a 30 quadros: o celular só processa a partida.
## "Assistir" mostra a fase seguindo um jogador (toque em "Trocar" para o
## próximo); "Painel" volta.

const LOG_MAX := 7

var world   ## PedroWorld
var watching := false
var _bg: ColorRect
var _box: VBoxContainer
var _code: Label
var _phase: Label
var _who: VBoxContainer
var _perf: Label
var _log: Label
var _edit: LineEdit
var _watch_bar: HBoxContainer
var _watch_btn: Button
var _lines: Array = []
var _t := 0.0
var _last_key := ""
var _last_state := ""
var _frame_ms := 16.0


func _init(p_world) -> void:
	world = p_world
	layer = 60
	visible = false


func _ready() -> void:
	_bg = ColorRect.new()
	_bg.color = Color(0.06, 0.13, 0.08)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bg.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	_box.custom_minimum_size.x = 480
	center.add_child(_box)

	_box.add_child(_label("Servidor da sala", 30, Color(1.0, 0.95, 0.7)))
	_code = _label("", 40, Color(1.0, 0.85, 0.35))
	_box.add_child(_code)
	_box.add_child(_label("Este aparelho não joga: só cuida da partida. Deixe a tela ligada e na tomada.", 15, Color(0.8, 0.9, 0.8)))
	_phase = _label("", 20, Color(0.85, 1.0, 0.75))
	_box.add_child(_phase)
	_who = VBoxContainer.new()
	_who.add_theme_constant_override("separation", 2)
	_box.add_child(_who)
	_perf = _label("", 15, Color(0.7, 0.85, 0.75))
	_box.add_child(_perf)
	_log = _label("", 15, Color(0.95, 0.95, 0.85))
	_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_box.add_child(_log)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	_edit = LineEdit.new()
	_edit.placeholder_text = "Escreva um recado para todos..."
	_edit.max_length = PedroChat.MAX_LEN
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.custom_minimum_size.y = 46
	_edit.add_theme_font_size_override("font_size", 18)
	_edit.text_submitted.connect(func(_t): _send())
	row.add_child(_edit)
	row.add_child(_button("Enviar", Color(0.45, 0.8, 1.0), _send))

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	_box.add_child(row2)
	var w := _button("Assistir", Color(0.55, 0.9, 0.35), func(): set_watching(true))
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(w)
	var bk := _button("Voltar à sala", Color(0.75, 0.6, 1.0), func(): world.coop.back_to_room())
	bk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(bk)
	var e := _button("Encerrar sala", Color(0.85, 0.5, 0.45), _close_room)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(e)

	# assistindo: só uma barrinha no alto (o resto é a fase)
	_watch_bar = HBoxContainer.new()
	_watch_bar.add_theme_constant_override("separation", 8)
	_watch_bar.visible = false
	add_child(_watch_bar)
	_watch_bar.add_child(_button("Painel", Color(1.0, 0.8, 0.3), func(): set_watching(false)))
	_watch_btn = _button("Trocar", Color(0.55, 0.9, 0.35), func(): _watch_btn.text = "Assistindo: %s" % world.watch_next())
	_watch_bar.add_child(_watch_btn)
	if world.coop:
		world.coop.joined.connect(func(_id, nm): add_line("%s entrou." % nm))
		world.coop.left.connect(func(_id, nm): add_line("%s saiu." % nm))
	if world.chat and world.chat.has_signal("said"):
		world.chat.said.connect(func(nm, tx): add_line("%s: %s" % [nm, tx]))


func open() -> void:
	visible = true
	_lines.clear()
	_last_state = ""
	add_line("Partida começou.")
	set_watching(false)


## Painel some (a sala acabou ou a fase foi fechada): volta tudo ao normal.
func close() -> void:
	visible = false
	watching = false
	_show_game(true)


func set_watching(on: bool) -> void:
	watching = on
	_bg.visible = not on
	_watch_bar.visible = on
	if on:
		_watch_btn.text = "Assistindo: %s" % (world.coop.player_name(world.watch_id) if world.coop.players.has(world.watch_id) else world.watch_next())
	_show_game(on)


## Mostra ou esconde a fase (escondida, a placa de vídeo descansa).
func _show_game(on: bool) -> void:
	if world.fx_layer:
		world.fx_layer.visible = on
	if world.desktop and world.desktop.get("mission_bg") != null:
		world.desktop.mission_bg.visible = on
	Engine.max_fps = (PedroWorld.ECO_FPS if world.eco else 0) if on or not visible else 30


func add_line(t: String) -> void:
	_lines.append(t)
	while _lines.size() > LOG_MAX:
		_lines.pop_front()
	if _log:
		_log.text = "\n".join(_lines)


func _send() -> void:
	var tx := _edit.text
	if world.coop and world.coop.send_notice(tx):
		add_line("Você (servidor): %s" % PedroChat.clean(tx))
		_edit.text = ""


func _close_room() -> void:
	if world.coop:
		world.coop.end("Você encerrou a sala.")
	close()
	world.exit_mission()


func _process(delta: float) -> void:
	_frame_ms = lerpf(_frame_ms, delta * 1000.0, 0.05)
	if not visible:
		return
	if watching:   # barrinha embaixo, no meio (o alto é do placar da fase)
		var vs: Vector2 = get_viewport().get_visible_rect().size
		_watch_bar.reset_size()
		_watch_bar.position = Vector2((vs.x - _watch_bar.size.x) / 2.0, vs.y - _watch_bar.size.y - 12.0)
	_t += delta
	var m = world.mission
	if m != null and m.state != _last_state:   # o que aconteceu na fase
		match m.state:
			"boss": add_line("Chefão chegou!")
			"won": add_line("Fase vencida!")
			"over": add_line("Todos perderam. Esperando alguém tocar para tentar de novo.")
		if m.state == "intro" and _last_state != "":
			add_line("Começou: %s" % str(m.cur.get("titulo", m.cur.get("name", ""))))
		_last_state = m.state
	if _t < 0.5 or watching:
		return
	_t = 0.0
	var co: PedroCoop = world.coop
	if co == null:
		return
	_code.text = "Sala " + PedroCoop.pretty_code(co.code)
	if m != null:
		var nw: int = m.cur.get("waves", []).size()
		var st := {"intro": "começando", "wave": "onda %d de %d" % [m.wave + 1, nw], "pause": "entre ondas", "boss": "chefão",
			"boss_dying": "chefão caindo", "won": "fase vencida", "over": "fim de jogo", "loading": "carregando", "bonus": "fase bônus"}
		_phase.text = "%s  •  %s  •  %d bichos  •  %d pontos" % [str(m.cur.get("titulo", m.cur.get("name", ""))), str(st.get(m.state, m.state)), m.enemies.size(), m.score]
	var key := ""
	var rows: Array = []
	for id in co.players:
		var kit: Dictionary = m.kits.get(id, {}) if m != null else {}
		var lk := co.link_of(id)
		var fast := lk in ["wifi", "direto"]
		var li := int(kit.get("lives", 0))
		rows.append(["%s  •  %s  •  %d pts  •  ligação %s" % [co.players[id].piloto, ("♥".repeat(li) if li > 0 else "fantasma"), int(kit.get("my_score", 0)),
			"rápida" if fast else ("lenta" if lk == "ponte" else "ligando...")], co.player_color(id)])
	key = str(rows)
	if key != _last_key:
		_last_key = key
		for ch in _who.get_children():
			ch.queue_free()
		_who.add_child(_label("Jogadores (%d):" % rows.size() if not rows.is_empty() else "Ninguém jogando agora.", 18, Color(1.0, 0.95, 0.7)))
		for r in rows:
			_who.add_child(_label(r[0], 17, r[1]))
	_perf.text = "Servidor: %d quadros/s  •  %.0f ms" % [roundi(1000.0 / maxf(1.0, _frame_ms)), _frame_ms]


func _label(t: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", ShipTitle.bold_font())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.03))
	return l


func _button(t: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	ShipTitle.style_button(b, col, false)
	b.pressed.connect(cb)
	return b
