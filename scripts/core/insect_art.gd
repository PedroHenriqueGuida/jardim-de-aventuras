class_name InsectArt
extends RefCounted
## Os insetos que o jogador pode controlar (no lugar da nave).
##
## Desenhados com poucos polígonos, olhando para cima (cabeça em -Y), com uns
## 34 px de altura em escala 1. `draw` gira e escala para a direção da mira.
## As asas batem sozinhas com o tempo `t`.

const LIST := [
	{"id": "libelula", "name": "Libélula", "desc": "Rápida e leve, voa em zigue-zague pelo jardim.", "color": Color(0.3, 0.85, 0.95)},
	{"id": "joaninha", "name": "Joaninha", "desc": "Redondinha e corajosa, abre a carapaça para voar.", "color": Color(0.95, 0.28, 0.22)},
	{"id": "abelha", "name": "Abelha", "desc": "Ferrão afiado e muito mel guardado.", "color": Color(1.0, 0.8, 0.2)},
	{"id": "vagalume", "name": "Vaga-lume", "desc": "Brilha e ilumina os cantos escuros do jardim.", "color": Color(0.75, 1.0, 0.35)},
]
const DEFAULT := "joaninha"
## Escala usada durante o jogo (a nave tinha ~26 px; o raio de colisão continua o mesmo).
const GAME_SCALE := 2.08   # 1,6 × 1,3
## Asas maiores que o natural, para ver bem elas batendo.
const WING_BIG := 1.4
## Tamanho de cada um no jogo (1 = GAME_SCALE).
const SIZE_K := {"libelula": 0.9, "joaninha": 0.95}
## Luzinha que pisca no corpo (como o vaga-lume): cor de cada um.
const GLOW := {"libelula": Color(0.45, 0.85, 1.0), "joaninha": Color(1.0, 0.5, 0.35), "vagalume": Color(0.85, 1.0, 0.35)}
## Onde fica a luzinha (visto de cima, cabeça para cima): o vaga-lume acende o rabinho.
const GLOW_AT := {"vagalume": Vector2(0, 10)}
## Gerando as folhas: os movimentos lentos (antenas, pernas, brilho) ficam
## parados. A folha repete a cada batida de asa; se o brilho mudasse dentro
## dela, ele voltava de repente a cada volta e o inseto ficava piscando.
static var _baking := false


static func _slow(t: float) -> float:
	return 0.0 if _baking else t


static func size_k(id: String) -> float:
	return float(SIZE_K.get(id, 1.0))


static func ids() -> Array:
	return LIST.map(func(i): return i.id)


static func index_of(id: String) -> int:
	return maxi(0, ids().find(id))


static func info(id: String) -> Dictionary:
	return LIST[index_of(id)]


## O inseto escolhido (fica salvo).
static func current() -> String:
	var id := str(PedroSettings.get_value("jardim", "inseto", DEFAULT))
	return id if id in ids() else DEFAULT


static func set_current(id: String) -> void:
	if id in ids():
		PedroSettings.set_value("jardim", "inseto", id)


