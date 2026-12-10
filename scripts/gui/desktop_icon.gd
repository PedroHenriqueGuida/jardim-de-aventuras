class_name DesktopIcon
extends Control
## Ícone do desktop. Duplo clique (PC) ou toque (celular) abre o app.
## Arrastar muda de lugar (o desktop encaixa na grade e troca com quem estiver lá).
## Também participa do World. O desenho vem do próprio app (draw_icon).

signal opened(app_id: String)
signal dropped(icon: DesktopIcon, global_center: Vector2)

const DRAG_START := 12.0     ## quanto o dedo/mouse anda antes de virar arrasto
static var force_touch := false   ## testes: comportar como tela de toque

const SIZE := Vector2(96, 92)
## Onde fica o desenho dentro do ícone (o resto é o nome e espaço vazio).
const ART_CENTER := Vector2(48, 32)
const ART := 64   ## lado da máscara do desenho (px)
## Máscara de colisão de cada app: a imagem do desenho gerada uma vez; o tiro
## só acerta onde tem tinta. Sem placa de vídeo (testes) usa o quadrado do desenho.
static var _masks := {}

var app_id := ""
var title := ""
var app_script: Script
var interaction: int = PedroWorld.Interaction.WORLD
var world_mask: int = PedroWorld.LAYER_ALL
var _selected := false
var _tw: Tween
var base_scale := 1.0   ## o desktop diminui os ícones quando falta espaço
var dragging := false
var _pressed := false
var _press_global := Vector2.ZERO
var _grab := Vector2.ZERO


func _ready() -> void:
	size = SIZE
	pivot_offset = size / 2
	scale = Vector2.ONE * base_scale
	if app_script and not _masks.has(app_id) and DisplayServer.get_name() != "headless":
		_masks[app_id] = null   # gerando
		_bake_mask.call_deferred()


func _bake_mask() -> void:
	PedroWorld.keep_awake(1.0)   # precisa de quadros desenhados para a imagem sair
	var vp := SubViewport.new()
	vp.size = Vector2i(ART, ART)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	var scr := app_script
	painter.draw.connect(func(): scr.draw_icon(painter, Vector2(ART, ART) / 2.0))
	vp.add_child(painter)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img and not img.is_empty() and not img.is_invisible():
		_masks[app_id] = img
	else:
		_masks.erase(app_id)


## O ponto (global) cai em cima do desenho? Usado pelos tiros do World.
## Considera a escala e o giro do ícone (ele gira quando leva tiro).
func hits(global_pt: Vector2) -> bool:
	var local := get_global_transform().affine_inverse() * global_pt
	var art := Rect2(ART_CENTER - Vector2(ART, ART) / 2.0, Vector2(ART, ART))
	if not art.has_point(local):
		return false
	var mask: Image = _masks.get(app_id)
	if mask == null:   # sem máscara: o quadrado do desenho (48 px), sem o nome
		return Rect2(ART_CENTER - Vector2(24, 24), Vector2(48, 48)).has_point(local)
	var px := Vector2i(local - art.position)
	# folga de 2 px em volta da tinta (tiro rápido não "atravessa" a borda)
	for o in [Vector2i.ZERO, Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		var q: Vector2i = px + o
		if q.x >= 0 and q.y >= 0 and q.x < ART and q.y < ART and mask.get_pixelv(q).a > 0.25:
			return true
	return false


func set_base_scale(k: float) -> void:
	if is_equal_approx(k, base_scale) and is_equal_approx(scale.x, k):
		return
	base_scale = k
	if _tw:
		_tw.kill()
	rotation = 0.0
	scale = Vector2.ONE * k
	mouse_filter = Control.MOUSE_FILTER_STOP


static func is_touch() -> bool:
	return force_touch or DisplayServer.is_touchscreen_available()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_selected = true
			queue_redraw()
			_pressed = true
			dragging = false
			_press_global = get_global_mouse_position()
			_grab = _press_global - global_position
			# No PC abre com duplo clique (no aperto, como sempre)
			if event.double_click and not is_touch():
				_pressed = false
				opened.emit(app_id)
		elif _pressed:
			_pressed = false
			if dragging:
				dragging = false
				z_index = 0
				dropped.emit(self, get_global_rect().get_center())
			elif is_touch():
				# na tela de toque abre ao soltar (se não arrastou)
				opened.emit(app_id)
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		var gm := get_global_mouse_position()
		if not dragging and gm.distance_to(_press_global) > DRAG_START:
			dragging = true
			z_index = 10
			if _tw:
				_tw.kill()
			rotation = 0.0
			scale = Vector2.ONE * base_scale
		if dragging:
			global_position = gm - _grab
		accept_event()


func on_world_hit(_pt: Vector2, _dir: Vector2) -> void:
	if _tw:
		_tw.kill()
	rotation = 0.0
	scale = Vector2.ONE * base_scale
	_tw = create_tween()
	_tw.tween_property(self, "scale", Vector2.ONE * 1.3 * base_scale, 0.08)
	_tw.parallel().tween_property(self, "rotation", TAU, 0.5)
	_tw.tween_property(self, "scale", Vector2.ONE * base_scale, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func(): rotation = 0.0)


func _draw() -> void:
	if _selected:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.15))
	if app_script:
		app_script.draw_icon(self, Vector2(size.x / 2, 32))
	draw_string(ThemeDB.fallback_font, Vector2(0, 80), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, PedroTheme.c("icon_text"))
