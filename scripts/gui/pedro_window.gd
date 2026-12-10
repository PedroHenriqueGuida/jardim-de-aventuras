class_name PedroWindow
extends Control
## Janela do PedroOS: barra de título arrastável, botões minimizar / maximizar /
## fechar, alça de redimensionar e área de conteúdo (a "Scene" do app).
## Não é uma janela do sistema operacional; é desenhada pelo PedroOS.
## Decisões que dependem da tela (maximizar, limites) ficam com o desktop (`manager`).

signal closed
signal minimize_requested
signal maximize_requested
signal undo_requested
signal damaged          ## a própria janela sofreu um estrago desfazível (empurrão, queimadura)
signal state_changed   ## título/estado mudou: a barra de tarefas se atualiza

const TITLE_H := 28
const BORDER := 4
const BTN_W := 26
const MIN_SIZE := Vector2(220, 160)
const GRIP := 18

var title := "Janela"
var app_id := ""          ## id do app no registro (canal de som, sessão)
var interaction_locked := false   ## app sem permissão "world": política travada em NONE
var interaction: int = PedroWorld.Interaction.WORLD
var world_mask: int = PedroWorld.LAYER_ALL   ## camadas de corpos que podem atingir esta janela
var content: Control
var manager                                 ## Desktop
var preferred_size := Vector2(400, 300)     ## tamanho desejado (a tela pode forçar menor)
var maximized := false
var minimized := false
var restore_rect := Rect2()                 ## posição/tamanho antes de maximizar
var active := false:
	set(v):
		active = v
		queue_redraw()

var _dragging := false
var _grab := Vector2.ZERO   ## onde o dedo pegou o título (fica sempre sob o dedo)
var _scorch: Array[Vector2] = []
var _shake: Tween
var _base_pos := Vector2.ZERO
var _buttons: Array[Button] = []
var _grip: ResizeGrip
var _damage: Array = []   ## fotos do estado antes de cada estrago (posição, nº de marcas)


func setup(p_title: String, p_size: Vector2, p_interaction: int) -> void:
	title = p_title
	preferred_size = p_size
	interaction = p_interaction
	set_window_size(p_size)


## Muda o tamanho da janela e reposiciona conteúdo, botões e alça.
func set_window_size(sz: Vector2) -> void:
	size = sz
	if content:
		content.size = size - Vector2(_bd() * 2, _th() + _bd())
	_place_chrome()


## Botões do título e alça acompanham o tamanho, mude ele por onde mudar.
func _place_chrome() -> void:
	for i in _buttons.size():
		_buttons[i].position = Vector2(size.x - (BTN_W + 2) * (_buttons.size() - i) - 2, 3)
	if _grip:
		_grip.position = size - Vector2(GRIP, GRIP)
		_grip.visible = not maximized
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place_chrome()


## Redimensiona pelo usuário (alça). Respeita o tamanho mínimo e a tela.
func resize_to(sz: Vector2) -> void:
	preferred_size = sz.max(MIN_SIZE)
	if manager:
		manager.fit_window(self)
	else:
		set_window_size(preferred_size)


func set_content(c: Control) -> void:
	content = c
	c.position = Vector2(_bd(), _th())
	c.size = size - Vector2(_bd() * 2, _th() + _bd())
	c.clip_contents = true
	add_child(c)
	# Se o mínimo do conteúdo mudar (ex.: texto que quebra linha), reencaixa no
	# tamanho da janela; senão o conteúdo pode ficar maior que ela.
	c.minimum_size_changed.connect(_fit_content.bind(c))


func _fit_content(c: Control) -> void:
	if c == content:
		c.set_deferred("size", size - Vector2(_bd() * 2, _th() + _bd()))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Nave da Play: sem barra de título; sair é pelo "Sair" da Nave ou pelo voltar do Android
	if not _play_lite():
		# toda janela tem desfazer: pelo menos os estragos na própria janela
		_add_button("", func(): undo_requested.emit(), UndoIconButton.new())
		_add_button("_", func(): minimize_requested.emit())
		_add_button("[ ]", func(): maximize_requested.emit())
		_add_button("x", func(): closed.emit())
	_grip = ResizeGrip.new()
	_grip.window = self
	add_child(_grip)   # depois do conteúdo: fica por cima dele
	set_window_size(size)


## Nave da Play: tela cheia fixa, sem barra de título nem borda (nada de
## desfazer, minimizar, maximizar, fechar ou etiqueta WORLD/LOCAL).
func _play_lite() -> bool:
	return PedroEdition.play() and app_id == PedroEdition.APP


## Altura da barra de título e largura da borda desta janela.
func _th() -> float:
	return 0.0 if _play_lite() else float(TITLE_H)


func _bd() -> float:
	return 0.0 if _play_lite() else float(BORDER)