## Desenha o inseto `id` em `c`, com a cabeça virada para `facing`.
## tint (alfa > 0): puxa as cores para essa (jogo em grupo: a cor do amigo).
## flap: velocidade das asas (1 = normal).
## Indo para os lados aparece DE PERFIL (virado para onde vai, com o nariz
## subindo ou descendo um pouco); indo para cima ou para baixo aparece visto
## de cima. É um OU outro, nunca os dois meio transparentes: misturados, a
## sombra aparecia através do inseto e ele ficava escuro, piscando quando a
## mira mexia. side_view (0 ou 1) vem de quem desenha, com folga para não
## ficar trocando; sem ele, decide pela direção.
static func draw(ci: CanvasItem, id: String, c: Vector2, facing: Vector2, t: float, scale := 1.0,
		alpha := 1.0, tint := Color(0, 0, 0, 0), flap := 1.0, side_view := -1.0) -> void:
	var side := side_view
	if side < 0.0:
		side = 1.0 if facing.length() > 0.001 and absf(facing.normalized().x) > 0.6 else 0.0
	var tex := sheet(id)
	if tex != null:   # imagens prontas (o normal): 1 desenho por vista
		var fr := posmod(int(floor(t * float(HZ.get(id, 6.0)) * flap * SHEET_FRAMES)), SHEET_FRAMES)
		if side < 0.99:
			var ang := facing.angle() + PI / 2.0 if facing.length() > 0.001 else 0.0
			ci.draw_set_transform(c, ang, Vector2(scale, scale) / SHEET_SCALE)
			_blit(ci, tex, 0, fr, alpha * (1.0 - side), tint)
		if side > 0.01:
			var f := facing.normalized()
			var flip := f.x < 0.0
			var tilt := atan2(f.y, absf(f.x)) * 0.6
			var s := scale / SHEET_SCALE
			ci.draw_set_transform_matrix(Transform2D(-tilt if flip else tilt, Vector2(-s if flip else s, s), 0.0, c))
			_blit(ci, tex, 1, fr, alpha * side, tint)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if side < 0.99:
		_draw_top(ci, id, c, facing, t, scale, alpha * (1.0 - side), tint, flap)
	if side > 0.01:
		draw_side(ci, id, c, facing, t, scale, alpha * side, tint, flap)


# ---------------------------------------------------------------- imagens prontas
# tools/gerar_imagens.gd desenha cada inseto em SHEET_FRAMES quadros de um bater
# de asas (linha 0: visto de cima; linha 1: de perfil), SHEET_SCALE vezes maior,
# e salva em res://gerado/inseto_<id>.png. No jogo é só recortar o quadro.
const SHEET_SCALE := 3.0
const SHEET_CELL := 64.0   ## tamanho de cada quadro em unidades do desenho
const SHEET_FRAMES := 8
## De perfil alguns parecem menores do que vistos de cima: aumenta só o perfil.
const SIDE_K := {"joaninha": 1.35}
const HZ := {"libelula": 7.0, "joaninha": 6.0, "abelha": 11.0, "vagalume": 6.5}
static var _sheets := {}


static func sheet(id: String) -> Texture2D:
	if not _sheets.has(id):
		var p := "res://gerado/inseto_%s.png" % id
		_sheets[id] = load(p) if ResourceLoader.exists(p) else null
	return _sheets[id]


static func _blit(ci: CanvasItem, tex: Texture2D, row: int, fr: int, alpha: float, tint: Color) -> void:
	var px := SHEET_CELL * SHEET_SCALE
	var mod := Color(1, 1, 1, alpha)
	if tint.a > 0.0:
		mod = Color(Color(1, 1, 1).lerp(Color(tint, 1.0), 0.55), alpha)
	ci.draw_texture_rect_region(tex, Rect2(-px / 2.0, -px / 2.0, px, px), Rect2(fr * px, row * px, px, px), mod)


## Para tools/gerar_imagens.gd: desenha as folhas dos 4 insetos e salva.
static func export_sheets(parent: Node, dir: String) -> void:
	var px := int(SHEET_CELL * SHEET_SCALE)
	for info in LIST:
		var id: String = info.id
		var vp := SubViewport.new()
		vp.size = Vector2i(px * SHEET_FRAMES, px * 2)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var painter := Node2D.new()
		painter.draw.connect(func():
			_baking = true
			for i in SHEET_FRAMES:
				var t := float(i) / (SHEET_FRAMES * float(HZ[id]))
				_draw_top(painter, id, Vector2(px * (i + 0.5), px * 0.5), Vector2.UP, t, SHEET_SCALE, 1.0, Color(0, 0, 0, 0), 1.0)
				draw_side(painter, id, Vector2(px * (i + 0.5), px * 1.5), Vector2.RIGHT, t, SHEET_SCALE, 1.0, Color(0, 0, 0, 0), 1.0)
			_baking = false)
		vp.add_child(painter)
		parent.add_child(vp)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(dir + "inseto_%s.png" % id)
		vp.queue_free()


