class_name CoopLobby
extends Control
## "Jogar junto": salas com código.
##  - Início: Criar sala / Entrar com o código (e as salas perto, no mesmo Wi-Fi).
##  - Sala: o código grande, convite por link, quem está (com o inseto de cada
##    um), trocar de inseto; o anfitrião escolhe o grupo de fases e aperta VOAR!
## Desenho: fundo fosco (um degradê só) e controles comuns do Godot.

signal closed
signal fly_pressed           ## anfitrião: começar
signal insect_pressed        ## trocar de inseto

var coop: PedroCoop
var _home: VBoxContainer
var _room: VBoxContainer
var _code_edit: LineEdit
var _near: VBoxContainer
var _status: Label
var _code_label: Label
var _who: VBoxContainer
var _group_btn: Button
var _fly_btn: Button
var _wait_label: Label
var _invite_btn: Button
var _back_btn: Button
var _wifi_btn: Button
var _net_btn: Button
var _via_hint: Label
var _via_label: Label
var _slow_label: Label
var _via := "wifi"
var _srv_btn: Button
var _srv := false
var _srv_note: Label
var _insect_btn: Button
var _refresh_t := 0.0
var _last_wait := ""
var _level_btn: Button
var _spin: TextureRect   ## rodinha girando: está procurando / entrando / esperando
var _last_key := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# tela deitada no celular: a sala pode ser mais alta que a tela; rola em
	# vez de cortar as pontas (o "Sair da sala" sumia embaixo)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.custom_minimum_size.x = 460
	center.add_child(col)

	# ---------- início
	_home = VBoxContainer.new()
	_home.add_theme_constant_override("separation", 12)
	col.add_child(_home)
	_home.add_child(_title("Jogar junto"))
	_home.add_child(_small("Onde vocês estão?"))
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 8)
	_home.add_child(modes)
	_wifi_btn = _button("Mesmo Wi-Fi", Color(0.55, 0.9, 0.35), func(): _set_via("wifi"))
	_net_btn = _button("Longe (internet)", Color(0.45, 0.8, 1.0), func(): _set_via("internet"))
	for b in [_wifi_btn, _net_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		modes.add_child(b)
	_via_hint = _small("")
	_home.add_child(_via_hint)
	_srv_btn = _button("", Color(0.75, 0.6, 1.0), func(): _set_srv(not _srv))
	_srv_btn.toggle_mode = true
	_home.add_child(_srv_btn)
	_home.add_child(_button("Criar sala", Color(0.55, 0.9, 0.35), func(): coop.open_room(_via, _srv), true))
	_home.add_child(_small("Ou entre na sala de alguém:"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_home.add_child(row)
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Código (ex.: FLOR 27)"
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_edit.custom_minimum_size.y = 50
	_code_edit.add_theme_font_override("font", ShipTitle.bold_font())
	_code_edit.add_theme_font_size_override("font_size", 22)
	_code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_edit.max_length = 14
	_code_edit.text_submitted.connect(func(_t): _enter())
	_code_edit.text_changed.connect(func(t):   # escreve sempre em maiúsculas (tanto faz, mas fica igual ao da tela)
		var up: String = t.to_upper()
		if up != t:
			var c := _code_edit.caret_column
			_code_edit.text = up
			_code_edit.caret_column = c)
	row.add_child(_code_edit)
	row.add_child(_button("Entrar", Color(0.45, 0.8, 1.0), _enter))
	_near = VBoxContainer.new()
	_near.add_theme_constant_override("separation", 6)
	_home.add_child(_near)

	# ---------- sala
	_room = VBoxContainer.new()
	_room.add_theme_constant_override("separation", 10)
	_room.visible = false
	col.add_child(_room)
	_room.add_child(_small("Código da sala"))
	_code_label = _title("")
	_code_label.add_theme_font_size_override("font_size", 46)
	_room.add_child(_code_label)
	_room.add_child(_small("Quem for entrar digita esse código (maiúsculas ou minúsculas, com ou sem espaço)."))
	_via_label = _small("")
	_room.add_child(_via_label)
	_slow_label = _small("")
	_slow_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.45))
	_room.add_child(_slow_label)
	_invite_btn = _button("Enviar convite", Color(0.45, 0.8, 1.0), _share)
	_room.add_child(_invite_btn)
	_who = VBoxContainer.new()
	_who.add_theme_constant_override("separation", 4)
	_room.add_child(_who)
	_group_btn = _button("", Color(0.75, 0.6, 1.0), _next_group)
	_room.add_child(_group_btn)
	_level_btn = _button("", Color(0.55, 0.9, 0.35), _next_level)   # em qual fase começar
	_room.add_child(_level_btn)
	_srv_note = _small("")
	_srv_note.add_theme_color_override("font_color", Color(0.85, 0.75, 1.0))
	_room.add_child(_srv_note)
	_insect_btn = _button("Trocar inseto", Color(1.0, 0.8, 0.3), func(): insect_pressed.emit())
	_room.add_child(_insect_btn)
	_fly_btn = _button("VOAR!", Color(1.0, 0.78, 0.2), func(): fly_pressed.emit(), true)
	_room.add_child(_fly_btn)
	_wait_label = _small("")
	_room.add_child(_wait_label)

	# aviso de baixo + rodinha girando enquanto procura, entra ou espera
	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	srow.add_theme_constant_override("separation", 10)
	col.add_child(srow)
	_spin = TextureRect.new()
	_spin.texture = GardenFX.tex("spinner")
	_spin.custom_minimum_size = Vector2(30, 30)
	_spin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_spin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_spin.pivot_offset = Vector2(15, 15)
	_spin.modulate = Color(1.0, 0.92, 0.6)
	_spin.visible = false
	srow.add_child(_spin)
	_status = _small("")
	_status.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.custom_minimum_size.x = 380   # com quebra de linha precisa de largura (senão fica uma letra por linha)
	srow.add_child(_status)
	# Voltar / Sair da sala: fixo no canto de cima (sempre à vista)
	_back_btn = _button("Voltar", Color(0.85, 0.5, 0.45), _back)
	_back_btn.custom_minimum_size.x = 0
	_back_btn.position = Vector2(14, 12)
	add_child(_back_btn)


func _set_via(v: String) -> void:
	_via = v
	PedroSettings.set_value("nave", "sala_via", v)
	_wifi_btn.set_pressed_no_signal(v == "wifi")
	_net_btn.set_pressed_no_signal(v == "internet")
	# o escolhido fica forte e marcado; o outro, apagadinho
	_wifi_btn.text = ("✔ " if v == "wifi" else "") + "Mesmo Wi-Fi"
	_net_btn.text = ("✔ " if v == "internet" else "") + "Longe (internet)"
	_wifi_btn.modulate.a = 1.0 if v == "wifi" else 0.5
	_net_btn.modulate.a = 1.0 if v == "internet" else 0.5
	_via_hint.text = "Rápido: os dois no mesmo Wi-Fi (em casa, na escola). Dados móveis não servem." if v == "wifi" \
		else "De qualquer lugar. Se não der para ligar direto, vai mais devagar."


## "Só servidor": este aparelho cria a sala mas não joga (só cuida da partida).
func _set_srv(on: bool) -> void:
	_srv = on
	PedroSettings.set_value("nave", "sala_servidor", on)
	_srv_btn.set_pressed_no_signal(on)
	_srv_btn.text = ("✔ " if on else "") + "Este aparelho é só o servidor (não joga)"
	_srv_btn.modulate.a = 1.0 if on else 0.6


func open() -> void:
	visible = true
	_set_via(str(PedroSettings.get_value("nave", "sala_via", "wifi")))
	_set_srv(PedroSettings.get_value("nave", "sala_servidor", false) == true)
	_status.text = ""
	_last_key = ""
	_refresh()


func set_code(c: String) -> void:
	_code_edit.text = PedroCoop.pretty_code(c)


func set_status(t: String) -> void:
	_status.text = t


func _enter() -> void:
	coop.join_code(_code_edit.text)


func _back() -> void:
	# na sala: sair dela; no início: fechar
	if coop.active() or coop.role == "joining" or coop.seeking():
		coop.cancel_seek()
		coop.end("Você saiu da sala.")
		_refresh()
		return
	visible = false
	closed.emit()


func _next_group() -> void:
	if not coop.is_host():
		return
	var gs: Array = PedroGroups.all().filter(func(g): return g.instalado)
	if gs.size() < 2:
		return
	var i := 0
	for k in gs.size():
		if gs[k].key == coop.group_key:
			i = k
	coop.group_key = gs[(i + 1) % gs.size()].key
	PedroCoop.set_chosen_group(coop.group_key)
	coop.start_level = -1
	_last_key = ""


## Quem criou a sala: em qual fase começar (as liberadas, uma depois da outra).
func _next_level() -> void:
	if not coop.is_host():
		return
	var n := PedroMission.unlocked()
	var cur := coop.start_level if coop.start_level >= 0 else PedroGroups.first_level(coop.group_key)
	coop.start_level = (cur + 1) % maxi(1, n)
	_last_key = ""


func _level_name(lv: int) -> String:
	var ls: Array = PedroMission.levels()
	if lv < 0 or lv >= ls.size():
		return ""
	return "Fase %d: %s" % [lv + 1, str(ls[lv].get("titulo", ls[lv].get("name", "")))]


## Convite: link que abre o jogo direto na sala (no celular, o "compartilhar").
func _share() -> void:
	var c := coop.code
	var text := "Vem jogar Jardim de Aventuras comigo! Código da sala: %s" % PedroCoop.pretty_code(c)
	if OS.has_feature("web"):
		var js := """
			(function(){
				var url = location.origin + location.pathname + '#sala=%s';
				var txt = '%s';
				if (navigator.share) { navigator.share({title: 'Jardim de Aventuras', text: txt, url: url}).catch(function(){}); return 'share'; }
				if (navigator.clipboard) { navigator.clipboard.writeText(txt + ' ' + url); return 'copy'; }
				return 'none';
			})()""" % [c, text.replace("'", "")]
		var how = JavaScriptBridge.eval(js, true)
		_status.text = "Link copiado! Cole na conversa." if str(how) == "copy" else ("Escolha para quem mandar." if str(how) == "share" else "Passe o código: %s" % PedroCoop.pretty_code(c))
	else:
		DisplayServer.clipboard_set(text)
		_status.text = "Convite copiado! Cole na conversa."


func _process(delta: float) -> void:
	if not visible:
		return
	if _spin.visible:
		_spin.rotation += delta * 6.0
	_refresh_t += delta
	if _refresh_t >= 0.4:
		_refresh_t = 0.0
		_refresh()


## O que está esperando agora (com a rodinha girando); "" = nada.
func _waiting_text() -> String:
	if coop.seeking():
		return ""   # o próprio aviso já diz "Procurando a sala..."
	if coop.role == "joining":
		return "Entrando na sala de %s..." % coop.partner_name
	if coop.is_guest():
		return "Conectado! " + ("Esperando o servidor começar..." if coop.lobby.get("srv", false) == true else "Esperando %s começar..." % coop.partner_name)
	if coop.is_host() and coop.players.is_empty():
		return "Sala aberta. Esperando alguém entrar..."
	return ""


func _refresh() -> void:
	var wt := _waiting_text()
	_spin.visible = coop.seeking() or wt != ""
	if wt != "":
		_status.text = wt
	elif _status.text == _last_wait:
		_status.text = ""   # já não está esperando: tira o aviso antigo
	_last_wait = wt
	var in_room := coop.active()
	_home.visible = not in_room
	_room.visible = in_room
	_back_btn.text = "Sair da sala" if in_room else "Voltar"
	if not in_room:
		var rooms: Array = coop.available().filter(func(p): return int(p.sala) > 0 and str(p.get("code", "")) != "" and p.via == "wifi")
		var key := str(rooms.map(func(p): return [p.id, p.sala]))
		if key != _last_key:
			_last_key = key
			for ch in _near.get_children():
				ch.queue_free()
			if not rooms.is_empty():
				_near.add_child(_small("Perto de você (mesmo Wi-Fi):"))
			for p in rooms:
				var c := str(p.code)
				_near.add_child(_button("Sala de %s  (%d/%d)" % [str(p.name).left(14), int(p.sala), PedroCoop.MAX_PLAYERS], Color(0.55, 0.9, 0.35),
					func(): coop.join_code(c)))
		return
	var host := coop.is_host()
	var lp: Array = coop.lobby_players()
	var code := coop.code if host else str(coop.lobby.get("code", ""))
	var gname := coop.group_name() if host else str(coop.lobby.get("gnome", ""))
	var v := coop.via if host else str(coop.lobby.get("via", "wifi"))
	var slow := coop.slow_link()
	var srv: bool = coop.server_only if host else coop.lobby.get("srv", false) == true
	var key2 := str([host, lp, code, gname, v, slow, srv])
	if key2 == _last_key:
		return
	_via_label.text = "Sala no mesmo Wi-Fi" if v == "wifi" else "Sala pela internet"
	_slow_label.text = "" if not slow else ("Ligação lenta: não deu para ligar direto. Confiram se estão no mesmo Wi-Fi (dados móveis não servem)." if v == "wifi" \
		else "Ligação lenta: não deu para ligar direto (a rede de um de vocês bloqueia). Dá para jogar, mas mais devagar.")
	_last_key = key2
	_code_label.text = PedroCoop.pretty_code(code) if code != "" else "..."
	_invite_btn.visible = host
	_group_btn.visible = host
	_group_btn.text = "Fases: %s" % gname
	var slv := coop.start_level if coop.start_level >= 0 else PedroGroups.first_level(coop.group_key)
	_level_btn.text = "Começar na %s" % _level_name(slv)
	_level_btn.visible = host
	_fly_btn.visible = host
	var need := 1 if srv else 2   # servidor: basta um jogador
	_fly_btn.disabled = lp.size() < need
	_fly_btn.text = ("COMEÇAR!" if srv else "VOAR!") if lp.size() >= need else "Esperando alguém entrar..."
	_insect_btn.visible = not (host and srv)
	_srv_note.text = ("Este aparelho é o servidor: não joga, só cuida da partida. Deixe a tela ligada e na tomada." if host \
		else "Esta sala tem um servidor (%s): ele não joga, só cuida da partida." % str(coop.lobby.get("sn", ""))) if srv else ""
	var host_name := ""
	for p in lp:
		if p[3]:
			host_name = str(p[0])
	_wait_label.text = ""   # o "esperando" agora vai no aviso de baixo, com a rodinha
	for ch in _who.get_children():
		ch.queue_free()
	_who.add_child(_small("Na sala (%d/%d):" % [lp.size(), PedroCoop.MAX_PLAYERS]))
	# mais de 2: duas colunas, mais compactas (o VOAR! continua à vista)
	var compact := lp.size() > 2
	var box: Container = _who
	if compact:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 2)
		_who.add_child(grid)
		box = grid
	for p in lp:
		box.add_child(_player_row(str(p[0]), str(p[1]), PedroCoop.COLORS[int(p[2]) % PedroCoop.COLORS.size()], bool(p[3]), str(p[4]) if p.size() > 4 else "", compact))


