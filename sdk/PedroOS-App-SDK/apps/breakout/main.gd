extends VBoxContainer
## App "Breakout" (pacote da PedroStore): Breakout jogado no desktop inteiro.
## A bolinha voa por cima de tudo; a raquete fica embaixo, acima da barra de tarefas.
## Tijolos = janelas abertas (3 batidas; quebrada = minimizada) e ícones (1 batida;
## quebrado = some). Cada batida numa janela solta um tiro de verdade no ponto do
## impacto, então o app atingido reage do jeito dele e o desfazer da janela funciona.
## Quando o jogo acaba (ou o app fecha), janelas e ícones quebrados voltam.
## Controles: arrastar na área do jogo, A/D ou setas, controle na tela; tocar,
## Espaço ou FOGO lança a bolinha.

signal pedro_changed

const BALL_R := 7.0
const PAD_W := 150.0
const PAD_H := 12.0
const BASE_SPEED := 0.5      ## velocidade cheia = metade da altura da tela por segundo
const START_SPEED := 0.55    ## a bolinha sai com 55% e chega na cheia em RAMP_TIME
const RAMP_TIME := 5.0
const WIN_HP := 3
const SAVE_FILE := "user://app_breakout.cfg"
const BALL_COLOR := Color(1.0, 0.9, 0.35)
const PAD_COLOR := Color(0.45, 0.85, 1.0)

enum State { OFF, READY, PLAYING, PAUSED, OVER }

var world
var window
var desktop
var state := State.OFF
var score := 0
var lives := 3
var level := 1
var best := 0
var ball := Vector2.ZERO
var vel := Vector2.ZERO
var pad_x := 0.0           ## centro da raquete (coordenadas globais)
var hp := {}               ## janela/ícone -> batidas que faltam
var broken: Array = []     ## janelas minimizadas e ícones escondidos pelo jogo
var _trail: Array = []
var _input_cls             ## PedroInput (se existir; no SDK não existe)
var _overlay: Overlay
var _info: Label
var _play_btn: Button
var _area: TouchArea
var _cool := 0.0
var _ramp := 0.0
var _prev := Vector2.ZERO   ## posição da bolinha no passo anterior           ## 0 = acabou de lançar, 1 = velocidade cheia           ## evita bater duas vezes no mesmo tijolo seguido


# ---------------------------------------------------------------- contrato do PedroOS

static func app_info() -> Dictionary:
	return {"id": "breakout", "title": "Breakout", "icon_label": "Breakout",
		"size": Vector2(380, 230), "interaction": 0, "opens": []}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var cols := [Color(0.95, 0.4, 0.4), Color(0.95, 0.75, 0.3), Color(0.45, 0.85, 0.5)]
	for r in 3:
		for k in 4:
			if r == 1 and k == 2:
				continue
			ci.draw_rect(Rect2(c + Vector2(-22 + k * 11.3, -20 + r * 8), Vector2(10, 6)), cols[r])
	ci.draw_circle(c + Vector2(4, 8), 4.0, BALL_COLOR)
	ci.draw_rect(Rect2(c + Vector2(-12, 17), Vector2(24, 4)), PAD_COLOR)


func pedro_init(p_world, p_window, p_desktop) -> void:
	world = p_world
	window = p_window
	desktop = p_desktop


func wants_pad() -> bool:
	return state != State.OFF


# ---------------------------------------------------------------- interface