## Só o desenho de perfil (virado para facing.x; inclina com facing.y).
static func draw_side(ci: CanvasItem, id: String, c: Vector2, facing: Vector2, t: float, scale := 1.0,
		alpha := 1.0, tint := Color(0, 0, 0, 0), flap := 1.0) -> void:
	var f := facing.normalized() if facing.length() > 0.001 else Vector2.RIGHT
	var flip := f.x < 0.0
	var tilt := atan2(f.y, absf(f.x)) * 0.6
	scale *= float(SIDE_K.get(id, 1.0))
	ci.draw_set_transform_matrix(Transform2D(-tilt if flip else tilt, Vector2(-scale if flip else scale, scale), 0.0, c))
	var k := {"a": alpha, "tint": tint}
	match id:
		"libelula":
			_libelula_side(ci, t, flap, k)
		"abelha":
			_abelha_side(ci, t, flap, k)
		"vagalume":
			_vagalume_side(ci, t, flap, k)
		_:
			_joaninha_side(ci, t, flap, k)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_top(ci: CanvasItem, id: String, c: Vector2, facing: Vector2, t: float, scale: float,
		alpha: float, tint: Color, flap: float) -> void:
	var ang := facing.angle() + PI / 2.0 if facing.length() > 0.001 else 0.0
	ci.draw_set_transform(c, ang, Vector2(scale, scale))
	var k := {"a": alpha, "tint": tint}
	match id:
		"libelula":
			_libelula(ci, t, flap, k)
		"abelha":
			_abelha(ci, t, flap, k)
		"vagalume":
			_vagalume(ci, t, flap, k)
		_:
			_joaninha(ci, t, flap, k)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Sombra: o próprio desenho pronto do inseto (o nó da sombra é que pinta de
## escuro), então tem o formato dele, com patas e asas, e não uma bola.
static func silhouette(ci: CanvasItem, c: Vector2, facing: Vector2, scale := GAME_SCALE,
		id := "", t := 0.0, side_view := -1.0) -> void:
	if id == "":
		id = current()
	if sheet(id) != null:
		draw(ci, id, c, facing, t, scale, 1.0, Color(0, 0, 0, 0), 1.0, side_view)
		return
	var ang := facing.angle() + PI / 2.0 if facing.length() > 0.001 else 0.0
	_ell(ci, c, 4.0 * scale, 8.0 * scale, Color.WHITE, ang)


# ---------------------------------------------------------------- ajudantes

static func _col(col: Color, k: Dictionary) -> Color:
	var tint: Color = k.tint
	if tint.a > 0.0:
		col = Color(col.lerp(Color(tint, 1.0), 0.55), col.a)
	col.a *= float(k.a)
	return col


static func _ell(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot := 0.0, n := 16) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	ci.draw_colored_polygon(pts, col)


static func _dot(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r, col)


## Batida de asa: 0 (asa curta, de lado) .. 1 (asa aberta).
static func _wing(t: float, hz: float, phase := 0.0) -> float:
	return 0.5 + 0.5 * sin(t * TAU * hz + phase)


## Asa transparente com uma nervura no meio. root = onde prende no corpo.
static func _wing_shape(ci: CanvasItem, root: Vector2, length: float, width: float, ang: float, col: Color, vein: Color) -> void:
	length *= WING_BIG
	width *= WING_BIG
	var dir := Vector2.from_angle(ang)
	var mid := root + dir * length * 0.5
	_ell(ci, mid, length * 0.5, width, col, ang, 14)
	ci.draw_line(root, root + dir * length * 0.85, vein, 0.8)


static func _antennae(ci: CanvasItem, base_y: float, spread: float, len: float, t: float, col: Color) -> void:
	for s in [-1.0, 1.0]:
		var wob := sin(_slow(t) * 3.0 + s) * 0.12
		var a := Vector2(s * 1.8, base_y)
		var b := a + Vector2(s * spread, -len).rotated(wob * s)
		ci.draw_line(a, b, col, 1.1)
		_dot(ci, b, 1.3, col)


# ---------------------------------------------------------------- os insetos

static func _libelula(ci: CanvasItem, t: float, flap: float, k: Dictionary) -> void:
	var wing_c := _col(Color(0.85, 0.97, 1.0, 0.45), k)
	var vein := _col(Color(0.6, 0.85, 1.0, 0.7), k)
	# 4 asas compridas; o par de trás bate meio fora de tempo
	for pair in 2:
		var w := _wing(t, 7.0 * flap, pair * 1.4)
		var y := -3.0 + pair * 4.5
		for s in [-1.0, 1.0]:
			var ang: float = (PI if s < 0.0 else 0.0) + s * (-0.12 + pair * 0.22 + (w - 0.5) * 0.35)
			_wing_shape(ci, Vector2(s * 2.5, y), 15.0 - pair * 1.5, 3.3 * (0.65 + 0.35 * w), ang, wing_c, vein)
	# abdômen em gomos, balançando um pouco
	var body := _col(Color(0.18, 0.72, 0.85), k)
	var band := _col(Color(0.08, 0.35, 0.5), k)
	for i in 7:
		var y := 4.0 + i * 2.9
		var x := sin(_slow(t) * 3.0 - i * 0.6) * 0.25 * i
		_dot(ci, Vector2(x, y), 2.9 - i * 0.22, band if i % 2 else body)
	_ell(ci, Vector2(0, -1), 4.6, 5.6, _col(Color(0.14, 0.58, 0.72), k))   # tórax
	_dot(ci, Vector2(0, -8.5), 3.6, _col(Color(0.12, 0.5, 0.62), k))       # cabeça
	for s in [-1.0, 1.0]:   # olhões
		_dot(ci, Vector2(s * 3.1, -9.5), 3.0, _col(Color(0.08, 0.3, 0.45), k))
		_dot(ci, Vector2(s * 3.1 - 0.8, -10.5), 0.9, _col(Color(1, 1, 1, 0.9), k))


static func _joaninha(ci: CanvasItem, t: float, flap: float, k: Dictionary) -> void:
	var w := _wing(t, 6.0 * flap)
	# asas finas que saem de baixo da carapaça
	var wing_c := _col(Color(0.92, 0.9, 1.0, 0.4), k)
	var vein := _col(Color(0.5, 0.45, 0.5, 0.6), k)
	for s in [-1.0, 1.0]:
		var ang: float = PI / 2.0 - s * (0.75 + w * 0.55)
		_wing_shape(ci, Vector2(s * 2.0, -3.0), 15.0, 4.2 * (0.6 + 0.4 * w), ang, wing_c, vein)
	# carapaça em duas metades, levantadas um pouco (voando)
	var open := 0.22 + 0.05 * sin(_slow(t) * 6.0 * flap)
	var pivot := Vector2(0, -7.0)
	var red := _col(Color(0.92, 0.18, 0.14), k)
	var dark := _col(Color(0.08, 0.06, 0.06), k)
	var spots := [Vector2(4.5, -1.5), Vector2(6.5, 5.0), Vector2(3.2, 9.0)]
	for s in [-1.0, 1.0]:
		var half := PackedVector2Array([pivot])
		for i in 11:
			var a := -PI / 2.0 + PI * i / 10.0
			half.append(Vector2(s * cos(a) * 10.0, 2.0 + sin(a) * 12.0))
		var rot: float = s * open
		for i in half.size():
			half[i] = pivot + (half[i] - pivot).rotated(rot)
		ci.draw_colored_polygon(half, red)
		for sp in spots:
			var p: Vector2 = pivot + (Vector2(s * sp.x, sp.y) - pivot).rotated(rot)
			_dot(ci, p, 1.9, dark)
		_dot(ci, pivot + (Vector2(s * 4.0, -3.5) - pivot).rotated(rot), 1.1, _col(Color(1, 1, 1, 0.55), k))   # brilho
	# cabeça preta com olhinhos
	_ell(ci, Vector2(0, -9.5), 6.0, 4.2, dark)
	for s in [-1.0, 1.0]:
		_dot(ci, Vector2(s * 3.0, -11.0), 1.4, _col(Color(1, 1, 1), k))
	_antennae(ci, -12.5, 3.2, 5.0, t, dark)


static func _abelha(ci: CanvasItem, t: float, flap: float, k: Dictionary) -> void:
	var yellow := _col(Color(1.0, 0.8, 0.15), k)
	var black := _col(Color(0.1, 0.08, 0.05), k)
	# ferrão
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-1.6, 13.5), Vector2(1.6, 13.5), Vector2(0, 18.5)]), black)
	# abdômen listrado
	var cy := 5.0
	var rx := 7.0
	var ry := 9.5
	_ell(ci, Vector2(0, cy), rx, ry, yellow)
	for by in [1.5, 6.0, 10.5]:
		var f: float = sqrt(maxf(0.0, 1.0 - pow((by - cy) / ry, 2.0)))
		_ell(ci, Vector2(0, by), rx * f * 0.98, 1.5, black, 0.0, 12)
	_dot(ci, Vector2(0, -4.5), 5.0, _col(Color(0.78, 0.55, 0.15), k))   # tórax peludinho
	for i in 6:
		_dot(ci, Vector2(cos(i * 1.05) * 4.0, -4.5 + sin(i * 1.05) * 4.0), 1.5, _col(Color(0.9, 0.68, 0.25), k))
	_dot(ci, Vector2(0, -11.0), 3.8, black)   # cabeça
	for s in [-1.0, 1.0]:
		_dot(ci, Vector2(s * 2.4, -12.0), 1.3, _col(Color(1, 1, 1, 0.9), k))
	_antennae(ci, -14.0, 3.0, 4.5, t, black)
	# asas por cima (zumbindo rápido)
	var w := _wing(t, 11.0 * flap)
	var wing_c := _col(Color(0.88, 0.95, 1.0, 0.5), k)
	var vein := _col(Color(0.6, 0.75, 0.9, 0.7), k)
	for s in [-1.0, 1.0]:
		var base: float = PI if s < 0.0 else 0.0
		_wing_shape(ci, Vector2(s * 3.0, -5.0), 12.0, 4.8 * (0.6 + 0.4 * w), base - s * (0.55 + w * 0.3), wing_c, vein)
		_wing_shape(ci, Vector2(s * 3.0, -3.0), 8.5, 3.4 * (0.6 + 0.4 * w), base + s * (0.05 - w * 0.25), wing_c, vein)


