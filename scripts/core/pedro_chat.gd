class_name PedroChat
extends Node
## Balõezinhos de fala na sala do "Jogar junto": quem fala vê o balão em cima
## da própria nave na hora; os outros, em cima da nave dele. O balão segue a
## nave macio (mola amortecida), fica alguns segundos e some esmaecendo.
##
## - Falas rápidas (um toque, bom no celular) ou "Escrever..." (caixinha de
##   texto; Enter manda, Esc fecha). No PC, Enter abre a caixinha.
## - Convidado → anfitrião: "coop_fala". O anfitrião mostra e repassa para
##   todos na próxima foto (evento ["fala", id, texto]).
## - Anti-enxurrada: no máximo 1 fala a cada GAP segundos por nave; texto
##   limpo (sem caracteres de controle) e curto (MAX_LEN).

const QUICK := ["Vamos!", "Cuidado!", "Socorro!", "Boa!", "Valeu!", "Me espera!", "Chefão!", "Kkkkk"]
const MAX_LEN := 60
const GAP := 1.2
const SHOW_T := 4.5
const WRAP_W := 190.0
const FONT_SIZE := 15

signal said(name: String, txt: String)   ## alguém da sala falou (o painel do servidor mostra)

var world   ## PedroWorld
var bubbles := {}        ## id da nave ("" = eu) -> {txt, t, life, pos}
var typing := false      ## caixinha de texto aberta (o teclado não mexe a nave)
var _closed_at := -99.0  ## (Enter/Esc que fechou a caixinha não vale para o jogo)
var _last_sent := -99.0
var _last_from := {}     ## anfitrião: id -> última fala (anti-enxurrada)
## Marcador "aqui!": aponta um lugar do campo para todos (chefão, item...).
## Guardado nas coordenadas do ANFITRIÃO (o convidado converte para a tela dele).
const MARK_T := 4.0
var marks := {}          ## id da nave ("" = eu) -> {pos, t}
var marking := false     ## esperando o toque que diz onde marcar
var _last_mark := -99.0
var _box: PanelContainer
var _edit: LineEdit
var _style: StyleBoxFlat


func _ready() -> void:
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(1, 1, 1, 0.94)
	_style.set_corner_radius_all(10)
	_style.border_color = Color(0.15, 0.18, 0.28, 0.9)
	_style.set_border_width_all(2)


static func clean(t: String) -> String:
	var out := ""
	for ch in t:
		if ch.unicode_at(0) >= 32:
			out += ch
	out = out.strip_edges().left(MAX_LEN)
	# edição Play: só as falas rápidas (nem manda nem mostra texto livre)
	if PedroEdition.play() and not out in QUICK:
		return ""
	return out


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func can_talk() -> bool:
	return world != null and world.coop != null and world.coop.active() and world.mission != null


## Eu falo: balão na minha nave na hora e manda para os outros.
func say(txt: String) -> bool:
	txt = clean(txt)
	if txt == "" or not can_talk() or _now() - _last_sent < GAP:
		return false
	_last_sent = _now()
	show_bubble("", txt)
	var co: PedroCoop = world.coop
	if co.is_host():
		co.event(["fala", PedroCoop.HOST_ID, txt])
	else:
		co._send(co.peer, {"t": "coop_fala", "txt": txt})
	return true


## Anfitrião: um convidado falou.
func on_guest_said(id: String, txt: String) -> void:
	txt = clean(txt)
	if txt == "" or _now() - float(_last_from.get(id, -99.0)) < GAP * 0.8:
		return
	_last_from[id] = _now()
	show_bubble(id, txt)
	world.coop.event(["fala", id, txt])
	said.emit(world.coop.player_name(id), txt)


## Convidado: fala que veio na foto (a minha própria já está na tela).
func on_event(id: String, txt: String) -> void:
	if world.coop == null or id == str(world.coop.last_snap.get("eu", "")):
		return
	show_bubble(id, clean(txt))


func show_bubble(id: String, txt: String) -> void:
	if txt == "":
		return
	var old: Dictionary = bubbles.get(id, {})
	bubbles[id] = {"txt": txt, "t": 0.0, "life": SHOW_T + txt.length() * 0.06, "pos": old.get("pos", Vector2.INF)}


func clear() -> void:
	bubbles.clear()
	marks.clear()
	marking = false
	close_box()


# ============================================================ marcador

## "Marcar um lugar": o próximo toque no campo diz onde.
func start_marking() -> void:
	if can_talk():
		marking = true
		world.mission.popup(world.ship_state.get("pos", world.play_area().get_center()) + Vector2(0, -40),
			"Toque onde quer marcar", Color(1.0, 0.9, 0.4), 18)


