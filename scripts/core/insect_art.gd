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
const GAME_SCALE := 1.6
## Asas maiores que o natural, para ver bem elas batendo.
const WING_BIG := 1.4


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
static func draw(ci: CanvasItem, id: String, c: Vector2, facing: Vector2, t: float, scale := 1.0,
		alpha := 1.0, tint := Color(0, 0, 0, 0), flap := 1.0) -> void:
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


## Sombra / silhueta (uma forma só).
static func silhouette(ci: CanvasItem, c: Vector2, facing: Vector2, scale := GAME_SCALE) -> void:
	var ang := facing.angle() + PI / 2.0 if facing.length() > 0.001 else 0.0
	_ell(ci, c, 10.0 * scale, 15.0 * scale, Color.WHITE, ang)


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
		var wob := sin(t * 3.0 + s) * 0.12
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
		var x := sin(t * 3.0 - i * 0.6) * 0.25 * i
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
	var open := 0.22 + 0.05 * sin(t * 6.0 * flap)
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
	var pulse := 0.5 + 0.5 * sin(t * 2.6)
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