static func _vagalume(ci: CanvasItem, t: float, flap: float, k: Dictionary) -> void:
	var pulse := 0.5 + 0.5 * sin(_slow(t) * 2.6)
	# brilho do rabinho (por baixo de tudo)
	_dot(ci, Vector2(0, 10.0), 13.0 + pulse * 5.0, _col(Color(0.8, 1.0, 0.3, 0.12 + pulse * 0.1), k))
	_dot(ci, Vector2(0, 10.0), 7.5 + pulse * 2.0, _col(Color(0.85, 1.0, 0.4, 0.25 + pulse * 0.15), k))
	# asas finas
	var w := _wing(t, 6.5 * flap)
	var wing_c := _col(Color(0.9, 0.95, 0.85, 0.38), k)
	var vein := _col(Color(0.6, 0.65, 0.5, 0.6), k)
	for s in [-1.0, 1.0]:
		_wing_shape(ci, Vector2(s * 2.0, -2.0), 14.0, 3.8 * (0.6 + 0.4 * w), PI / 2.0 - s * (0.7 + w * 0.5), wing_c, vein)
	# rabinho aceso
	_ell(ci, Vector2(0, 9.5), 4.6, 6.2, _col(Color(0.75, 0.95, 0.3).lerp(Color(1.0, 1.0, 0.7), pulse * 0.6), k))
	# élitros marrons, meio abertos
	var brown := _col(Color(0.3, 0.2, 0.14), k)
	for s in [-1.0, 1.0]:
		_ell(ci, Vector2(s * 3.2, 1.5), 3.2, 8.0, brown, s * 0.28)
		ci.draw_line(Vector2(s * 2.0, -5.0), Vector2(s * 4.8, 8.0), _col(Color(0.95, 0.75, 0.35, 0.8), k), 0.8)   # bordinha clara
	_ell(ci, Vector2(0, -5.5), 5.0, 3.6, _col(Color(0.95, 0.48, 0.2), k))   # escudo laranja
	_dot(ci, Vector2(0, -5.5), 1.6, _col(Color(0.15, 0.08, 0.06), k))
	_dot(ci, Vector2(0, -9.5), 2.8, brown)   # cabeça
	for s in [-1.0, 1.0]:
		_dot(ci, Vector2(s * 1.8, -10.3), 0.9, _col(Color(1, 1, 1, 0.9), k))
	_antennae(ci, -11.5, 3.5, 5.0, t, brown)


