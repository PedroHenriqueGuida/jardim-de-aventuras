class_name GardenScene
extends Control
## Fundo das telas de entrada (menu e escolha do inseto): um jardim de dia.
## O desenho é feito UMA vez, fora do jogo (tools/gerar_imagens.gd), e salvo em
## res://gerado/jardim_titulo.png. No jogo é só uma imagem esticada para cobrir
## a tela + alguns insetos voando (cada um é um recorte das folhas prontas).

const W := 1600
const H := 900
const PATH := "res://gerado/jardim_titulo.png"

static var _tex: Texture2D
static var _tried := false
static var _keep: Array = []

## Insetos que passeiam pelo menu: id, centro (fração da tela), raio, velocidade, fase.
const FLYERS := [
	["abelha", Vector2(0.22, 0.42), Vector2(0.13, 0.09), 0.55, 0.0],
	["libelula", Vector2(0.78, 0.36), Vector2(0.16, 0.08), 0.38, 2.0],
	["vagalume", Vector2(0.62, 0.6), Vector2(0.10, 0.06), 0.7, 4.0],
	["joaninha", Vector2(0.35, 0.66), Vector2(0.12, 0.05), 0.45, 1.0],
]

var animate := true   ## false: só o fundo parado (tela de escolha do inseto)
var _t := 0.0


static func texture() -> Texture2D:
	if not _tried:
		_tried = true
		_tex = load(PATH) if ResourceLoader.exists(PATH) else null
	return _tex


## Desenha a imagem cobrindo `sz` (corta as sobras, sem deformar).
static func draw_cover(ci: CanvasItem, sz: Vector2) -> void:
	var tex := texture()
	if tex == null:
		ci.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.45, 0.72, 0.9))
		ci.draw_rect(Rect2(0, sz.y * 0.62, sz.x, sz.y * 0.38), Color(0.3, 0.6, 0.25))
		return
	var ts := tex.get_size()
	var k := maxf(sz.x / ts.x, sz.y / ts.y)
	var src_sz := sz / k
	var src := Rect2((ts - src_sz) * Vector2(0.5, 1.0), src_sz)   # corta em cima, nunca a grama
	ci.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, sz), src)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if animate:
		queue_redraw()


func _draw() -> void:
	draw_cover(self, size)
	if not animate:
		return
	var k := clampf(size.y / 720.0, 0.5, 1.6)
	for f in FLYERS:
		var c: Vector2 = f[1]
		var r: Vector2 = f[2]
		var sp: float = f[3]
		var a: float = _t * sp + float(f[4])
		# um "8" deitado, devagar, com um sobe-e-desce
		var p := Vector2(sin(a) * r.x, sin(a * 2.0) * r.y + sin(a * 5.3) * 0.008)
		var v := Vector2(cos(a) * r.x, 2.0 * cos(a * 2.0) * r.y)
		InsectArt.draw(self, f[0], (c + p) * size, v.normalized(), _t + float(f[4]), 1.7 * k)


# ---------------------------------------------------------------- desenho (só offline)

