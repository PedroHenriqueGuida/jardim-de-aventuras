class_name PedroDraw
extends RefCounted
## Atalhos de desenho que o Godot junta em lote.
##
## draw_circle, draw_arc e draw_line grosso viram polígonos, e cada polígono é
## uma chamada de desenho separada para a placa de vídeo. Aqui tudo sai de UMA
## imagem pequena gerada por código (bolinha | argolinha | quadrado branco):
## bolinhas, argolas e retângulos seguidos, de qualquer cor, viram 1 chamada.
##   PedroDraw.dot(ci, centro, raio, cor)    no lugar de draw_circle
##   PedroDraw.ring(ci, centro, raio, cor)   no lugar de draw_arc fino fechado
##   PedroDraw.box(ci, retângulo, cor)       no lugar de draw_rect preenchido
## E para polígonos/linhas: PedroDraw.Tris (lote de triângulos, 1 chamada).

const SIZE := 64
const DOT := Rect2(0, 0, 64, 64)
const RING := Rect2(64, 0, 64, 64)
const BOX := Rect2(140, 12, 40, 40)   ## miolo do quadrado (longe das bordas filtradas)

static var _atlas: ImageTexture


static func atlas() -> ImageTexture:
	if _atlas == null:
		var img := Image.create(SIZE * 3, SIZE, false, Image.FORMAT_RGBA8)
		var c := (SIZE - 1) / 2.0
		var r := SIZE / 2.0
		for y in SIZE:
			for x in SIZE:
				var d := Vector2(x - c, y - c).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(r - d, 0.0, 1.0)))   # bolinha, 1 px de borda suave
				var ra := clampf(minf((r - 1.0) - d, d - (r - 6.0)) + 0.5, 0.0, 1.0)
				img.set_pixel(SIZE + x, y, Color(1, 1, 1, ra))                  # argolinha
				img.set_pixel(SIZE * 2 + x, y, Color.WHITE)                     # quadrado
		_atlas = ImageTexture.create_from_image(img)
	return _atlas


## Mesmo efeito de ci.draw_circle(center, radius, color), mas em lote.
static func dot(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.0:
		return
	ci.draw_texture_rect_region(atlas(), Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0), DOT, color)


## Contorno de círculo (a espessura acompanha o tamanho), em lote.
static func ring(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.0:
		return
	ci.draw_texture_rect_region(atlas(), Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0), RING, color)


## Retângulo preenchido, em lote com as bolinhas.
static func box(ci: CanvasItem, rect: Rect2, color: Color) -> void:
	ci.draw_texture_rect_region(atlas(), rect, BOX, color)


## Lote de triângulos: junte polígonos e linhas grossas e desenhe tudo com
## UMA chamada (flush). Cada vértice leva a sua cor. As bolinhas guardadas
## com dot() saem por cima, também em lote.
##   var t := PedroDraw.Tris.new()
##   t.poly(pontos, cor); t.polyline(pontos, cor, largura); t.flush(ci)
class Tris:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var _dots: Array = []

	func dot(center: Vector2, radius: float, col: Color) -> void:
		_dots.append([center, radius, col])

	func poly(points: PackedVector2Array, col: Color) -> void:
		var tri := Geometry2D.triangulate_polygon(points)
		if tri.is_empty():
			return
		var base := pts.size()
		pts.append_array(points)
		for i in points.size():
			cols.append(col)
		for t in tri:
			idx.append(base + t)

	## Polígono com uma cor por vértice (degradê).
	func poly_colors(points: PackedVector2Array, colors: PackedColorArray) -> void:
		var tri := Geometry2D.triangulate_polygon(points)
		if tri.is_empty():
			return
		var base := pts.size()
		pts.append_array(points)
		cols.append_array(colors)
		for t in tri:
			idx.append(base + t)

	func line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
		var d := b - a
		if d.length_squared() < 0.0001:
			return
		var n := d.normalized().orthogonal() * (maxf(width, 1.0) * 0.5)
		var base := pts.size()
		pts.append_array([a + n, b + n, b - n, a - n])
		cols.append_array([col, col, col, col])
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	## Linha grossa por vários pontos, como uma faixa contínua: cada ponto
	## divide os vértices com o vizinho (junta em "esquadro", sem sobrepor —
	## importante nas linhas transparentes).
	func polyline(points: PackedVector2Array, col: Color, width: float) -> void:
		var n := points.size()
		if n < 2:
			return
		var hw := maxf(width, 1.0) * 0.5
		var base := pts.size()
		for i in n:
			var d_in := (points[i] - points[i - 1]).normalized() if i > 0 else Vector2.ZERO
			var d_out := (points[i + 1] - points[i]).normalized() if i < n - 1 else Vector2.ZERO
			var d := (d_in + d_out).normalized()
			if d == Vector2.ZERO:
				d = d_in if d_in != Vector2.ZERO else d_out
			var nrm := d.orthogonal()
			var k := 1.0
			if d_in != Vector2.ZERO and d_out != Vector2.ZERO:
				k = clampf(1.0 / maxf(nrm.dot(d_in.orthogonal()), 0.3), 1.0, 3.0)   # junta em esquadro
			pts.append(points[i] + nrm * hw * k)
			pts.append(points[i] - nrm * hw * k)
			cols.append(col)
			cols.append(col)
		for i in n - 1:
			var a := base + i * 2
			idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])

	## Arco (pedaço de círculo) como linha grossa.
	func arc(center: Vector2, radius: float, from: float, to: float, segments: int, col: Color, width: float) -> void:
		var p := PackedVector2Array()
		for i in segments + 1:
			p.append(center + Vector2.from_angle(lerpf(from, to, float(i) / segments)) * radius)
		polyline(p, col, width)

	func is_empty() -> bool:
		return idx.is_empty() and _dots.is_empty()

	func flush(ci: CanvasItem) -> void:
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
		for d in _dots:
			PedroDraw.dot(ci, d[0], d[1], d[2])
		pts = PackedVector2Array()
		cols = PackedColorArray()
		idx = PackedInt32Array()
		_dots.clear()