# ---------------------------------------------------------------- de perfil
# Olhando para +X, com as costas para cima (-Y). Uns 34 px de comprimento.

## Asa vista de lado: sobe (para cima e para trás) e desce batendo.
static func _side_wing(ci: CanvasItem, root: Vector2, length: float, width: float, w: float, col: Color, vein: Color) -> void:
	var ang := -PI * 0.95 + w * PI * 0.42
	_wing_shape(ci, root, length, width, ang, col, vein)


static func _side_legs(ci: CanvasItem, xs: Array, y0: float, y1: float, t: float, col: Color, width := 1.1) -> void:
	for i in xs.size():
		var x: float = xs[i]
		var sw := sin(_slow(t) * 3.0 + i * 1.7) * 1.2
		var knee := Vector2(x + 1.5 + sw * 0.3, lerpf(y0, y1, 0.55))
		ci.draw_polyline(PackedVector2Array([Vector2(x, y0), knee, Vector2(x - 1.0 + sw, y1)]), col, width)


static func _libelula_side(ci: CanvasItem, t: float, flap: float, k: Dictionary) -> void:
	var wing_c := _col(Color(0.85, 0.97, 1.0, 0.45), k)
	var far_c := _col(Color(0.7, 0.85, 0.95, 0.35), k)
	var vein := _col(Color(0.6, 0.85, 1.0, 0.7), k)
	var w1 := _wing(t, 7.0 * flap)
	var w2 := _wing(t, 7.0 * flap, 1.4)
	_side_wing(ci, Vector2(-1.5, -3.0), 15.0, 3.0, w2, far_c, vein)   # par de lá (atrás do corpo)
	_side_wing(ci, Vector2(1.0, -3.0), 16.0, 3.2, w1, far_c, vein)
	_side_legs(ci, [-1.0, 1.0, 3.0], 2.5, 7.0, t, _col(Color(0.1, 0.3, 0.35), k))
	var body := _col(Color(0.18, 0.72, 0.85), k)
	var band := _col(Color(0.08, 0.35, 0.5), k)
	for i in 7:   # abdômen comprido para trás
		var x := -5.0 - i * 3.0
		_dot(ci, Vector2(x, sin(_slow(t) * 3.0 - i * 0.6) * 0.18 * i + i * 0.15), 2.8 - i * 0.2, band if i % 2 else body)
	_ell(ci, Vector2(0.5, 0), 5.0, 4.4, _col(Color(0.14, 0.58, 0.72), k))
	_dot(ci, Vector2(7.0, -0.5), 3.8, _col(Color(0.12, 0.5, 0.62), k))
	_dot(ci, Vector2(8.0, -1.6), 3.0, _col(Color(0.08, 0.3, 0.45), k))   # olhão
	_dot(ci, Vector2(8.8, -2.6), 0.9, _col(Color(1, 1, 1, 0.9), k))
	_side_wing(ci, Vector2(-1.5, -3.5), 15.0, 3.0, w2, wing_c, vein)   # par de cá
	_side_wing(ci, Vector2(1.0, -3.5), 16.0, 3.3, w1, wing_c, vein)


