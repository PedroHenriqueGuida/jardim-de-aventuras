class_name PedroWorld
extends Node
## WORLD — espaço global compartilhado do PedroOS.
##
## Corpos globais (tiros, asteroides, a nave quando sai da janela) vivem aqui, em
## coordenadas do desktop, e não dentro de nenhum app. O World descobre o que
## foi atingido e chama on_world_hit(ponto_global, direcao) no Node atingido.
## O Node decide como reage. Nenhum app conhece o outro.
##
## Regras de participação (documento mestre, seção 7):
##  - Interaction da janela: NONE e LOCAL não são atingidas por corpos de outros
##    apps (o corpo passa por cima); WORLD é.
##  - Camadas: cada corpo tem uma camada (LAYER_*); a janela só aceita as camadas
##    presentes em world_mask.
##  - A janela de origem de um corpo nunca é atingida por ele.

enum Interaction {
	NONE,   ## não participa de interações externas
	LOCAL,  ## só interage dentro da própria janela
	WORLD,  ## pode ser atingido por corpos vindos de outros apps
}

## Jardim: o inseto do jogador fica um pouco menor lá no alto e maior embaixo.
const PLAYER_FAR := 0.85
const PLAYER_NEAR := 1.15
const LAYER_BULLET := 1
const LAYER_ROCK := 2
const LAYER_SHIP := 4
const LAYER_ALL := 7

const SUBSTEP := 6.0             ## px por subpasso (evita atravessar controles finos)
const BULLET_SPEED := 900.0
const ROCK_GRAVITY := 180.0
const SHIP_ACCEL := 1100.0
const SHIP_MAX_SPEED := 460.0
## No toque, arrastar o dedo em QUALQUER lugar da tela move a nave (como um
## trackpad): ela anda o mesmo tanto que o dedo, vezes este ganho.
const DRAG_GAIN := 1.35

var desktop          ## Desktop (fornece janelas, ícones e área útil)
var net: PedroNet    ## rede local (opcional): bordas ligadas a outros PedroOS
var fx_layer: Control
var _projectiles: Array = []
var _rocks: Array = []
var _explosions: Array = []
## Gotinhas que sobem quando a nave passa no mel, na teia ou na baba (vão no
## mesmo lote das fagulhas: quase nada de custo).
var _goo: Array = []
var _goo_spawn := 0.0
var _goo_sound := 0.0
var _goo_last := Vector2.INF
var _glyphs: Array = []          # partículas de texto (ex.: bits caindo)
var ship_state: Dictionary = {}  # nave voando pelo desktop (vazio = está em casa)
var _overlay: Control            # captura o ponteiro durante o voo
var _back_btn: Button
var _exit_guard_until := 0   ## até quando o botão Sair ignora toques (ms)
var _pointer_down := false
var _mouse_moved := false   # PC: mexeu o mouse nesta fase (aí o inseto segue)
var _drag := Vector2.ZERO       # quanto o dedo andou desde o último quadro
var _pointer_down_touch := false
var _got_screen_drag := false   # o aparelho manda ScreenDrag: ignora o mouse emulado
var mission: PedroMission = null ## modo Missão (fases, alienígenas, chefões)


func setup(p_desktop, p_fx_layer: Control) -> void:
	if OS.has_feature("web") and int(JavaScriptBridge.eval("window.jardimFraco ? 1 : 0", true)) == 1:
		weak_gpu = true
	elif OS.has_feature("mobile") and native_weak_gpu():
		weak_gpu = true   # app instalado: a mesma lista de placas fracas da página
	apply_perf_mode()
	desktop = p_desktop
	fx_layer = p_fx_layer
	fx_layer.draw.connect(func():
		var t0 := Time.get_ticks_usec() if prof_on else 0
		_on_fx_draw()
		if prof_on:
			prof["desenho_fx"] = int(prof.get("desenho_fx", 0)) + Time.get_ticks_usec() - t0)
	# sombra com o contorno de cada bicho: desenhada ANTES (atrás) do fx_layer
	_shadow = Node2D.new()
	_shadow.name = "Sombras"
	_shadow.show_behind_parent = true
	_shadow.draw.connect(func():
		var t0 := Time.get_ticks_usec() if prof_on else 0
		_on_shadow_draw()
		if prof_on:
			prof["desenho_sombra"] = int(prof.get("desenho_sombra", 0)) + Time.get_ticks_usec() - t0)
	fx_layer.add_child(_shadow)
	# Noite no Jardim: escuro por cima dos bichos e do cenário, com um buraco de
	# luz em volta de cada inseto (1 retângulo com shader; os tiros ficam por cima)
	_dark = ColorRect.new()
	_dark.name = "Escuro"
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dm := ShaderMaterial.new()
	dm.shader = _dark_shader()
	_dark.material = dm
	_dark.visible = false
	fx_layer.add_child(_dark)
	# lotes (MultiMesh): todos os tiros dos alienígenas num desenho só, idem as
	# fagulhas das explosões; por cima deles, o placar da Missão
	_glow_batch = _make_batch(_glow_tex())   # por baixo dos tiros
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_batch.material = add
	_shot_batch = _make_batch(_soft_dot())
	_part_batch = _make_batch(_square())
	glow_on = bool(PedroSettings.get_value("jogo", "brilho", true))
	# placar de cima e bombinhas em camadas próprias: cada uma com a sua
	# transparência (apagam quando algo passa por baixo)
	# tela em pé: pinta de preto as faixas de cima e de baixo (o cenário e o
	# capim da frente passam um pouco da faixa do jogo); o placar vai por cima
	_bars = Node2D.new()
	_bars.name = "FaixasPretas"
	_bars.draw.connect(func():
		var o := fx_layer.get_global_rect().position
		for r in desktop.band_bars() if desktop.has_method("band_bars") else []:
			_bars.draw_rect(Rect2((r as Rect2).position - o, (r as Rect2).size), Color.BLACK))
	fx_layer.add_child(_bars)
	_hud_top = Node2D.new()
	_hud_top.name = "PlacarDeCima"
	_hud_top.draw.connect(func():
		if mission != null and is_ship_flying():
			mission.draw_hud_top(_hud_top, fx_layer.get_global_rect().position))
	fx_layer.add_child(_hud_top)
	_hud_bombs = Node2D.new()
	_hud_bombs.name = "Bombinhas"
	_hud_bombs.draw.connect(func():
		if mission != null and is_ship_flying():
			mission.draw_hud_bombs(_hud_bombs, fx_layer.get_global_rect().position))
	fx_layer.add_child(_hud_bombs)
	_hud = Node2D.new()
	_hud.name = "Placar"
	_hud.draw.connect(_on_hud_draw)
	fx_layer.add_child(_hud)
	sprites = EnemySprites.new()
	sprites.name = "ImagensDosAlienigenas"
	add_child(sprites)

	_overlay = Control.new()
	_overlay.name = "FlightOverlay"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	_overlay.gui_input.connect(_on_overlay_input)
	fx_layer.add_child(_overlay)
	_back_btn = Button.new()
	_back_btn.text = "Voltar para a janela (Esc)"
	_back_btn.focus_mode = Control.FOCUS_NONE
	_back_btn.pressed.connect(func():
		# começo da fase: o botão Sair fica onde estava o VOAR! — ignora toques
		# nos primeiros segundos para não sair sem querer
		if mission != null and Time.get_ticks_msec() < _exit_guard_until:
			return
		dock_ship())
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.2, 0.92)
	sb.border_color = Color(0.6, 0.9, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	for b in [_back_btn]:
		_bold_button(b)
	for st in ["normal", "hover", "pressed"]:
		_back_btn.add_theme_stylebox_override(st, sb)
	_overlay.add_child(_back_btn)
	_menu_btn = Button.new()
	_menu_btn.text = "Ajustes"
	_menu_btn.focus_mode = Control.FOCUS_NONE
	_menu_btn.pressed.connect(_open_mission_menu)
	_bold_button(_menu_btn)
	for st in ["normal", "hover", "pressed"]:
		_menu_btn.add_theme_stylebox_override(st, sb)
	_menu_btn.visible = false
	_overlay.add_child(_menu_btn)
	_talk_btn = Button.new()
	_talk_btn.text = "Falar"
	_talk_btn.focus_mode = Control.FOCUS_NONE
	_bold_button(_talk_btn)
	_talk_btn.pressed.connect(func(): chat.open_menu(_overlay, _talk_btn.global_position + Vector2(0, _talk_btn.size.y + 8)))
	_build_pause()
	for st in ["normal", "hover", "pressed"]:
		_talk_btn.add_theme_stylebox_override(st, sb)
	_talk_btn.visible = false
	_overlay.add_child(_talk_btn)


# ================================================================ API pública

## Cria um tiro global. `source_window` é ignorada nas colisões.
func spawn_projectile(source_window, global_pos: Vector2, velocity: Vector2, remote := false) -> Dictionary:
	var p := {"source": source_window, "pos": global_pos, "vel": velocity, "life": 3.0, "remote": remote,
		"y0": global_pos.y}   # altura de quem atirou (rasteiros só levam tiro de quem está embaixo)
	if mission != null and is_ship_flying():
		# Jardim: o tiro "entra" na profundidade do bicho para onde está indo
		# (só no desenho): sai do tamanho do jogador e vai até o tamanho do alvo
		var pa := play_area()
		p.s0 = lerpf(PLAYER_FAR, PLAYER_NEAR, clampf((global_pos.y - pa.position.y) / maxf(1.0, pa.size.y), 0.0, 1.0))
		var tg: Array = mission.depth_target(global_pos, velocity)
		if not tg.is_empty():
			p.ts = tg[0]
			p.tdist = tg[1]
			p.from = global_pos
	if _projectiles.size() >= MAX_PROJECTILES:
		_projectiles.pop_front()
	_projectiles.append(p)
	return p


var _fetching_group := false
var _offer_open := false


## Fim das fases instaladas: "Baixar o Grupo 2 e continuar?" (sozinho ou
## anfitrião; os convidados baixam sozinhos quando a fase nova chegar).
func offer_next_group() -> void:
	if _offer_open or mission == null or desktop == null:
		return
	var more := PedroGroups.missing()
	if more.is_empty():
		dock_ship()
		return
	var g: Dictionary = more[0]
	_offer_open = true
	var dlg := ConfirmationDialog.new()
	dlg.title = "Mais missões"
	dlg.dialog_text = "Acabaram as fases que você tem.\nBaixar o %s e continuar jogando?" % g.nome
	dlg.ok_button_text = "Baixar e continuar"
	dlg.cancel_button_text = "Terminar"
	dlg.confirmed.connect(func():
		dlg.queue_free()
		var err: String = await PedroGroups.ensure(g.key, self)
		_offer_open = false
		if mission == null:
			return
		if err != "":
			mission.popup(ship_state.get("pos", play_area().get_center()), "Não deu: %s" % err, Color(1, 0.6, 0.5), 18)
			mission.report()
			return
		mission.continue_after_download())
	dlg.canceled.connect(func():
		dlg.queue_free()
		_offer_open = false
		if mission != null:
			mission.report()
		dock_ship())
	desktop.add_child(dlg)
	dlg.popup_centered()


## Convidado: baixa o grupo de fases em que o anfitrião está. Sem ele não dá
## para desenhar as fases: sai da sala com o motivo.
func _fetch_group(key: String) -> void:
	_fetching_group = true
	var g := PedroGroups.find(key)
	coop.status.emit("Baixando o %s..." % str(g.get("nome", key)))
	var err: String = await PedroGroups.ensure(key, self)
	_fetching_group = false
	if err != "" and coop and coop.is_guest():
		coop.end("Não deu para entrar no %s: %s." % [str(g.get("nome", "grupo de fases")), err])


## Convidado: troca de fase quando o anfitrião troca, aplica a foto e espelha
## os tiros (eles só andam aqui; quem decide se acertaram é o anfitrião).
func _apply_coop_snapshot(sn: Dictionary) -> void:
	_applied_snap = sn
	# a fase vem pela id (os grupos instalados podem ser diferentes aqui)
	var lid := str(sn.get("lid", ""))
	var lv := PedroGroups.level_index(lid) if lid != "" else int(sn.get("lv", mission.level))
	if lv < 0:
		# o anfitrião está num grupo de fases que eu não tenho: baixa e segue
		if not _fetching_group:
			_fetch_group(str(sn.get("gk", "")))
		return
	if lv != mission.level and lv < PedroMission.levels().size():
		mission.start(self, ship_state.game, lv, -1)
		mission.replica = true
		mission.enemies.clear()
	mission.apply_snapshot(sn, coop)
	var k := coop.scale()
	_projectiles = _projectiles.filter(func(p): return not p.get("mirror", false))
	var pf: PackedFloat32Array = sn.get("p", PackedFloat32Array())
	for i in range(0, pf.size() - 4, 5):
		var fl := int(pf[i + 4])
		var p := {"pos": coop.to_guest(Vector2(pf[i], pf[i + 1])), "vel": Vector2(pf[i + 2], pf[i + 3]) * k,
			"life": 0.3, "source": null, "mirror": true}
		if fl & 1: p.pierce = true
		if fl & 2: p.homing = true
		if fl & 4: p.bounce = 0
		if fl & 8: p.frag = true
		if fl & 16: p.mini = true
		if fl & 32: p.ghost = true
		_projectiles.append(p)


## Convidado: meu tiro sai na hora, do meu inseto e na minha mira de agora
## (o de verdade nasce no anfitrião e chegaria atrasado; ele não volta para
## mim pela rede). Só desenho: o anfitrião decide o que acertou.
func _guest_local_shot(s: Dictionary, spec: Dictionary) -> void:
	var k := coop.scale()
	for a in spec.get("spread", [0.0]):
		var dir: Vector2 = s.aim.rotated(a)
		var pr := spawn_projectile(ship_state.game.window, s.pos + dir * 16.0, dir * BULLET_SPEED * float(spec.get("speed", 1.0)) * k)
		pr.local = true
		for flag in ["pierce", "mini"]:
			if spec.get(flag, false):
				pr[flag] = true
		if spec.has("life"):
			pr.life = float(spec.life)


## Anfitrião: as naves dos convidados atiram, cada uma com a SUA arma.
## Fantasma atira tiro comum que não acerta nada.
func _players_fire(delta: float) -> void:
	if not mission.ship_alive():
		return
	for id in coop.players:
		var pt: Dictionary = coop.players[id]
		if pt.get("pos", Vector2.INF) == Vector2.INF:
			continue
		pt.cool = float(pt.get("cool", 0.0)) - delta
		if pt.get("aa", false):
			# mira automática do convidado: feita AQUI, com os alienígenas de verdade
			# (na tela dele eles chegam atrasados pela rede e o tiro errava)
			var tg: Vector2 = mission.nearest_target(pt.pos)
			if tg != Vector2.INF and tg.distance_to(pt.pos) > 1.0:
				pt.aim = (tg - pt.pos).normalized()
		if mission._lives_of(id) > 0 and mission.as_player(id, mission.fire_spec).get("charge", false):
			var auto: bool = pt.get("auto", false)
			_charge_tick(pt, pt.get("fire", false) and not auto, auto, delta, id, true)
			continue
		if not pt.get("fire", false) or pt.cool > 0.0:
			continue
		var ghost: bool = mission._lives_of(id) <= 0
		var spec: Dictionary = {"cool": 0.2} if ghost else mission.as_player(id, mission.fire_spec)
		pt.cool = maxf(float(spec.get("cool", 0.14)), 0.12)
		var aim: Vector2 = pt.aim
		if spec.get("bolt", false):
			mission.as_player(id, mission.fire_bolt.bind(pt.pos, aim))   # pontos dele
			continue
		var origins: Array = [pt.pos]
		if spec.get("drones", false):
			origins.append_array(mission.drone_positions(pt.pos))
		if spec.get("robots", false):
			origins.append_array(mission.robot_positions(id, pt.pos, aim))
		if spec.get("guided", false):
			origins.append(mission.guided_pos(id, pt.pos, mission.kits.get(id, {}).get("helper_off", PedroMission.GUIDED_START)))
		var spread: Array = spec.get("spread", [0.0])
		if spec.get("beam", false):
			spread = [0.0]   # raio de energia do convidado: tiros que atravessam
		# o tiro do colega também faz barulho (um pouco mais baixo que o meu);
		# vai para os outros convidados com o dono (ele mesmo já tocou o dele)
		_shot_owner = id
		PedroAudio.play("tiro_rapido" if str(mission.kits.get(id, {}).get("weapon", "")) == "rapido" else "tiro", pt.pos, PedroAudio.SYSTEM_BUS, 1.0, -14.0)
		_shot_owner = ""
		for o in origins:
			for a in spread:
				var dir: Vector2 = aim.rotated(a)
				var pr := spawn_projectile(ship_state.game.window, o + dir * 16.0, dir * BULLET_SPEED * float(spec.get("speed", 1.0)))
				pr.owner = id
				if o == pt.pos and not spec.get("beam", false):
					pr.main = true   # tiro do próprio inseto: o dono já desenha o dele na hora (não volta pela rede)
				if ghost:
					pr.ghost = true
				for flag in ["pierce", "homing", "frag"]:
					if spec.get(flag, false):
						pr[flag] = true
				if spec.get("beam", false):
					pr.pierce = true
				if spec.has("life"):
					pr.life = float(spec.life)
				if spec.has("bounce"):
					pr.bounce = int(spec.bounce)


## Fragmentação: o tiro estoura em 6 estilhaços que não acertam o mesmo alienígena.
func _fragment(p: Dictionary) -> void:
	var base := randf() * TAU
	for k in 6:
		var d := Vector2.from_angle(base + TAU * k / 6.0)
		var f := spawn_projectile(p.source, p.pos + d * 6.0, d * BULLET_SPEED * 0.6)
		f.life = 0.35
		f.mini = true
		f.hits = [p.get("last_seed", 0)]


static func rng_angle() -> float:
	return randf_range(-0.6, 0.6)


## Cria um asteroide. Sem posição: nasce acima da tela, num x aleatório.
func spawn_asteroid(global_pos = null, radius := 20.0, velocity = null) -> void:
	var area: Rect2 = desktop.get_global_rect()
	var pos: Vector2 = global_pos if global_pos != null else Vector2(randf_range(area.position.x + 60, area.end.x - 60), area.position.y - 30)
	var vel: Vector2 = velocity if velocity != null else Vector2(randf_range(-60, 60), randf_range(80, 140))
	var shape := PackedVector2Array()
	for i in 9:
		shape.append(Vector2.from_angle(TAU * i / 9.0) * randf_range(0.72, 1.0))
	_rocks.append({"pos": pos, "vel": vel, "r": radius, "rot": 0.0, "spin": randf_range(-2.0, 2.0), "shape": shape,
		"inside": desktop.get_global_rect().has_point(pos)})


## Limites para muita coisa ao mesmo tempo (tiro triplo + explosões em
## sequência travavam o celular): passou do limite, some o mais antigo.
const MAX_EXPLOSIONS := 14
const MAX_GLYPHS := 40
const MAX_PROJECTILES := 64
## Modo leve: liga sozinho quando os quadros ficam lentos (média > 30 ms) e
## desliga quando voltam (< 21 ms). Menos partículas, sem contorno nos textos
## que caem, sombra mais simples e fundo animado em taxa menor.
var light_mode := false

# ---------------------------------------------------------------- partículas (Jardim)
var _fx_bits = null    ## GardenFX.Pool: pedacinhos de bicho
var _fx_dust = null    ## GardenFX.Pool: poeira de bicho de chão
var _fx_trail: Node2D  ## rastro do vaga-lume / abelha


func _fx_ready() -> void:
	if _fx_bits != null or fx_layer == null:
		return
	var gpu := GardenFX.use_gpu(light_mode)
	_fx_bits = GardenFX.Pool.new(fx_layer, {"amount": 7, "lifetime": 0.7, "texture": GardenFX.tex("shard"),
		"spread": 180.0, "vel": Vector2(90, 230), "gravity": Vector2(0, 420), "spin": Vector2(-720, 720),
		"scale": Vector2(0.8, 1.6), "damping": 20.0}, 5, gpu)
	_fx_dust = GardenFX.Pool.new(fx_layer, {"amount": 8, "lifetime": 0.9, "texture": GardenFX.tex("dot"),
		"spread": 75.0, "vel": Vector2(20, 60), "gravity": Vector2(0, -15), "scale": Vector2(1.2, 2.6),
		"damping": 30.0, "sphere": 8.0}, 4, gpu)
	_fx_trail = GardenFX.make({"amount": 16, "lifetime": 0.8, "one_shot": false, "texture": GardenFX.tex("dot"),
		"spread": 180.0, "vel": Vector2(4, 18), "gravity": Vector2(0, 20), "scale": Vector2(0.3, 0.7), "sphere": 6.0}, gpu)
	_fx_trail.emitting = false
	fx_layer.add_child(_fx_trail)
	if gpu:   # placa de vídeo: a primeira vez de cada efeito prepara o desenho (trava um pouco); faz já, fora da tela
		var off := Vector2(-4000, -4000)
		_fx_bits.fire(off, Color.WHITE)
		_fx_dust.fire(off, Color.WHITE)


## Começo de fase: espera as imagens prontas (bichos, vistas, cenário, grama,
## flores) e os efeitos, com o som em silêncio para não picotar enquanto a
## máquina trabalha. A fase fica parada ("Preparando o jardim...") até lá.
var _warm_id := 0
var warm_progress := 0.0   ## 0..1 para a barra da tela "Carregando o jardim"

const WARM_MIN_MS := 1500.0
var _psc := InsectArt.GAME_SCALE   ## escala do inseto no último desenho (para a sombra)

func warmup(m) -> void:
	_warm_id += 1
	var my := _warm_id
	m.loading = true
	warm_progress = 0.0
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master, true)
	_fx_ready()
	var t0 := Time.get_ticks_msec()
	var t_sp := -1
	var t_bg := -1
	var frames := 0
	while true:
		await get_tree().process_frame
		frames += 1
		if frames == 2:
			hide_cover()   # a tela de carregar da missão já está na frente
		if my != _warm_id or mission != m:
			hide_cover()
			break
		var sp_ok: bool = sprites == null or sprites.pending_count() == 0
		var bg_ok: bool = desktop == null or desktop.mission_bg == null or desktop.mission_bg.warm_ready(m.level)
		if sp_ok and t_sp < 0:
			t_sp = Time.get_ticks_msec() - t0
		if bg_ok and t_bg < 0:
			t_bg = Time.get_ticks_msec() - t0
		var el := Time.get_ticks_msec() - t0
		var goal := 0.1 + (0.4 if sp_ok else 0.0) + (0.5 if bg_ok else 0.0)
		# a tela "Carregando o jardim" fica pelo menos 1,5 s, com a barra enchendo
		goal = minf(goal, float(el) / WARM_MIN_MS)
		warm_progress = maxf(warm_progress, minf(goal, warm_progress + 0.04))
		if (sp_ok and bg_ok and el >= WARM_MIN_MS and warm_progress >= 0.99) or el > 6000:
			break
	warm_progress = 1.0
	await get_tree().process_frame   # um quadro a mais: tudo já desenhado uma vez
	print("PERF preparo da fase: %d ms (bichos %d ms, cenário %d ms)" % [Time.get_ticks_msec() - t0, t_sp, t_bg])
	if my == _warm_id:
		AudioServer.set_bus_mute(master, false)
		if is_instance_valid(m):
			m.loading = false
		if coop and coop.active():
			coop.announce_busy(false)


