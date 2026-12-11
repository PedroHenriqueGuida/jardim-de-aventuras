extends SceneTree
## Desenha o logo do Jardim de Aventuras (joaninha num jardim redondo) e salva:
##   splash/logo_carregando.png  (tela de abertura do navegador / app)
##   icone/jardim_192.png, jardim_512.png  (ícone)
##   icone/jardim_frente_432.png, jardim_fundo_432.png  (ícone adaptável do Android)
## Uso: xvfb-run -a godot --rendering-driver opengl3 --path . -s tools/gerar_logo.gd

func _initialize() -> void:
	_run.call_deferred()


func _badge(ci: CanvasItem, sz: float, with_bug := true, with_bg := true) -> void:
	var c := Vector2(sz, sz) / 2.0
	var r := sz * 0.47
	if with_bg:
		# céu em cima, grama embaixo, dentro de um círculo
		var sky := PackedVector2Array()
		var grass := PackedVector2Array()
		for i in 65:
			var a := PI + PI * i / 64.0
			sky.append(c + Vector2(cos(a), sin(a)) * r)
		ci.draw_colored_polygon(sky, Color(0.45, 0.74, 0.95))
		ci.draw_rect(Rect2(c.x - r, c.y - 1, 2 * r, r * 0.12 + 1), Color(0.45, 0.74, 0.95))
		for i in 65:
			var a := PI * i / 64.0
			grass.append(c + Vector2(cos(a), sin(a)) * r)
		grass.append(c + Vector2(-r, 0))
		ci.draw_colored_polygon(grass, Color(0.3, 0.6, 0.24))
		# morro e sol
		ci.draw_circle(c + Vector2(-r * 0.5, -r * 0.45), r * 0.15, Color(1.0, 0.9, 0.45))
		var hill := PackedVector2Array()
		for i in 33:
			var x := -r + 2.0 * r * i / 32.0
			var y := r * 0.12 - r * 0.12 * (0.5 + 0.5 * sin(x / r * 3.0 + 1.0))
			if x * x + y * y < r * r:
				hill.append(c + Vector2(x, y))
		hill.append(c + Vector2(r * 0.99, r * 0.2))
		hill.append(c + Vector2(-r * 0.99, r * 0.2))
		ci.draw_colored_polygon(hill, Color(0.4, 0.68, 0.32))
		# folhinhas de grama
		for i in 14:
			var x := -r * 0.8 + r * 1.6 * i / 13.0
			var base := c + Vector2(x, r * 0.62 + absf(x) * 0.12)
			for b in [-1, 0, 1]:
				var tip: Vector2 = base + Vector2(b * r * 0.05, -r * (0.14 + 0.04 * ((i + b) % 3)))
				ci.draw_colored_polygon(PackedVector2Array([base - Vector2(r * 0.02, 0), tip, base + Vector2(r * 0.02, 0)]),
					Color(0.18, 0.44, 0.14))
		ci.draw_arc(c, r, 0, TAU, 96, Color(1.0, 0.85, 0.3), sz * 0.03, true)
	if with_bug:
		# joaninha grande no meio, um pouco inclinada, voando
		InsectArt._draw_top(ci, "joaninha", c + Vector2(0, sz * 0.02), Vector2(0.35, -1).normalized(), 0.05,
			sz / 68.0, 1.0, Color(0, 0, 0, 0), 1.0)


func _save(out_sz: int, path: String, with_bug: bool, with_bg: bool, bg_fill := Color(0, 0, 0, 0)) -> void:
	var sz := out_sz * 3   # desenha 3x maior e reduz: bordas lisas sem MSAA
	var vp := SubViewport.new()
	vp.size = Vector2i(sz, sz)
	vp.transparent_bg = bg_fill.a == 0.0
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var p := Node2D.new()
	p.draw.connect(func():
		if bg_fill.a > 0.0:
			p.draw_rect(Rect2(0, 0, sz, sz), bg_fill)
		_badge(p, float(sz), with_bug, with_bg))
	vp.add_child(p)
	root.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.resize(out_sz, out_sz, Image.INTERPOLATE_LANCZOS)
	img.save_png(ProjectSettings.globalize_path(path))
	vp.queue_free()


func _run() -> void:
	await _save(320, "res://splash/logo_carregando.png", true, true)
	await _save(192, "res://icone/jardim_192.png", true, true)
	await _save(512, "res://icone/jardim_512.png", true, true)
	# Android adaptável: frente (só a joaninha, pequena: o sistema corta as bordas) e fundo verde
	await _save(432, "res://icone/jardim_frente_432.png", true, false)
	await _save(432, "res://icone/jardim_fundo_432.png", false, false, Color(0.3, 0.6, 0.24))
	print("logo: ok")
	quit()