static func _joaninha_side(ci: CanvasItem, t: float, flap: float, k: Dictionary) -> void:
	var w := _wing(t, 6.0 * flap)
	var wing_c := _col(Color(0.92, 0.9, 1.0, 0.4), k)
	var vein := _col(Color(0.5, 0.45, 0.5, 0.6), k)
	var dark := _col(Color(0.08, 0.06, 0.06), k)
	_side_wing(ci, Vector2(-1.0, -3.0), 15.0, 4.0, _wing(t, 6.0 * flap, 0.5), _col(Color(0.8, 0.78, 0.9, 0.3), k), vein)
	_side_legs(ci, [-3.0, 0.0, 3.0], 3.0, 8.0, t, dark, 1.3)
	_ell(ci, Vector2(0, 2.5), 8.5, 3.6, dark)   # barriga
	_dot(ci, Vector2(7.5, 1.5), 3.6, dark)       # cabeça
	_dot(ci, Vector2(8.8, 0.6), 1.2, _col(Color(1, 1, 1), k))
	for s in [0.0, 1.0]:   # antenas
		var a := Vector2(9.0, -0.5)
		ci.draw_line(a, a + Vector2(3.5 + s, -4.0 + sin(_slow(t) * 3.0 + s) * 0.6), dark, 1.0)
	# asa da frente ANTES do casco: ela sai de baixo dele. Por cima, quando batia
	# para baixo, cobria o casco de branco e a joaninha parecia piscar.
	_side_wing(ci, Vector2(0.0, -3.5), 15.0, 4.2, w, wing_c, vein)
	# carapaça (domo) levantada para trás, abrindo para as asas baterem
	var open := 0.32 + 0.06 * sin(_slow(t) * 6.0 * flap)
	var pivot := Vector2(5.0, 0.0)
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		dome.append(pivot + (Vector2(-1.0 + cos(a) * 9.5, 1.5 + sin(a) * 8.5) - pivot).rotated(-open))
	ci.draw_colored_polygon(dome, _col(Color(0.92, 0.18, 0.14), k))
	for sp in [Vector2(-5.0, -3.0), Vector2(-1.0, -5.5), Vector2(2.5, -3.0), Vector2(-6.5, 0.5)]:
		_dot(ci, pivot + (sp - pivot).rotated(-open), 1.7, dark)
	_dot(ci, pivot + (Vector2(-2.0, -6.0) - pivot).rotated(-open), 1.2, _col(Color(1, 1, 1, 0.5), k))