## Marca o ponto `pt` (coordenadas da tela daqui).
func place_mark(pt: Vector2) -> void:
	marking = false
	if not can_talk() or _now() - _last_mark < GAP:
		return
	_last_mark = _now()
	var co: PedroCoop = world.coop
	var hp := co.to_host(pt) if co.is_guest() else pt
	marks[""] = {"pos": hp, "t": 0.0}
	if co.is_host():
		co.event(["marca", PedroCoop.HOST_ID, hp.x, hp.y])
	else:
		co._send(co.peer, {"t": "coop_marca", "x": snappedf(hp.x, 0.1), "y": snappedf(hp.y, 0.1)})


func on_guest_mark(id: String, hp: Vector2) -> void:
	if _now() - float(_last_from.get("m" + id, -99.0)) < GAP * 0.8:
		return
	_last_from["m" + id] = _now()
	hp = hp.clamp(world.play_area().position, world.play_area().end)
	marks[id] = {"pos": hp, "t": 0.0}
	world.coop.event(["marca", id, hp.x, hp.y])


func on_mark_event(id: String, hp: Vector2) -> void:
	if world.coop == null or id == str(world.coop.last_snap.get("eu", "")):
		return
	marks[id] = {"pos": hp, "t": 0.0}


func _who(id: String) -> Array:   # [nome, cor]
	var co: PedroCoop = world.coop
	if id == "":
		return ["Você", Color(0.6, 0.9, 1.0)]
	if co.is_host():
		return [co.player_name(id), co.player_color(id)]
	for e in co.last_snap.get("pl", []):
		if e is Array and e.size() >= 7 and str(e[0]) == id:
			return [str(e[6]), PedroCoop.COLORS[int(e[5]) % PedroCoop.COLORS.size()]]
	return ["Piloto", Color.WHITE]


func _draw_marks(ci: CanvasItem, origin: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var co: PedroCoop = world.coop
	for id in marks.keys():
		var m: Dictionary = marks[id]
		var p: Vector2 = (co.to_guest(m.pos) if co.is_guest() else m.pos) - origin
		var a := clampf((MARK_T - m.t) / 0.6, 0.0, 1.0)
		var w := _who(id)
		var col: Color = w[1]
		for k in 2:   # ondas saindo do ponto
			var f := fmod(m.t * 1.2 + k * 0.5, 1.0)
			ci.draw_arc(p, 8.0 + f * 34.0, 0.0, TAU, 32, Color(col, (1.0 - f) * 0.8 * a), 3.0)
		ci.draw_circle(p, 5.0, Color(col, a))
		var bob := sin(m.t * 6.0) * 4.0
		var tip := p + Vector2(0, -14 + bob)
		ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -16), tip + Vector2(10, -16)]), Color(col, a))
		var label := "%s: aqui!" % w[0]
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var lp := tip + Vector2(-lw / 2.0, -22)
		ci.draw_string_outline(font, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.8 * a))
		ci.draw_string(font, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col.lightened(0.35), a))


## Onde está a nave de `id` agora (INF se não está na tela).
func ship_pos(id: String) -> Vector2:
	if id == "":
		return world.ship_state.get("pos", Vector2.INF) if world.is_ship_flying() else Vector2.INF
	var co: PedroCoop = world.coop
	if co == null:
		return Vector2.INF
	if co.is_host():
		return co.players.get(id, {}).get("pos", Vector2.INF)
	for e in co.last_snap.get("pl", []):
		if e is Array and e.size() >= 3 and str(e[0]) == id:
			return co.to_guest(Vector2(e[1], e[2]))
	return Vector2.INF


func _process(delta: float) -> void:
	for id in marks.keys():
		marks[id].t += delta
		if marks[id].t >= MARK_T:
			marks.erase(id)
	if bubbles.is_empty():
		return
	if not can_talk():
		bubbles.clear()
		return
	for id in bubbles.keys():
		var b: Dictionary = bubbles[id]
		b.t += delta
		if b.t >= b.life:
			bubbles.erase(id)
			continue
		var p := ship_pos(id)
		if p == Vector2.INF:
			continue
		# segue a nave macio (mola amortecida, independente do fps)
		b.pos = p if b.pos == Vector2.INF else b.pos.lerp(p, 1.0 - exp(-delta * 9.0))


