extends Control
## DESKTOP — fundo, ícones, janelas, camada de efeitos e barra de tarefas.
## Também é o gerenciador de janelas (foco, z-order, encaixe na tela),
## controla escala/tema, o menu iniciar e salva/restaura a sessão.

const TASKBAR_H := 36
const ICON_STEP := 104
const ICON_SCALES := [1.0, 0.88, 0.76, 0.66, 0.57, 0.5]   ## tamanhos tentados quando falta espaço
const SESSION_PATH := "user://session.json"
const AUTOSAVE_EVERY := 1.5

enum Menu { THEME = 1, SCALE, PAD, CLOSE_ALL, SHUTDOWN, BOOT, SOUND_DELAY, BOOT_NOW, ICONS_RESET, UPDATE_AUTO, UPDATE_CHECK, SETTINGS, APP_BASE = 100 }
## Menu do desktop (botão direito ou dedo parado no fundo).
enum Ctx { SETTINGS = 200, TERMINAL, NEW_TEXT, FILES, ICONS, ABOUT, WALL_THEME, WALL_IMAGE, WALL_ANIM = 300, WALL_PICK = 400 }
const LONG_PRESS := 0.55

var world: PedroWorld
var audio: PedroAudio
## Sistema de arquivos para apps de pacote (que não podem citar PedroFS pelo nome
## sem quebrar no SDK): desktop.fs.list("/Imagens"), desktop.fs.real(...), etc.
var fs = PedroFS
var net: PedroNet
var updater: PedroUpdate   ## atualização automática (APK / .exe)
var icons_layer: Control
var mission_bg: MissionParallax
var wallpaper: PedroWallpaper
var windows_layer: Control
var fx_layer: Control
var pad: VirtualPad
var pad_mode := "auto"   ## auto (só em tela de toque) / ligado / desligado
var active_window: PedroWindow
var ui_scale := 1.0
var package_errors: Array = []   ## pacotes que não carregaram na inicialização
var show_boot := true          ## tela de abertura (testes desligam)
var boot_screen: BootScreen
var restore_session := true   ## testes desligam para começar com o desktop limpo
var _clock: Label
var _start_btn: Button
var _menu: PopupMenu
var _quick: PopupMenu   ## submenu "Ajustes rápidos" do menu iniciar
var ctx_menu: PopupMenu  ## menu do desktop (fundo)
var _ctx_wall: PopupMenu
var _lp_pos := Vector2.INF   ## dedo parado no fundo (toque longo)
var _lp_t := 0.0
var _autosave_t := 0.0
var _last_session := ""
var _quiet := false   ## sem sons de abrir/fechar (restaurando sessão, fechando tudo)
var _taskbar: Panel
var _open := {}   # app_id -> PedroWindow
var _tasks: HBoxContainer
var _task_buttons := {}   # PedroWindow -> Button
var _undo_order: Array = []   # histórico do desfazer geral (ver seção desfazer)
var _undoing := false


func _ready() -> void:
	PedroFS.ensure()
	if PedroEdition.play():
		get_tree().quit_on_go_back = false   # o voltar pergunta antes (ver _notification)
		# nome da janela / da aba do navegador (depois do Godot pôr o nome do projeto)
		get_tree().create_timer(0.5).timeout.connect(func(): DisplayServer.window_set_title("Jardim de Aventuras"))
		# Nave da Play: os grupos de fases vêm dentro do app
		package_errors = PedroEdition.install_bundled_groups()
		show_boot = false
		restore_session = false
	elif PedroEdition.test_site():
		# versão de teste do site (/teste/): já usa os grupos de fases desta versão
		package_errors = PedroEdition.install_bundled_groups(true)
	package_errors.append_array(PedroPackages.load_all())   # apps instalados por pacote
	PedroTheme.current = PedroSettings.get_value("ui", "theme", "Noite")
	if not PedroTheme.THEMES.has(PedroTheme.current):
		PedroTheme.current = "Noite"
	wallpaper = PedroWallpaper.new()     # papel de parede (embaixo de tudo)
	wallpaper.name = "PapelDeParede"
	wallpaper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(wallpaper)
	mission_bg = MissionParallax.new()   # fundo da Missão, atrás dos ícones
	mission_bg.name = "FundoMissao"
	mission_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	mission_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mission_bg)
	icons_layer = _make_layer("Icons")
	windows_layer = _make_layer("Windows")
	fx_layer = _make_layer("FX")
	pad = VirtualPad.new()
	pad.name = "VirtualPad"
	pad.bottom_margin = bar_h()
	add_child(pad)
	_build_taskbar()
	_taskbar.visible = not PedroEdition.play()

	audio = PedroAudio.new()
	audio.name = "Audio"
	add_child(audio)
	audio.setup_buses(AppRegistry.all().map(func(a): return a.app_info().id))
	for app in AppRegistry.all():
		if app.app_info().get("audio_spectrum", false):
			audio.add_spectrum(PedroAudio.app_bus(app.app_info().id))

	world = PedroWorld.new()
	world.name = "World"
	add_child(world)
	world.setup(self, fx_layer)
	mission_bg.world = world
	PedroShadow.load_setting()
	wallpaper.set_world(world)
	if not wallpaper.apply(PedroSettings.get_value("ui", "papel", {"tipo": "tema"})):
		PedroSettings.set_value("ui", "papel", {"tipo": "tema"})

	net = PedroNet.new()
	net.name = "Net"
	add_child(net)
	if not PedroWeb.is_web():     # o navegador não deixa usar UDP
		net.start()
	world.net = net
	net.object_received.connect(world.receive_object)
	world.setup_coop()
	world.coop.invited.connect(_on_coop_invite)
	world.coop.join_requested.connect(_on_coop_join)
	if not PedroEdition.play():   # na Play quem atualiza é a própria loja
		updater = PedroUpdate.new()
		updater.name = "Atualizacao"
		updater.desktop = self
		add_child(updater)
	net.link_requested.connect(_on_link_requested)
	net.linked.connect(func(_id, _side): PedroAudio.play_event("conectar"))

	icons_layer.visible = not PedroEdition.play()   # Play: sem desktop (presentes e drops de "sem desktop")
	if not PedroEdition.play():
		for app in AppRegistry.all():
			_add_icon(app, app.app_info(), Vector2.ZERO)
	layout_icons()

	set_ui_scale(PedroSettings.get_value("ui", "scale", PedroSettings.default_scale()))
	set_pad_mode(PedroSettings.get_value("ui", "pad", "auto"))
	resized.connect(_on_resized)
	if restore_session:
		load_session.call_deferred()
	if PedroEdition.play():
		_open_play.call_deferred()
	if PedroWeb.is_web() and show_boot:
		# o navegador só libera o som depois de um toque
		var tap := TapToStart.new()
		tap.name = "ToqueParaLigar"
		add_child(tap)
		tap.started.connect(_power_on)
	else:
		_power_on()
	_update_rotate_hint.call_deferred()