func _add_button(txt: String, cb: Callable, b: Button = null) -> void:
	if b == null:
		b = Button.new()
		b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(BTN_W, 22)
	b.pressed.connect(cb)
	add_child(b)
	_buttons.append(b)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var on_title: bool = event.position.y <= _th()
		if event.pressed and not _play_lite() and _tag_rect().has_point(event.position):
			cycle_interaction()
			return
		if event.pressed and event.double_click and on_title:
			_dragging = false
			maximize_requested.emit()
			return
		_dragging = event.pressed and on_title
		if _dragging and _shake and _shake.is_running():
			_shake.kill()
			position = _base_pos
		_grab = event.position
	elif event is InputEventMouseMotion and _dragging:
		# Posição absoluta do dedo, não event.relative: no navegador o relative
		# vem em outra escala e a janela ia "fugindo" do dedo.
		if maximized and manager:
			# Arrastar uma janela maximizada: restaura e mantém o título sob o ponteiro.
			var at: Vector2 = position + event.position
			manager.toggle_maximize(self)
			_grab = Vector2(size.x / 2, TITLE_H / 2.0)
			position = at - _grab
			return
		position += event.position - _grab
		position.y = maxf(position.y, 0.0)


## Desloca a janela (ex.: empurrada pela nave), cancelando um tremor em andamento.
func nudge(offset: Vector2) -> void:
	_save_damage()
	if _shake and _shake.is_running():
		_shake.kill()
		position = _base_pos
	position += offset


# ---------------------------------------------------------------- estragos

## Posição "de descanso" (ignora o tremor em andamento).
func _rest_pos() -> Vector2:
	return _base_pos if _shake and _shake.is_running() else position


func _save_damage() -> void:
	_damage.append({"pos": _rest_pos(), "scorch": _scorch.size()})
	if _damage.size() > 100:
		_damage.pop_front()
	damaged.emit()


func can_undo_damage() -> bool:
	return not _damage.is_empty()


## Desfaz o último estrago da janela: volta a posição e apaga a marca.
func undo_damage() -> void:
	if _damage.is_empty():
		return
	var snap: Dictionary = _damage.pop_back()
	if _shake and _shake.is_running():
		_shake.kill()
	position = snap.pos
	_base_pos = position
	_scorch.resize(mini(snap.scorch, _scorch.size()))
	queue_redraw()
	if manager:
		manager.fit_window(self)


## Toque na etiqueta [WORLD] alterna NONE -> LOCAL -> WORLD.
func cycle_interaction() -> void:
	if interaction_locked:
		return
	interaction = (interaction + 1) % PedroWorld.Interaction.size()
	queue_redraw()
	state_changed.emit()


func _tag_rect() -> Rect2:
	var buttons_w := (BTN_W + 2) * _buttons.size() + 4
	return Rect2(size.x - buttons_w - 80, 0, 76, TITLE_H)


func is_title_bar(global_pt: Vector2) -> bool:
	return (get_global_transform().affine_inverse() * global_pt).y <= _th()


## Reação ao World. `soft` = o tiro acertou um controle dentro da janela.
func on_world_hit(global_pt: Vector2, dir: Vector2, soft := false) -> void:
	if not soft:
		_save_damage()
		var local := get_global_transform().affine_inverse() * global_pt
		_scorch.append(local)
		if _scorch.size() > 40:
			_scorch.pop_front()
		queue_redraw()
	if _dragging or maximized:
		return
	if _shake and _shake.is_running():
		_shake.kill()
		position = _base_pos
	_base_pos = position
	var amount := 4.0 if soft else 10.0
	_shake = create_tween()
	_shake.tween_property(self, "position", _base_pos + dir * amount, 0.04)
	_shake.tween_property(self, "position", _base_pos, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if not maximized:
		draw_rect(Rect2(Vector2(6, 8), size), Color(0, 0, 0, 0.35))   # sombra
	draw_rect(Rect2(Vector2.ZERO, size), PedroTheme.c("body"))
	if not _play_lite():
		var bar := PedroTheme.c("title_on") if active else PedroTheme.c("title_off")
		draw_rect(Rect2(0, 0, size.x, TITLE_H), bar)
		var buttons_w := (BTN_W + 2) * _buttons.size() + 4
		draw_string(font, Vector2(10, 19), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - buttons_w - 90, 14, PedroTheme.c("title_text"))
		var tag: String = PedroWorld.Interaction.keys()[interaction]
		var tr := _tag_rect()
		var tag_col: Color = [Color(1, 0.45, 0.4), Color(1, 0.85, 0.4), Color(0.5, 1, 0.6)][interaction]
		draw_rect(tr.grow(-4), Color(0, 0, 0, 0.25))
		draw_string(font, Vector2(tr.position.x, 19), tag, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 11, tag_col)
	for s in _scorch:
		PedroDraw.dot(self, s, 6.0, Color(0.05, 0.03, 0.02, 0.85))
		PedroDraw.dot(self, s, 2.5, Color(0.5, 0.2, 0.05))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6), false, 1.0)


## Alça no canto inferior direito para redimensionar.
class ResizeGrip extends Control:
	var window: PedroWindow
	var _drag := false
	var _grab := Vector2.ZERO

	func _ready() -> void:
		size = Vector2(PedroWindow.GRIP, PedroWindow.GRIP)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed
			_grab = event.position
			accept_event()
		elif event is InputEventMouseMotion and _drag:
			window.resize_to(window.size + (event.position - _grab))
			accept_event()

	func _draw() -> void:
		var s := size
		draw_colored_polygon(PackedVector2Array([Vector2(s.x, 2), s, Vector2(2, s.y)]), Color(1, 1, 1, 0.25))
		for i in 3:
			var o := 4.0 + i * 4.0
			draw_line(Vector2(s.x - 2, o), Vector2(o, s.y - 2), Color(1, 1, 1, 0.5), 1.0)