static func _abelha_side(ci: CanvasItem, t: float, flap: float, k: Dictionary) -> void:
	var yellow := _col(Color(1.0, 0.8, 0.15), k)
	var black := _col(Color(0.1, 0.08, 0.05), k)
	var w := _wing(t, 11.0 * flap)
	var wing_c := _col(Color(0.88, 0.95, 1.0, 0.5), k)
	var vein := _col(Color(0.6, 0.75, 0.9, 0.7), k)
	_side_wing(ci, Vector2(0.0, -4.0), 11.0, 4.0, _wing(t, 11.0 * flap, 0.6), _col(Color(0.75, 0.85, 0.95, 0.35), k), vein)
	_side_legs(ci, [-1.0, 2.0, 4.5], 3.0, 8.5, t, black)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-12.5, 2.0), Vector2(-12.0, 5.0), Vector2(-16.5, 5.0)]), black)   # ferrão
	_ell(ci, Vector2(-6.0, 2.0), 7.5, 6.0, yellow, 0.25)
	for x in [-9.5, -6.0, -2.5]:   # listras
		var f: float = sqrt(maxf(0.0, 1.0 - pow((x + 6.0) / 7.5, 2.0)))
		_ell(ci, Vector2(x, 2.0 + (x + 6.0) * 0.25), 1.4, 5.8 * f, black, 0.25, 10)
	_dot(ci, Vector2(2.0, -0.5), 4.8, _col(Color(0.78, 0.55, 0.15), k))   # tórax peludo
	for i in 6:
		_dot(ci, Vector2(2.0, -0.5) + Vector2.from_angle(i * 1.05) * 4.0, 1.4, _col(Color(0.9, 0.68, 0.25), k))
	_dot(ci, Vector2(7.5, 0.5), 3.6, black)
	_dot(ci, Vector2(8.5, -0.5), 1.2, _col(Color(1, 1, 1, 0.9), k))
	ci.draw_line(Vector2(9.0, -2.0), Vector2(12.0, -6.0 + sin(_slow(t) * 3.0) * 0.6), black, 1.0)
	_side_wing(ci, Vector2(1.0, -4.5), 12.0, 4.6, w, wing_c, vein)