## Edição Play: a Nave ocupa a tela toda, sem barra de tarefas.
func _open_play() -> void:
	_quiet = true
	var w := open_app(PedroEdition.APP)
	if w and not w.maximized:
		toggle_maximize(w)
	_quiet = false


## Altura da barra de tarefas (a edição Play não tem barra).
func bar_h() -> float:
	return 0.0 if PedroEdition.play() else float(TASKBAR_H)


## Música da abertura e tela de abertura (se estiver ligada).
func _power_on() -> void:
	PedroAudio.play_event("ligar")
	if PedroPerf.requested():
		var perf := PedroPerf.new()
		perf.desktop = self
		add_child(perf)
	if show_boot and PedroSettings.get_value("ui", "abertura", true):
		boot_screen = BootScreen.new()
		boot_screen.name = "Abertura"
		add_child(boot_screen)   # por cima de tudo, até da barra de tarefas


## Tela em pé: o jogo continua deitado, do maior tamanho que cabe na largura,
## centrado; sobram faixas em cima e embaixo (lugar para propaganda no futuro).
## Deitada: o jogo ocupa a tela toda, como antes.
var _portrait_fit := false
var _root_hooked := false
var _band_hooked := false

func _update_rotate_hint() -> void:
	var win := get_window()
	if win == null:
		return
	if not _root_hooked:
		_root_hooked = true
		# no navegador o aviso de "girou" nem sempre chega (ou chega antes do
		# tamanho novo): confere duas vezes por segundo (custa nada)
		var tm := Timer.new()
		tm.wait_time = 0.5
		tm.autostart = true
		tm.timeout.connect(_update_rotate_hint)
		add_child(tm)
	var ws := Vector2(DisplayServer.window_get_size())
	var portrait := ws.y > ws.x * 1.05
	if portrait == _portrait_fit:
		_layout_band()
		return
	_portrait_fit = portrait
	# Em pé, a tela toda é do Godot (EXPAND) e o jogo fica numa faixa deitada no
	# meio (_layout_band). As faixas pretas de cima e de baixo ficam livres
	# para o placar (o jogo desenha lá) e, no futuro, propaganda.
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	RenderingServer.set_default_clear_color(Color.BLACK)
	# força o Godot a refazer a escala agora (no navegador só refazia no próximo giro)
	var cs := win.content_scale_size
	win.content_scale_size = cs + Vector2i(1, 0)
	win.content_scale_size = cs
	_layout_band.call_deferred()


## Tela em pé: o jogo (este nó inteiro) numa faixa 16:9 no meio da altura;
## deitada: a tela toda, como antes.
func _layout_band() -> void:
	if not _band_hooked:
		_band_hooked = true
		get_viewport().size_changed.connect(_layout_band)
	var vr := get_viewport().get_visible_rect()
	if _portrait_fit:
		var bh := minf(vr.size.y, vr.size.x * 9.0 / 16.0)
		var want := Rect2(vr.position + Vector2(0, (vr.size.y - bh) / 2.0), Vector2(vr.size.x, bh))
		if get_global_rect().is_equal_approx(want) and anchor_right == 0.0:
			return
		set_anchors_preset(Control.PRESET_TOP_LEFT)
		position = want.position
		size = want.size
	elif anchor_right != 1.0 or anchor_bottom != 1.0 or position != Vector2.ZERO:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Retângulo (global) das faixas livres em cima e embaixo do jogo (tela em pé).
func band_bars() -> Array:
	if not _portrait_fit:
		return []
	var vr := get_viewport().get_visible_rect()
	var g := get_global_rect()
	return [Rect2(vr.position.x, vr.position.y, vr.size.x, g.position.y - vr.position.y),
		Rect2(vr.position.x, g.end.y, vr.size.x, vr.end.y - g.end.y)]



## Importar do aparelho pelo seletor do navegador (versão Web). Devolve false fora do
## navegador (aí o app usa o FileDialog). on_done recebe os caminhos que entraram.
func import_from_device(dest_dir: String, exts: PackedStringArray, accept: String, on_done: Callable) -> bool:
	var got: Array = []
	return PedroWeb.pick_files(accept, true,
		func(fname: String, data: PackedByteArray):
			var dest := PedroFS.import_bytes(fname, data, dest_dir, exts)
			if dest != "":
				got.append(dest),
		func(_count: int): on_done.call(got))


# ---------------------------------------------------------------- escala

## `remember` = false: zoom só de passagem (a missão usa o dela e devolve o do sistema).
## Convite para jogar em dupla: aparece em qualquer tela.
## Anfitrião: alguém pediu para entrar na sala (dá para aceitar no meio da
## missão). Sem resposta em 20 s: recusa sozinho.
func _on_coop_join(peer_id: String, who: String) -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Jogar junto"
	dlg.dialog_text = "%s quer entrar na sua sala (%d/%d).\nDeixar entrar?" % [who, world.coop.player_count(), PedroCoop.MAX_PLAYERS]
	dlg.ok_button_text = "Aceitar"
	dlg.cancel_button_text = "Recusar"
	var answered := [false]
	dlg.confirmed.connect(func():
		answered[0] = true
		world.coop.admit(peer_id, who)
		dlg.queue_free())
	dlg.canceled.connect(func():
		answered[0] = true
		world.coop.deny(peer_id)
		dlg.queue_free())
	add_child(dlg)
	dlg.popup_centered()
	get_tree().create_timer(20.0).timeout.connect(func():
		if not answered[0] and is_instance_valid(dlg):
			world.coop.deny(peer_id)
			dlg.queue_free())
	world.coop.ended.connect(func(_r):
		if is_instance_valid(dlg):
			dlg.queue_free(), CONNECT_ONE_SHOT)


