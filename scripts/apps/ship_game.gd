class_name ShipGame
extends Control
## App "Nave Espacial". Atira projéteis no World; não sabe quem vai ser atingido.
## Controles (com a janela da nave em foco): WASD/setas movem, o mouse mira,
## Espaço ou clique esquerdo atira.
## Toque/arrastar: encoste o dedo na janela da nave e arraste para onde quiser
## atirar (pode ser fora da janela). Enquanto o dedo estiver na tela, ela atira.
## Botão "Voar" (ou E): a nave sai da janela e voa pelo desktop (World).
## Botão "Asteroide" (ou R): solta um asteroide do topo da tela.
## Botão "Missão": escolhe uma fase. Alienígenas andam pelo desktop em ondas e
## cada fase termina com um chefão. No toque, arraste o dedo em qualquer lugar
## da tela para pilotar; a nave mira e atira sozinha no alienígena mais perto.

const SPEED := 260.0
const BULLET_SPEED := PedroWorld.BULLET_SPEED
## Velocidades da nave (botão no canto da janela). Vale dentro da janela e voando.
const SPEEDS := [["Lenta", 0.65], ["Normal", 1.0], ["Rápida", 1.45]]
const FIRE_COOLDOWN := 0.14

var picker: InsectPicker   ## tela de escolha do inseto
var lobby: CoopLobby       ## tela "Jogar junto" (salas com código)
var server_panel: ServerPanel   ## celular "Só servidor": o painel no lugar da fase
var _guest_starting := false
var _after_pick := Callable()   ## o que fazer depois de escolher (começar a aventura, uma fase...)


## Mostra a escolha do inseto; depois de escolher, chama `then` (se tiver).
func pick_insect(then: Callable, quick := false) -> void:
	_after_pick = then
	picker.quick = quick
	picker.visible = true
var world: PedroWorld
var window: PedroWindow
var desktop
var ship := Vector2.ZERO
var aim := Vector2.UP
var _cool := 0.0
var _holding := false   # dedo/clique começou dentro da nave
var _stars: Array[Vector3] = []
var in_world := false   ## true enquanto a nave voa pelo desktop
var _hud: HBoxContainer
var speed_index := 1
var _speed_btn: Button
var _key_lock := false
var _mission_menu: PopupMenu
var last_result := ""
var placar: PedroPlacar
var title: ShipTitle
## false = tela inicial (placar e botões); true = voo livre dentro da janela.
var free_mode := false
var _drawn_state := Vector2i(-1, -1)


# ---------------------------------------------------------------- contrato de app

static func app_info() -> Dictionary:
	return {"id": "nave", "title": "Jardim de Aventuras", "icon_label": "Nave",
		"size": Vector2(560, 470), "interaction": PedroWorld.Interaction.LOCAL}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_rect(Rect2(c - Vector2(24, 24), Vector2(48, 48)), Color(0.04, 0.04, 0.14))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(11, 12), c + Vector2(0, 6), c + Vector2(-11, 12)]), Color(0.6, 0.9, 1.0))
	ci.draw_rect(Rect2(c - Vector2(24, 24), Vector2(48, 48)), Color(0.6, 0.9, 1.0), false, 1.0)


