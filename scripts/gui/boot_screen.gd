class_name BootScreen
extends Control
## Tela de inicialização do PedroOS, no ritmo da abertura da "Arrebenta Porta 4".
##
## - Contagem (1, 2, 3, 4): um ponto acende em cada batida da contagem.
## - Entrada da banda: clarão e o logo entra num estouro.
## - Depois: o logo pulsa a cada batida, anéis e faíscas saem do centro, uma
##   navezinha cruza a tela e a barra de carregamento enche até o fim do trecho.
## - Toque/clique/tecla pula a abertura (a música continua).
## O relógio vem da própria música (PedroAudio.event_position), menos o atraso até o
## som sair do alto-falante (o que o aparelho informa + o ajuste "Atraso do som" do
## menu). Se a música demora a começar, a animação espera por ela (até WAIT_MAX);
## sem som, usa um relógio interno com os mesmos tempos.

signal finished

const FADE := 0.6
const WAIT_MAX := 3.0          ## espera a música começar no máximo isso
const DELAYS: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0]

var count_times: Array = [0.05, 0.43, 0.82, 1.22]
var entry := 1.61
var beat := 0.401
var length := 7.35

var _t := 0.0                 ## tempo da abertura (segundos)
var _own_clock := 0.0
var _got_music := false
var _has_theme := false
var _closing := false
var _alpha := 1.0
var _sparks: Array = []       ## faíscas das batidas {pos, vel, t}
var _last_beat := -1
var _font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeDB.fallback_font
	var a := PedroAudio.instance
	if a:
		var b: Dictionary = a.theme_boot
		count_times = b.get("contagem", count_times)
		entry = float(b.get("entrada", entry))
		beat = float(b.get("batida", beat))
		if a.theme_events.has("ligar"):
			length = a.theme_events.ligar.fim - a.theme_events.ligar.inicio
			_has_theme = a.theme_stream != null


## Toques nos primeiros instantes não pulam: no navegador o mesmo toque que ligou
## (tela "Toque para ligar") chega de novo como clique e pulava a abertura na hora.
const SKIP_GUARD := 0.5


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		accept_event()
		if _own_clock >= SKIP_GUARD:
			skip()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and _own_clock >= SKIP_GUARD:
		skip()


## Pula a abertura (a música da abertura continua tocando).
func skip() -> void:
	if not _closing:
		_closing = true
		var tw := create_tween()
		tw.tween_property(self, "_alpha", 0.0, 0.3)
		tw.tween_callback(_done)


func _done() -> void:
	finished.emit()
	queue_free()


func elapsed() -> float:
	return _t


## Ajuste manual do menu (segundos): quanto o som do aparelho chega atrasado.
static func manual_delay() -> float:
	return float(PedroSettings.get_value("som", "atraso", 0.0))


## Atraso total entre a música "tocar" e ela sair no alto-falante.
static func sound_delay() -> float:
	return AudioServer.get_output_latency() + manual_delay()


func _process(delta: float) -> void:
	_own_clock += delta
	var music := PedroAudio.instance.event_position("ligar") if PedroAudio.instance else -1.0
	if music >= 0.0:
		_got_music = true
		# tempo desde a última mixagem só serve para suavizar (frações de segundo); no
		# navegador, com o som ainda travado antes do toque, ele vinha com segundos
		# acumulados e a abertura pulava direto para o fim
		_t = music + minf(AudioServer.get_time_since_last_mix(), 0.1) - sound_delay()
	elif _got_music:
		_t += delta                       # a música acabou ou parou: segue no mesmo passo
	elif _has_theme and _own_clock < WAIT_MAX:
		_t = -sound_delay()               # esperando a música começar (não sai na frente)
	else:
		_t = _own_clock - (WAIT_MAX if _has_theme else 0.0)

	# faíscas a cada batida depois da entrada da banda
	if _t >= entry:
		var k := int((_t - entry) / beat)
		if k != _last_beat:
			_last_beat = k
			var c := size / 2
			for i in 14:
				_sparks.append({"pos": c, "vel": Vector2.from_angle(randf() * TAU) * randf_range(120, 380), "t": 0.0})
	for i in range(_sparks.size() - 1, -1, -1):
		var s: Dictionary = _sparks[i]
		s.t += delta
		s.pos += s.vel * delta
		s.vel *= 0.94
		if s.t > 0.7:
			_sparks.remove_at(i)

	if not _closing and _t >= length - FADE:
		_closing = true
		var tw := create_tween()
		tw.tween_property(self, "_alpha", 0.0, maxf(length - _t, 0.15))
		tw.tween_callback(_done)
	queue_redraw()