## Liga/desliga GPU: refaz todos os emissores.
func fx_rebuild() -> void:
	for pool in [_fx_bits, _fx_dust]:
		if pool:
			pool.free_all()
	if _fx_trail and is_instance_valid(_fx_trail):
		_fx_trail.queue_free()
	_fx_bits = null
	_fx_dust = null
	_fx_trail = null
	if desktop and desktop.mission_bg:
		desktop.mission_bg.fx_reset()


## Um bicho morreu: pedacinhos na cor dele (+ poeira se andava no chão).
func fx_death(global_pos: Vector2, col: Color, ground: bool, big: bool) -> void:
	_fx_ready()
	if _fx_bits == null:
		return
	var o := fx_layer.get_global_rect().position
	_fx_bits.fire(global_pos - o, col)
	if big:
		_fx_bits.fire(global_pos - o + Vector2(20, -10), col.lightened(0.3))
		_fx_bits.fire(global_pos - o + Vector2(-20, 10), col.darkened(0.2))
	if ground:
		_fx_dust.fire(global_pos - o + Vector2(0, 10), Color(0.62, 0.52, 0.36, 0.75), Vector2.UP)


## Rastro do inseto (vaga-lume: faíscas; abelha: pólen). Chamado a cada quadro.
func _fx_trail_update() -> void:
	var id := InsectArt.current()
	var on := is_ship_flying() and mission != null and mission.ship_alive() and id in ["vagalume", "abelha", "libelula", "joaninha"]
	if on:
		_fx_ready()
	if _fx_trail == null or not is_instance_valid(_fx_trail):
		return
	if on:
		_fx_trail.position = ship_state.pos - fx_layer.get_global_rect().position + (Vector2(0, 8) if id == "vagalume" else Vector2.ZERO)
		_fx_trail.modulate = {"vagalume": Color(0.85, 1.0, 0.4), "libelula": Color(0.55, 0.9, 1.0), "joaninha": Color(1.0, 0.55, 0.4)}.get(id, Color(1.0, 0.85, 0.3, 0.8))
	if _fx_trail.emitting != on:
		_fx_trail.emitting = on
var _frame_ms := 16.0


func spawn_explosion(global_pos: Vector2, size_mult := 1.0) -> void:
	if coop and coop.is_host():
		coop.event(["x", global_pos.x, global_pos.y, size_mult])
	if _explosions.size() >= MAX_EXPLOSIONS:
		_explosions.pop_front()
	var parts := []
	for i in (6 if light_mode else (10 if size_mult < 1.0 else 16)):
		parts.append(Vector2.from_angle(randf() * TAU) * randf_range(60.0, 240.0) * size_mult)
	_explosions.append({"pos": global_pos, "t": 0.0, "dur": 0.55, "parts": parts, "k": size_mult})


## Solta um texto em partículas: cada caractere vira uma peça que cai com
## gravidade, girando, e pode atravessar o desktop inteiro.
func spawn_glyphs(global_center: Vector2, text: String, color := Color(0.45, 1.0, 0.55), font_size := 22, sound_bus := "") -> void:
	if sound_bus != "":
		PedroAudio.play_text(text, global_center, sound_bus)
	var w := font_size * 0.7
	var start := global_center - Vector2(w * (text.length() - 1) / 2.0, 0)
	while _glyphs.size() + text.length() > MAX_GLYPHS and not _glyphs.is_empty():
		_glyphs.pop_front()
	for i in text.length():
		_glyphs.append({
			"ch": text[i], "pos": start + Vector2(i * w, 0),
			"vel": Vector2(randf_range(-90, 90), randf_range(-260, -120)),
			"rot": 0.0, "spin": randf_range(-6.0, 6.0),
			"t": 0.0, "life": randf_range(1.4, 2.0), "color": color, "size": font_size,
		})


## A nave sai da janela do jogo e passa a voar pelo desktop.
func launch_ship(game) -> void:
	if is_ship_flying():
		return
	ship_state = {
		"game": game,
		"pos": game.get_global_transform() * game.ship,
		"vel": game.aim * 220.0,
		"aim": game.aim,
		"cool": 0.0,
		"left": false,   # já saiu da própria janela?
		"bump": 0.0,     # tempo até poder bater de novo
	}
	game.in_world = true
	_pointer_down = false
	_drag = Vector2.ZERO
	_overlay.visible = true
	_back_btn.text = "Voltar para a janela (Esc)"
	PedroAudio.play("voar", ship_state.pos, PedroAudio.app_bus(game.window.app_id))


## Devolve a nave para dentro da janela (no ponto onde entrou, se estiver nela).
func dock_ship() -> void:
	if not is_ship_flying():
		return
	var game = ship_state.game
	if is_instance_valid(game):
		var local: Vector2 = game.get_global_transform().affine_inverse() * ship_state.pos
		var inside := Rect2(Vector2.ZERO, game.size).has_point(local)
		game.ship = local if inside else game.size / 2
		game.in_world = false
	ship_state = {}
	if is_paused():
		close_pause()
	_pointer_down = false
	_pointer_down_touch = false
	_overlay.visible = false
	_pilot_finger = -1
	_hud_fingers.clear()
	if coop and coop.active() and not keep_room:
		coop.end()
	if mission != null:
		if not mission.reported and mission.state != "help":
			mission.report()   # saiu no meio: o que fez até aqui vai para o placar
		mission = null
		if is_instance_valid(game) and game.has_method("on_mission_end"):
			game.on_mission_end()
		# o zoom do sistema volta
		if _saved_scale > 0.0 and desktop:
			desktop.set_ui_scale(_saved_scale, false)
		_saved_scale = 0.0
		_show_desktop()
		if chat:
			chat.clear()
		# a janela da nave volta ao fim da missão
		if _hid_window and is_instance_valid(game) and desktop and game.window.minimized:
			desktop.restore_window(game.window)
		_hid_window = false


## Começa uma fase do modo Missão (a nave sai voando se ainda estiver em casa).
## Zoom da missão: 0 = igual ao do sistema; senão a escala (1.0 = 100%).
## Automático (padrão) = zoom do aparelho: celular 125%, tablet 112%, computador 100%.
const MISSION_ZOOMS := [[0.0, "Automático"], [1.0, "100%"], [1.12, "112%"], [1.25, "125%"], [1.5, "150%"], [1.75, "175%"], [2.0, "200%"]]
## Jardim de Aventuras: o Automático é 20% maior que o zoom do aparelho
## (celular 150%, tablet 134%, computador 120%), para tudo ficar maior.
const AUTO_ZOOM_BOOST := 1.2
## Tamanho do placar na missão (vezes). Cresce até onde cabe na tela.
const HUD_SIZES := [[1.0, "Pequeno"], [2.0, "Médio"], [3.0, "Grande"]]
var _saved_scale := 0.0   ## zoom do sistema guardado enquanto a missão usa o dela


static func mission_zoom_setting() -> float:
	return float(PedroSettings.get_value("jogo", "zoom_missao", 0.0))


static func mission_zoom() -> float:
	var z := mission_zoom_setting()
	return z if z > 0.0 else auto_zoom()


static func auto_zoom() -> float:
	if PedroSettings.device_kind() == "celular":
		return 1.5   # Jardim: no celular 150% fica bom (bichos e itens grandes sem mudar o tamanho deles)
	return minf(2.0, snappedf(PedroSettings.default_scale() * AUTO_ZOOM_BOOST, 0.01))


static func hud_size() -> float:
	var def := 3.0 if DisplayServer.is_touchscreen_available() else 2.0
	return float(PedroSettings.get_value("jogo", "placar", def))


## Tela de espera que aparece NA HORA, antes do trabalho pesado: sem ela o
## jogo parecia travado (no celular, um tempão) antes da tela de carregar.
## Igual ao começo da tela "Carregando o jardim" da missão (que a substitui).
var _cover: CanvasLayer
var _cover_ctl: Control
var _cover_text := ""


func show_cover(text := "Carregando o jardim") -> void:
	if _cover == null:
		_cover = CanvasLayer.new()
		_cover.layer = 120
		_cover_ctl = Control.new()
		_cover_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cover_ctl.mouse_filter = Control.MOUSE_FILTER_STOP
		_cover_ctl.draw.connect(_draw_cover)
		_cover.add_child(_cover_ctl)
		add_child(_cover)
	_cover_text = text
	_cover.visible = true
	_cover_ctl.queue_redraw()


func hide_cover() -> void:
	if _cover != null:
		_cover.visible = false


func cover_visible() -> bool:
	return _cover != null and _cover.visible


func _draw_cover() -> void:
	var r := Rect2(Vector2.ZERO, _cover_ctl.size)
	_cover_ctl.draw_rect(r, Color(0.10, 0.22, 0.14))
	_cover_ctl.draw_rect(Rect2(Vector2(0, r.size.y * 0.72), Vector2(r.size.x, r.size.y * 0.28)), Color(0.13, 0.30, 0.16))
	var font := ThemeDB.fallback_font
	var c := r.get_center()
	var hk := clampf(r.size.y / 720.0, 0.8, 2.0)
	var fs := int(34 * hk)
	var t1 := _cover_text + "..."
	var w := font.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(c.x - w / 2.0, c.y - 30.0 * hk)
	_cover_ctl.draw_string_outline(font, p, t1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(6 * hk), Color(0, 0, 0, 0.6))
	_cover_ctl.draw_string(font, p, t1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.7))
	var bw := minf(r.size.x * 0.5, 520.0 * hk)
	var bar := Rect2(c.x - bw / 2.0, c.y + 40.0 * hk, bw, 14.0 * hk)
	_cover_ctl.draw_rect(bar, Color(0, 0, 0, 0.35))
	_cover_ctl.draw_rect(bar, Color(1, 1, 1, 0.5), false, 2.0)


## Mostra a tela de espera, deixa ela ser desenhada (2 quadros) e só então faz
## o trabalho pesado `cb`.
func after_cover(cb: Callable, text := "Carregando o jardim") -> void:
	show_cover(text)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	cb.call()


func _update_res(delta: float) -> void:
	if _res_msg_t > 0.0:   # aviso "Ajustando a imagem..." (resolução ou celular virado)
		_res_msg_t -= delta
		if _res_msg_t <= 0.0 and _res_msg:
			_res_msg.visible = false
	if not (weak_gpu or perf_mode() == "eco") or perf_mode() == "completo":
		if _res_now != 1.0:   # escolheu "Completo" no meio: volta à resolução normal
			_res_now = 1.0
			_res_step = 0
			_set_res(1.0)
		return
	var playing: bool = mission != null and is_ship_flying() and not is_paused() and not menu_open and not cover_visible()
	_save_resume(playing)
	if playing:
		# mais de ~38 ms por quadro (menos de 26 fps) por 2 s: desce um degrau.
		# Continua medindo a fase toda (se pesar de novo, desce mais um). Não
		# sobe de novo (ficaria trocando); depois de mudar, espera o quadro
		# novo se acertar antes de medir outra vez.
		# muito lento (mais de ~60 ms, menos de 17 fps): conta em dobro e desce
		# 2 degraus de uma vez (no Galaxy A12 demorava demais para chegar lá)
		var very := _frame_ms > 60.0
		_res_slow = _res_slow + delta * (2.0 if very else 1.0) if _frame_ms > 38.0 else maxf(0.0, _res_slow - delta * 0.5)
		# no máximo UMA troca por vez que abre o jogo (trocar várias vezes
		# desorientava quem está jogando)
		# Não troca sozinho: pergunta UMA vez (fica guardada a resposta; dá
		# para mudar em Ajustes). Com "sim", troca no máximo uma vez.
		if _res_slow > 2.0 and _res_step == 0:
			var ans := res_answer()
			if ans == "":
				_res_ask_big = very
				_res_slow = -2.0
				_ask_res()
				return
			elif ans == "sim":
				_res_step = mini(_res_step + (2 if very else 1), RES_STEPS.size() - 1)
			_res_slow = -2.0
	var want: float = RES_STEPS[_res_step] if playing else 1.0
	if _res_wait > 0:   # o aviso já está na tela: agora troca
		_res_wait -= 1
		if _res_wait == 0:
			_set_res(_res_pending)
			_res_msg_t = 0.8
		return
	if want != _res_now:
		_res_now = want
		_res_pending = want
		if playing:   # no meio da fase: avisa antes (a tela dá um tranquinho ao trocar)
			_show_res_msg()
			_res_wait = 2
		else:
			_set_res(want)