func _on_coop_invite(peer_id: String, who: String) -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Jogar junto"
	var info: Dictionary = world.coop.invite_info.get(peer_id, {})
	var gkey := str(info.get("grupo", PedroGroups.BASE))
	var gname := str(info.get("gnome", "Grupo 1"))
	var need := not PedroGroups.installed(gkey)
	dlg.dialog_text = "%s chamou você para uma aventura no Jardim\n(%s).%s\nVamos?" % [who, gname,
		("\nVocê ainda não tem o %s: ele é baixado ao aceitar." % gname) if need else ""]
	dlg.ok_button_text = "Baixar e aceitar" if need else "Aceitar"
	dlg.cancel_button_text = "Recusar"
	dlg.confirmed.connect(func():
		dlg.queue_free()
		if need:
			var err: String = await PedroGroups.ensure(gkey, self)
			if err != "":
				world.coop.refuse(peer_id)
				world.coop.status.emit("Não deu para baixar o %s: %s." % [gname, err])
				return
		var w = open_app("nave")   # a nave precisa estar aberta para entrar na missão
		await get_tree().process_frame
		world.coop.accept(peer_id))
	dlg.canceled.connect(func():
		world.coop.refuse(peer_id)
		dlg.queue_free())
	add_child(dlg)
	dlg.popup_centered()
	# a dupla começou ou acabou por outro caminho (anfitrião desistiu, tempo
	# do convite esgotou): o convite some sozinho
	var close := func(_x = null):
		if is_instance_valid(dlg):
			dlg.queue_free()
	world.coop.started.connect(close, CONNECT_ONE_SHOT)
	world.coop.ended.connect(close, CONNECT_ONE_SHOT)


func set_ui_scale(f: float, remember := true) -> void:
	ui_scale = f
	get_tree().root.content_scale_factor = f
	if remember:
		PedroSettings.set_value("ui", "scale", f)
	if icons_layer:
		layout_icons.call_deferred()
	_refresh_menu()


func set_pad_mode(m: String) -> void:
	pad_mode = m
	PedroSettings.set_value("ui", "pad", m)
	_refresh_menu()
	if icons_layer:
		layout_icons()


func set_color_theme(name: String) -> void:
	if not PedroTheme.THEMES.has(name):
		return
	PedroTheme.current = name
	PedroSettings.set_value("ui", "theme", name)
	queue_redraw()
	for w in windows_layer.get_children():
		w.queue_redraw()
	for icon in icons_layer.get_children():
		icon.queue_redraw()
	_refresh_menu()


func cycle_theme() -> void:
	var names := PedroTheme.names()
	set_color_theme(names[(names.find(PedroTheme.current) + 1) % names.size()])


func cycle_pad_mode() -> void:
	var modes := ["auto", "ligado", "desligado"]
	set_pad_mode(modes[(modes.find(pad_mode) + 1) % modes.size()])


## O controle aparece quando o app ativo pede (nave) ou a nave está voando.
func _update_pad() -> void:
	var enabled: bool = pad_enabled()
	var wanted: bool = world.is_ship_flying() or (is_instance_valid(active_window) and active_window.content.has_method("wants_pad") and active_window.content.wants_pad())
	if world.is_ship_flying() and world.touch_mode():
		wanted = false   # voando no toque: o dedo arrasta a nave de qualquer lugar
	pad.visible = enabled and wanted


func cycle_ui_scale() -> void:
	var scales := PedroSettings.SCALES
	var idx := scales.find(ui_scale)
	set_ui_scale(scales[(idx + 1) % scales.size()])


## Ícones em colunas: quando não cabem na altura, começam outra coluna.
func layout_icons() -> void:
	# Grade em colunas. Com o controle na tela ligado, pula as casas que ficam
	# embaixo do direcional ou do FOGO (senão o ícone não recebe o toque).
	# Se não couber (muitos apps, zoom grande), os ícones diminuem até caber.
	# Ícones que a pessoa arrastou guardam a casa (coluna, linha) e voltam para ela.
	var area := work_area()
	var blocked: Array[Rect2] = []
	if pad_enabled():
		blocked = [pad.stick_rect(), pad.fire_rect()]
	var icons := icons_layer.get_children()
	var k := 1.0
	var grid: Dictionary = {}
	for kk in ICON_SCALES:
		k = kk
		grid = _icon_grid(area, blocked, k)
		if grid.free.size() >= icons.size():
			break
	_icon_k = k
	_icon_cells = grid
	var saved: Dictionary = PedroSettings.get_value("ui", "icones", {})
	var taken := {}
	var place := {}
	for ic in icons:
		var want = saved.get(ic.app_id)
		if want is Array and want.size() == 2:
			var key := "%d,%d" % [int(want[0]), int(want[1])]
			if grid.pos.has(key) and key in grid.free and not taken.has(key):
				taken[key] = true
				place[ic] = key
	# o resto: casas livres em ordem; depois as embaixo do controle; por último sobrepõe
	var order: Array = grid.free.duplicate()
	for key in grid.all:
		if not key in order:
			order.append(key)
	var i := 0
	for ic in icons:
		if place.has(ic):
			continue
		var key := ""
		while i < order.size() and taken.has(order[i]):
			i += 1
		if i < order.size():
			key = order[i]
			taken[key] = true
		elif not order.is_empty():
			key = order[icons.find(ic) % order.size()]
		place[ic] = key
	for ic in icons:
		ic.set_base_scale(k)
		var p: Vector2 = grid.pos.get(place[ic], Vector2(12, 12))
		# o ícone encolhe em volta do centro: ajusta para o canto ficar na casa
		ic.position = p - DesktopIcon.SIZE * (1.0 - k) / 2.0
		ic.set_meta("casa", place[ic])


var _icon_k := 1.0
var _icon_cells: Dictionary = {}