func _draw() -> void:
	var a := _alpha
	var c := size / 2
	var accent := Color(0.45, 0.75, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.06, a))

	# estrelas paradas
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 1, 1, rng.randf_range(0.15, 0.6) * a))

	# contagem: 4 pontos que acendem
	var dots_y := c.y + 110
	for i in count_times.size():
		var x := c.x + (i - 1.5) * 34
		var on: bool = _t >= float(count_times[i])
		var pop := clampf(1.0 - (_t - float(count_times[i])) / 0.25, 0.0, 1.0) if on else 0.0
		PedroDraw.dot(self, Vector2(x, dots_y), 7 + pop * 6, Color(1, 1, 1, (0.9 if on else 0.15) * a))

	if _t < entry:
		draw_string(_font, Vector2(0, c.y + 6), "PedroOS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(1, 1, 1, 0.12 * a))
		return

	# depois da entrada da banda
	var since := _t - entry
	var phase := fmod(since, beat) / beat          # 0 na batida, 1 logo antes da próxima
	var pulse := pow(1.0 - phase, 3.0)
	var slam := 1.0 + 0.6 * pow(clampf(1.0 - since / 0.35, 0.0, 1.0), 2.0)   # entra grande e assenta

	# anéis da batida
	draw_arc(c, 60 + phase * 260, 0, TAU, 64, Color(accent, (1.0 - phase) * 0.5 * a), 3.0, true)
	for s in _sparks:
		draw_rect(Rect2(s.pos - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.8, 0.35, (1.0 - s.t / 0.7) * a))

	# logo
	var size_px := int(64 * slam + pulse * 6)
	var glow := Color(accent, (0.35 + 0.5 * pulse) * a)
	var y := c.y + size_px * 0.35
	draw_string_outline(_font, Vector2(0, y), "PedroOS", HORIZONTAL_ALIGNMENT_CENTER, size.x, size_px, 10, glow)
	draw_string(_font, Vector2(0, y), "PedroOS", HORIZONTAL_ALIGNMENT_CENTER, size.x, size_px, Color(1, 1, 1, a))
	draw_string(_font, Vector2(0, y + 34), "ao som de Arrebenta Porta 4", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(1, 1, 1, 0.55 * a))

	# barra de carregamento até o fim do trecho
	var k := clampf(since / maxf(length - FADE - entry, 0.1), 0.0, 1.0)
	var bar := Rect2(c.x - 140, dots_y + 34, 280, 6)
	draw_rect(bar, Color(1, 1, 1, 0.15 * a))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), Color(accent, a))

	# navezinha cruzando a tela
	var sx := lerpf(-40.0, size.x + 40.0, k)
	var sp := Vector2(sx, bar.position.y + 46 + sin(since * 3.0) * 6)
	draw_line(sp - Vector2(60, 0), sp - Vector2(14, 0), Color(accent, 0.35 * a), 3.0)
	draw_colored_polygon(PackedVector2Array([sp + Vector2(16, 0), sp + Vector2(-10, -10), sp + Vector2(-5, 0), sp + Vector2(-10, 10)]), Color(0.6, 0.9, 1.0, a))

	# clarão da entrada
	var flash := clampf(1.0 - since / 0.25, 0.0, 1.0)
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.7 * flash * a))