## "WebGL lost" (a placa de vídeo do celular fraco reinicia e a página perde
## tudo): a página recarrega sozinha (exportar_web.sh) e o jogo volta para a
## fase em que estava, já no degrau de resolução que usava. Aqui guarda isso
## na sessão da aba (some ao fechar). Grupo não volta (precisa da sala).
var _resume_saved := ""

func _save_resume(playing: bool) -> void:
	if not OS.has_feature("web") or not playing or (coop and coop.active()) or mission.state == "help":
		return
	var v := "%d|%d" % [mission.level, _res_step]
	if v == _resume_saved:
		return
	_resume_saved = v
	JavaScriptBridge.eval("try{sessionStorage.setItem('jardimFase','%s')}catch(e){}" % v, true)


## Depois do "WebGL lost": [fase, degrau] para voltar, ou [] (só uma vez).
func take_resume() -> Array:
	if not OS.has_feature("web"):
		return []
	var v := str(JavaScriptBridge.eval("(function(){try{if(sessionStorage.getItem('jardimVolta')!=='1')return '';sessionStorage.removeItem('jardimVolta');return sessionStorage.getItem('jardimFase')||'';}catch(e){return ''}})()", true))
	if v.get_slice_count("|") != 2:
		return []
	return [v.get_slice("|", 0).to_int(), v.get_slice("|", 1).to_int()]


## ---------------------------------------------------------------- final e álbum
## Final do jogo (venceu o Cérebro-Mestre): cena da nave caindo, créditos e
## FIM; depois chama `then` (segue o jogo normal).
func show_ending(points: int, then := Callable()) -> void:
	InsectAlbum.set_finished()
	PedroSettings.set_value("album", "pontos_final", maxi(points, int(PedroSettings.get_value("album", "pontos_final", 0))))
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var sc := EndingScene.new()
	sc.score = points
	sc.finished.connect(func():
		layer.queue_free()
		if then.is_valid():
			then.call())
	sc.album_pressed.connect(func(): show_album(false))
	layer.add_child(sc)


## Álbum dos Insetos por cima de tudo. `with_ending`: mostra o botão "Ver o final".
func show_album(with_ending := true) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 61
	add_child(layer)
	var al := AlbumScreen.new()
	al.closed.connect(func(): layer.queue_free())
	al.ending_pressed.connect(func():
		layer.queue_free()
		show_ending(int(PedroSettings.get_value("album", "pontos_final", 0))))
	if not with_ending:
		al.set_meta("sem_final", true)
	layer.add_child(al)


## Troca a resolução de verdade (só no navegador: a página desenha menos
## pixels e estica, com jardimEscala; o Godot não tem resolução menor para 2D
## no app instalado). Depois ajusta o zoom da fase: os bichos crescem um pouco
## na resolução baixa e o zoom diminui na mesma medida (tudo fica do tamanho
## de 100%, com o campo um pouco maior).
func _set_res(k: float) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.jardimEscala && window.jardimEscala(%s)" % k, true)
	if mission != null:
		_apply_zoom()
		mission.hud_scale = _hud_for_zoom()


## Resolução bem baixa (celular fraco): os bichinhos viravam manchinhas.
## Desenha eles um pouco maiores (só a imagem; o tamanho de acertar não muda)
## e com contorno escuro. 1.0 = normal (até 75%); 60% -> 1,05; 42% -> 1,12
## (antes chegava a 1,3: ficavam grandões demais).
func small_boost() -> float:
	if _res_now >= 0.74:
		return 1.0
	return clampf(1.0 + (0.75 - _res_now) * 0.36, 1.0, 1.13)


## Espessura do contorno escuro dos bichos na resolução baixa (0 = sem contorno).
func outline_px() -> float:
	return 0.0 if _res_now >= 0.74 else 1.1 / maxf(_res_now, 0.3)


func _show_res_msg(text := "Ajustando a imagem...") -> void:
	if _res_msg == null:
		_res_msg = Label.new()
		_res_msg.add_theme_font_size_override("font_size", 22)
		_res_msg.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.6)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		_res_msg.add_theme_stylebox_override("normal", sb)
		_res_msg.z_index = 100
		fx_layer.add_child(_res_msg)
	_res_msg.text = text
	_res_msg.reset_size()
	_res_msg.position = Vector2((fx_layer.size.x - _res_msg.size.x) / 2.0, fx_layer.size.y * 0.16)
	_res_msg.visible = true
	_res_msg_t = 10.0


## Servidor ("Só servidor"): quem ele está assistindo (id do convidado).
var watch_id := ""

## Onde a câmera do servidor fica: no jogador assistido (ou no meio do campo).
func watch_pos() -> Vector2:
	if coop and coop.players.has(watch_id) and coop.players[watch_id].pos != Vector2.INF:
		return coop.players[watch_id].pos
	for id in (coop.players if coop else {}):
		if coop.players[id].pos != Vector2.INF:
			watch_id = id
			return coop.players[id].pos
	return play_area().get_center()


## Assistir o próximo jogador da sala.
func watch_next() -> String:
	if coop == null or coop.players.is_empty():
		return ""
	var ids: Array = coop.players.keys()
	var i := ids.find(watch_id)
	watch_id = ids[(i + 1) % ids.size()]
	return coop.player_name(watch_id)


## Ajustes > Desempenho: "auto" (econômico liga sozinho em celular fraco ou
## lento), "completo" (nunca liga: todos os efeitos, resolução cheia) ou
## "eco" (sempre ligado).
const PERF_MODES := [["auto", "Automático"], ["completo", "Completo (todos os efeitos)"], ["eco", "Econômico (celular fraco)"]]

func perf_mode() -> String:
	var v := str(PedroSettings.get_value("nave", "desempenho", "auto"))
	return v if v in ["auto", "completo", "eco"] else "auto"


func set_perf_mode(v: String) -> void:
	PedroSettings.set_value("nave", "desempenho", v)
	_eco_slow = 0.0
	apply_perf_mode()


## App instalado (Android): olha o nome da placa de vídeo (a página faz o
## mesmo em window.jardimFraco) e a memória.
static func native_weak_gpu() -> bool:
	var gpu := RenderingServer.get_video_adapter_name()
	var re := RegEx.create_from_string("(?i)PowerVR|Mali-(400|450|T\\d|G31|G51|G52|G57 MC1)|Adreno \\(TM\\) ([1-5]\\d\\d|60\\d|61[0-3])|Adreno ([1-5]\\d\\d|60\\d|61[0-3])")
	var mem := float(OS.get_memory_info().get("physical", 8e9))
	print("Jardim: placa de vídeo = ", gpu)
	return re.search(gpu) != null or (mem > 0.0 and mem <= 2.2e9)


func apply_perf_mode() -> void:
	match perf_mode():
		"completo": set_eco(false)
		"eco": set_eco(true)
		_: set_eco(weak_gpu)


## Anfitrião em grupo: cada som da fase vai também para os convidados (no
## pacote de acontecimentos), no máximo um de cada nome a cada 0,1 s. Os
## tiros levam o dono (o dono já tocou o dele). A explosão grande já vai
## pelo acontecimento "x"; o "voar" é do desktop.
const SFX_SKIP := ["explosao", "voar", "lama", "lama2"]
var _shot_owner := ""
var _sfx_sent := {}

func _mirror_sfx(name: String, pos: Vector2, pitch: float, db: float) -> void:
	if coop == null or not coop.is_host() or mission == null or name in SFX_SKIP:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_sfx_sent.get(name, -9.0)) < 0.1:
		return
	_sfx_sent[name] = now
	var p := pos if pos != Vector2.INF else play_area().get_center()
	coop.event(["s", name, snappedf(p.x, 1.0), snappedf(p.y, 1.0), snappedf(pitch, 0.01), snappedf(db, 0.5), _shot_owner if name.begins_with("tiro") else ""])


func set_eco(on: bool) -> void:
	eco = on
	light_mode = light_mode or on
	Engine.max_fps = ECO_FPS if on else 0
	if PedroAudio.instance:
		PedroAudio.instance.voice_limit = 8 if on else 0
	if on:
		print("Jardim: modo econômico ligado")


func start_mission(game, level: int, seed := -1, help := false) -> void:
	if coop and coop.active():   # vai travar carregando: os outros esperam
		coop.announce_busy(true)
	if not cover_visible():   # primeiro a tela de espera, depois o resto
		await after_cover(start_mission.bind(game, level, seed, help))
		return
	# troca para o zoom da missão antes de tudo: a fase já começa com a tela
	# no tamanho novo (sem "pulo" no meio do jogo)
	# (o Godot ajusta o tamanho da tela na hora: a área de jogo já sai certa)
	if mission == null:
		_apply_zoom()
	if not is_ship_flying():
		launch_ship(game)
	_pilot_finger = -1
	_hud_fingers.clear()
	mission = PedroMission.new()
	_mouse_moved = false
	mission.hud_scale = _hud_for_zoom()
	mission.start(self, game, level, seed)
	# a janela da nave sai da frente durante a missão (volta quando ela acaba)
	if desktop and is_instance_valid(game) and game.window and not game.window.minimized:
		desktop.minimize_window(game.window)
		_hid_window = true
	_hide_desktop()
	_hide_until = Time.get_ticks_msec() + 1200
	if help:
		mission.show_help()
	_back_btn.text = "Sair da missão" if touch_mode() else "Sair da missão (Esc)"
	_exit_guard_until = Time.get_ticks_msec() + 2500


## Aplica o zoom da missão (guardando o do sistema para devolver no fim).
## Cria o jogo em dupla (o desktop chama depois de ligar a rede).
func setup_coop() -> void:
	online = PedroOnline.new()
	online.name = "Internet"
	add_child(online)
	# economia do Supabase: a conexão liga só com a Nave aberta (ship_game)
	chat = PedroChat.new()
	chat.name = "Falas"
	chat.world = self
	add_child(chat)
	coop = PedroCoop.new()
	coop.name = "Dupla"
	coop.world = self
	coop.net = net
	coop.online = online
	add_child(coop)
	online.link_changed.connect(func(id, mode):
		if coop.active() and mode == "direto":
			coop.status.emit("Ligado direto com %s." % (coop.partner_name if coop.is_guest() else coop.player_name(id))))
	# o campo abre um pouco a cada nave que entra (zoom do aparelho com 2 → 100% com 8)
	coop.joined.connect(func(_id, _n): _regroup())
	coop.left.connect(func(_id, _n): _regroup())
	coop.ended.connect(func(_reason):
		if mission != null and mission.replica:
			dock_ship())


## Convidado: começa a missão em modo réplica (o anfitrião manda as fotos).
func start_coop_guest(game) -> void:
	_applied_snap = {}
	await start_mission(game, 0)
	if mission != null:
		mission.replica = true
		mission.enemies.clear()
		mission.state = "intro"


func coop_guest_firing() -> bool:
	return _guest_firing


## Tecla apertada (escrevendo um balão, o teclado não mexe a nave).
func _key(k: Key) -> bool:
	return Input.is_key_pressed(k) and not (chat != null and chat.busy())


## Desktop escondido na missão: ícones e janelas saem e o campo fica livre.
## Sempre em grupo; sozinho, se a opção "Esconder o desktop" estiver ligada.
var _desk_hidden := false
var _desk_windows: Array = []


static func hide_desktop_setting() -> bool:
	if PedroEdition.play():
		return true   # a Nave da Play não tem desktop
	return bool(PedroSettings.get_value("jogo", "esconder_desktop", true))   # padrão: escondido


func _hide_desktop(force := false) -> void:
	if desktop == null or _desk_hidden or mission == null:
		return
	if not (force or (coop and coop.active()) or hide_desktop_setting()):
		return
	_desk_hidden = true
	desktop.icons_layer.visible = false
	desktop._quiet = true
	for w in desktop.get_windows_topmost_first():
		desktop.minimize_window(w)
		_desk_windows.append(w)
	desktop._quiet = false


func _show_desktop() -> void:
	if not _desk_hidden or desktop == null:
		return
	_desk_hidden = false
	desktop.icons_layer.visible = not PedroEdition.play()
	desktop._quiet = true
	for w in _desk_windows:
		if is_instance_valid(w) and w.minimized:
			desktop.restore_window(w)
	desktop._quiet = false
	_desk_windows.clear()


func set_hide_desktop(on: bool) -> void:
	PedroSettings.set_value("jogo", "esconder_desktop", on)
	if mission == null or (coop and coop.active()):
		return
	if on:
		_hide_desktop()
	else:
		_show_desktop()


## Grupo (anfitrião, zoom Automático): com 2 naves fica o zoom do aparelho;
## cada nave a mais abre o campo, até 100% com 8 (cabe todo mundo).
func group_zoom() -> float:
	var z := mission_zoom()
	if mission_zoom_setting() > 0.0 or coop == null or not coop.is_host():
		return z
	var n := coop.player_count()
	return lerpf(z, minf(z, 1.0), clampf((n - 2) / 6.0, 0.0, 1.0))


func _regroup() -> void:
	if mission != null and coop and coop.is_host():
		_apply_zoom()
		mission.hud_scale = _hud_for_zoom()
		_hide_desktop(true)


func _apply_zoom() -> void:
	if desktop == null:
		return
	var want := group_zoom() / small_boost()   # bichos maiores na resolução baixa: o resto um pouco menor
	if absf(want - desktop.ui_scale) > 0.01:
		if _saved_scale <= 0.0:
			_saved_scale = desktop.ui_scale
		desktop.set_ui_scale(want, false)


## Placar: tamanho escolhido × compensação (zoom do sistema ÷ zoom da missão).
func _hud_for_zoom() -> float:
	var sys: float = _saved_scale if _saved_scale > 0.0 else (desktop.ui_scale if desktop else 1.0)
	return maxf(1.0, sys / maxf(desktop.ui_scale if desktop else 1.0, 0.1)) * hud_size()


## Botões da missão: letra gorda e com contorno (a fina sumia no celular).
func _bold_button(b: Button) -> void:
	b.add_theme_font_override("font", ShipTitle.bold_font())
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.9))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Color.WHITE)


## Letra dos botões da missão: cresce junto com o placar (no toque, o placar
## já é maior).
func _button_font_size() -> int:
	var k: float = mission.hud_scale if mission != null else hud_size()
	return clampi(roundi(9.0 * k), 18, 32)


# ---------------------------------------------------------------- pausa
## Na missão, os botões de baixo tampavam o jogo: agora é uma bolinha de pausa
## no canto. Ela pausa e abre o menu (Continuar, Ajustes, Sair da missão).
var _pause_btn: Button
var _pause_panel: Control
var _pause_box: VBoxContainer
var _pause_ajustes: Button
var _esc_key := false


func _build_pause() -> void:
	_pause_btn = Button.new()
	_pause_btn.text = "II"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.tooltip_text = "Pausar (Esc)"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.16, 0.08, 0.72)
	sb.border_color = Color(0.85, 1.0, 0.75, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(999)
	var sb2: StyleBoxFlat = sb.duplicate()
	sb2.bg_color = Color(0.2, 0.42, 0.18, 0.9)
	for st in ["normal", "focus"]:
		_pause_btn.add_theme_stylebox_override(st, sb)
	for st in ["hover", "pressed"]:
		_pause_btn.add_theme_stylebox_override(st, sb2)
	_bold_button(_pause_btn)
	_pause_btn.pressed.connect(open_pause)
	_pause_btn.visible = false
	_overlay.add_child(_pause_btn)

	_pause_panel = Control.new()
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_panel.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.05, 0.02, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_panel.add_child(center)
	_pause_box = VBoxContainer.new()
	_pause_box.add_theme_constant_override("separation", 14)
	center.add_child(_pause_box)
	var title := Label.new()
	title.text = "Pausado"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ShipTitle.bold_font())
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.03))
	title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	_pause_box.add_child(title)
	var cont := _pause_item("Continuar", Color(0.55, 0.9, 0.35), close_pause)
	_pause_ajustes = _pause_item("Ajustes", Color(0.45, 0.8, 1.0), func(): _open_mission_menu())
	# jogo em grupo: quem criou a sala volta todos para a sala de espera
	_pause_room = _pause_item("Voltar todos para a sala", Color(0.75, 0.6, 1.0), func():
		close_pause()
		coop.back_to_room())
	_pause_exit = _pause_item("Sair da missão", Color(1.0, 0.5, 0.4), exit_mission)
	cont.grab_focus.call_deferred()
	_overlay.add_child(_pause_panel)


var keep_room := false   ## saindo da fase mas a sala do jogo em grupo continua
var _pause_room: Button
var _pause_exit: Button