func _ready() -> void:
	if ResourceLoader.exists("res://scripts/core/pedro_input.gd"):
		_input_cls = load("res://scripts/core/pedro_input.gd")
	var cfg := ConfigFile.new()
	cfg.load(SAVE_FILE)
	best = cfg.get_value("breakout", "recorde", 0)
	add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	add_child(top)
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.clip_text = true
	top.add_child(_info)
	_play_btn = Button.new()
	_play_btn.focus_mode = Control.FOCUS_NONE
	_play_btn.pressed.connect(toggle_play)
	top.add_child(_play_btn)
	var stop := Button.new()
	stop.text = "Parar"
	stop.focus_mode = Control.FOCUS_NONE
	stop.pressed.connect(func(): end_game(false))
	top.add_child(stop)
	_area = TouchArea.new()
	_area.app = self
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_area)
	_overlay = Overlay.new()
	_overlay.app = self
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer: Control = desktop.fx_layer if desktop and desktop.get("fx_layer") else null
	if layer:
		layer.add_child(_overlay)
	else:
		get_tree().root.add_child.call_deferred(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_refresh()


func _exit_tree() -> void:
	# fechar o app no meio do jogo devolve tudo
	_restore_all()
	if is_instance_valid(_overlay):
		_overlay.queue_free()


func _refresh() -> void:
	var t := "Pontos %d   Vidas %s   Fase %d   Recorde %d" % [score, "●".repeat(lives) + "○".repeat(maxi(0, 3 - lives)), level, best]
	if state == State.OFF or state == State.OVER:
		t = ("Fim de jogo: %d pontos   " % score if state == State.OVER else "") + "Recorde %d" % best
	_info.text = t
	_play_btn.text = {State.OFF: "Jogar", State.OVER: "Jogar de novo", State.READY: "Lançar", State.PLAYING: "Pausar", State.PAUSED: "Continuar"}[state]
	_area.queue_redraw()


func toggle_play() -> void:
	match state:
		State.OFF, State.OVER:
			start_game()
		State.READY:
			launch()
		State.PLAYING:
			state = State.PAUSED
		State.PAUSED:
			state = State.PLAYING
	_refresh()


# ---------------------------------------------------------------- jogo

func arena() -> Rect2:
	if desktop and desktop.has_method("work_area"):
		var r: Rect2 = desktop.work_area()
		return Rect2(desktop.get_global_transform() * r.position, r.size)
	return get_viewport_rect()


func pad_rect() -> Rect2:
	var a := arena()
	return Rect2(pad_x - PAD_W / 2.0, a.end.y - 30.0, PAD_W, PAD_H)


func start_game() -> void:
	_restore_all()
	score = 0
	lives = 3
	level = 1
	pad_x = arena().get_center().x
	_new_bricks()
	_serve()
	pedro_changed.emit()


func _serve() -> void:
	state = State.READY
	vel = Vector2.ZERO
	_trail.clear()
	_stick_ball()
	_refresh()


func _stick_ball() -> void:
	var p := pad_rect()
	ball = Vector2(p.get_center().x, p.position.y - BALL_R - 1.0)


## Velocidade cheia da fase, proporcional ao tamanho da tela (celular ou PC).
func speed() -> float:
	return clampf(arena().size.y * BASE_SPEED, 240.0, 480.0) * (1.0 + 0.12 * (level - 1))


## Velocidade agora: sai mais devagar e acelera aos poucos.
func current_speed() -> float:
	return speed() * lerpf(START_SPEED, 1.0, _ramp)


## Faixa livre acima da raquete: ali a bolinha atravessa janelas e ícones,
## para dar tempo de reagir quando tem coisa perto da raquete.
func safe_top() -> float:
	return pad_rect().position.y - maxf(110.0, arena().size.y * 0.18)


func _reachable(b) -> bool:
	return b.get_global_rect().position.y < safe_top()


func launch() -> void:
	if state != State.READY:
		return
	_ramp = 0.0
	vel = Vector2.from_angle(deg_to_rad(-90.0 + randf_range(-25.0, 25.0))) * current_speed()
	state = State.PLAYING
	_beep(1.2)
	_refresh()


## Tijolos desta fase: janelas visíveis (menos a do jogo) e ícones.
func bricks() -> Array:
	var out := []
	if desktop == null:
		return out
	if desktop.has_method("get_windows_topmost_first"):
		for w in desktop.get_windows_topmost_first():
			if w != window and is_instance_valid(w) and w.visible:
				out.append(w)
	if desktop.has_method("get_icons"):
		for ic in desktop.get_icons():
			if ic.visible:
				out.append(ic)
	return out


func _new_bricks() -> void:
	hp.clear()
	for b in bricks():
		if _reachable(b):
			hp[b] = WIN_HP if _is_window(b) else 1


func _is_window(b) -> bool:
	return b.get("content") != null


func end_game(lost := true) -> void:
	if state == State.OFF:
		return
	if score > best:
		best = score
		var cfg := ConfigFile.new()
		cfg.load(SAVE_FILE)
		cfg.set_value("breakout", "recorde", best)
		cfg.save(SAVE_FILE)
	state = State.OVER if lost else State.OFF
	_restore_all()
	hp.clear()
	_trail.clear()
	_refresh()


## Devolve janelas e ícones quebrados.
func _restore_all() -> void:
	for b in broken:
		if not is_instance_valid(b):
			continue
		if _is_window(b):
			if b.minimized and desktop:
				desktop._quiet = true
				desktop.restore_window(b)
				desktop._quiet = false
		else:
			b.visible = true
	broken.clear()
	if desktop and is_instance_valid(window) and window.visible:
		desktop.focus_window(window)


func _process(delta: float) -> void:
	if state == State.OFF or state == State.OVER:
		return
	# raquete: teclado e controle na tela (com o jogo em foco)
	var focused: bool = desktop == null or desktop.active_window == window
	var dir := 0.0
	if focused:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			dir += 1.0
		if _input_cls:
			dir += _input_cls.move.x
			if _input_cls.fire and state == State.READY:
				launch()
		if Input.is_key_pressed(KEY_SPACE) and state == State.READY:
			launch()
	move_pad(dir * 700.0 * delta)
	if state == State.PLAYING and is_instance_valid(window) and window.visible:
		step(delta)
	_overlay.queue_redraw()


func move_pad(dx: float) -> void:
	var a := arena()
	pad_x = clampf(pad_x + dx, a.position.x + PAD_W / 2.0, a.end.x - PAD_W / 2.0)
	if state == State.READY:
		_stick_ball()


## Física em passos pequenos (não atravessa janelas finas).
func step(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	if _ramp < 1.0:
		_ramp = minf(1.0, _ramp + delta / RAMP_TIME)
		vel = vel.normalized() * current_speed()
	var dist := vel.length() * delta
	var n := maxi(1, int(ceil(dist / 6.0)))
	for i in n:
		_prev = ball
		ball += vel * delta / n
		if _collide():
			break
		if state != State.PLAYING:
			return
	_trail.push_front(ball)
	if _trail.size() > 8:
		_trail.pop_back()


func _collide() -> bool:
	var a := arena()
	# paredes
	if ball.x < a.position.x + BALL_R:
		ball.x = a.position.x + BALL_R
		vel.x = absf(vel.x)
		_beep(0.9)
	elif ball.x > a.end.x - BALL_R:
		ball.x = a.end.x - BALL_R
		vel.x = -absf(vel.x)
		_beep(0.9)
	if ball.y < a.position.y + BALL_R:
		ball.y = a.position.y + BALL_R
		vel.y = absf(vel.y)
		_beep(0.9)
	# raquete: o ângulo depende de onde bateu
	var p := pad_rect()
	if vel.y > 0 and p.grow(BALL_R).has_point(ball):
		var off := clampf((ball.x - p.get_center().x) / (PAD_W / 2.0), -1.0, 1.0)
		vel = Vector2.from_angle(deg_to_rad(-90.0 + off * 60.0)) * current_speed()
		ball.y = p.position.y - BALL_R
		_beep(1.4)
		return true
	# caiu
	if ball.y > a.end.y + BALL_R:
		lose_life()
		return true
	# tijolos
	if _cool > 0.0 or ball.y > safe_top():
		return false
	for b in bricks():
		if not hp.has(b):
			continue
		var r: Rect2 = b.get_global_rect()
		var g := r.grow(BALL_R)
		# já estava dentro (saiu da faixa livre por dentro da janela): atravessa até sair
		if not g.has_point(ball) or g.has_point(_prev):
			continue
		# lado de menor penetração decide o rebote
		var pen := [ball.x - g.position.x, g.end.x - ball.x, ball.y - g.position.y, g.end.y - ball.y]
		var side := pen.find(pen.min())
		var normal: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][side]
		if side == 0:
			ball.x = g.position.x
			vel.x = -absf(vel.x)
		elif side == 1:
			ball.x = g.end.x
			vel.x = absf(vel.x)
		elif side == 2:
			ball.y = g.position.y
			vel.y = -absf(vel.y)
		else:
			ball.y = g.end.y
			vel.y = absf(vel.y)
		hit_brick(b, ball - normal * BALL_R, -normal)
		_cool = 0.05
		return true
	return false


func hit_brick(b, contact: Vector2, into: Vector2) -> void:
	if _is_window(b):
		# tiro de verdade: o app atingido reage como a um tiro (e o desfazer da janela vale)
		if world:
			world.spawn_projectile(window, contact - into * 3.0, into * 900.0)
		hp[b] -= 1
		score += 10
		if hp[b] <= 0:
			score += 50
			_break(b)
	else:
		if b.has_method("on_world_hit"):
			b.on_world_hit(contact, into)
		score += 20
		hp[b] = 0
		_break(b)
	_beep(1.0 + 0.1 * randf())
	pedro_changed.emit()
	_refresh()
	if _left() == 0:
		next_level()


func _break(b) -> void:
	hp.erase(b)
	broken.append(b)
	if world and world.has_method("spawn_explosion"):
		world.spawn_explosion(b.get_global_rect().get_center(), 1.0)
	if _is_window(b):
		if desktop:
			# depois do tiro chegar: o app ainda reage antes de sumir
			get_tree().create_timer(0.15).timeout.connect(func():
				if is_instance_valid(b) and b in broken and b.visible:
					desktop.minimize_window(b))
	else:
		b.visible = false


func _left() -> int:
	# janela fechada no meio do jogo deixa de contar
	for b in hp.keys():
		# fechada, ou arrastada para dentro da faixa livre (com folga: o ícone balança ao ser atingido)
		if not is_instance_valid(b) or b.get_global_rect().position.y > safe_top() + 24.0:
			hp.erase(b)
	return hp.size()


func next_level() -> void:
	level += 1
	score += 100
	if desktop and desktop.get("audio"):
		desktop.audio.play_event("instalar")
	_restore_all()
	_new_bricks()
	_serve()


func lose_life() -> void:
	lives -= 1
	if desktop and desktop.get("audio"):
		desktop.audio.play_event("erro")
	if lives <= 0:
		end_game(true)
	else:
		_serve()
	pedro_changed.emit()


func _beep(pitch: float) -> void:
	if desktop and desktop.get("audio"):
		desktop.audio.play("bip", ball, "App:breakout", pitch, -10.0)


# ---------------------------------------------------------------- área de toque (na janela)

class TouchArea extends Control:
	var app
	var _down := false
	var _moved := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_down = true
				_moved = 0.0
			else:
				_down = false
				if _moved < 8.0:
					if app.state == app.State.READY:
						app.launch()
					elif app.state == app.State.OFF or app.state == app.State.OVER:
						app.start_game()
		elif event is InputEventMouseMotion and _down:
			_moved += absf(event.relative.x)
			# arrastar é como um trackpad; janela pequena = raquete mais calma
			app.move_pad(event.relative.x * drag_gain())

	## Janela larga: o dedo anda pouco e a raquete anda muito. Janela pequena: quase 1 para 1.
	func drag_gain() -> float:
		return clampf(size.x / 170.0, 0.9, 2.2)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.1))
		var font := ThemeDB.fallback_font
		var msg := ""
		match app.state:
			app.State.OFF, app.State.OVER:
				msg = "Toque para jogar.\nAs janelas abertas e os ícones são os tijolos."
			app.State.READY:
				msg = "Arraste aqui para mover a raquete.\nToque (ou FOGO / Espaço) para lançar."
			app.State.PLAYING:
				msg = "Arraste aqui: a raquete acompanha.\nTijolos restantes: %d" % app._left()
			app.State.PAUSED:
				msg = "Pausado"
		var y := size.y / 2.0 - 12.0
		for line in msg.split("\n"):
			draw_string(font, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(0.7, 0.75, 0.9))
			y += 20.0
		# mini mapa da raquete
		var a: Rect2 = app.arena()
		if a.size.x > 0:
			var fx: float = (app.pad_x - a.position.x) / a.size.x
			draw_rect(Rect2(fx * size.x - 20, size.y - 10, 40, 5), PAD_COLOR)