## Ícone solto depois de arrastar: vai para a casa mais perto; se tinha outro lá,
## os dois trocam. Grava as casas de todos (ficam onde a pessoa deixou).
func icon_dropped(icon: DesktopIcon, global_center: Vector2) -> void:
	if _icon_cells.is_empty():
		layout_icons()
	var local := icons_layer.get_global_transform().affine_inverse() * global_center
	var half := DesktopIcon.SIZE * _icon_k / 2.0
	var best := ""
	var best_d := INF
	for key in _icon_cells.free:
		var d: float = (_icon_cells.pos[key] + half).distance_to(local)
		if d < best_d:
			best_d = d
			best = key
	if best == "":
		layout_icons()
		return
	var from: String = icon.get_meta("casa", "")
	var saved: Dictionary = {}
	for ic in icons_layer.get_children():
		var key: String = ic.get_meta("casa", "")
		if key != "":
			var parts := key.split(",")
			saved[ic.app_id] = [int(parts[0]), int(parts[1])]
	for ic in icons_layer.get_children():
		if ic != icon and ic.get_meta("casa", "") == best:
			if from != "":
				var parts := from.split(",")
				saved[ic.app_id] = [int(parts[0]), int(parts[1])]
			else:
				saved.erase(ic.app_id)
	var bp := best.split(",")
	saved[icon.app_id] = [int(bp[0]), int(bp[1])]
	PedroSettings.set_value("ui", "icones", saved)
	layout_icons()
	PedroAudio.play("bip", global_center, "Sistema", 1.3, -10.0)


## Volta todos os ícones para a arrumação automática.
func reset_icon_positions() -> void:
	PedroSettings.set_value("ui", "icones", {})
	layout_icons()


## Casas da grade para ícones no tamanho k: {pos: {"c,r": Vector2}, free: [...], all: [...]}.
func _icon_grid(area: Rect2, blocked: Array[Rect2], k: float) -> Dictionary:
	var pos := {}
	var free_cells: Array = []
	var all_cells: Array = []
	var cell_size := DesktopIcon.SIZE * k
	var step := Vector2(100, ICON_STEP) * k
	var col := 0
	while 12 + col * step.x + cell_size.x <= area.end.x:
		var row := 0
		while 12 + row * step.y + cell_size.y <= area.end.y:
			var cell := Vector2(12 + col * step.x, 12 + row * step.y)
			var key := "%d,%d" % [col, row]
			pos[key] = cell
			all_cells.append(key)
			var r := Rect2(cell, cell_size)
			if blocked.all(func(b): return not r.intersects(b)):
				free_cells.append(key)
			row += 1
		col += 1
	return {"pos": pos, "free": free_cells, "all": all_cells}


## O controle na tela pode aparecer neste aparelho? (modo sim, ou auto em tela de toque)
func pad_enabled() -> bool:
	if PedroEdition.play():
		return false   # na Nave da Play se pilota arrastando o dedo
	return pad_mode == "ligado" or (pad_mode == "auto" and DisplayServer.is_touchscreen_available())


func _on_resized() -> void:
	_update_rotate_hint()
	queue_redraw()
	layout_icons()
	for w in windows_layer.get_children():
		fit_window(w)


# ---------------------------------------------------------------- apps

func open_app(app_id: String) -> PedroWindow:
	if _open.has(app_id):
		focus_window(_open[app_id])
		return _open[app_id]
	var app := AppRegistry.find(app_id)
	if app == null:
		return null
	var info: Dictionary = app.app_info()
	var w := PedroWindow.new()
	w.manager = self
	w.app_id = app_id
	w.setup(info.title, info.size, info.interaction)
	# app de pacote sem a permissão "world": fica fora do World, sem poder mudar
	var m := AppRegistry.manifest(app_id)
	if not m.is_empty() and not "world" in m.get("permissoes", []):
		w.interaction = PedroWorld.Interaction.NONE
		w.interaction_locked = true
	var content: Control = app.new()
	if content.has_method("pedro_init"):
		content.pedro_init(world, w, self)
	w.set_content(content)
	w.position = _spawn_position(w.size)
	windows_layer.add_child(w)
	fit_window(w)
	w.closed.connect(_on_window_closed.bind(app_id, w))
	w.minimize_requested.connect(minimize_window.bind(w))
	w.maximize_requested.connect(toggle_maximize.bind(w))
	w.undo_requested.connect(undo_window.bind(w))
	w.damaged.connect(_on_window_damaged.bind(w))
	w.state_changed.connect(refresh_taskbar)
	if content.has_signal("pedro_changed"):
		content.pedro_changed.connect(_on_app_changed.bind(w))
	_open[app_id] = w
	_add_task_button(w)
	focus_window(w)
	if not _quiet:
		PedroAudio.play_event("abrir_janela")
	return w


## Conteúdo (o app) de uma janela aberta, ou null.
func get_app_content(app_id: String) -> Control:
	return _open[app_id].content if _open.has(app_id) else null


## Abre um arquivo do PedroFS no app que declara a extensão ("opens").
func open_file(path: String) -> bool:
	var app := AppRegistry.app_for_extension(path.get_extension())
	if app == null:
		PedroAudio.play_event("erro")
		return false
	var w := open_app(app.app_info().id)
	if w and w.content.has_method("open_file"):
		w.content.open_file(path)
		return true
	return false


## Um arquivo/pasta mudou de nome: apps com ele aberto atualizam o caminho.
func file_renamed(old_path: String, new_path: String) -> void:
	for w in _open.values():
		if w.content.has_method("on_file_renamed"):
			w.content.on_file_renamed(old_path, new_path)


func close_all() -> void:
	if not _open.is_empty():
		PedroAudio.play_event("fechar_janela")
	_quiet = true
	for w in _open.values():
		w.closed.emit()
	_quiet = false


## Desligar: toca o som de desligar, salva a sessão e fecha o PedroOS.
func shutdown() -> void:
	save_session()
	var dur := PedroAudio.play_event("desligar")
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	var tw := create_tween()
	tw.tween_property(veil, "color", Color(0, 0, 0, 1), maxf(dur, 0.5))
	if PedroWeb.is_web():
		# no navegador não há como fechar a aba: fica desligado, um toque liga de novo
		tw.tween_callback(func():
			var off := TapToStart.new()
			off.message = "Desligado. Toque para ligar de novo"
			add_child(off)
			off.started.connect(PedroWeb.reload_page))
	else:
		tw.tween_callback(get_tree().quit)


## 1ª janela à esquerda, 2ª no canto oposto, demais em cascata.
func _spawn_position(sz: Vector2) -> Vector2:
	var area := work_area()
	var n := windows_layer.get_child_count()
	match n:
		0:
			return Vector2(110, 20)
		1:
			return area.end - sz - Vector2(20, 20)
		_:
			return Vector2(130 + n * 30, 30 + n * 30)