## Desenha os balões (chamado pelo mundo, na camada da missão).
func draw(ci: CanvasItem, origin: Vector2) -> void:
	if not marks.is_empty() and can_talk():
		_draw_marks(ci, origin)
	if bubbles.is_empty():
		return
	var font := ThemeDB.fallback_font
	var area: Rect2 = world.play_area()
	for id in bubbles:
		var b: Dictionary = bubbles[id]
		if b.pos == Vector2.INF:
			continue
		var a := clampf(b.t / 0.15, 0.0, 1.0) * clampf((b.life - b.t) / 0.5, 0.0, 1.0)
		var pop := 0.85 + 0.15 * clampf(b.t / 0.15, 0.0, 1.0)
		var ts := font.get_multiline_string_size(b.txt, HORIZONTAL_ALIGNMENT_CENTER, WRAP_W, FONT_SIZE)
		var size := (ts + Vector2(20, 12)) * pop
		var anchor: Vector2 = b.pos + Vector2(0, -40)   # acima do nome
		var r := Rect2(anchor - Vector2(size.x / 2.0, size.y + 10.0), size)
		# não deixa sair do campo pelos lados nem por cima
		r.position.x = clampf(r.position.x, area.position.x + 4.0, area.end.x - r.size.x - 4.0)
		r.position.y = maxf(r.position.y, area.position.y + 4.0)
		var rl := Rect2(r.position - origin, r.size)
		var tip_x := clampf(anchor.x - origin.x, rl.position.x + 12.0, rl.end.x - 12.0)
		var tail := PackedVector2Array([Vector2(tip_x - 8, rl.end.y - 1), Vector2(tip_x + 8, rl.end.y - 1), anchor - origin + Vector2(0, -2)])
		ci.draw_colored_polygon(tail, Color(1, 1, 1, 0.94 * a))
		_style.bg_color.a = 0.94 * a
		_style.border_color.a = 0.9 * a
		ci.draw_style_box(_style, rl)
		ci.draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), Color(0.15, 0.18, 0.28, 0.9 * a), 2.0)
		ci.draw_multiline_string(font, rl.position + Vector2(10, 6 + font.get_ascent(FONT_SIZE)) * Vector2(1, 1),
			b.txt, HORIZONTAL_ALIGNMENT_CENTER, rl.size.x - 20.0, FONT_SIZE, -1, Color(0.1, 0.12, 0.2, a))


# ============================================================ como falar

## Botão "Falar": falas rápidas + "Escrever...".
func open_menu(parent: Control, at: Vector2) -> void:
	if not can_talk():
		return
	var pm := PopupMenu.new()
	pm.add_theme_font_size_override("font_size", 24 if DisplayServer.is_touchscreen_available() else 18)
	pm.add_theme_font_override("font", ShipTitle.bold_font())
	for q in QUICK:
		pm.add_item(q)
	if not PedroEdition.play():
		pm.add_separator()
		pm.add_item("Escrever...")
	pm.add_separator()
	pm.add_item("Marcar um lugar (aqui!)")
	var ghost: bool = world.mission.is_ghost()
	if not ghost:
		pm.add_item("Dar meu power-up ao mais perto")
	pm.index_pressed.connect(func(i):
		var t := pm.get_item_text(i)
		if t == "Escrever...":
			open_box(parent)
		elif t.begins_with("Marcar"):
			start_marking()
		elif t.begins_with("Dar meu"):
			world.coop.give_nearest()
		else:
			say(t))
	pm.popup_hide.connect(pm.queue_free)
	parent.add_child(pm)
	pm.popup(Rect2i(Vector2i(at), Vector2i.ZERO))


## Caixinha de texto embaixo, no meio. Enter manda; Esc ou sair do foco fecha.
func open_box(parent: Control) -> void:
	if not can_talk() or PedroEdition.play():
		return
	if _box == null:
		_box = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.1, 0.18, 0.95)
		sb.border_color = Color(0.6, 0.9, 1.0)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(6)
		_box.add_theme_stylebox_override("panel", sb)
		_edit = LineEdit.new()
		_edit.max_length = MAX_LEN
		_edit.placeholder_text = "Escreva e aperte Enter"
		_edit.custom_minimum_size = Vector2(320, 0)
		_edit.add_theme_font_size_override("font_size", 18)
		_edit.text_submitted.connect(func(t):
			say(t)
			close_box())
		_edit.focus_exited.connect(close_box)
		_edit.gui_input.connect(func(ev):
			if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
				_edit.accept_event()
				close_box())
		_box.add_child(_edit)
	if _box.get_parent() != parent:
		if _box.get_parent():
			_box.get_parent().remove_child(_box)
		parent.add_child(_box)
	_edit.text = ""
	_box.visible = true
	_box.reset_size()
	_box.position = Vector2((parent.size.x - _box.size.x) / 2.0, parent.size.y * 0.55)
	typing = true
	_edit.grab_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_show(_edit.text)


func close_box() -> void:
	if _box and _box.visible:
		_box.visible = false
		if _edit.has_focus():
			_edit.release_focus()
		_closed_at = _now()
	typing = false


## A caixinha está aberta ou acabou de fechar (o teclado ainda é dela).
func busy() -> bool:
	return typing or _now() - _closed_at < 0.4