func _pause_item(text: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	ShipTitle.style_button(b, col)
	b.pressed.connect(cb)
	_pause_box.add_child(b)
	return b


## Sair da missão com a tela de espera: voltar ao menu também trava um pouco
## (o menu e o zoom normal voltam); a tela aparece antes e some depois.
func exit_mission() -> void:
	_resume_saved = ""
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{sessionStorage.removeItem('jardimFase')}catch(e){}", true)
	close_pause()
	show_cover("Voltando ao menu")
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	dock_ship()
	for k in 3:
		await get_tree().process_frame
	hide_cover()


func open_pause() -> void:
	if mission == null or _pause_panel.visible:
		return
	_pause_panel.visible = true
	menu_open = true   # tudo para (o _process sai cedo)
	var host: bool = coop != null and coop.is_host()
	_pause_room.visible = host
	_pause_exit.text = "Encerrar a sala" if host else ("Sair da sala" if coop != null and coop.is_guest() else "Sair da missão")
	_pause_btn.visible = false
	_talk_btn.visible = false
	var fs := clampi(_button_font_size() + 4, 22, 36)
	for c in _pause_box.get_children():
		c.add_theme_font_size_override("font_size", fs + (10 if c is Label else 0))
		if c is Button:
			c.custom_minimum_size = Vector2(fs * 11.0, fs * 2.2)


func close_pause() -> void:
	_pause_panel.visible = false
	menu_open = false


func is_paused() -> bool:
	return _pause_panel != null and _pause_panel.visible


## Menu "Ajustes" da missão: muda e já aplica (o jogo fica pausado com ele aberto).
func set_mission_zoom(z: float) -> void:
	PedroSettings.set_value("jogo", "zoom_missao", z)
	if mission != null:
		_apply_zoom()
		mission.hud_scale = _hud_for_zoom()


func set_hud_size(v: float) -> void:
	PedroSettings.set_value("jogo", "placar", v)
	if mission != null:
		mission.hud_scale = _hud_for_zoom()


## PC: o inseto segue o mouse sem segurar o botão (padrão: sim).
func mouse_follow() -> bool:
	return bool(PedroSettings.get_value("jogo", "mouse_segue", true))


## PC: atira sozinho no bicho mais perto (padrão: sim). Desligado, atira com
## o botão do mouse ou a barra de espaço.
func auto_fire_on() -> bool:
	return bool(PedroSettings.get_value("jogo", "tiro_auto", true))


func _mouse_in_window() -> bool:
	var vp := get_viewport()
	return vp.get_visible_rect().grow(-2.0).has_point(vp.get_mouse_position())


func _open_mission_menu() -> void:
	if mission == null:
		return
	var pm := PopupMenu.new()
	pm.add_theme_font_size_override("font_size", _button_font_size())
	pm.add_theme_font_override("font", ShipTitle.bold_font())
	pm.add_separator("Zoom na missão")
	var cur_z := mission_zoom_setting()
	for z in MISSION_ZOOMS:
		var label: String = z[1] if z[0] > 0.0 else "Automático (%s: %d%%)" % [PedroSettings.device_kind(), roundi(auto_zoom() * 100.0)]
		pm.add_radio_check_item(label, pm.item_count)
		pm.set_item_metadata(pm.item_count - 1, ["zoom", z[0]])
		pm.set_item_checked(pm.item_count - 1, is_equal_approx(cur_z, z[0]))
	if not PedroEdition.play():   # a Nave da Play não tem desktop
		pm.add_separator("Desktop")
		pm.add_check_item("Esconder o desktop (ícones e janelas)", pm.item_count)
		pm.set_item_metadata(pm.item_count - 1, ["desktop", not hide_desktop_setting()])
		pm.set_item_checked(pm.item_count - 1, hide_desktop_setting() or (coop != null and coop.active()))
		if coop != null and coop.active():
			pm.set_item_disabled(pm.item_count - 1, true)   # em grupo fica sempre escondido
	if not touch_mode():   # computador: mouse e tiro
		pm.add_separator("Mouse e tiro")
		pm.add_check_item("Inseto segue o mouse (sem segurar o botão)", pm.item_count)
		pm.set_item_metadata(pm.item_count - 1, ["mouse", not mouse_follow()])
		pm.set_item_checked(pm.item_count - 1, mouse_follow())
		pm.add_check_item("Tiro automático", pm.item_count)
		pm.set_item_metadata(pm.item_count - 1, ["tiroauto", not auto_fire_on()])
		pm.set_item_checked(pm.item_count - 1, auto_fire_on())
	pm.add_separator("Efeitos")
	pm.add_check_item("Brilho nos tiros e explosões", pm.item_count)
	pm.set_item_metadata(pm.item_count - 1, ["brilho", not glow_on])
	pm.set_item_checked(pm.item_count - 1, glow_on)
	pm.add_separator("Desempenho")
	for pf in PERF_MODES:
		var lb: String = pf[1]
		if pf[0] == "auto":
			lb += "  (agora: %s)" % ("econômico" if eco else "completo")
		pm.add_radio_check_item(lb, pm.item_count)
		pm.set_item_metadata(pm.item_count - 1, ["desemp", pf[0]])
		pm.set_item_checked(pm.item_count - 1, perf_mode() == pf[0])
	if weak_gpu and OS.has_feature("web") and perf_mode() != "completo":
		pm.add_check_item("Diminuir a resolução quando ficar lento", pm.item_count)
		pm.set_item_metadata(pm.item_count - 1, ["resmenor", "nao" if res_answer() == "sim" else "sim"])
		pm.set_item_checked(pm.item_count - 1, res_answer() == "sim")
	pm.add_separator("Partículas")
	for pmode in GardenFX.MODES:
		pm.add_radio_check_item(GardenFX.auto_label() if pmode[0] == "auto" else pmode[1], pm.item_count)
		pm.set_item_metadata(pm.item_count - 1, ["part", pmode[0]])
		pm.set_item_checked(pm.item_count - 1, GardenFX.setting() == pmode[0])
	pm.add_separator("Tamanho do placar")
	for h in HUD_SIZES:
		pm.add_radio_check_item(h[1], pm.item_count)
		pm.set_item_metadata(pm.item_count - 1, ["placar", h[0]])
		pm.set_item_checked(pm.item_count - 1, is_equal_approx(hud_size(), h[0]))
	pm.index_pressed.connect(func(i):
		var md = pm.get_item_metadata(i)
		if md is Array:
			if md[0] == "zoom":
				set_mission_zoom(md[1])
			elif md[0] == "desktop":
				set_hide_desktop(md[1])
			elif md[0] == "brilho":
				set_glow(md[1])
			elif md[0] == "mouse":
				PedroSettings.set_value("jogo", "mouse_segue", md[1])
			elif md[0] == "tiroauto":
				PedroSettings.set_value("jogo", "tiro_auto", md[1])
			elif md[0] == "resmenor":
				set_res_answer(md[1])
			elif md[0] == "desemp":
				set_perf_mode(md[1])
			elif md[0] == "part":
				GardenFX.set_setting(md[1])
				fx_rebuild()
			else:
				set_hud_size(md[1]))
	pm.popup_hide.connect(func():
		menu_open = is_paused()   # volta para a tela de pausa (continua parado)
		pm.queue_free())
	add_child(pm)
	menu_open = true
	var b := _pause_ajustes.get_global_rect() if is_paused() else _menu_btn.get_global_rect()
	pm.popup(Rect2i(Vector2i(b.position.x, b.position.y - 10), Vector2i.ZERO))
	pm.position.y = int(b.position.y - pm.size.y - 6)
	if pm.position.y < 0:   # não cabe acima: no meio da tela
		pm.position = Vector2i((get_viewport().get_visible_rect().size - Vector2(pm.size)) / 2.0)


func in_mission() -> bool:
	return mission != null


## Área onde a nave e os alienígenas andam (global).
## Guardada por quadro: é pedida centenas de vezes por quadro (cada bicho, cada
## tiro) e, no celular, desktop.work_area() pergunta ao sistema a área segura.
var _pa_frame := -1
var _pa := Rect2()

func play_area() -> Rect2:
	var f := Engine.get_process_frames()
	if f != _pa_frame:
		_pa_frame = f
		_pa = desktop.work_area()
		_pa.position += desktop.get_global_rect().position
	return _pa


## Onde fica o placar: a área do jogo, mas com a tela em pé ele vai para as
## faixas pretas (o de cima para cima, as bombinhas para baixo) e não tampa nada.
func hud_area() -> Rect2:
	var a := play_area()
	if mission == null or not desktop.has_method("band_bars"):
		return a
	var bars: Array = desktop.band_bars()
	if bars.is_empty():
		return a
	var ks: Vector3 = mission.hud_scales(a.size)
	var up := minf(70.0 * ks.x + 10.0, (bars[0] as Rect2).size.y)
	var down := minf(86.0 * ks.y + 10.0, (bars[1] as Rect2).size.y)
	return Rect2(a.position.x, a.position.y - up, a.size.x, a.size.y + up + down)


## O placar está fora do jogo (faixas da tela em pé)?
func hud_outside() -> bool:
	return mission != null and desktop.has_method("band_bars") and not desktop.band_bars().is_empty()


## Toque: o arrasto é relativo, em qualquer lugar da tela.
func touch_mode() -> bool:
	return DisplayServer.is_touchscreen_available() or DesktopIcon.force_touch


## Move a nave como se o dedo tivesse arrastado `rel` (usado pelos testes).
func drag_ship(rel: Vector2) -> void:
	_drag += rel


## Um mastigador mordeu a janela `w` no ponto `pt`.
func bite_window(w, pt: Vector2, dir: Vector2) -> void:
	var res := hit_test(pt, null, LAYER_BULLET)
	if res.kind in ["target", "frame"] and res.window == w:
		_apply_hit(res, pt, dir, 0.6, "impacto")
	else:
		w.on_world_hit(pt, dir)
		spawn_explosion(pt, 0.5)
		PedroAudio.play("impacto", pt, PedroAudio.app_bus(w.app_id) if w.app_id != "" else PedroAudio.SYSTEM_BUS, 1.5, -6.0)
	w.nudge(dir * 4.0)
	desktop.fit_window(w)


## Mordida do come-come num ícone: igual a um tiro fraco (ele sacode e gira).
func bite_icon(icon, pt: Vector2, dir: Vector2) -> void:
	var res := hit_test(pt, null, LAYER_BULLET)
	if res.kind == "icon" and res.get("target") == icon:
		_apply_hit(res, pt, dir, 0.6, "impacto")
	else:
		spawn_explosion(pt, 0.5)
		PedroAudio.play("impacto", pt, PedroAudio.SYSTEM_BUS, 1.5, -6.0)


func is_ship_flying() -> bool:
	return not ship_state.is_empty()


func projectile_count() -> int:
	return _projectiles.size()


func rock_count() -> int:
	return _rocks.size()


func glyph_count() -> int:
	return _glyphs.size()


func glyph_text() -> String:
	var s := ""
	for g in _glyphs:
		s += g.ch
	return s


# ================================================================ consultas

## O que existe no ponto para um corpo da camada `layer` vindo de `source`?
## kind: "target" (controle que reage), "frame" (barra de título),
##       "icon", "over" (passa por cima de uma janela) ou "none".
## Retângulos de janelas e ícones guardados uma vez por quadro: a maioria dos
## tiros está no vazio e sai daqui sem consultar janela por janela.
var _rect_cache: Array[Rect2] = []
## Direção em que o inseto é desenhado (a mira suavizada, ver _update da nave).
var _face := Vector2.UP
## Geada da Manhã: velocidade "deslizando" no gelo (continua depois de soltar).
var _ice_v := Vector2.ZERO
var _side_view := 0.0   ## 1 = inseto de perfil, 0 = visto de cima
var _rect_frame := -1


func _refresh_rect_cache() -> void:
	var f := Engine.get_process_frames()
	if f == _rect_frame:
		return
	_rect_frame = f
	_rect_cache.clear()
	for w in desktop.get_windows_topmost_first():
		_rect_cache.append(w.get_global_rect())
	for icon in desktop.get_icons():
		_rect_cache.append(icon.get_global_rect())


## O caminho a→b passa por cima de alguma janela ou ícone? (usa o cache)
func _path_near_anything(a: Vector2, b: Vector2) -> bool:
	_refresh_rect_cache()
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(1.0)
	for r in _rect_cache:
		if r.intersects(box):
			return true
	return false


func hit_test(pt: Vector2, source, layer: int) -> Dictionary:
	if _rect_frame == Engine.get_process_frames():
		var any := false
		for r in _rect_cache:
			if r.has_point(pt):
				any = true
				break
		if not any:
			return {"kind": "none"}
	for w in desktop.get_windows_topmost_first():
		if not w.get_global_rect().has_point(pt):
			continue
		if w == source or w.interaction != Interaction.WORLD or not (w.world_mask & layer):
			return {"kind": "over", "window": w}
		var target: Node = find_target(w.content, pt)
		# o próprio conteúdo do app também pode reagir (ex.: um app que é uma tela só)
		if target == null and w.content.has_method("on_world_hit") and (not w.content.has_method("accepts_world_hit") or w.content.accepts_world_hit(pt)):
			target = w.content
		if target != null:
			return {"kind": "target", "window": w, "target": target}
		if w.is_title_bar(pt):
			return {"kind": "frame", "window": w}
		return {"kind": "over", "window": w}   # borda fina: segue até o conteúdo
	for icon in desktop.get_icons():
		if icon.interaction == Interaction.WORLD and (icon.world_mask & layer) and icon.get_global_rect().has_point(pt) and icon.hits(pt):
			return {"kind": "icon", "target": icon}
	return {"kind": "none"}


## Aplica o resultado de hit_test: chama as reações e solta a explosão.
## O som sai no canal do app atingido (ícones e frames sem app: Sistema).
## Uma janela reage a no máximo um golpe a cada WINDOW_HIT_GAP segundos; os
## outros tiros que chegam nesse meio-tempo são só absorvidos (sem tremer, sem
## explosão). Com tiro triplo eram dezenas por segundo e o celular travava.
const WINDOW_HIT_GAP := 0.12
var _last_window_hit := {}


func _apply_hit(res: Dictionary, pt: Vector2, dir: Vector2, boom := 1.0, sound := "explosao") -> bool:
	if res.kind in ["target", "frame"]:
		var now := Time.get_ticks_msec() / 1000.0
		var id: int = res.window.get_instance_id()
		if now - float(_last_window_hit.get(id, -1.0)) < WINDOW_HIT_GAP:
			return true
		_last_window_hit[id] = now
	match res.kind:
		"target":
			res.target.on_world_hit(pt, dir)
			res.window.on_world_hit(pt, dir, true)
			if mission != null:
				mission.on_window_hit(res.window, pt)
		"frame":
			res.window.on_world_hit(pt, dir)
			if mission != null:
				mission.on_window_hit(res.window, pt)
		"icon":
			res.target.on_world_hit(pt, dir)
			boom *= 0.8
			if mission != null:
				mission.on_icon_hit(res.target, pt)
		_:
			return false
	spawn_explosion(pt, boom * (0.6 if mission != null else 1.0))
	var bus := PedroAudio.app_bus(res.window.app_id) if res.has("window") and res.window.app_id != "" else PedroAudio.SYSTEM_BUS
	PedroAudio.play(sound, pt, bus, 1.3 - 0.3 * minf(boom, 1.5), linear_to_db(clampf(0.5 + boom * 0.3, 0.3, 1.0)))
	return true


## Procura o Control mais profundo sob o ponto que saiba reagir (on_world_hit).
static func find_target(node: Node, pt: Vector2) -> Node:
	for i in range(node.get_child_count() - 1, -1, -1):
		var c := node.get_child(i)
		if c is Control and c.is_visible_in_tree() and c.get_global_rect().has_point(pt):
			var deeper := find_target(c, pt)
			if deeper != null:
				return deeper
			# O Node pode recusar o impacto naquele ponto (ex.: espaço vazio do texto).
			if c.has_method("on_world_hit") and (not c.has_method("accepts_world_hit") or c.accepts_world_hit(pt)):
				return c
	return null


# ================================================================ simulação

func _process(delta: float) -> void:
	var want_mirror: bool = coop != null and coop.is_host() and mission != null and not coop.players.is_empty()
	if want_mirror != PedroAudio.mirror.is_valid():   # sons da fase vão também para os convidados
		PedroAudio.mirror = _mirror_sfx if want_mirror else Callable()
	if desktop == null:
		return
	_frame_ms = lerpf(_frame_ms, delta * 1000.0, 0.05)
	if eco:
		light_mode = true
	elif not auto_light:
		light_mode = false
	elif not light_mode and _frame_ms > 30.0:
		light_mode = true
	elif light_mode and _frame_ms < 21.0:
		light_mode = false
	_update_res(delta)
	if auto_light and light_mode and not eco and perf_mode() == "auto" and mission != null and is_ship_flying():
		# continua lento mesmo leve (mais de ~42 ms por quadro por 3 s): econômico
		_eco_slow = _eco_slow + delta if _frame_ms > 42.0 else maxf(0.0, _eco_slow - delta)
		if _eco_slow > 3.0:
			set_eco(true)
	# Esc: na missão, pausa / continua (sair é pelo menu da pausa)
	var esc := Input.is_key_pressed(KEY_ESCAPE)
	if esc and not _esc_key and mission != null and is_ship_flying():
		if is_paused():
			close_pause()
		elif not menu_open:
			open_pause()
	_esc_key = esc
	_update_dark(delta)
	if menu_open:
		return   # pausa ou menu "Ajustes" aberto: tudo parado esperando
	var bounds: Rect2 = desktop.get_global_rect().grow(40.0)
	_update_projectiles(delta, bounds)
	_update_rocks(delta, bounds)
	if is_ship_flying():
		_update_ship(delta)
		if mission != null and is_ship_flying():
			if coop and coop.is_guest() and mission.replica and not coop.last_snap.is_empty() and not is_same(coop.last_snap, _applied_snap):
				_apply_coop_snapshot(coop.last_snap)
			mission.update(delta, ship_state.pos)
			if coop and coop.is_host():
				_players_fire(delta)
			if _hid_window and Time.get_ticks_msec() < _hide_until:
				var gw = ship_state.game.window if is_instance_valid(ship_state.game) else null
				if gw and not gw.minimized:
					desktop.minimize_window(gw)
	_update_goo(delta)
	_update_particles(delta, bounds)
	# Só redesenha quando tem algo no mundo (e mais um quadro para limpar).
	# Parado, o PedroOS entra no modo econômico do Godot: não desenha a tela
	# de novo enquanto nada muda (economiza bateria no celular).
	var busy := is_ship_flying() or mission != null or not _projectiles.is_empty() \
		or not _rocks.is_empty() or not _explosions.is_empty() or not _glyphs.is_empty() \
		or Time.get_ticks_msec() < _awake_until
	if busy or _was_busy:
		fx_layer.queue_redraw()
		_shadow.queue_redraw()
		_hud.queue_redraw()
		# placar de cima: só quando algo nele mudou
		var hk: Array = mission.hud_top_key() if mission != null else []
		if hk != _hud_top_key:
			_hud_top_key = hk
			_hud_top.queue_redraw()
		var bk: Array = desktop.band_bars() if desktop.has_method("band_bars") else []
		if bk != _bars_key:
			_bars_key = bk
			_bars.queue_redraw()
		_hud_bombs.queue_redraw()
		if mission != null:
			_hud_top.modulate.a = 1.0 if mission.loading else mission.hud_top_alpha
			_hud_bombs.modulate.a = mission.hud_bombs_alpha
		_fill_batches()
	_was_busy = busy
	OS.low_processor_usage_mode = not busy


# ================================================================ rede (bordas)

## Se o corpo saiu do desktop por uma borda ligada a outro PedroOS, envia.
func _try_send_across(kind: String, pos: Vector2, vel: Vector2, extra := {}) -> bool:
	if net == null:
		return false
	var r: Rect2 = desktop.get_global_rect()
	if r.has_point(pos):
		return false
	var side := ""
	var f := 0.0
	if pos.x >= r.end.x:
		side = "right"
	elif pos.x < r.position.x:
		side = "left"
	elif pos.y >= r.end.y:
		side = "bottom"
	else:
		side = "top"
	if side == "left" or side == "right":
		f = (pos.y - r.position.y) / r.size.y
	else:
		f = (pos.x - r.position.x) / r.size.x
	return net.send_object(side, kind, clampf(f, 0.0, 1.0), vel, extra)


## Corpo chegando de outro PedroOS pela borda `edge` deste desktop.
func receive_object(kind: String, edge: String, f: float, vel: Vector2, extra := {}) -> void:
	var r: Rect2 = desktop.get_global_rect()
	var pos: Vector2
	match edge:
		"left":
			pos = Vector2(r.position.x + 2, r.position.y + f * r.size.y)
		"right":
			pos = Vector2(r.end.x - 2, r.position.y + f * r.size.y)
		"top":
			pos = Vector2(r.position.x + f * r.size.x, r.position.y + 2)
		_:
			pos = Vector2(r.position.x + f * r.size.x, r.end.y - 2)
	if kind == "bullet":
		spawn_projectile(null, pos, vel, true)
	elif kind == "rock":
		spawn_asteroid(pos, float(extra.get("r", 16.0)), vel)
	PedroAudio.play("voar", pos, PedroAudio.SYSTEM_BUS, 1.6, -10.0)


func _update_projectiles(delta: float, bounds: Rect2) -> void:
	if not _projectiles.is_empty():
		_refresh_rect_cache()
	for i in range(_projectiles.size() - 1, -1, -1):
		var p: Dictionary = _projectiles[i]
		p.life -= delta
		if p.get("local", false):   # convidado: meu tiro desenhado na hora (quem acerta é o anfitrião)
			p.pos += p.vel * delta
			var gone: bool = p.life <= 0.0 or not bounds.grow(40.0).has_point(p.pos)
			if not gone and not p.get("pierce", false) and mission != null:
				for e in mission.enemies:   # bateu num bicho: some (o estrago vem na foto)
					if p.pos.distance_squared_to(e.pos) < float(e.r) * float(e.r):
						gone = true
						break
			if gone:
				_projectiles.remove_at(i)
			continue
		if p.get("mirror", false) or p.get("ghost", false):   # espelhado / fantasma: só anda
			p.pos += p.vel * delta
			if p.life <= 0.0:
				_projectiles.remove_at(i)
			continue
		if p.get("homing", false) and mission != null:   # teleguiado: curva até o alvo
			var tgt: Vector2 = mission.nearest_target(p.pos)
			if tgt != Vector2.INF:
				var want: float = (tgt - p.pos).angle()
				var turn: float = clampf(angle_difference(p.vel.angle(), want), -6.0 * delta, 6.0 * delta)
				p.vel = p.vel.rotated(turn)
		var step: Vector2 = p.vel * delta
		var hit := false
		var bounced := false
		# alienígenas: um teste só pelo caminho inteiro do quadro
		if mission != null and not p.get("remote", false):
			var dirn: Vector2 = p.vel.normalized()
			mission.shooter = str(p.get("owner", ""))   # grupo: o ponto é de quem atirou
			var at: Vector2 = mission.hit_enemy_seg(p.pos, p.pos + step, dirn, p)
			mission.shooter = ""
			while at != Vector2.INF and p.get("pierce", false):   # laser: atravessa todos
				if p.get("frag", false):
					_fragment(p)
				at = mission.hit_enemy_seg(p.pos, p.pos + step, dirn, p)
			if at != Vector2.INF:
				p.pos = at
				if p.get("frag", false):
					_fragment(p)
				if int(p.get("bounce", 0)) > 0:   # ricochete: pula para o próximo
					p.bounce -= 1
					p.hits = [p.last_seed]
					p.life = maxf(p.life, 1.2)
					var nxt: Vector2 = mission.nearest_other(p.pos, p.last_seed)
					var spd: float = p.vel.length()
					p.vel = (nxt - p.pos).normalized() * spd if nxt != Vector2.INF else -p.vel.rotated(rng_angle())
					bounced = true
				else:
					hit = true
		# Jardim: flores (o tiro acaba nelas; a flor balança e solta pétalas)
		if not hit and not bounced and mission != null and not p.get("remote", false) and desktop and desktop.mission_bg:
			var fi: int = desktop.mission_bg.flower_hit(p.pos, p.pos + step)
			# flor com bicho do lado (minhoca saindo junto do cogumelo...): o tiro
			# passa por ela e vai no bicho; senão o bicho ficava "escondido" atrás
			if fi >= 0 and mission.enemy_near(desktop.mission_bg.flower_center(fi), FLOWER_SHIELD_R):
				fi = -1
			if fi >= 0:
				var fc: Vector2 = desktop.mission_bg.flower_center(fi)
				desktop.mission_bg.bump_flower(fi, p.vel)
				PedroAudio.play("petala" if randf() < 0.5 else "petala2", fc, PedroAudio.SYSTEM_BUS, randf_range(0.85, 1.15), -2.0)
				mission.on_flower_hit(fi, fc)
				hit = true
		# janelas, ícones e asteroides: subpassos só se o caminho passa perto de algo
		var n := 0 if hit or bounced else maxi(1, ceili(step.length() / SUBSTEP))
		if n > 0 and _rocks.is_empty() and not _path_near_anything(p.pos, p.pos + step):
			p.pos += step
			n = 0
		for s in n:
			p.pos += step / n
			var rock := _rock_at(p.pos, 0.0)
			if rock >= 0:
				_break_rock(rock, p.vel.normalized())
				hit = true
				break
			if _apply_hit(hit_test(p.pos, p.source, LAYER_BULLET), p.pos, p.vel.normalized()):
				hit = true
				break
		if not hit and int(p.get("bounce", 0)) > 0 and mission != null:   # ricochete nas bordas
			var pa: Rect2 = play_area()
			if not pa.has_point(p.pos):
				if p.pos.x < pa.position.x or p.pos.x > pa.end.x:
					p.vel.x = -p.vel.x
				if p.pos.y < pa.position.y or p.pos.y > pa.end.y:
					p.vel.y = -p.vel.y
				p.pos = p.pos.clamp(pa.position, pa.end)
				p.bounce -= 1
				p.hits = []
				p.life = maxf(p.life, 1.2)
		if not hit and _try_send_across("bullet", p.pos, p.vel):
			_projectiles.remove_at(i)   # foi para o outro PedroOS
			continue
		if hit or p.life <= 0.0 or not bounds.has_point(p.pos):
			_projectiles.remove_at(i)


func _update_rocks(delta: float, bounds: Rect2) -> void:
	for i in range(_rocks.size() - 1, -1, -1):
		if i >= _rocks.size():
			continue
		var r: Dictionary = _rocks[i]
		r.vel.y += ROCK_GRAVITY * delta
		r.rot += r.spin * delta
		var step: Vector2 = r.vel * delta
		var n := maxi(1, ceili(step.length() / SUBSTEP))
		var gone := false
		for s in n:
			r.pos += step / n
			if is_ship_flying() and r.pos.distance_to(ship_state.pos) < r.r + 12.0:
				if mission != null:
					mission.damage_player(ship_state.pos)
				else:
					_crash_ship()
				_break_rock(i, r.vel.normalized())
				gone = true
				break
			if _apply_hit(hit_test(r.pos, null, LAYER_ROCK), r.pos, r.vel.normalized(), r.r / 11.0):
				_rocks.remove_at(i)
				gone = true
				break
		if gone:
			continue
		var desk: Rect2 = desktop.get_global_rect()
		if desk.has_point(r.pos):
			r.inside = true
		elif r.inside and _try_send_across("rock", r.pos, r.vel, {"r": r.r}):
			_rocks.remove_at(i)   # caiu para o outro PedroOS
			continue
		if r.pos.y > bounds.end.y or (r.inside and not bounds.has_point(r.pos)):
			_rocks.remove_at(i)


func _rock_at(pt: Vector2, extra: float) -> int:
	for i in _rocks.size():
		if pt.distance_to(_rocks[i].pos) < _rocks[i].r + extra:
			return i
	return -1


## Explode o asteroide; se for grande, parte em dois menores.
func _break_rock(i: int, dir: Vector2) -> void:
	var r: Dictionary = _rocks[i]
	_rocks.remove_at(i)
	spawn_explosion(r.pos, r.r / 14.0)
	PedroAudio.play("pedra", r.pos, PedroAudio.SYSTEM_BUS, 1.6 - r.r / 30.0)
	if r.r > 12.0:
		var side := Vector2(-dir.y, dir.x)
		for sgn in [-1.0, 1.0]:
			spawn_asteroid(r.pos + side * sgn * r.r * 0.5, r.r * 0.55, r.vel * 0.5 + side * sgn * 160.0 + Vector2(0, -60))


func _update_ship(delta: float) -> void:
	_fx_trail_update()
	var s := ship_state
	var game = s.game
	if not is_instance_valid(game) or not game.is_inside_tree():
		dock_ship()
		return
	if _key(KEY_ESCAPE) and mission == null:
		dock_ship()
		return
	if mission != null and mission.spectator:   # servidor: sem inseto; a câmera segue quem ele assiste
		s.vel = Vector2.ZERO
		s.accel = false
		var wp := watch_pos()
		s.pos = wp if s.pos == Vector2.ZERO else s.pos.lerp(wp, 0.15)
		return
	var enter := _key(KEY_ENTER)
	if enter and not _enter_key and chat and chat.can_talk():
		chat.open_box(_overlay)   # PC: Enter abre a caixinha de fala
	_enter_key = enter
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _pointer_down_touch:
		_pointer_down = false
	if mission != null and not mission.ship_alive():
		s.vel = Vector2.ZERO
		s.accel = false
		_drag = Vector2.ZERO
		return

	# controles: teclado (WASD/setas) + controle na tela; no PC o mouse mira e o
	# clique puxa a nave; no toque o dedo arrasta a nave de qualquer lugar.
	var touch := touch_mode()
	var mv := Vector2(
		int(_key(KEY_D) or _key(KEY_RIGHT)) - int(_key(KEY_A) or _key(KEY_LEFT)),
		int(_key(KEY_S) or _key(KEY_DOWN)) - int(_key(KEY_W) or _key(KEY_UP)))
	var pointer := fx_layer.get_global_mouse_position()
	var to_ptr: Vector2 = pointer - s.pos
	var k: float = game.speed_factor() if game.has_method("speed_factor") else 1.0
	if mission != null:
		k *= mission.move_factor(s.pos)   # teia: gruda
	var moved := _drag * DRAG_GAIN * k if touch else Vector2.ZERO
	_drag = Vector2.ZERO
	if not touch and (_pointer_down or (mouse_follow() and _mouse_moved and _mouse_in_window())):
		# PC: o inseto vai quase colado no mouse, como o dedo no toque. Por
		# padrão nem precisa segurar o botão (cansava o dedo): basta mexer o mouse
		moved = (to_ptr * (1.0 - pow(0.00002, delta))).limit_length(SHIP_MAX_SPEED * 3.0 * k * delta)
	var target := mission.nearest_target(s.pos) if mission != null else Vector2.INF
	_guest_aa = false
	if PedroInput.move.length() > 0.2:
		s.aim = PedroInput.move.normalized()
	elif touch or target != Vector2.INF:
		if target != Vector2.INF:
			# mira automática no bicho mais perto (no PC também: com o mouse era
			# difícil mirar nos bichos rasteiros, lá embaixo)
			s.aim = (target - s.pos).normalized()
			_guest_aa = true
		elif moved.length() > 0.5:
			s.aim = moved.normalized()
	elif to_ptr.length() > 6.0:
		s.aim = to_ptr.normalized()
	# Para onde o inseto APARECE virado: segue a mira girando rápido, mas sem
	# pular. A mira automática troca de alvo de um quadro para o outro (um
	# morre, outro fica perto, o rasteiro sai do alcance) e o desenho ficava
	# trocando entre de perfil e visto de cima: o inseto piscava.
	if s.aim != Vector2.ZERO:
		var fa := lerp_angle(_face.angle(), s.aim.angle(), 1.0 - pow(0.0005, delta))
		_face = Vector2.from_angle(fa)
	# de perfil ou visto de cima, com folga: só troca bem longe do meio-termo
	var ax := absf(_face.x)
	if ax > 0.68:
		_side_view = 1.0
	elif ax < 0.52:
		_side_view = 0.0
	var accel := (mv.normalized() + PedroInput.move).limit_length(1.0) * SHIP_ACCEL * k
	s.vel += accel * delta
	s.vel *= pow(0.3, delta)
	s.vel = s.vel.limit_length(SHIP_MAX_SPEED * k)
	var prev_pos: Vector2 = s.pos
	s.pos += s.vel * delta
	if mission != null:
		s.pos += mission.wind_push() * delta   # rajada de vento (Ninho no Alto)
		s.pos += GardenBugs3.gust_push(mission, s.pos, play_area()) * delta   # rajada de folhas (Outono)
		s.pos += GardenBugs4.push(mission, s.pos, play_area()) * delta   # flor balançando / tromba do Cérebro
	var on_ice: bool = mission != null and GardenBugs4.on_ice(mission, s.pos)
	if on_ice:   # gelo: o inseto escorrega (demora a pegar velocidade e a parar)
		_ice_v = _ice_v.lerp(moved / maxf(delta, 0.001) + s.vel, minf(1.0, delta * 2.2)).limit_length(SHIP_MAX_SPEED * 1.4)
		s.pos += _ice_v * delta - s.vel * delta
		if moved != Vector2.ZERO:
			s.last_dir = moved.normalized()
	else:
		if _ice_v.length() > 5.0:   # saindo do gelo: ainda desliza um pouquinho
			s.pos += _ice_v * delta
		_ice_v = _ice_v.lerp(Vector2.ZERO, minf(1.0, delta * 5.0))
	if moved != Vector2.ZERO and not on_ice:
		s.pos += moved
		s.vel = s.vel.lerp(moved / maxf(delta, 0.001), 0.5).limit_length(SHIP_MAX_SPEED * k) * 0.15
		s.last_dir = moved.normalized()
	s.accel = accel.length() > 0.0 or moved.length() > 0.5
	if mission != null:
		s.pos = mission.block_walls(prev_pos, s.pos)   # Labirinto: paredes de terra não deixam passar

	# limites da área útil (quica nas bordas)
	var area: Rect2 = desktop.work_area()
	area.position += desktop.get_global_rect().position
	area = area.grow(-12.0)
	if coop and coop.is_guest() and coop.host_area.has_area():
		area = coop.guest_field().grow(-12.0)   # convidado: fica no campo do anfitrião
	if s.pos.x < area.position.x or s.pos.x > area.end.x:
		s.vel.x = -s.vel.x * 0.6
	if s.pos.y < area.position.y or s.pos.y > area.end.y:
		s.vel.y = -s.vel.y * 0.6
	s.pos = s.pos.clamp(area.position, area.end)

	# tiros
	s.cool -= delta
	# Na Missão a mira é automática; no toque só atira com o dedo na tela (tirou
	# o dedo, para de atirar). No PC atira sozinha enquanto houver alvo.
	var auto_fire: bool = mission != null and target != Vector2.INF and not touch and not _pointer_down and auto_fire_on()
	var firing: bool = _key(KEY_SPACE) or _pointer_down or PedroInput.fire or auto_fire
	if mission != null:
		if _key(KEY_B) and not _bomb_key:
			mission.use_bomb()
		_bomb_key = _key(KEY_B)
		# troca de arma: 1..6 escolhem a guardada, Q volta ao tiro normal
		var wk := -1
		for n in 6:
			if _key((KEY_1 + n) as Key):
				wk = n + 1
		if _key(KEY_Q):
			wk = 0
		if wk != _weapon_key and wk >= 0:
			if wk == 0:
				mission.select_weapon(-1)
			else:
				mission.select_weapon_key(wk)
		_weapon_key = wk
	var spec: Dictionary = mission.fire_spec() if mission != null else {}
	var ghost: bool = mission != null and mission.is_ghost()
	if ghost:
		spec = {"cool": 0.2}   # fantasma: tiro comum que não acerta
	if coop and coop.is_guest() and mission != null:
		_guest_firing = firing   # o tiro do convidado nasce no anfitrião
		_guest_auto = auto_fire
		_guest_aa = _guest_aa or auto_fire   # mira automática: quem mira é o anfitrião
		# som do meu tiro na hora (o tiro de verdade nasce no anfitrião e chega
		# atrasado; o barulho não pode esperar)
		if firing and s.cool <= 0.0 and not spec.get("charge", false):
			s.cool = maxf(float(spec.get("cool", 0.14)), 0.12) if not spec.get("beam", false) else 0.16
			if not ghost and not spec.get("beam", false) and not spec.get("bolt", false):
				_guest_local_shot(s, spec)
			if spec.get("beam", false):
				PedroAudio.play("tiro", s.pos, PedroAudio.app_bus(game.window.app_id), 0.55, -16.5)
			elif mission.weapon == "rapido":
				PedroAudio.play("tiro_rapido", s.pos, PedroAudio.app_bus(game.window.app_id), 1.0, -12.0)
			else:
				PedroAudio.play("tiro", s.pos, PedroAudio.app_bus(game.window.app_id), 1.0, -11.5)
		if spec.get("charge", false):   # convidado: o anel de carga anda na tela dele também
			_charge_tick(s, firing and not auto_fire, auto_fire, delta, "", false)
		firing = false
	if spec.get("charge", false) and not ghost and mission.ship_alive() and not (coop and coop.is_guest()):
		# Canhão: segurar carrega, soltar dispara (no PC sem tecla: carrega e solta sozinho)
		_charge_tick(s, _key(KEY_SPACE) or _pointer_down or PedroInput.fire, auto_fire, delta, "", true)
	elif firing and spec.get("beam", false) and mission.ship_alive():
		mission.beam_frame(s.pos + s.aim * 18.0, s.aim)   # raio de energia: contínuo
		if s.cool <= 0.0:
			s.cool = 0.16
			PedroAudio.play("tiro", s.pos, PedroAudio.app_bus(game.window.app_id), 0.55, -16.5)
	elif firing and s.cool <= 0.0:
		# power-ups da Missão mudam o tiro
		s.cool = float(spec.get("cool", 0.14))
		if spec.get("bolt", false):
			mission.fire_bolt(s.pos, s.aim)
		else:
			var origins: Array = [s.pos]
			if spec.get("drones", false):
				origins.append_array(mission.drone_positions(s.pos))
			if spec.get("robots", false):
				origins.append_array(mission.robot_positions("", s.pos, s.aim))
			if spec.get("guided", false):
				origins.append(mission.my_guided_pos())
			for o in origins:
				for a in spec.get("spread", [0.0]):
					var dir: Vector2 = s.aim.rotated(a)
					var pr := spawn_projectile(game.window, o + dir * 16.0, dir * BULLET_SPEED * float(spec.get("speed", 1.0)))
					if ghost:
						pr.ghost = true
					for flag in ["pierce", "homing", "frag"]:
						if spec.get(flag, false):
							pr[flag] = true
					if spec.has("life"):
						pr.life = float(spec.life)
					if spec.has("bounce"):
						pr.bounce = int(spec.bounce)
		if mission != null and mission.weapon == "rapido":   # metralhadora: som próprio em cada tiro
			PedroAudio.play("tiro_rapido", s.pos, PedroAudio.app_bus(game.window.app_id), 1.0, -12.0)
		else:
			PedroAudio.play("tiro", s.pos, PedroAudio.app_bus(game.window.app_id), 1.0, -4.0 if mission == null else -11.5)   # -25% na missão

	# colisões
	var home: Rect2 = game.window.get_global_rect()
	if not home.has_point(s.pos):
		s.left = true
	var res := hit_test(s.pos, game.window, LAYER_SHIP)
	if s.left and mission == null and res.kind == "over" and res.window == game.window:
		dock_ship()   # entrou de volta na própria janela
		return
	s.bump -= delta
	if s.bump <= 0.0 and res.kind in ["target", "frame", "icon"] and not ghost:
		var dir: Vector2 = s.vel.normalized() if s.vel.length() > 1.0 else s.get("last_dir", s.aim)
		if res.has("window"):
			# a nave empurra a janela
			res.window.nudge(dir * 16.0)
			desktop.fit_window(res.window)
		_apply_hit(res, s.pos, dir, 0.6, "impacto")
		s.vel = -s.vel * 0.6
		s.pos -= dir * 10.0
		s.bump = 0.3


func _crash_ship() -> void:
	spawn_explosion(ship_state.pos, 2.2)
	PedroAudio.play("explosao", ship_state.pos, PedroAudio.SYSTEM_BUS, 0.7)
	var game = ship_state.game
	dock_ship()
	if is_instance_valid(game):
		game.ship = game.size / 2


func _on_overlay_input(event: InputEvent) -> void:
	# Marcador "aqui!": o toque (ou clique) depois de "Marcar um lugar" diz onde;
	# no PC o botão do meio do mouse marca direto. Esse toque não mexe a nave.
	if chat and chat.can_talk():
		var pressed_at := Vector2.INF
		if event is InputEventScreenTouch and event.pressed:
			pressed_at = event.position
		elif event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
			if event.button_index == MOUSE_BUTTON_MIDDLE or (event.button_index == MOUSE_BUTTON_LEFT and chat.marking):
				pressed_at = event.position
		if pressed_at != Vector2.INF and (chat.marking or event is InputEventMouseButton):
			chat.place_mark(_overlay.get_global_transform() * pressed_at)
			return
	# O arrasto usa a diferença entre posições do dedo, não event.relative:
	# no navegador o relative vem em outra escala.
	# Vários dedos: só o primeiro que encosta fora do HUD pilota e atira.
	# Um segundo dedo na bombinha não mexe na nave, e soltar ele não para o tiro.
	# Ajudante guiado: o dedo (ou o mouse) que encosta nele arrasta ele, não a nave.
	if event is InputEventScreenTouch and not event.pressed and event.index == _guided_finger:
		_guided_finger = -1
		if mission != null:
			mission.release_guided()
		return
	if event is InputEventScreenDrag and event.index == _guided_finger:
		if mission != null:
			mission.drag_guided(_overlay.get_global_transform() * event.position)
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and _guided_finger != -1:
		return   # eco do toque como mouse: quem manda é o dedo
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and mission != null and mission.try_grab_guided(_overlay.get_global_transform() * event.position):
			_guided_mouse = true
			return
		if not event.pressed and _guided_mouse:
			_guided_mouse = false
			mission.release_guided()
			return
	if event is InputEventMouseMotion and _guided_mouse:
		if mission != null:
			mission.drag_guided(_overlay.get_global_transform() * event.position)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_hud_fingers.erase(event.index)   # dedo encostou de novo: esquece o papel antigo
			if mission != null and mission.try_grab_guided(_overlay.get_global_transform() * event.position):
				_guided_finger = event.index
				return
			if mission != null and mission.try_hud_tap(_overlay.get_global_transform() * event.position):
				_hud_fingers[event.index] = true   # dedo da bombinha
				return
			if _pilot_finger != -1 and _pilot_finger != event.index:
				return   # outro dedo enquanto um já pilota: ignora
			_pilot_finger = event.index
		else:
			if _hud_fingers.has(event.index):
				_hud_fingers.erase(event.index)
				return   # soltou o dedo da bombinha: o tiro continua
			if event.index != _pilot_finger:
				return
			_pilot_finger = -1
		_pointer_down_touch = event.pressed
		_pointer_down = event.pressed
		_last_ptr = event.position
		if event.pressed and mission != null and mission.wants_tap():
			mission.on_tap()
	elif event is InputEventScreenDrag:
		if event.index != _pilot_finger:
			return   # só o dedo que pilota arrasta a nave
		_drag_to(event.position)
		_got_screen_drag = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if _pointer_down_touch:
			return   # já tratado pelo toque
		# no celular o Godot repete cada toque como clique de mouse (DEVICE_ID_EMULATION):
		# o toque já tratou a bombinha, então o clique "eco" não pode soltar outra
		if event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION and mission != null \
				and mission.try_hud_tap(_overlay.get_global_transform() * event.position):
			return
		_pointer_down = event.pressed
		_last_ptr = event.position
		if event.pressed and mission != null and mission.wants_tap():
			mission.on_tap()
	elif event is InputEventMouseMotion and event.relative.length() > 0.5 and not _pointer_down_touch:
		_mouse_moved = true   # o inseto só passa a seguir o mouse depois que ele se mexe
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) and not _got_screen_drag:
		_drag_to(event.position)   # toque emulado como mouse (e testes)


