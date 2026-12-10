class_name NetworkApp
extends VBoxContainer
## App "Rede": encontra outros PedroOS na mesma rede e liga as bordas dos desktops.
## O que sai pela borda ligada (tiros, asteroides) aparece no outro aparelho.

var desktop
var net: PedroNet
var list: ItemList
var _me: Label
var _request_box: HBoxContainer
var _request_label: Label
var _request_id := ""
var _ip_edit: LineEdit
var _ids: Array = []


static func app_info() -> Dictionary:
	return {"id": "rede", "title": "Rede", "icon_label": "Rede",
		"size": Vector2(470, 380), "interaction": PedroWorld.Interaction.WORLD}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var col := Color(1.0, 0.5, 0.85)
	var a := c + Vector2(-14, 10)
	var b := c + Vector2(14, 10)
	var top := c + Vector2(0, -14)
	ci.draw_line(a, top, col, 2.5)
	ci.draw_line(b, top, col, 2.5)
	ci.draw_line(a, b, col, 2.5)
	for p in [a, b, top]:
		PedroDraw.dot(ci, p, 6, col)
		PedroDraw.dot(ci, p, 3, Color(0.15, 0.05, 0.15))


func pedro_init(_world, _window, p_desktop) -> void:
	desktop = p_desktop
	net = p_desktop.net if p_desktop else null


func _ready() -> void:
	add_theme_constant_override("separation", 5)
	_me = Label.new()
	_me.clip_text = true
	add_child(_me)

	# pedido de ligação chegando
	_request_box = HBoxContainer.new()
	_request_label = Label.new()
	_request_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_request_label.clip_text = true
	_request_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.9))
	_request_box.add_child(_request_label)
	for item in [["Aceitar", true], ["Recusar", false]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_answer.bind(item[1]))
		_request_box.add_child(b)
	add_child(_request_box)

	var hint := Label.new()
	hint.text = "PedroOS encontrados na rede (toque para escolher):"
	add_child(hint)
	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.focus_mode = Control.FOCUS_NONE
	add_child(list)

	var sides := HBoxContainer.new()
	add_child(sides)
	for item in [["< esquerda", "left"], ["cima", "top"], ["baixo", "bottom"], ["direita >", "right"]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_link_selected.bind(item[1]))
		sides.add_child(b)
	var unl := Button.new()
	unl.text = "Soltar"
	unl.focus_mode = Control.FOCUS_NONE
	unl.pressed.connect(_unlink_selected)
	sides.add_child(unl)

	var manual := HBoxContainer.new()
	add_child(manual)
	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "IP de outro PedroOS (ex.: 192.168.1.20)"
	_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manual.add_child(_ip_edit)
	var go := Button.new()
	go.text = "Conectar"
	go.focus_mode = Control.FOCUS_NONE
	go.pressed.connect(func(): if net: net.connect_ip(_ip_edit.text.strip_edges()))
	manual.add_child(go)

	if net:
		net.peers_changed.connect(refresh)
	refresh()


func _process(_delta: float) -> void:
	# atualiza "online/offline" de vez em quando
	if Engine.get_process_frames() % 60 == 0:
		refresh()


func refresh() -> void:
	if OS.has_feature("web"):
		_me.text = "A Rede entre aparelhos não funciona no navegador. Use o PedroOS do Android (APK) ou do Windows (.exe)."
		_request_box.visible = false
		return
	if net == null or not net.is_running():
		_me.text = "Rede indisponível (porta ocupada ou sem permissão)."
		_request_box.visible = false
		return
	_me.text = "Este: %s   |   IP: %s   porta %d" % [net.my_name, ", ".join(PedroNet.local_ips()) if not PedroNet.local_ips().is_empty() else "?", net.port]

	# pedido pendente (mostra o primeiro)
	_request_id = net.pending.keys()[0] if not net.pending.is_empty() else ""
	_request_box.visible = _request_id != ""
	if _request_id != "" and net.peers.has(_request_id):
		_request_label.text = "Pedido (à %s): %s" % [PedroNet.SIDE_NAMES[net.pending[_request_id]], net.peers[_request_id].name]
		_request_label.tooltip_text = "%s quer ficar à %s da sua tela." % [net.peers[_request_id].name, PedroNet.SIDE_NAMES[net.pending[_request_id]]]

	var selected := _selected_id()
	list.clear()
	_ids.clear()
	for id in net.peers:
		var p: Dictionary = net.peers[id]
		var status := "online" if net.is_online(id) else "offline"
		var link := ""
		if p.side != "":
			link = "  —  ligado à %s" % PedroNet.SIDE_NAMES[p.side]
		elif p.out_side != "":
			link = "  —  esperando aceitar (%s)" % PedroNet.SIDE_NAMES[p.out_side]
		var i := list.add_item("%s  (%s, %s)%s" % [p.name, p.ip, status, link])
		_ids.append(id)
		if id == selected:
			list.select(i)
	if _ids.is_empty():
		list.add_item("(procurando... abra o PedroOS em outro aparelho na mesma Wi-Fi)")
		list.set_item_disabled(0, true)


func _selected_id() -> String:
	var sel := list.get_selected_items()
	if sel.is_empty() or sel[0] >= _ids.size():
		return ""
	return _ids[sel[0]]


func _link_selected(side: String) -> void:
	var id := _selected_id()
	if id != "":
		net.request_link(id, side)


func _unlink_selected() -> void:
	var id := _selected_id()
	if id != "":
		net.unlink(id)


func _answer(yes: bool) -> void:
	if _request_id == "":
		return
	if yes:
		net.accept_link(_request_id)
	else:
		net.refuse_link(_request_id)
	refresh()