func _player_row(nm: String, ins: String, col: Color, is_host: bool, link := "", compact := false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6 if compact else 10)
	var icon := Control.new()
	var k := 0.7 if compact else 1.0
	icon.custom_minimum_size = Vector2(70, 64) * k
	icon.draw.connect(func():
		var c := Vector2(35, 32) * k
		icon.draw_circle(c, 30.0 * k, Color(col, 0.25))
		icon.draw_arc(c, 30.0 * k, 0.0, TAU, 32, col, 3.0)
		InsectArt.draw(icon, ins, c, Vector2.UP, 0.0, 2.6 * k * InsectArt.size_k(ins)))
	row.add_child(icon)
	var info: Dictionary = {}
	for it in InsectArt.LIST:
		if it.id == ins:
			info = it
	var l := Label.new()
	l.text = ("%s%s" % [nm, " (sala)" if is_host else ""]) if compact else "%s  •  %s%s" % [nm, str(info.get("name", ins)), "  (criou a sala)" if is_host else ""]
	l.add_theme_font_override("font", ShipTitle.bold_font())
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.03))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	if link != "":   # como estou ligado com essa pessoa
		var lk := Label.new()
		var fast := link in ["wifi", "direto"]
		lk.text = "rápida" if fast else ("lenta" if link == "ponte" else "ligando...")
		lk.add_theme_font_size_override("font_size", 15)
		lk.add_theme_color_override("font_color", Color(0.6, 1.0, 0.5) if fast else Color(1.0, 0.7, 0.45))
		lk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lk)
	return row


func _title(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", ShipTitle.bold_font())
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.03))
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	return l


func _small(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.03))
	return l


func _button(t: String, col: Color, cb: Callable, big := false) -> Button:
	var b := Button.new()
	b.text = t
	ShipTitle.style_button(b, col, big)
	if big:
		b.custom_minimum_size.y = 60
	b.pressed.connect(cb)
	return b


func _draw() -> void:
	# fundo fosco: degradê bem fraquinho de verde
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.07, 0.16, 0.09))
	draw_rect(Rect2(0, size.y * 0.55, size.x, size.y * 0.45), Color(0.09, 0.2, 0.11, 0.8))