func _on_window_closed(app_id: String, w: PedroWindow) -> void:
	if PedroEdition.play() and app_id == PedroEdition.APP:
		save_session()
		get_tree().quit()   # fechar a Nave fecha o app
		return
	if not _quiet:
		PedroAudio.play_event("fechar_janela")
	_open.erase(app_id)
	if _task_buttons.has(w):
		_task_buttons[w].queue_free()
		_task_buttons.erase(w)
	windows_layer.remove_child(w)
	w.queue_free()
	if active_window == w:
		active_window = null
		_focus_topmost()
	refresh_taskbar()


# ---------------------------------------------------------------- janelas

## Área útil do desktop (sem a barra de tarefas), em coordenadas locais.
func work_area() -> Rect2:
	if PedroEdition.play():
		return PedroEdition.safe_rect(Rect2(Vector2.ZERO, size))   # longe do entalhe da câmera
	return Rect2(Vector2.ZERO, size - Vector2(0, bar_h()))


## Garante que a janela cabe na tela: encolhe se precisar e volta ao tamanho
## preferido quando há espaço.
func fit_window(w: PedroWindow) -> void:
	var area := work_area()
	if w.maximized:
		w.position = area.position
		w.set_window_size(area.size)
		return
	var max_sz := (area.size - Vector2(8, 8)).max(Vector2(200, 150))
	w.set_window_size(w.preferred_size.min(max_sz))
	w.position = w.position.clamp(area.position, (area.end - w.size).max(area.position))


func focus_window(w: PedroWindow) -> void:
	if w.minimized and world and world.get("_desk_hidden"):
		return   # missão em andamento: as janelas ficam escondidas (senão cobrem o jardim)
	if w.minimized:
		if not _quiet:
			PedroAudio.play_event("maximizar")   # janela voltando
		w.minimized = false
		w.visible = true
		fit_window(w)
	if is_instance_valid(active_window):
		active_window.active = false
	active_window = w
	w.active = true
	w.move_to_front()
	if w.content.has_method("on_window_focused"):
		w.content.on_window_focused()
	refresh_taskbar()


func minimize_window(w: PedroWindow) -> void:
	if PedroEdition.play() and not _quiet:
		return   # sem barra de tarefas, não teria como voltar
	if not _quiet:
		PedroAudio.play_event("minimizar")
	w.minimized = true
	w.visible = false
	if active_window == w:
		w.active = false
		active_window = null
		_focus_topmost()
	refresh_taskbar()


func restore_window(w: PedroWindow) -> void:
	focus_window(w)   # focar uma janela minimizada a restaura


func toggle_maximize(w: PedroWindow) -> void:
	if PedroEdition.play() and w.maximized:
		return   # a Nave fica sempre em tela cheia
	if not _quiet:
		PedroAudio.play_event("minimizar" if w.maximized else "maximizar")   # encolher / crescer
	if w.maximized:
		w.maximized = false
		w.preferred_size = w.restore_rect.size
		w.position = w.restore_rect.position
	else:
		w.restore_rect = Rect2(w.position, w.preferred_size)
		w.maximized = true
	fit_window(w)
	if w != active_window:
		focus_window(w)
	refresh_taskbar()


func _focus_topmost() -> void:
	var visible_windows := get_windows_topmost_first()
	if not visible_windows.is_empty():
		focus_window(visible_windows[0])


# ---------------------------------------------------------------- rede

## Outro PedroOS quer se ligar: avisa e abre o app Rede para aceitar ou recusar.
func _on_link_requested(_peer_id: String, _side: String) -> void:
	PedroAudio.play_event("aviso")
	open_app("rede")


# ---------------------------------------------------------------- desfazer

## Histórico único do desfazer: cada item é {"w": janela, "type": "app" | "frame"}.
##  - "app":   mudança dentro do app (texto, visor...) -> content.pedro_undo()
##  - "frame": estrago na própria janela (empurrão, queimadura) -> w.undo_damage()

func _on_app_changed(w: PedroWindow) -> void:
	if not _undoing:
		_undo_order.append({"w": w, "type": "app"})
		if _undo_order.size() > 400:
			_undo_order.pop_front()


func _on_window_damaged(w: PedroWindow) -> void:
	if not _undoing:
		_undo_order.append({"w": w, "type": "frame"})
		if _undo_order.size() > 400:
			_undo_order.pop_front()


func _undo_entry(e: Dictionary) -> bool:
	var w = e.w
	if not is_instance_valid(w) or not w.is_inside_tree():
		return false
	_undoing = true
	var done := false
	if e.type == "frame":
		if w.can_undo_damage():
			w.undo_damage()
			done = true
	elif w.content.has_method("pedro_undo"):
		if not w.content.has_method("pedro_can_undo") or w.content.pedro_can_undo():
			w.content.pedro_undo()
			done = true
	_undoing = false
	return done


## Desfaz a última mudança desta janela (seta na barra de título).
func undo_window(w: PedroWindow) -> bool:
	for i in range(_undo_order.size() - 1, -1, -1):
		if _undo_order[i].w == w:
			var e: Dictionary = _undo_order[i]
			_undo_order.remove_at(i)
			if _undo_entry(e):
				return true
	# nada registrado (ex.: mudança antiga): tenta o desfazer do próprio app
	return _undo_entry({"w": w, "type": "app"})


## Desfaz a última mudança feita em qualquer lugar (seta na barra de tarefas).
func undo_global() -> bool:
	while not _undo_order.is_empty():
		if _undo_entry(_undo_order.pop_back()):
			return true
	return false


# ---------------------------------------------------------------- barra de tarefas

func _add_task_button(w: PedroWindow) -> void:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.custom_minimum_size = Vector2(110, 30)
	b.text = w.title
	b.pressed.connect(_on_task_pressed.bind(w))
	_tasks.add_child(b)
	_task_buttons[w] = b


## Clique na barra: minimizada -> restaura; ativa -> minimiza; outra -> foca.
func _on_task_pressed(w: PedroWindow) -> void:
	if w.minimized:
		restore_window(w)
	elif w == active_window:
		minimize_window(w)
	else:
		focus_window(w)