## Celular em pé: o jogo fica numa faixa no meio e sobram partes pretas em cima
## e embaixo. Um dedo que encosta nessas partes também pilota (dá para jogar
## com o dedo lá embaixo da tela). Os toques dentro do jogo seguem o caminho
## normal (o _overlay); aqui só entram os dedos que começaram na parte preta.
var _bar_fingers := {}
var _hud_top_key: Array = []

func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if mission == null or desktop == null or not desktop.get("_portrait_fit"):
		_bar_fingers.clear()
		return
	var idx: int = event.index
	if event is InputEventScreenTouch and event.pressed:
		if desktop.get_global_rect().has_point(event.position):
			return   # dentro do jogo: caminho normal
		for b in [_pause_btn, _talk_btn]:   # botões que moram na faixa (pausa, falar)
			if b != null and b.visible and b.get_global_rect().has_point(event.position):
				return
		_bar_fingers[idx] = true
	elif not _bar_fingers.has(idx):
		return
	var ev: InputEvent = event.duplicate()
	ev.position = _overlay.get_global_transform().affine_inverse() * event.position
	if event is InputEventScreenTouch and not event.pressed:
		_bar_fingers.erase(idx)
	_on_overlay_input(ev)
	get_viewport().set_input_as_handled()


## Distância (além do raio do bicho) em que uma flor/cogumelo deixa de segurar o tiro.
const FLOWER_SHIELD_R := 70.0