static func _vagalume_side(ci: CanvasItem, t: float, flap: float, k: Dictionary) -> void:
	var pulse := 0.5 + 0.5 * sin(_slow(t) * 2.6)
	_dot(ci, Vector2(-9.0, 1.0), 12.0 + pulse * 5.0, _col(Color(0.8, 1.0, 0.3, 0.12 + pulse * 0.1), k))
	_dot(ci, Vector2(-9.0, 1.0), 7.0 + pulse * 2.0, _col(Color(0.85, 1.0, 0.4, 0.25 + pulse * 0.15), k))
	var brown := _col(Color(0.3, 0.2, 0.14), k)
	var w := _wing(t, 6.5 * flap)
	var vein := _col(Color(0.6, 0.65, 0.5, 0.6), k)
	_side_legs(ci, [-2.0, 1.0, 4.0], 2.0, 7.0, t, brown)
	_ell(ci, Vector2(-9.0, 1.0), 5.0, 3.6, _col(Color(0.75, 0.95, 0.3).lerp(Color(1.0, 1.0, 0.7), pulse * 0.6), k))   # rabinho aceso
	_ell(ci, Vector2(-1.0, 0.5), 7.0, 3.4, brown)
	_side_wing(ci, Vector2(0.0, -2.5), 14.0, 3.6, w, _col(Color(0.9, 0.95, 0.85, 0.38), k), vein)
	_ell(ci, Vector2(-2.0, -3.5), 7.5, 2.3, brown, -0.35)   # élitro levantado
	ci.draw_line(Vector2(4.0, -4.0), Vector2(-8.5, -0.5), _col(Color(0.95, 0.75, 0.35, 0.8), k), 0.8)
	_ell(ci, Vector2(4.5, -1.5), 3.6, 3.0, _col(Color(0.95, 0.48, 0.2), k))   # escudo laranja
	_dot(ci, Vector2(8.0, 0.0), 2.6, brown)
	_dot(ci, Vector2(8.8, -0.6), 0.9, _col(Color(1, 1, 1, 0.9), k))
	ci.draw_line(Vector2(9.0, -1.5), Vector2(12.5, -5.5 + sin(_slow(t) * 3.0) * 0.6), brown, 1.0)