func refresh_taskbar() -> void:
	for w in _task_buttons:
		var b: Button = _task_buttons[w]
		b.text = w.title
		b.set_pressed_no_signal(w == active_window and not w.minimized)
		b.modulate = Color(1, 1, 1, 0.55) if w.minimized else Color.WHITE


## Janelas visíveis (não minimizadas), da mais alta para a mais baixa.
func get_windows_topmost_first() -> Array:
	var arr := []
	for w in windows_layer.get_children():
		if w.visible:
			arr.push_front(w)
	return arr


## Ícones que estão na tela (escondidos na missão não contam: nem acertam,
## nem viram comida).
func get_icons() -> Array:
	return icons_layer.get_children() if icons_layer.visible else []


func _input(event: InputEvent) -> void:
	# Qualquer clique dentro de uma janela traz ela para frente.
	if event is InputEventMouseButton and event.pressed:
		var pt: Vector2 = get_global_mouse_position()
		if pad.covers(pt):
			return
		for w in get_windows_topmost_first():
			if w.get_global_rect().has_point(pt):
				if w != active_window:
					focus_window(w)
				return


## Botão direito ou dedo parado no fundo do desktop: menu do desktop.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			open_ctx_menu(event.global_position)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_lp_pos = event.global_position if event.pressed else Vector2.INF
			_lp_t = 0.0
	elif event is InputEventMouseMotion and _lp_pos != Vector2.INF:
		if event.global_position.distance_to(_lp_pos) > 14.0:
			_lp_pos = Vector2.INF


func _process(delta: float) -> void:
	if _lp_pos != Vector2.INF:
		_lp_t += delta
		if _lp_t >= LONG_PRESS:
			var at := _lp_pos
			_lp_pos = Vector2.INF
			if not world.is_ship_flying():
				open_ctx_menu(at)
	_clock.text = Time.get_time_string_from_system().substr(0, 5)
	_clock.position = Vector2(_taskbar.size.x - 60, 8)
	_update_pad()
	_autosave_t += delta
	if _autosave_t >= AUTOSAVE_EVERY:
		_autosave_t = 0.0
		save_session()


func _notification(what: int) -> void:
	# Nave da Play: o voltar do Android pergunta antes de sair
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and PedroEdition.play() and is_node_ready():
		PedroEdition.ask_quit(self)
		return
	# fechar o app ou mandar para segundo plano no Android: salva na hora
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_node_ready():
			save_session()


# ---------------------------------------------------------------- sessão

func session_data() -> Dictionary:
	var wins := []
	for w in windows_layer.get_children():
		var app_id := ""
		for id in _open:
			if _open[id] == w:
				app_id = id
		var rr: Rect2 = w.restore_rect
		var e := {
			"id": app_id,
			"pos": [w.position.x, w.position.y],
			"size": [w.preferred_size.x, w.preferred_size.y],
			"max": w.maximized, "min": w.minimized, "inter": w.interaction,
			"restore": [rr.position.x, rr.position.y, rr.size.x, rr.size.y],
		}
		if w.content.has_method("pedro_save_state"):
			e["state"] = w.content.pedro_save_state()
		wins.append(e)
	var active_id := ""
	for id in _open:
		if _open[id] == active_window:
			active_id = id
	return {"version": 1, "windows": wins, "active": active_id}


## Grava a sessão só se algo mudou desde a última vez.
func save_session() -> void:
	var json := JSON.stringify(session_data())
	if json == _last_session:
		return
	_last_session = json
	var f := FileAccess.open(SESSION_PATH, FileAccess.WRITE)
	if f:
		f.store_string(json)