var _last_ptr := Vector2.INF
var _pilot_finger := -1      ## índice do dedo que pilota (-1 = nenhum)
var _guided_finger := -1     ## dedo que está arrastando o ajudante guiado
var _guided_mouse := false   ## mouse arrastando o ajudante guiado
var _hud_fingers := {}       ## dedos que tocaram numa bombinha
var _hid_window := false   ## a missão minimizou a janela da nave
var _menu_btn: Button
var _talk_btn: Button
var _enter_key := false
var menu_open := false     ## menu "Ajustes" aberto: a missão fica pausada
var _bomb_key := false
var coop: PedroCoop          ## jogo em dupla (criado por setup_coop, depois do net)
var online: PedroOnline
var chat: PedroChat         ## balõezinhos de fala na sala      ## jogar junto pela internet (Supabase + WebRTC)
var _guest_firing := false   ## convidado: dedo/tecla de tiro (o tiro sai no anfitrião)
var _guest_aa := false       ## convidado: a mira é automática (o anfitrião mira por ele, sem atraso da rede)
var _guest_auto := false     ## convidado: o tiro é o automático do PC (sem dedo/tecla)


# ------------------------------------------------ Canhão (tiro carregado)

const CHARGE_FULL := 1.2     ## segundos para carregar tudo
const CHARGE_MIN := 0.05     ## menos que isso não sai nada


## Um quadro do Canhão para a nave `st` (a minha ou a de um convidado):
## segurando, carrega; ao soltar (ou cheio, no tiro automático), dispara.
## `fire`: false só anima o anel (convidado: o tiro nasce no anfitrião).
func _charge_tick(st: Dictionary, held: bool, auto: bool, delta: float, owner: String, fire: bool) -> void:
	var c: float = float(st.get("charge", 0.0))
	if held or auto:
		c = minf(CHARGE_FULL, c + delta)
	var was: bool = st.get("held", false)
	st.held = held
	var let_go: bool = (was and not held) or (auto and not held and c >= CHARGE_FULL)
	if let_go and c >= CHARGE_MIN:
		if fire:
			fire_charged(st.pos, st.aim, c / CHARGE_FULL, owner)
		c = 0.0
	elif not held and not auto:
		c = 0.0
	st.charge = c


## Solta a bola do Canhão. k: 0..1 (quanto carregou).
func fire_charged(pos: Vector2, aim: Vector2, k: float, owner: String) -> void:
	k = clampf(k, 0.0, 1.0)
	var pr := spawn_projectile(ship_state.game.window, pos + aim * 20.0, aim * BULLET_SPEED * lerpf(1.1, 0.75, k))
	pr.owner = owner
	pr.pierce = k >= 0.5            # cheia (ou quase) atravessa vários
	pr["charged"] = k
	pr["rad"] = lerpf(3.0, 26.0, k)
	pr["dmg"] = 1 + roundi(k * 5.0)  # cheia: 6 de dano
	pr.life = 2.2
	PedroAudio.play("tiro", pos, PedroAudio.SYSTEM_BUS, lerpf(1.2, 0.45, k), lerpf(-12.0, -2.0, k))
	if k >= 0.95:
		spawn_explosion(pos + aim * 26.0, 0.7)   # coice do tiro cheio
var _applied_snap := {}      ## convidado: última foto aplicada
var _was_busy := true
static var _awake_until := 0


## Quem gera imagem num SubViewport com o desktop parado chama isto antes:
## sem quadros desenhados (modo econômico) a imagem nunca ficaria pronta.
static func keep_awake(seconds := 0.5) -> void:
	_awake_until = maxi(_awake_until, Time.get_ticks_msec() + int(seconds * 1000.0))
	OS.low_processor_usage_mode = false
var _fx_tris := PedroDraw.Tris.new()   ## lote de triângulos do fx (tiros, explosões)
## Ao escolher a fase pelo menu, o clique no menu devolve o foco à janela da nave
## (e o foco a restaura). Até este instante a missão volta a escondê-la.
var _hide_until := 0

func _drag_to(p: Vector2) -> void:
	if _last_ptr != Vector2.INF:
		var d := p - _last_ptr
		if d.length() < 400.0:   # pulo grande = outro dedo / evento perdido
			_drag += d
	_last_ptr = p


func _update_goo(delta: float) -> void:
	for i in range(_goo.size() - 1, -1, -1):
		var g: Dictionary = _goo[i]
		g.t += delta
		g.vel.y += 70.0 * delta   # sobe devagar e vai perdendo força
		g.vel.x *= 1.0 - 2.0 * delta
		g.pos += g.vel * delta
		if g.t >= g.life:
			_goo.remove_at(i)
	_goo_sound = maxf(0.0, _goo_sound - delta)
	if mission == null or not is_ship_flying() or is_paused():
		_goo_last = Vector2.INF
		return
	var p: Vector2 = ship_state.pos
	var moved := 0.0 if _goo_last == Vector2.INF else p.distance_to(_goo_last) / maxf(delta, 0.001)
	_goo_last = p
	var col: Color = mission.goo_color(p)
	if col.a <= 0.0 or moved < 15.0:   # só passando por cima (parado não)
		_goo_spawn = 0.0
		return
	_goo_spawn += delta * (16.0 if eco else 28.0)
	var cap := 24 if eco else 48
	while _goo_spawn >= 1.0:
		_goo_spawn -= 1.0
		if _goo.size() >= cap:
			break
		var off := Vector2(randf_range(-14.0, 14.0), randf_range(0.0, 10.0))
		_goo.append({"pos": p + off, "vel": Vector2(randf_range(-30.0, 30.0), randf_range(-130.0, -75.0)), "t": 0.0,
			"life": randf_range(0.45, 0.75), "col": Color(col.r * randf_range(0.85, 1.1), col.g * randf_range(0.85, 1.1), col.b, 1.0), "s": randf_range(4.5, 7.5)})
	if _goo_sound <= 0.0:   # lama escorrendo, de tempo em tempo enquanto atravessa
		_goo_sound = randf_range(0.42, 0.55)
		mission._bus_play("lama" if randf() < 0.5 else "lama2", p, randf_range(0.85, 1.12), -3.0)


func _update_particles(delta: float, bounds: Rect2) -> void:
	for i in range(_glyphs.size() - 1, -1, -1):
		var g: Dictionary = _glyphs[i]
		g.t += delta
		g.vel.y += 900.0 * delta
		g.pos += g.vel * delta
		g.rot += g.spin * delta
		if g.t >= g.life or g.pos.y > bounds.end.y:
			_glyphs.remove_at(i)
	for i in range(_explosions.size() - 1, -1, -1):
		_explosions[i].t += delta
		if _explosions[i].t >= _explosions[i].dur:
			_explosions.remove_at(i)


# ================================================================ desenho

## Bordas ligadas a outro PedroOS brilham, com o nome do vizinho.
func _draw_linked_edges(origin: Vector2) -> void:
	if net == null:
		return
	var r: Rect2 = desktop.get_global_rect()
	r.position -= origin
	var font := ThemeDB.fallback_font
	var pulse := 0.55 + 0.25 * sin(Time.get_ticks_msec() / 300.0)
	for side in PedroNet.OPPOSITE:
		var id := net.peer_for_side(side)
		if id == "":
			continue
		var col := Color(1.0, 0.45, 0.85, pulse if net.is_online(id) else 0.25)
		var bar: Rect2
		match side:
			"left":
				bar = Rect2(r.position.x, r.position.y, 5, r.size.y)
			"right":
				bar = Rect2(r.end.x - 5, r.position.y, 5, r.size.y)
			"top":
				bar = Rect2(r.position.x, r.position.y, r.size.x, 5)
			_:
				bar = Rect2(r.position.x, r.end.y - 5, r.size.x, 5)
		fx_layer.draw_rect(bar, col)
		var label: String = net.peers[id].name
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var at := bar.get_center() + Vector2(-w / 2.0, -10)
		at = at.clamp(r.position + Vector2(10, 18), r.end - Vector2(w + 10, 50))
		fx_layer.draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, col.a))
		fx_layer.draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)

var _shadow: Node2D
var _hud: Node2D
## Medição (testes de desempenho): tempo gasto em cada desenho, em µs.
static var prof_on := false
static var prof := {}
var _hud_top: Node2D
var _bars: Node2D
var _bars_key := []
var _dark: ColorRect
var _dark_now := 0.0