# ---------------------------------------------------------------- desenho por cima de tudo

class Overlay extends Control:
	var app

	func _draw() -> void:
		if app == null or not is_instance_valid(app):
			return
		if app.state == app.State.OFF or app.state == app.State.OVER:
			return
		var inv := get_global_transform().affine_inverse()
		# vida das janelas: bolinhas logo acima da janela, à esquerda
		for b in app.hp:
			if is_instance_valid(b) and b.visible and app._is_window(b):
				var r: Rect2 = b.get_global_rect()
				for k in app.WIN_HP:
					var on: bool = k < app.hp[b]
					draw_circle(inv * Vector2(r.position.x + 12 + k * 14, maxf(r.position.y - 9, 6.0)), 5.0, BALL_COLOR if on else Color(0.3, 0.3, 0.35, 0.8))
		# faixa livre: linha tracejada discreta
		var a: Rect2 = app.arena()
		var sy: float = (inv * Vector2(0, app.safe_top())).y
		var x := (inv * a.position).x
		while x < (inv * a.end).x:
			draw_line(Vector2(x, sy), Vector2(x + 10, sy), Color(PAD_COLOR, 0.18), 1.0)
			x += 22.0
		# raquete
		var p: Rect2 = app.pad_rect()
		var pr := Rect2(inv * p.position, p.size)
		draw_rect(pr.grow(2), Color(0, 0, 0, 0.35))
		draw_rect(pr, PAD_COLOR)
		draw_rect(Rect2(pr.position, Vector2(pr.size.x, 3)), Color(1, 1, 1, 0.5))
		# rastro e bolinha
		for i in app._trail.size():
			draw_circle(inv * app._trail[i], BALL_R * (1.0 - i / 9.0), Color(BALL_COLOR, 0.25 - i * 0.03))
		draw_circle(inv * app.ball, BALL_R + 2, Color(0, 0, 0, 0.4))
		draw_circle(inv * app.ball, BALL_R, BALL_COLOR)
		draw_circle(inv * (app.ball + Vector2(-2, -2)), 2.5, Color(1, 1, 1, 0.8))