## Reabre as janelas como estavam (ordem, lugar, tamanho, estado dos apps).
func load_session() -> void:
	if not FileAccess.file_exists(SESSION_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SESSION_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	_quiet = true
	for e in data.get("windows", []):
		var w := open_app(str(e.get("id", "")))
		if w == null:
			continue
		var sz: Array = e.get("size", [w.preferred_size.x, w.preferred_size.y])
		w.preferred_size = Vector2(sz[0], sz[1])
		var pos: Array = e.get("pos", [w.position.x, w.position.y])
		w.position = Vector2(pos[0], pos[1])
		w.interaction = int(e.get("inter", w.interaction))
		var rr: Array = e.get("restore", [0, 0, 0, 0])
		w.restore_rect = Rect2(rr[0], rr[1], rr[2], rr[3])
		w.maximized = bool(e.get("max", false))
		fit_window(w)
		if e.has("state") and w.content.has_method("pedro_load_state"):
			w.content.pedro_load_state(e.state)
		if e.get("min", false):
			minimize_window(w)
	var active_id: String = data.get("active", "")
	if _open.has(active_id) and not _open[active_id].minimized:
		focus_window(_open[active_id])
	_quiet = false
	_undo_order.clear()   # a sessão restaurada é o ponto de partida
	_last_session = JSON.stringify(session_data())


# ---------------------------------------------------------------- menu iniciar

func _fill_menu() -> void:
	_menu.clear()
	var i := 0
	for app in AppRegistry.all():
		_menu.add_item("Abrir " + app.app_info().title, Menu.APP_BASE + i)
		i += 1
	_menu.add_separator()
	_menu.add_item("Configurações", Menu.SETTINGS)
	_quick.clear()
	_quick.add_item("Tema", Menu.THEME)
	_quick.add_item("Escala", Menu.SCALE)
	_quick.add_item("Controle na tela", Menu.PAD)
	_quick.add_item("Abertura", Menu.BOOT)
	_quick.add_item("Atraso do som", Menu.SOUND_DELAY)
	_quick.add_item("Ver abertura agora", Menu.BOOT_NOW)
	_quick.add_item("Atualização automática", Menu.UPDATE_AUTO)
	_quick.add_item("Procurar atualização", Menu.UPDATE_CHECK)
	_menu.add_submenu_node_item("Ajustes rápidos", _quick)
	_menu.add_item("Arrumar ícones", Menu.ICONS_RESET)
	_menu.add_separator()
	_menu.add_item("Fechar todas as janelas", Menu.CLOSE_ALL)
	_menu.add_item("Desligar", Menu.SHUTDOWN)
	_refresh_menu()


## Depois de instalar/remover apps: ícones, menu, canais de som e janelas.
func refresh_apps() -> void:
	var ids := []
	for app in AppRegistry.all():
		ids.append(app.app_info().id)
	audio.setup_buses(ids)
	for app in AppRegistry.all():
		if app.app_info().get("audio_spectrum", false):
			audio.add_spectrum(PedroAudio.app_bus(app.app_info().id))
	# fecha janelas de apps que saíram
	for id in _open.keys():
		if not id in ids:
			_open[id].closed.emit()
	# ícones: tira os que saíram, põe os novos
	var have := {}
	for icon in icons_layer.get_children():
		if icon.app_id in ids:
			have[icon.app_id] = true
		else:
			icons_layer.remove_child(icon)
			icon.queue_free()
	for app in AppRegistry.all():
		if not have.has(app.app_info().id):
			_add_icon(app, app.app_info(), Vector2.ZERO)
	layout_icons()
	_fill_menu()


func _refresh_menu() -> void:
	if _menu == null or _quick == null:
		return
	var pad_txt: String = {"auto": "auto", "ligado": "sim", "desligado": "não"}[pad_mode]
	_quick.set_item_text(_quick.get_item_index(Menu.THEME), "Tema: " + PedroTheme.current)
	_quick.set_item_text(_quick.get_item_index(Menu.SCALE), "Escala: %d%%" % roundi(ui_scale * 100.0))
	_quick.set_item_text(_quick.get_item_index(Menu.PAD), "Controle na tela: " + pad_txt)
	_quick.set_item_text(_quick.get_item_index(Menu.BOOT), "Abertura ao ligar: " + ("sim" if PedroSettings.get_value("ui", "abertura", true) else "não"))
	_quick.set_item_text(_quick.get_item_index(Menu.UPDATE_AUTO), "Atualização automática: " + ("sim" if PedroUpdate.auto() else "não"))
	_quick.set_item_text(_quick.get_item_index(Menu.UPDATE_CHECK), "Procurar atualização (versão %s)" % PedroUpdate.VERSION)
	_quick.set_item_text(_quick.get_item_index(Menu.SOUND_DELAY), "Atraso do som (abertura): %s s" % String.num(BootScreen.manual_delay(), 2).replace(".", ","))


## Próximo valor do ajuste "Atraso do som" (0 → 0,1 → ... → 2 → 0).
func cycle_sound_delay() -> void:
	var cur := BootScreen.manual_delay()
	var vals := BootScreen.DELAYS
	var i := 0
	while i < vals.size() and vals[i] <= cur + 0.001:
		i += 1
	PedroSettings.set_value("som", "atraso", vals[i] if i < vals.size() else vals[0])
	_refresh_menu()


## Mostra a abertura de novo (para acertar o atraso do som no olho).
func show_boot_now() -> void:
	if is_instance_valid(boot_screen):
		return
	PedroAudio.play_event("ligar")
	boot_screen = BootScreen.new()
	boot_screen.name = "Abertura"
	add_child(boot_screen)


func open_menu() -> void:
	_refresh_menu()
	_menu.reset_size()
	var at := _start_btn.get_global_rect().position - Vector2(0, _menu.size.y + 4)
	_menu.popup(Rect2i(Vector2i(at.maxf(0.0)), Vector2i.ZERO))


func _on_menu(id: int) -> void:
	match id:
		Menu.THEME:
			cycle_theme()
		Menu.SCALE:
			cycle_ui_scale()
		Menu.PAD:
			cycle_pad_mode()
		Menu.BOOT:
			PedroSettings.set_value("ui", "abertura", not PedroSettings.get_value("ui", "abertura", true))
			_refresh_menu()
		Menu.SOUND_DELAY:
			cycle_sound_delay()
		Menu.UPDATE_AUTO:
			PedroUpdate.set_auto(not PedroUpdate.auto())
			_refresh_menu()
		Menu.UPDATE_CHECK:
			_menu.hide()
			_quick.hide()
			if updater:
				updater.check(true)
		Menu.ICONS_RESET:
			_menu.hide()
			reset_icon_positions()
		Menu.SETTINGS:
			_menu.hide()
			open_settings()
		Menu.BOOT_NOW:
			_menu.hide()
			_quick.hide()
			show_boot_now()
		Menu.CLOSE_ALL:
			_menu.hide()
			close_all()
		Menu.SHUTDOWN:
			_menu.hide()
			shutdown()
		_:
			if id >= Menu.APP_BASE:
				_menu.hide()
				open_app(AppRegistry.all()[id - Menu.APP_BASE].app_info().id)


# ---------------------------------------------------------------- menu do desktop

func _build_ctx_menu() -> void:
	ctx_menu = PopupMenu.new()
	ctx_menu.name = "MenuDesktop"
	ctx_menu.id_pressed.connect(_on_ctx)
	add_child(ctx_menu)
	_ctx_wall = PopupMenu.new()
	_ctx_wall.name = "PapelDeParede"
	_ctx_wall.id_pressed.connect(_on_ctx)
	ctx_menu.add_child(_ctx_wall)


func _fill_ctx_menu() -> void:
	ctx_menu.clear()
	_ctx_wall.clear()
	var cur: Dictionary = wallpaper.spec
	_ctx_wall.add_radio_check_item("Cores do tema", Ctx.WALL_THEME)
	_ctx_wall.set_item_checked(0, cur.tipo == "tema")
	for i in PedroWallpaper.ANIMATED.size():
		var a: Array = PedroWallpaper.ANIMATED[i]
		_ctx_wall.add_radio_check_item(a[1] + " (animado)", Ctx.WALL_ANIM + i)
		_ctx_wall.set_item_checked(_ctx_wall.item_count - 1, cur.tipo == "animado" and cur.get("valor", "") == a[0])
	var imgs := wallpaper_images()
	if not imgs.is_empty():
		_ctx_wall.add_separator()
		for i in mini(imgs.size(), 8):
			_ctx_wall.add_radio_check_item(imgs[i].get_file(), Ctx.WALL_PICK + i)
			_ctx_wall.set_item_checked(_ctx_wall.item_count - 1, cur.tipo == "imagem" and cur.get("valor", "") == imgs[i])
	_ctx_wall.add_separator()
	_ctx_wall.add_item("Escolher ou importar imagem...", Ctx.WALL_IMAGE)
	ctx_menu.add_submenu_node_item("Papel de parede", _ctx_wall)
	ctx_menu.add_item("Configurações", Ctx.SETTINGS)
	if AppRegistry.find("shell") != null:
		ctx_menu.add_item("Abrir terminal", Ctx.TERMINAL)
	else:
		ctx_menu.add_item("Instalar terminal (PedroStore)", Ctx.TERMINAL)
	ctx_menu.add_item("Novo arquivo de texto", Ctx.NEW_TEXT)
	ctx_menu.add_item("Abrir Arquivos", Ctx.FILES)
	ctx_menu.add_item("Arrumar ícones", Ctx.ICONS)
	ctx_menu.add_separator()
	ctx_menu.add_item("Sobre o PedroOS", Ctx.ABOUT)


## Imagens de /Imagens que podem virar papel de parede.
func wallpaper_images() -> Array:
	var out := []
	for it in PedroFS.list("/Imagens"):
		if not it.is_dir and it.name.get_extension().to_lower() in PedroWallpaper.IMAGE_EXTS:
			out.append("/Imagens/" + it.name)
	return out


func open_ctx_menu(global_pt: Vector2) -> void:
	if PedroEdition.play():
		return
	_fill_ctx_menu()
	ctx_menu.reset_size()
	var at := global_pt
	var lim := get_viewport_rect().size - Vector2(ctx_menu.size)
	ctx_menu.popup(Rect2i(Vector2i(at.clamp(Vector2.ZERO, lim.maxf(0.0))), Vector2i.ZERO))
	PedroAudio.play("clique", Vector2.INF)


func _on_ctx(id: int) -> void:
	ctx_menu.hide()
	match id:
		Ctx.SETTINGS:
			open_settings()
		Ctx.ABOUT:
			open_settings("Sistema")
		Ctx.TERMINAL:
			if AppRegistry.find("shell") != null:
				open_app("shell")
			else:
				var w := open_app("loja")
				if w and w.content.has_method("select_app"):
					w.content.select_app("shell")
		Ctx.NEW_TEXT:
			new_text_file()
		Ctx.FILES:
			open_app("arquivos")
		Ctx.ICONS:
			reset_icon_positions()
		Ctx.WALL_THEME:
			set_wallpaper({"tipo": "tema"})
		Ctx.WALL_IMAGE:
			open_settings("Aparência")
		_:
			if id >= Ctx.WALL_PICK:
				var imgs := wallpaper_images()
				if id - Ctx.WALL_PICK < imgs.size():
					set_wallpaper({"tipo": "imagem", "valor": imgs[id - Ctx.WALL_PICK]})
			elif id >= Ctx.WALL_ANIM:
				set_wallpaper({"tipo": "animado", "valor": PedroWallpaper.ANIMATED[id - Ctx.WALL_ANIM][0]})


## Troca e guarda o papel de parede. Devolve false se a imagem não abriu.
func set_wallpaper(spec: Dictionary) -> bool:
	var ok := wallpaper.apply(spec)
	PedroSettings.set_value("ui", "papel", wallpaper.spec)
	queue_redraw()
	if not ok:
		PedroAudio.play_event("erro")
	return ok


## Cria /Documentos/Novo texto.txt (ou "Novo texto 2"...) e abre no Editor.
func new_text_file() -> String:
	if not PedroFS.exists("/Documentos"):
		PedroFS.make_dir("/Documentos")
	var path := PedroFS.join("/Documentos", PedroFS.unique_name("/Documentos", "Novo texto", ".txt"))
	PedroFS.write_text(path, "")
	open_file(path)
	return path


## Abre (ou traz para frente) o app Configurações, numa seção.
func open_settings(section := "") -> PedroWindow:
	var w := open_app("config")
	if w and section != "" and w.content.has_method("show_section"):
		w.content.show_section(section)
	return w


# ---------------------------------------------------------------- construção

func _make_layer(n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _add_icon(app: Script, info: Dictionary, pos: Vector2) -> void:
	var icon := DesktopIcon.new()
	icon.app_id = info.id
	icon.title = info.get("icon_label", info.title)
	icon.app_script = app
	icon.position = pos
	icon.opened.connect(open_app)
	icon.dropped.connect(icon_dropped)
	icons_layer.add_child(icon)


func _build_taskbar() -> void:
	_taskbar = Panel.new()
	_taskbar.name = "Taskbar"
	_taskbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_taskbar.offset_top = -TASKBAR_H
	_taskbar.offset_bottom = 0
	add_child(_taskbar)
	_start_btn = Button.new()
	_start_btn.text = "PedroOS"
	_start_btn.focus_mode = Control.FOCUS_NONE
	_start_btn.position = Vector2(4, 3)
	_start_btn.size = Vector2(84, 30)
	_start_btn.pressed.connect(open_menu)
	_taskbar.add_child(_start_btn)
	_menu = PopupMenu.new()
	_menu.hide_on_item_selection = false   # Tema/Escala/Controle ciclam sem fechar
	_menu.id_pressed.connect(_on_menu)
	add_child(_menu)
	_quick = PopupMenu.new()
	_quick.name = "AjustesRapidos"
	_quick.hide_on_item_selection = false
	_quick.id_pressed.connect(_on_menu)
	_menu.add_child(_quick)
	_build_ctx_menu()
	_fill_menu()
	var undo := UndoIconButton.new()
	undo.custom_minimum_size = Vector2(36, 30)
	undo.position = Vector2(92, 3)
	undo.size = Vector2(36, 30)
	undo.tooltip_text = "Desfazer o último estrago (qualquer app)"
	undo.pressed.connect(undo_global)
	_taskbar.add_child(undo)
	_tasks = HBoxContainer.new()
	_tasks.position = Vector2(136, 3)
	_taskbar.add_child(_tasks)
	_clock = Label.new()
	_taskbar.add_child(_clock)


func _draw() -> void:
	if wallpaper and wallpaper.spec.get("tipo", "tema") != "tema":
		return   # o papel de parede cobre tudo
	var r := get_rect()
	var bands := 24
	for i in bands:
		var t := float(i) / bands
		var col := PedroTheme.c("bg_top").lerp(PedroTheme.c("bg_bottom"), t)
		draw_rect(Rect2(0, r.size.y * t, r.size.x, r.size.y / bands + 1.0), col)
	draw_string(ThemeDB.fallback_font, Vector2(r.size.x - 250, r.size.y - bar_h() - 24),
		"Jardim de Aventuras" if PedroEdition.play() else "PedroOS", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, PedroTheme.c("mark"))