static func _dark_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec2 rsize = vec2(1280.0, 720.0);
uniform float dark = 0.6;
uniform vec4 lamps[8];      // x, y, raio de lado, raio de cima a baixo (elipse)
uniform float lampw[8];     // força de cada luz
uniform int nlights = 0;
varying vec2 lp;
void vertex() {
	lp = VERTEX;   // posição dentro do retângulo (em pixels do jogo)
}
void fragment() {
	vec2 p = lp;
	float a = dark;
	for (int i = 0; i < 8; i++) {
		if (i >= nlights) { break; }
		vec4 L = lamps[i];
		float d = length((p - L.xy) / L.zw);
		a *= 1.0 - lampw[i] * (1.0 - smoothstep(0.3, 1.0, d));
	}
	COLOR = vec4(0.01, 0.02, 0.07, a);
}
"""
	return sh


## Atualiza o escuro da noite: quanto escuro e onde tem luz (insetos).
func _update_dark(delta: float) -> void:
	var want := 0.0
	if mission != null and is_ship_flying():
		want = GardenBugs.darkness(mission)
	_dark_now = move_toward(_dark_now, want, delta * 0.8)
	if mission == null:   # saiu da fase escura: some na hora (sem fase não há luzes)
		_dark_now = 0.0
	_dark.visible = _dark_now > 0.01
	if not _dark.visible:
		return
	var origin := fx_layer.get_global_rect().position
	var area := play_area()
	# cada luz: [x, y, raio de lado, raio vertical, força]. A luz do inseto é
	# mais larga que alta (pega mais o que está na mesma altura/profundidade
	# que ele) e ainda faz uma poça de luz no chão logo abaixo.
	var lights: Array = []
	var base_r := area.size.y * 0.36
	var add_insect := func(pos: Vector2, k: float, w: float) -> void:
		var r := base_r * k
		lights.append([pos.x - origin.x, pos.y - origin.y, r * 1.3, r * 0.78, w])
		lights.append([pos.x - origin.x, pos.y - origin.y + r * 0.42, r * 0.95, r * 0.3, w * 0.55])   # poça no chão
	if mission.ship_alive():   # o meu inseto (o vaga-lume ilumina mais)
		add_insect.call(ship_state.pos, (1.45 if InsectArt.current() == "vagalume" else 1.0) * GardenBugs3.light_boost(mission), 1.0)
	if coop and coop.active():   # os colegas também têm a sua luzinha
		var others: Array = []
		if coop.is_host():
			for id in coop.players:
				if coop.players[id].pos != Vector2.INF:
					others.append([coop.players[id].pos, str(coop.players[id].get("ins", ""))])
		else:
			for e in coop.last_snap.get("pl", []):
				if e is Array and e.size() >= 3 and str(e[0]) != "":
					others.append([coop.to_guest(Vector2(e[1], e[2])), str(e[16]) if e.size() > 16 else ""])
		for o in others:
			if lights.size() >= 6:
				break
			add_insect.call(o[0], (1.45 if o[1] == "vagalume" else 1.0) * 0.8, 0.9)
	# o chefão aparece no escuro (olhos acesos): uma luz fraquinha nele
	for fl in GardenBugs3.extra_lights(mission):   # vaga-lumes amigos (Lago à Noite)
		if lights.size() < 7:
			lights.append([fl[0].x - origin.x, fl[0].y - origin.y, fl[1], fl[1] * 0.8, fl[2]])
	if not mission.boss.is_empty() and mission.enemies.has(mission.boss) and lights.size() < 8:
		var bp: Vector2 = mission.boss.pos
		var br := float(mission.boss.r) * 2.6
		lights.append([bp.x - origin.x, bp.y - origin.y, br, br, 0.75])
	var bg = mission._bg()   # a lua: luz fraquinha só nela (não clareia o céu todo)
	if bg != null and lights.size() < 8:
		var ml: Array = bg.moon_light()
		if not ml.is_empty():
			lights.append([ml[0].x - origin.x, ml[0].y - origin.y, ml[1], ml[1], 0.6])
	var m: ShaderMaterial = _dark.material
	m.set_shader_parameter("rsize", _dark.size)
	m.set_shader_parameter("dark", _dark_now)
	var lp := PackedVector4Array()
	var lw := PackedFloat32Array()
	for i in 8:
		if i < lights.size():
			var l: Array = lights[i]
			lp.append(Vector4(l[0], l[1], maxf(1.0, l[2]), maxf(1.0, l[3])))
			lw.append(l[4])
		else:
			lp.append(Vector4(-9999, -9999, 1, 1))
			lw.append(0.0)
	m.set_shader_parameter("lamps", lp)
	m.set_shader_parameter("lampw", lw)
	m.set_shader_parameter("nlights", lights.size())
var _hud_bombs: Node2D
var _shot_batch: MultiMeshInstance2D
var _part_batch: MultiMeshInstance2D
## Brilho: halos com mistura aditiva (somam luz ao que está atrás) nos tiros,
## nas explosões e nas bombas, todos num lote só. Custa quase nada.
var _glow_batch: MultiMeshInstance2D
var _weapon_key := -1      ## tecla de troca de arma apertada no quadro anterior
var glow_on := true        ## ajuste "Brilho nos tiros e explosões" (jogo/brilho)
var auto_light := true     ## modo leve automático quando o quadro passa de 30 ms
## Modo econômico (celular fraco, ex.: Redmi A3): além do modo leve, sem sombra,
## sem brilho do sol e sem pólen, 30 quadros por segundo certinhos (sobra tempo
## para o som não picotar), volume 3D dos bichos mais fino e menos vozes de som.
## Liga sozinho: pela placa de vídeo (a página avisa em window.jardimFraco) ou se
## o jogo continuar lento mesmo no modo leve. Fica ligado até fechar o jogo.
var eco := false
var _eco_slow := 0.0
const ECO_FPS := 30
## Resolução menor só durante a fase, em celular com placa de vídeo fraca
## (window.jardimFraco) e quadros lentos: a página desenha menos pixels e o
## navegador estica. Menu, pausa e telas de fora voltam à resolução normal
## (para dar para ler). Desce em degraus e não fica subindo e descendo.
const RES_STEPS := [1.0, 0.75, 0.6, 0.5, 0.42, 0.35, 0.3]
var weak_gpu := false
var _res_step := 0        ## degrau escolhido para a fase (fica entre as fases)
var _res_now := 1.0       ## o que a página está usando agora
var _res_slow := 0.0
var _res_pending := -1.0  ## resolução a aplicar daqui a pouco (depois de mostrar o aviso)
var _res_wait := 0        ## quadros até aplicar (o aviso precisa aparecer antes do tranco)
var _res_msg: Label
var _res_msg_t := 0.0
var _res_ask: Control
var _res_ask_big := false   ## estava muito lento quando perguntou (desce 2 degraus)


## Resposta guardada: "" = ainda não perguntou, "sim" ou "nao".
func res_answer() -> String:
	return str(PedroSettings.get_value("jogo", "resolucao_menor", ""))


func set_res_answer(v: String) -> void:
	PedroSettings.set_value("jogo", "resolucao_menor", v)
	if v == "nao" and _res_step != 0:
		_res_step = 0   # desliga já: volta à resolução normal


## O jogo ficou lento: pausa e pergunta se pode diminuir a resolução.
func _ask_res() -> void:
	if _res_ask == null:
		_res_ask = Control.new()
		_res_ask.set_anchors_preset(Control.PRESET_FULL_RECT)
		_res_ask.mouse_filter = Control.MOUSE_FILTER_STOP
		var dim := ColorRect.new()
		dim.color = Color(0.0, 0.05, 0.02, 0.7)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_res_ask.add_child(dim)
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_res_ask.add_child(center)
		var box := VBoxContainer.new()
		box.name = "Box"
		box.add_theme_constant_override("separation", 16)
		center.add_child(box)
		var lb := Label.new()
		lb.name = "Text"
		lb.text = "O jogo está lento neste aparelho.\nDiminuir a resolução para ficar mais rápido?\n(a imagem fica um pouco menos nítida)"
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.add_theme_font_override("font", ShipTitle.bold_font())
		lb.add_theme_constant_override("outline_size", 6)
		lb.add_theme_color_override("font_outline_color", Color(0.02, 0.08, 0.03))
		lb.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
		box.add_child(lb)
		var yes := Button.new()
		yes.text = "Sim, diminuir"
		ShipTitle.style_button(yes, Color(0.55, 0.9, 0.35))
		yes.pressed.connect(_res_reply.bind("sim"))
		box.add_child(yes)
		var no := Button.new()
		no.text = "Não, deixar como está"
		ShipTitle.style_button(no, Color(1.0, 0.7, 0.4))
		no.pressed.connect(_res_reply.bind("nao"))
		box.add_child(no)
		var hint := Label.new()
		hint.name = "Hint"
		hint.text = "Dá para mudar depois em Pausa > Ajustes."
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_color_override("font_color", Color(0.85, 0.9, 0.8))
		box.add_child(hint)
		_overlay.add_child(_res_ask)
	var fs := clampi(_button_font_size() + 4, 22, 36)
	var w := minf(get_viewport().get_visible_rect().size.x - 40.0, fs * 22.0)
	for c in _res_ask.find_child("Box", true, false).get_children():
		if c is Label:
			c.add_theme_font_size_override("font_size", fs if c.name == "Text" else int(fs * 0.75))
			c.custom_minimum_size.x = w
		elif c is Button:
			c.add_theme_font_size_override("font_size", fs)
			c.custom_minimum_size = Vector2(minf(w, fs * 14.0), fs * 2.4)
	_res_ask.visible = true
	menu_open = true   # o jogo para enquanto pergunta


func _res_reply(v: String) -> void:
	set_res_answer(v)
	if v == "sim" and _res_step == 0:
		_res_step = mini(2 if _res_ask_big else 1, RES_STEPS.size() - 1)
	_res_ask.visible = false
	menu_open = false
var sprites: EnemySprites   ## imagens prontas dos alienígenas


func _make_batch(tex: Texture2D) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = 0
	var mi := MultiMeshInstance2D.new()
	mi.multimesh = mm
	mi.texture = tex
	fx_layer.add_child(mi)
	return mi


static func _soft_dot() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.28, 0.5, 0.62, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## Halo macio (imagem pronta, feita uma vez): forte no meio, some devagar.
static var _glow_cache: Texture2D
static func _glow_tex() -> Texture2D:
	if _glow_cache == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.15, 0.4, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_glow_cache = t
	return _glow_cache


func set_glow(on: bool) -> void:
	glow_on = on
	PedroSettings.set_value("jogo", "brilho", on)


static func _square() -> Texture2D:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


## Preenche os lotes com os tiros dos alienígenas e as fagulhas (1 vez por quadro).
func _fill_batches() -> void:
	var origin := fx_layer.get_global_rect().position
	var mm := _shot_batch.multimesh
	var shots: Array = mission.shots if mission != null and is_ship_flying() else []
	var n := shots.size() * 2
	if mm.instance_count < n:
		mm.instance_count = maxi(n, 64)
	mm.visible_instance_count = n
	var i := 0
	for sh in shots:
		var p: Vector2 = sh.pos - origin
		var d: float = (sh.r + 3.0) * 2.2
		mm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(d, d), 0.0, p))
		mm.set_instance_color(i, sh.color)
		mm.set_instance_transform_2d(i + 1, Transform2D(0.0, Vector2(sh.r, sh.r), 0.0, p))
		mm.set_instance_color(i + 1, Color(1, 1, 1, 0.9))
		i += 2
	var pm := _part_batch.multimesh
	var total := _goo.size()
	for e in _explosions:
		total += e.parts.size()
	if pm.instance_count < total:
		pm.instance_count = maxi(total, 128)
	pm.visible_instance_count = total
	i = 0
	for e in _explosions:
		var k: float = e.t / e.dur
		var c: Vector2 = e.pos - origin
		var col := Color(1.0, 0.8 - 0.6 * k, 0.2, 1.0 - k)
		for v in e.parts:
			pm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(4, 4), 0.0, c + v * e.t * (1.0 - k * 0.5)))
			pm.set_instance_color(i, col)
			i += 1
	for g in _goo:   # gotinhas do mel / teia / baba: crescem um pouco e somem
		var kg: float = g.t / g.life
		var sz: float = g.s * (1.0 + kg * 0.5)
		pm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(sz, sz), 0.0, g.pos - origin))
		pm.set_instance_color(i, Color(g.col, 0.9 * (1.0 - kg * kg)))
		i += 1
	_fill_glow(origin, shots)


## Halos dos tiros, explosões e bombas, e o clarão do chefão explodindo.
## (Um Light2D no chefão foi medido: quase dobrava o tempo de cada quadro,
## porque redesenha a cena toda. O clarão aditivo custa ~1/7 disso.)
func _fill_glow(origin: Vector2, shots: Array) -> void:
	var gm := _glow_batch.multimesh
	if not glow_on or light_mode:
		gm.visible_instance_count = 0
		return
	var flying := mission != null and is_ship_flying()
	var dying: bool = flying and mission.state == "boss_dying"
	var bombs: Array = mission.bomb_fx if flying else []
	var n := shots.size() + _projectiles.size() + _explosions.size() * 2 + bombs.size() + (1 if dying else 0)
	if gm.instance_count < n:
		gm.instance_count = maxi(n, 128)
	gm.visible_instance_count = n
	var i := 0
	for sh in shots:   # tiros dos alienígenas: halo da cor do tiro
		var d: float = (sh.r + 3.0) * 7.0
		gm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(d, d), 0.0, sh.pos - origin))
		gm.set_instance_color(i, Color(sh.color, 0.45))
		i += 1
	for p in _projectiles:   # tiros da nave
		var col := Color(0.5, 0.85, 1.0, 0.4)
		if p.get("ghost", false):
			col.a = 0.0
		elif p.get("pierce", false) or p.get("remote", false):
			col = Color(1.0, 0.4, 0.6, 0.45)
		gm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(30, 30), 0.0, p.pos - origin))
		gm.set_instance_color(i, col)
		i += 1
	for e in _explosions:   # clarão laranja que cresce + miolo branco que some rápido
		var k: float = e.t / e.dur
		var m: float = e.k
		var c: Vector2 = e.pos - origin
		var d1: float = (50.0 + 150.0 * k) * m
		gm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(d1, d1), 0.0, c))
		gm.set_instance_color(i, Color(1.0, 0.55, 0.2, 0.85 * pow(1.0 - k, 1.5)))
		var d2: float = 60.0 * m * (1.0 - k * 0.5)
		gm.set_instance_transform_2d(i + 1, Transform2D(0.0, Vector2(d2, d2), 0.0, c))
		gm.set_instance_color(i + 1, Color(1.0, 0.95, 0.8, 0.9 * pow(1.0 - k, 3.0)))
		i += 2
	for b in bombs:   # bomba: clarão grande
		var k: float = b.t / 0.7
		var d: float = 200.0 + 700.0 * k
		gm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(d, d), 0.0, b.pos - origin))
		gm.set_instance_color(i, Color(1.0, 0.85, 0.55, 0.75 * (1.0 - k)))
		i += 1
	if dying:   # chefão explodindo: clarão enorme que pisca, "acende" o fundo
		var bp: Vector2 = ship_state.pos if mission.boss.is_empty() else mission.boss.pos
		gm.set_instance_transform_2d(i, Transform2D(0.0, Vector2(1100, 1100), 0.0, bp - origin))
		gm.set_instance_color(i, Color(1.0, 0.6, 0.3, randf_range(0.3, 0.55)))
		i += 1


## Fantasma: anel tracejado; enquanto um amigo encosta, enche (verde) até voltar.
func _draw_revive_ring(c: Vector2, progress: float) -> void:
	for k in 12:
		var a0 := TAU * k / 12.0 + mission.time * 0.8
		fx_layer.draw_arc(c, 30.0, a0, a0 + TAU / 24.0, 3, Color(0.8, 0.85, 1.0, 0.35), 2.0)
	if progress > 0.0:
		fx_layer.draw_arc(c, 30.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(progress, 0.0, 1.0), 40, Color(0.5, 1.0, 0.6, 0.95), 4.0)


## Jogo em grupo: as naves dos outros, cada uma com a sua cor e o nome em
## cima. Fantasma fica transparente.
func _draw_other_ships(origin: Vector2) -> void:
	if coop == null or not coop.active() or mission == null or not mission.ship_alive():
		return
	# [pos, mira, cor, nome, fantasma, escudo, arma]
	var list: Array = []
	if coop.is_host():
		for id in coop.players:
			var p: Dictionary = coop.players[id]
			if p.pos == Vector2.INF:
				continue
			var kit: Dictionary = mission.kits.get(id, {})
			list.append([p.pos, p.aim, coop.player_color(id), p.piloto, int(kit.get("lives", 1)) <= 0,
				bool(kit.get("shield", false)), str(kit.get("weapon", "")), float(mission.revive.get(id, 0.0)) / PedroMission.REVIVE_T, id,
				mission.guided_pos(id, p.pos, kit.get("helper_off", PedroMission.GUIDED_START)) if str(kit.get("weapon", "")) == "guiado" else Vector2.INF,
				float(kit.get("reflect_t", 0.0)), float(p.get("charge", 0.0)) / CHARGE_FULL, str(p.get("ins", "joaninha"))])
	else:
		for e in coop.last_snap.get("pl", []):
			if e is Array and e.size() >= 10:
				list.append([coop.to_guest(Vector2(e[1], e[2])), Vector2(e[3], e[4]),
					PedroCoop.COLORS[int(e[5]) % PedroCoop.COLORS.size()], str(e[6]), bool(e[7]), bool(e[8]), str(e[9]),
					float(e[10]) if e.size() > 10 else 0.0, "o:" + str(e[0]),
					coop.to_guest(Vector2(e[11], e[12])) if e.size() > 13 and bool(e[13]) else Vector2.INF,
					float(e[14]) if e.size() > 14 else 0.0, float(e[15]) if e.size() > 15 else 0.0,
					str(e[16]) if e.size() > 16 else "joaninha"])
	var font := ThemeDB.fallback_font
	for o in list:
		var pos: Vector2 = o[0]
		var col: Color = o[2]
		var ghost: bool = o[4]
		var al := 0.35 if ghost else 1.0
		var c := pos - origin
		var aim: Vector2 = o[1]
		var f := aim.normalized() if aim != Vector2.ZERO else Vector2.UP
		# amigo: o inseto que ele escolheu, com um anel da cor dele embaixo
		var oid: String = o[12] if o.size() > 12 and str(o[12]) in InsectArt.ids() else "joaninha"
		fx_layer.draw_arc(c + Vector2(0, 6), 22.0, 0.0, TAU, 28, Color(col, 0.7 * al), 3.0)
		InsectArt.draw(fx_layer, oid, c, f, mission.time + float(hash(str(o[8])) % 100), InsectArt.GAME_SCALE * InsectArt.size_k(oid), al,
			Color(0, 0, 0, 0), 1.0, 1.0 if absf(f.x) > 0.6 else 0.0)
		if o[5] and not ghost:
			fx_layer.draw_arc(c, 24.0 + sin(mission.time * 6.0) * 1.5, 0.0, TAU, 32, Color(0.65, 0.8, 1.0, 0.75), 2.5)
		if ghost:
			_draw_revive_ring(c, float(o[7]))
		if o[6] == "ajudantes" and not ghost:
			for dp in mission.drone_positions(pos):
				PedroDraw.dot(fx_layer, dp - origin, 10.0, col)
		if o[6] == "robos" and not ghost:
			PedroMission.draw_robots(fx_layer, mission.robot_arms(str(o[8]), pos, o[1]), origin, o[1])
		if float(o[11]) > 0.0 and not ghost:
			PedroMission.draw_charge(fx_layer, c, float(o[11]), o[1], mission.time, 0.8)
		if float(o[10]) > 0.0 and not ghost:
			PedroMission.draw_reflector(fx_layer, c, float(o[10]), mission.time, 0.8)
		if o[6] == "guiado" and not ghost and o[9] != Vector2.INF:
			PedroMission.draw_guided(fx_layer, o[9], pos, origin, o[1], false, false, mission.time)
		var nm: String = str(o[3]).left(14)
		var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		fx_layer.draw_string_outline(font, c + Vector2(-w / 2.0, -22), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.8 * al))
		fx_layer.draw_string(font, c + Vector2(-w / 2.0, -22), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(col.lightened(0.3), maxf(al, 0.6)))


func _on_hud_draw() -> void:
	if mission != null and is_ship_flying():
		mission.draw_hud(_hud, fx_layer.get_global_rect().position)
		if chat:   # balões por cima de tudo (até dos letreiros)
			_hud.draw_set_transform_matrix(Transform2D.IDENTITY)
			chat.draw(_hud, fx_layer.get_global_rect().position)
		if coop and coop.active() and mission.state in ["won", "over"]:
			_hud.draw_set_transform_matrix(Transform2D.IDENTITY)
			_draw_team_table(fx_layer.get_global_rect().position)


## Fim de fase / missão em grupo: placar da equipe (pontos de cada um, abates,
## amigos revividos, combos) e o destaque da missão.
func _draw_team_table(origin: Vector2) -> void:
	var rows: Array = coop.team_table()
	if rows.is_empty():
		return
	var font := ThemeDB.fallback_font
	var area := play_area()
	var k := clampf(area.size.x / 900.0, 0.75, 1.3)
	var fs := int(16 * k)
	var rh := 26.0 * k
	var w := 470.0 * k
	var h := rh * (rows.size() + 2.6)
	var r := Rect2(Vector2(area.get_center().x - w / 2.0, area.position.y + area.size.y * 0.56), Vector2(w, h))
	r.position.y = minf(r.position.y, area.end.y - h - 70.0)
	r.position -= origin
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.14, 0.82)
	sb.border_color = Color(0.6, 0.9, 1.0, 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	_hud.draw_style_box(sb, r)
	var cols := [0.04, 0.46, 0.64, 0.80, 0.94]   # nome, pontos, abates, reviveu, combos (fração da largura)
	var heads := ["Equipe", "Pontos", "Abates", "Reviveu", "Combos"]
	var y := r.position.y + rh * 0.95
	for c in heads.size():
		var hx: float = r.position.x + w * cols[c]
		var al := HORIZONTAL_ALIGNMENT_LEFT if c == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var tw := font.get_string_size(heads[c], al, -1, fs - 2).x
		_hud.draw_string(font, Vector2(hx - (0.0 if c == 0 else tw), y), heads[c], HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, Color(0.7, 0.85, 1.0, 0.85))
	var best := PedroCoop.mvp(rows)
	for i in rows.size():
		y += rh
		var row: Array = rows[i]
		var col: Color = PedroCoop.COLORS[int(row[1]) % PedroCoop.COLORS.size()].lightened(0.25)
		var vals := [str(row[0]) + ("  ★" if i == best else ""), str(row[2]), str(row[3]), str(row[4]), str(row[5])]
		for c in vals.size():
			var hx2: float = r.position.x + w * cols[c]
			var tw2 := font.get_string_size(vals[c], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			_hud.draw_string(font, Vector2(hx2 - (0.0 if c == 0 else tw2), y), vals[c], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				col if c == 0 else Color(1, 1, 1, 0.95))
	var total := 0
	for row in rows:
		total += int(row[2])
	y += rh * 1.1
	var foot := "Total da equipe: %d   •   Destaque: %s" % [total, str(rows[best][0]) if best >= 0 else "-"]
	var fw := font.get_string_size(foot, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1).x
	_hud.draw_string(font, Vector2(r.position.x + (w - fw) / 2.0, y), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1, Color(1.0, 0.88, 0.45))


## Sombra que segue o contorno: desenha a nave, os alienígenas e os tiros de
## novo, num nó atrás de tudo cujo modulate é preto semitransparente (então
## tudo vira silhueta). Algumas passadas com deslocamentos um pouco diferentes
## somam no meio e somem nas bordas: fica macia, como desfocada.
func _on_shadow_draw() -> void:
	var k := 0.0 if eco else PedroShadow.strength
	if k <= 0.0 or not is_ship_flying() and _projectiles.is_empty():
		return
	var passes: Array = PedroShadow.PASSES.slice(0, 1) if light_mode else PedroShadow.PASSES
	_shadow.modulate = Color(0, 0, 0, minf(0.42, k / passes.size() * 0.9))   # sombra clara, nunca uma mancha preta
	var origin := fx_layer.get_global_rect().position
	for off in passes:
		var o: Vector2 = origin - off   # desloca a sombra mudando a origem
		for p in _projectiles:
			_shadow.draw_rect(Rect2(p.pos - o - Vector2(4, 4), Vector2(8, 8)), Color.WHITE)
		if mission != null and is_ship_flying():
			mission.draw_silhouettes(_shadow, o, ship_state.pos)
		if is_ship_flying() and (mission == null or mission.ship_alive()):
			# o inseto voa: a sombra cai um pouco mais embaixo e mais pequena
			InsectArt.silhouette(_shadow, ship_state.pos - o + Vector2(6, 14) * (_psc / InsectArt.GAME_SCALE),
				_face, _psc * 0.9, InsectArt.current(), Time.get_ticks_msec() / 1000.0, _side_view)


func _on_fx_draw() -> void:
	var origin := fx_layer.get_global_rect().position
	if _overlay.visible:
		# embaixo, no centro, logo acima da barra de tarefas
		_back_btn.position = Vector2((fx_layer.size.x - _back_btn.size.x) / 2.0,
			fx_layer.size.y - desktop.bar_h() - _back_btn.size.y - 10.0)
		var fs := _button_font_size()   # acompanha o tamanho do placar
		if _back_btn.get_theme_font_size("font_size") != fs:
			for b in [_back_btn, _menu_btn, _talk_btn, _pause_btn]:
				b.add_theme_font_size_override("font_size", fs)
				b.reset_size()
		# na missão: só a bolinha de pausa no canto (e o Falar, em grupo, ao lado)
		var in_m := mission != null
		_back_btn.visible = not in_m
		_menu_btn.visible = false
		_pause_btn.visible = in_m and not is_paused() and not (_res_ask != null and _res_ask.visible)
		var ps := float(fs) * 2.3
		_pause_btn.custom_minimum_size = Vector2(ps, ps)
		_pause_btn.size = Vector2(ps, ps)
		_pause_btn.position = Vector2(14.0, 14.0)
		if hud_outside():   # tela em pé: na faixa de cima, junto do placar
			_pause_btn.position.y = hud_area().position.y - _overlay.get_global_rect().position.y + 10.0
		_talk_btn.visible = in_m and chat != null and chat.can_talk() and not is_paused()
		_talk_btn.position = _pause_btn.position + Vector2(ps + 12.0, (ps - _talk_btn.size.y) / 2.0)

	for r in _rocks:
		var pts := PackedVector2Array()
		for v in r.shape:
			pts.append(r.pos - origin + v.rotated(r.rot) * r.r)
		fx_layer.draw_colored_polygon(pts, Color(0.42, 0.36, 0.32))
		pts.append(pts[0])
		fx_layer.draw_polyline(pts, Color(0.75, 0.65, 0.55), 2.0)

	# bichos LONGE (atrás do plano): antes dos tiros, que passam por cima deles
	if mission != null and is_ship_flying():
		mission.draw_depth(fx_layer, origin, ship_state.pos, -1)

	# tiros: os rastros entram num lote de triângulos e as pontas num lote de
	# bolinhas — 2 chamadas de desenho para todos os tiros
	var t := _fx_tris
	# resolução baixa (celular fraco): o tiro fino virava menos de um pixel e
	# sumia; engrossa na mesma proporção que a resolução caiu
	var sb := clampf(1.0 / maxf(_res_now, 0.1), 1.0, 2.2)
	for p in _projectiles:
		var a: Vector2 = p.pos - origin
		var nv: Vector2 = p.vel.normalized()
		# tamanho pela profundidade (do jogador até o alvo)
		var ds := float(p.get("s0", 1.0))
		if p.has("ts"):
			var kd := clampf(Vector2(p.pos).distance_to(p.from) / maxf(1.0, float(p.tdist)), 0.0, 1.0)
			ds = lerpf(ds, float(p.ts), kd)
		ds *= sb
		var tail: Vector2 = a - nv * 14.0 * ds
		# tiros vindos de outro PedroOS são rosa
		var remote: bool = p.get("remote", false)
		if p.get("ghost", false):   # tiro de fantasma: só um risquinho transparente
			t.line(tail, a, Color(0.8, 0.85, 1.0, 0.25), 3.0 * sb)
			t.dot(a, 3.5 * sb, Color(0.9, 0.95, 1.0, 0.35))
			continue
		if p.has("charged"):   # bola do Canhão: maior quanto mais carregou
			var rr: float = maxf(4.0, float(p.rad))
			t.dot(a, rr + 6.0, Color(1.0, 0.45, 0.85, 0.25))
			t.dot(a, rr, Color(1.0, 0.55, 0.9, 0.85))
			t.dot(a, rr * 0.55, Color(1.0, 0.92, 0.98))
			continue
		if p.get("pierce", false):   # laser: risco comprido
			t.line(a - nv * 34.0 * ds, a, Color(1.0, 0.3, 0.5, 0.5), 7.0 * ds)
			t.line(a - nv * 30.0 * ds, a, Color(1.0, 0.85, 0.9), 3.0 * ds)
			continue
		if p.get("reflected", false):   # devolvido pelo escudo refletor: dourado
			t.line(a - nv * 18.0, a, Color(1.0, 0.85, 0.3, 0.6), 6.0 * sb)
			t.dot(a, 5.0 * sb, Color(1.0, 0.95, 0.6))
			continue
		if p.get("mini", false):   # estilhaço
			t.dot(a, 2.5 * sb, Color(1.0, 0.6, 0.3))
			continue
		if p.has("bounce"):   # ricochete: bolinha verde-água
			t.dot(a, 6.0 * ds, Color(0.35, 1.0, 0.85, 0.35))
			t.dot(a, 3.5 * ds, Color(0.85, 1.0, 0.95))
			continue
		if p.get("frag", false):
			t.line(tail, a, Color(1.0, 0.5, 0.25), 4.0 * ds)
			t.dot(a, 4.5 * ds, Color(1.0, 0.8, 0.5))
			continue
		var tc := Color(1.0, 0.85, 0.3) if p.get("homing", false) else Color(0.4, 1.0, 1.0)
		if sb > 1.2:   # resolução baixa: um halo em volta para achar o tiro
			t.dot(a, 6.0 * ds, Color(0.6, 1.0, 1.0, 0.3))
		t.line(tail, a, Color(1.0, 0.45, 0.85) if remote else tc, 3.0 * ds)
		t.dot(a, 3.5 * ds, Color(1.0, 0.8, 0.95) if remote else Color(0.85, 1.0, 1.0))
	t.flush(fx_layer)

	_draw_linked_edges(origin)

	if mission != null and is_ship_flying():
		mission.draw(fx_layer, origin, ship_state.pos)
		if desktop and desktop.mission_bg:   # Jardim: grama na frente dos bichos (o jogador fica por cima)
			desktop.mission_bg.draw_front(fx_layer, origin)
			mission.draw_through_grass(fx_layer, origin, ship_state.pos)

	var me_ghost: bool = mission != null and mission.is_ghost()
	var spectating: bool = mission != null and mission.spectator
	var blink: bool = spectating or mission != null and not me_ghost and (not mission.ship_alive() or (mission.invuln > 0.0 and int(mission.invuln * 12.0) % 2 == 0))
	if is_ship_flying() and not blink:
		var ga := 0.35 if me_ghost else 1.0
		var c: Vector2 = ship_state.pos - origin
		var f: Vector2 = _face
		var rr := Vector2(-f.y, f.x)
		# Jardim de Aventuras: o inseto escolhido no lugar da nave (acelerando, as asas batem mais rápido)
		var flap := 1.6 if ship_state.get("accel", false) and not me_ghost else 1.0
		# um pouco de perspectiva: lá no alto parece mais longe (menor), embaixo mais perto
		var pa := play_area()
		var yk := clampf((ship_state.pos.y - pa.position.y) / maxf(1.0, pa.size.y), 0.0, 1.0)
		var iid := InsectArt.current()
		var psc := InsectArt.GAME_SCALE * InsectArt.size_k(iid) * lerpf(PLAYER_FAR, PLAYER_NEAR, yk)
		_psc = psc
		var tnow := Time.get_ticks_msec() / 1000.0
		# a luz fica no meio do corpo, ou no rabinho (vaga-lume), virando com o inseto
		var gc := c
		if InsectArt.GLOW_AT.has(iid) and f.length() > 0.001:
			gc = c + (InsectArt.GLOW_AT[iid] as Vector2).rotated(f.angle() + PI / 2.0) * psc
		if InsectArt.GLOW.has(iid):   # luzinha piscando por baixo (asas da libélula, casco da joaninha, rabinho do vaga-lume)
			var gl: Color = InsectArt.GLOW[iid]
			var pulse := 0.5 + 0.5 * sin(tnow * 3.2)
			var gs := 30.0 * psc * (0.85 + 0.3 * pulse)
			fx_layer.draw_texture_rect(GardenFX.tex("dot"), Rect2(gc - Vector2(gs, gs) / 2.0, Vector2(gs, gs)), false,
				Color(gl, ga * (0.25 + 0.35 * pulse)))
		InsectArt.draw(fx_layer, iid, c, f, tnow, psc, ga, Color(0, 0, 0, 0), flap, _side_view)
		if InsectArt.GLOW.has(iid):   # brilho por cima, pequeno, no meio do corpo
			var gl2: Color = InsectArt.GLOW[iid]
			var p2 := 0.5 + 0.5 * sin(tnow * 3.2)
			var g2 := 12.0 * psc
			fx_layer.draw_texture_rect(GardenFX.tex("dot"), Rect2(gc - Vector2(g2, g2) / 2.0, Vector2(g2, g2)), false,
				Color(gl2.lightened(0.5), ga * 0.45 * p2))
		if me_ghost:
			var prog: float = mission.my_revive if coop and coop.is_guest() else float(mission.revive.get("", 0.0)) / PedroMission.REVIVE_T
			_draw_revive_ring(c, prog)
			var hint := "Você é um fantasma: encoste num amigo para voltar"
			var font := ThemeDB.fallback_font
			var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			fx_layer.draw_string_outline(font, c + Vector2(-hw / 2.0, 46), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.7))
			fx_layer.draw_string(font, c + Vector2(-hw / 2.0, 46), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.9, 1.0, 0.9))
	_draw_other_ships(origin)
	# bichos PERTO (passando na frente da tela): por cima de tudo
	if mission != null and is_ship_flying():
		mission.draw_depth(fx_layer, origin, ship_state.pos, 1)

	var font := ThemeDB.fallback_font
	for g in _glyphs:
		var fade: float = clampf((g.life - g.t) / 0.4, 0.0, 1.0)
		var col: Color = g.color
		col.a = fade
		fx_layer.draw_set_transform(g.pos - origin, g.rot)
		var at := Vector2(-g.size * 0.3, g.size * 0.35)
		if not light_mode:
			fx_layer.draw_string_outline(font, at, g.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, g.size, 4, Color(0, 0.08, 0.02, fade * 0.9))
		fx_layer.draw_string(font, at, g.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, g.size, col)
	fx_layer.draw_set_transform(Vector2.ZERO)

	for e in _explosions:   # anéis num lote de triângulos, bolas num de bolinhas
		var k: float = e.t / e.dur
		var c: Vector2 = e.pos - origin
		var m: float = e.k
		var alpha := 1.0 - k
		t.dot(c, (6.0 + 22.0 * k) * m, Color(1.0, 0.55, 0.1, alpha * 0.6))
		t.arc(c, (10.0 + 42.0 * k) * m, 0.0, TAU, 12 if light_mode else 20, Color(1.0, 0.9, 0.4, alpha), 3.0)
	t.flush(fx_layer)
	# as fagulhas vão no lote (_part_batch)