func pedro_init(p_world: PedroWorld, p_window: PedroWindow, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop

# ----------------------------------------------------------------


func _exit_tree() -> void:
	# fechou a Nave: sai do Supabase (a não ser que esteja jogando em grupo)
	if world and world.online and not (world.coop and world.coop.active()):
		world.online.stop()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	ship = size / 2
	_hud = HBoxContainer.new()
	add_child(_hud)
	speed_index = clampi(PedroSettings.get_value("nave", "velocidade", 1), 0, SPEEDS.size() - 1)
	for item in [["Menu", show_title], ["", cycle_speed], ["Missão", open_mission_menu], ["Voar", _on_fly], ["Asteroide", _on_rock]]:
		var b := Button.new()
		b.text = item[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(item[1])
		_hud.add_child(b)
		if item[0] == "":
			_speed_btn = b
	_update_speed_label()
	_mission_menu = PopupMenu.new()
	_menu_font(_mission_menu)
	add_child(_mission_menu)
	for i in 80:
		_stars.append(Vector3(randf(), randf(), randf_range(0.2, 1.0)))
	placar = PedroPlacar.new()
	add_child(placar)
	title = ShipTitle.new()
	title.placar = placar
	add_child(title)
	# Jardim de Aventuras: antes de começar, a tela de escolha do inseto
	picker = InsectPicker.new()
	picker.visible = false
	add_child(picker)
	picker.chosen.connect(func(_id):
		picker.visible = false
		title.refresh_insect()
		var next := _after_pick
		_after_pick = Callable()
		if next.is_valid():
			next.call())
	picker.back.connect(func():
		picker.visible = false
		_after_pick = Callable()
		if picker.quick:
			lobby.open())
	# "Jogar junto": salas com código
	lobby = CoopLobby.new()
	lobby.coop = world.coop if world else null
	lobby.visible = false
	add_child(lobby)
	if world:
		server_panel = ServerPanel.new(world)
		add_child(server_panel)
	lobby.insect_pressed.connect(func():
		lobby.visible = false
		pick_insect(func(): lobby.open(), true))
	lobby.fly_pressed.connect(func():
		lobby.visible = false
		last_result = ""
		var lv: int = world.coop.start_level
		world.start_mission(self, lv if lv >= 0 else PedroGroups.first_level(world.coop.group_key)))
	title.start_pressed.connect(func(): pick_insect(start_missions))
	title.insect_pressed.connect(func(): pick_insect(start_missions))   # escolher e VOAR já começa
	title.phases_pressed.connect(open_mission_menu)
	title.free_pressed.connect(func(): set_free_mode(true))
	title.album_pressed.connect(func(): if world: world.show_album())
	title.ending_code.connect(func(): if world: world.show_ending(int(PedroSettings.get_value("album", "pontos_final", 0))))
	title.coop_pressed.connect(func(_from): open_lobby())
	# economia do Supabase: só fica conectado (aparece online, recebe convite)
	# com a Nave aberta. Os testes (headless) não falam com a internet.
	if world and world.online and DisplayServer.get_name() != "headless":
		world.online.start()
	if world and world.coop:
		world.coop.started.connect(_on_coop_started)
		world.coop.room_back.connect(func():   # a partida acabou: todos de volta à sala
			title.visible = false
			lobby.open())
		world.coop.status.connect(func(t):
			title.coop_status.text = t
			lobby.set_status(t))
		world.coop.ended.connect(func(reason):
			if reason != "":
				title.coop_status.text = reason)
	placar.refresh()
	_check_invite_link.call_deferred()
	_check_resume.call_deferred()


## "Jogar junto": quem está no mesmo Wi-Fi e quem está online. Quem tem sala
## aberta aparece como "Entrar na sala de Fulano (3/8)" (pede ao anfitrião).
## Abre a tela "Jogar junto" (e, com código, já tenta entrar na sala).
func open_lobby(code := "") -> void:
	if world == null or world.coop == null:
		return
	lobby.open()
	if code != "":
		lobby.set_code(code)
		world.coop.join_code(code)


## A página recarregou sozinha depois do "WebGL lost": volta para a fase.
func _check_resume() -> void:
	if world == null:
		return
	var r: Array = world.take_resume()
	if r.is_empty():
		return
	world._res_step = clampi(int(r[1]), 0, world.RES_STEPS.size() - 1)
	await get_tree().create_timer(0.5).timeout
	start_mission(int(r[0]))


## Link de convite (#sala=FLOR27): abre o jogo direto na sala.
func _check_invite_link() -> void:
	if not OS.has_feature("web"):
		return
	var h := str(JavaScriptBridge.eval("window.location.hash", true))
	var i := h.find("sala=")
	if i < 0:
		return
	var code := PedroCoop.clean_code(h.substr(i + 5))
	JavaScriptBridge.eval("history.replaceState(null, '', location.pathname + location.search)", true)
	if code != "":
		open_lobby(code)


func open_coop_menu(from: Control = null) -> void:
	var pm := PopupMenu.new()
	_menu_font(pm)
	var coop: PedroCoop = world.coop if world else null
	var list: Array = coop.available() if coop else []
	var wifi := list.filter(func(p): return p.via == "wifi")
	var inet := list.filter(func(p): return p.via == "internet")
	# grupo de fases da sala (quem não tiver baixa ao aceitar)
	pm.hide_on_checkable_item_selection = false
	pm.add_separator("Grupo de fases")
	var cur := PedroCoop.chosen_group()
	for g in PedroGroups.all():
		var label := str(g.nome) + ("" if g.instalado else "  (baixar)")
		pm.add_radio_check_item(label)
		pm.set_item_checked(pm.item_count - 1, g.key == cur)
		pm.set_item_metadata(pm.item_count - 1, ["grupo", g.key])
		if world.coop.active():
			pm.set_item_disabled(pm.item_count - 1, true)   # sala já começou
	var add := func(p: Dictionary) -> void:
		if int(p.sala) > 0:
			pm.add_item("Entrar na sala de %s (%d/%d, %s)" % [str(p.name).left(20), int(p.sala), PedroCoop.MAX_PLAYERS, str(p.gnome).left(14)])
			pm.set_item_metadata(pm.item_count - 1, ["entrar", p.id, p.grupo])
			if int(p.sala) >= PedroCoop.MAX_PLAYERS:
				pm.set_item_disabled(pm.item_count - 1, true)
		else:
			pm.add_item("Chamar %s" % str(p.name).left(30))
			pm.set_item_metadata(pm.item_count - 1, ["chamar", p.id])
	var net: PedroNet = world.net if world else null
	if net != null and net.is_running():
		pm.add_separator("Perto de você (mesmo Wi-Fi)")
		if wifi.is_empty():
			pm.add_item("Ninguém no mesmo Wi-Fi agora.")
			pm.set_item_disabled(pm.item_count - 1, true)
		for p in wifi:
			add.call(p)
	pm.add_separator("Online (internet)")
	var on: PedroOnline = world.online if world else null
	if on == null or not on.is_connected_online():
		pm.add_item("Conectando... tente de novo em instantes.")
		pm.set_item_disabled(pm.item_count - 1, true)
	elif inet.is_empty():
		pm.add_item("Ninguém online agora. Peça para abrirem o Jardim de Aventuras.")
		pm.set_item_disabled(pm.item_count - 1, true)
	for p in inet:
		add.call(p)
	pm.add_separator("Sala de até %d insetos" % PedroCoop.MAX_PLAYERS)
	pm.index_pressed.connect(func(i):
		var md = pm.get_item_metadata(i)
		if md is Array:
			if md[0] == "grupo":
				pm.hide()
				_choose_group(md[1])
			elif md[0] == "entrar":
				pm.hide()
				_join_room(md[1], md[2])
			else:
				world.coop.invite(md[1]))
	pm.popup_hide.connect(pm.queue_free)
	add_child(pm)
	var at := get_global_transform() * Vector2(20, 60)
	if from != null:
		at = from.get_global_transform() * Vector2(0, from.size.y + 4)
	pm.popup(Rect2i(Vector2i(at), Vector2i.ZERO))


## Escolheu o grupo de fases da sala; se não tem, baixa primeiro.
func _choose_group(key: String) -> void:
	if not PedroGroups.installed(key):
		title.coop_status.text = "Baixando o %s..." % str(PedroGroups.find(key).get("nome", key))
		var err: String = await PedroGroups.ensure(key, self)
		if err != "":
			title.coop_status.text = "Não deu: %s." % err
			return
	PedroCoop.set_chosen_group(key)
	title.coop_status.text = "Grupo de fases da sala: %s." % str(PedroGroups.find(key).get("nome", key))


## Pedir para entrar numa sala: baixa o grupo de fases dela antes, se faltar.
func _join_room(host_id: String, key: String) -> void:
	if key != "" and not PedroGroups.installed(key):
		title.coop_status.text = "Baixando o %s..." % str(PedroGroups.find(key).get("nome", key))
		var err: String = await PedroGroups.ensure(key, self)
		if err != "":
			title.coop_status.text = "Não deu para entrar: %s." % err
			return
	world.coop.ask_join(host_id)


## Sala formada: o anfitrião começa a fase 1 (convite antigo); o convidado
## espera na sala até o anfitrião voar (a primeira foto da missão chega).
func _on_coop_started(role: String) -> void:
	last_result = ""
	title.coop_status.text = ("Jogando em grupo no %s!" % world.coop.group_name()) if role == "host" else "Na sala de %s!" % world.coop.partner_name
	if role == "host":
		world.start_mission(self, PedroGroups.first_level(world.coop.group_key))   # começa no grupo escolhido
	else:
		lobby.open()   # sala de espera (o _process entra na missão quando ela começar)


## Botão grande da tela inicial: instruções e depois a fase 1.
func start_missions() -> void:
	last_result = ""
	world.start_mission(self, 0, -1, true)


func set_free_mode(on: bool) -> void:
	free_mode = on


func show_title() -> void:
	set_free_mode(false)
	placar.refresh()


## A missão acabou (fim de jogo, saiu ou terminou tudo): vai para o placar.
func report_run(points: int, fase: String) -> int:
	if placar == null:
		return 0
	return placar.submit(points, fase)   # em grupo: os MEUS pontos, com o meu nome


## Chamado pelo desktop quando a janela recebe foco: solta o teclado
## de outros controles (ex.: o editor) para o Espaço vir para a nave.
func on_window_focused() -> void:
	get_viewport().gui_release_focus()


func speed_factor() -> float:
	return SPEEDS[speed_index][1]


## Lenta -> Normal -> Rápida -> Lenta. Fica salva.
func cycle_speed() -> void:
	speed_index = (speed_index + 1) % SPEEDS.size()
	PedroSettings.set_value("nave", "velocidade", speed_index)
	_update_speed_label()


func _update_speed_label() -> void:
	if _speed_btn:
		_speed_btn.text = "Vel: " + SPEEDS[speed_index][0]


func wants_pad() -> bool:
	return true


func _on_fly() -> void:
	world.launch_ship(self)


func _on_rock() -> void:
	world.spawn_asteroid()


## Lista das fases (as ainda trancadas aparecem com cadeado).
## Menu Missão: um item por grupo (Grupo 1, Grupo 2...); passando o dedo ou o
## mouse em cima abre o submenu com as fases daquele grupo. A fase bônus entra
## no começo do grupo seguinte. Grupos que existem na PedroStore mas ainda não
## foram instalados aparecem com "instalar", que abre a loja no pacote.
const INSTALL_ID := 10000

func open_mission_menu(from: Control = null) -> void:
	_mission_menu.clear()
	for c in _mission_menu.get_children():
		if c is PopupMenu:
			_mission_menu.remove_child(c)
			c.queue_free()
	var open := PedroMission.unlocked()
	var all := PedroMission.levels()
	var groups: Array = []
	var by_name := {}
	var waiting: Array = []   # bônus esperando o próximo grupo
	for i in all.size():
		var lv: Dictionary = all[i]
		var g: String = lv.get("group", "Grupo 1")
		var label: String = ("Bônus — %s" % lv.name) if lv.get("bonus", false) else lv.name
		var item := [label, i, i >= open, lv.get("bonus", false)]
		if g == "Bônus":
			waiting.append(item)
			continue
		if not by_name.has(g):
			by_name[g] = groups.size()
			groups.append({"name": g, "items": []})
		var items: Array = groups[by_name[g]].items
		items.append_array(waiting)
		waiting.clear()
		items.append(item)
	if not waiting.is_empty() and not groups.is_empty():
		groups[-1].items.append_array(waiting)
	var known := PedroMission.known_packs()
	for k in known.size():
		var kp: Dictionary = known[k]
		if not kp.instalado and not by_name.has(kp.group):
			groups.append({"name": kp.group, "install": kp.id, "nome": kp.nome})
	for g in groups:
		var sub := PopupMenu.new()
		_menu_font(sub)
		sub.id_pressed.connect(_on_mission_pick)
		_mission_menu.add_child(sub)
		var title: String = g.name
		if g.has("install"):
			sub.add_item("Instalar \"%s\" na PedroStore" % g.nome, INSTALL_ID + known.find(known.filter(func(x): return x.id == g.install)[0]))
			title += "  (instalar)"
		else:
			var n := 0
			var done := 0
			for it in g.items:
				var label: String = it[0]
				if not it[3]:
					n += 1
					label = "Fase %d — %s" % [n, label]
				var rec := PedroMission.record(it[1])
				if it[2]:
					label = "🔒 " + label
				elif rec > 0:
					label += "   (recorde %d)" % rec
					done += 1
				sub.add_item(label, it[1])
				sub.set_item_disabled(sub.item_count - 1, it[2])
			title += "  (%d fases)" % n
		_mission_menu.add_submenu_node_item(title, sub)
	var at := get_global_transform() * (_hud.position + Vector2(0, _hud.size.y + 4))
	if from != null:
		at = from.get_global_transform() * Vector2(0, from.size.y + 4)
	_mission_menu.popup(Rect2i(Vector2i(at), Vector2i.ZERO))


func _on_mission_pick(id: int) -> void:
	_mission_menu.hide()
	if id >= INSTALL_ID:
		var known := PedroMission.known_packs()
		var k := id - INSTALL_ID
		if k < known.size() and world and world.desktop:
			var w = world.desktop.open_app("loja")
			if w and w.content.has_method("select_app"):
				w.content.select_app(known[k].id)
		return
	pick_insect(func(): start_mission(id))   # pela lista de Fases também escolhe o inseto


func start_mission(level: int, seed := -1) -> void:
	if level >= PedroMission.unlocked():
		return
	last_result = ""
	world.start_mission(self, level, seed)


func on_mission_end() -> void:
	last_result = "Missão encerrada. Toque em Missão para jogar de novo."
	show_title()


func _gui_input(event: InputEvent) -> void:
	if free_mode and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_holding = true


func _process(delta: float) -> void:
	_cool -= delta
	for i in _stars.size():
		var s := _stars[i]
		s.y += s.z * delta * 0.15
		if s.y > 1.0:
			s.y -= 1.0
		_stars[i] = s

	_hud.position = Vector2(size.x - _hud.size.x - 6, 6)
	_hud.visible = not in_world and free_mode
	title.visible = not in_world and not free_mode and not picker.visible and not lobby.visible
	if lobby.size != size:
		lobby.position = Vector2.ZERO
		lobby.size = size
	# servidor: com a partida rolando, o painel fica no lugar da fase
	if server_panel:
		var serving: bool = world.coop != null and world.coop.is_host() and world.coop.server_only and world.mission != null
		if serving and not server_panel.visible and not world.mission.loading:
			server_panel.open()
		elif not serving and server_panel.visible:
			server_panel.close()
	# convidado na sala: o anfitrião apertou VOAR! (chegou a primeira foto)
	if world and world.coop and world.coop.is_guest() and not world.coop.last_snap.is_empty() and not world.is_ship_flying() and not _guest_starting:
		_guest_enter()
	if in_world or free_mode:
		picker.visible = false
	if picker.size != size:
		picker.position = Vector2.ZERO
		picker.size = size
	if title.size != size:
		title.position = Vector2.ZERO
		title.size = size

	# atalhos E (voar) e R (asteroide), um disparo por toque de tecla
	var keys: bool = desktop.active_window == window and (Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_R))
	if keys and not _key_lock and not in_world and free_mode:
		if Input.is_key_pressed(KEY_E):
			_on_fly()
		else:
			_on_rock()
	_key_lock = keys

	if desktop.active_window == window and not in_world and free_mode:
		var mv := Vector2(
			int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		mv = (mv.normalized() + PedroInput.move).limit_length(1.0)   # teclado + controle na tela
		ship += mv * SPEED * speed_factor() * delta
		ship = ship.clamp(Vector2(12, 12), size - Vector2(12, 12))

		var m := get_local_mouse_position()   # a mira funciona mesmo fora da janela
		if PedroInput.move.length() > 0.2:
			aim = PedroInput.move.normalized()      # controle na tela: mira para onde anda
		elif (not DisplayServer.is_touchscreen_available() or _holding) and m.distance_to(ship) > 4.0:
			aim = (m - ship).normalized()

		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_holding = false
		if (Input.is_key_pressed(KEY_SPACE) or _holding or PedroInput.fire) and _cool <= 0.0:
			fire()
	else:
		_holding = false
	var st := Vector2i(int(free_mode), int(in_world))
	if (free_mode and not in_world and window and not window.minimized) or st != _drawn_state:
		_drawn_state = st
		queue_redraw()   # só o voo livre se mexe; a tela inicial é parada


func fire() -> void:
	_cool = FIRE_COOLDOWN
	var tip := ship + aim * 16.0
	world.spawn_projectile(window, get_global_transform() * tip, aim * BULLET_SPEED)
	PedroAudio.play("tiro", get_global_transform() * tip, PedroAudio.app_bus(window.app_id), 1.0, -4.0)


func _draw() -> void:
	if in_world:
		return   # durante a missão a janela não pinta nada (o jardim fica visível)
	# fundo verde-escuro do jardim (o céu estrelado era da Nave Espacial e
	# aparecia por um instante ao voltar para o menu)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.15, 0.08))
	if in_world:
		draw_string(ThemeDB.fallback_font, Vector2(0, size.y / 2), "Missão em andamento!" if world.in_mission() else "O inseto está voando pelo jardim...",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(1, 1, 1, 0.5))
		return
	if not free_mode:
		return
	InsectArt.draw(self, InsectArt.current(), ship, aim, Time.get_ticks_msec() / 1000.0, InsectArt.GAME_SCALE)
	if last_result != "":
		draw_string(ThemeDB.fallback_font, Vector2(0, size.y - 30), last_result, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.5, 1.0, 0.5, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(8, size.y - 10),
		"Arraste daqui para mirar e atirar  •  WASD move  •  Espaço atira", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.45))


## Menus (Fases, Jogar junto): letra gorda e maior, para ler no celular.
static func _menu_font(pm: PopupMenu) -> void:
	pm.add_theme_font_override("font", ShipTitle.bold_font())
	pm.add_theme_font_size_override("font_size", 24 if DisplayServer.is_touchscreen_available() else 18)
	pm.add_theme_constant_override("v_separation", 10)


func _guest_enter() -> void:
	_guest_starting = true
	lobby.visible = false
	await world.start_coop_guest(self)
	_guest_starting = false