static func _paint(ci: CanvasItem) -> void:
	var sz := Vector2(W, H)
	# céu: degradê de cima (azul) para o horizonte (claro, quase amarelo)
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(W, 0), Vector2(W, H * 0.62), Vector2(0, H * 0.62)]),
		PackedColorArray([Color(0.33, 0.62, 0.92), Color(0.38, 0.66, 0.93), Color(0.86, 0.93, 0.9), Color(0.84, 0.93, 0.92)]))
	# sol com brilho
	var sun := Vector2(W * 0.84, H * 0.17)
	for i in 6:
		ci.draw_circle(sun, 150.0 - i * 18.0, Color(1.0, 0.95, 0.65, 0.07 + i * 0.02))
	ci.draw_circle(sun, 52.0, Color(1.0, 0.92, 0.5))
	# nuvens fofas
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for cl in [Vector2(0.12, 0.14), Vector2(0.42, 0.09), Vector2(0.62, 0.24), Vector2(0.28, 0.3)]:
		var cc: Vector2 = cl * sz
		var s := rng.randf_range(0.8, 1.2)
		for b in [[-60, 8, 34], [-25, -10, 46], [20, -4, 40], [58, 10, 30], [0, 14, 36]]:
			ci.draw_circle(cc + Vector2(b[0], b[1]) * s, b[2] * s, Color(1, 1, 1, 0.9))
	# morros: dois planos
	_hills(ci, H * 0.56, 70.0, 0.004, 1.3, Color(0.55, 0.75, 0.55))
	_hills(ci, H * 0.63, 55.0, 0.006, 4.1, Color(0.42, 0.68, 0.38))
	# gramado
	ci.draw_polygon(PackedVector2Array([Vector2(0, H * 0.66), Vector2(W, H * 0.66), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([Color(0.4, 0.66, 0.3), Color(0.4, 0.66, 0.3), Color(0.22, 0.48, 0.18), Color(0.22, 0.48, 0.18)]))
	# tufos de grama em fileiras (atrás menores, na frente maiores)
	var tris := PedroDraw.Tris.new()
	var gcols := [Color(0.18, 0.42, 0.14), Color(0.3, 0.58, 0.22), Color(0.24, 0.5, 0.17)]
	for row in 5:
		var y := H * (0.68 + row * 0.075)
		var hgt := 16.0 + row * 12.0
		var n := 90 - row * 10
		for i in n:
			var x := (i + rng.randf()) * W / n
			for b in 3:
				var lean := (b - 1) * 0.35 + rng.randf_range(-0.15, 0.15)
				var h := hgt * rng.randf_range(0.7, 1.2)
				var root := Vector2(x + (b - 1) * 4.0, y + rng.randf_range(-4, 4))
				var tip := root + Vector2(sin(lean) * h, -cos(lean) * h)
				tris.poly(PackedVector2Array([root - Vector2(2.5 + row * 0.5, 0), tip, root + Vector2(2.5 + row * 0.5, 0)]), gcols[(b + i) % 3])
	tris.flush(ci)
	# flores com caule
	var fl := _keep   # guardadas: se a imagem some antes de pintar, sai um quadrado branco
	fl.clear()
	for i in 4:
		var p := "res://gerado/flor_%d.png" % i
		var abs := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs):
			fl.append(ImageTexture.create_from_image(Image.load_from_file(abs)))
	for i in 26:
		var row := rng.randi_range(0, 3)
		var x := rng.randf() * W
		var y := H * (0.72 + row * 0.07)
		var s := 0.5 + row * 0.17
		var stem := 20.0 + row * 14.0
		ci.draw_line(Vector2(x, y), Vector2(x, y - stem), Color(0.2, 0.45, 0.15), 3.0 + row)
		if fl.size() > 0:
			var tex: Texture2D = fl[i % fl.size()]
			var ts := tex.get_size() * s * 0.75   # as flores prontas ficaram maiores (96 px)
			ci.draw_texture_rect(tex, Rect2(Vector2(x, y - stem) - ts / 2.0, ts), false)
		else:
			ci.draw_circle(Vector2(x, y - stem), 10.0 + row * 3.0, Color(1, 0.8, 0.3))


static func _hills(ci: CanvasItem, base: float, amp: float, freq: float, ph: float, col: Color) -> void:
	var pts := PackedVector2Array([Vector2(0, H)])
	for i in 65:
		var x := W * i / 64.0
		pts.append(Vector2(x, base - amp * (0.5 + 0.5 * sin(x * freq + ph)) - amp * 0.3 * sin(x * freq * 2.7 + ph * 2.0)))
	pts.append(Vector2(W, H))
	ci.draw_colored_polygon(pts, col)


## Para tools/gerar_imagens.gd.
static func export(parent: Node, dir: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(func(): _paint(painter))
	vp.add_child(painter)
	parent.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(dir + "jardim_titulo.png")
	vp.queue_free()
