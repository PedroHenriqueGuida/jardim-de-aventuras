class_name GardenFX
extends RefCounted
## Partículas do Jardim (pétalas, pedacinhos de bicho, poeira, pólen, rastros).
##
## Quem simula é o próprio Godot (nada de GDScript por quadro):
## - GPUParticles2D (placa de vídeo) sempre que tem uma de verdade, também no
##   celular e no navegador (mesmo fraca, alivia o processador, que no
##   celular antigo é o mais fraco); a primeira vez de cada efeito (preparar
##   o desenho) acontece escondida na tela de carregar (World._fx_ready);
## - CPUParticles2D (processador, em C++) quando a placa é "de mentira"
##   (llvmpipe, SwiftShader...) ou se o jogador escolher.
## Cada efeito é configurado uma vez como GPUParticles2D; no modo processador
## ele é convertido com CPUParticles2D.convert_from_particles().
##
## Ajuste salvo em jardim/particulas: "auto", "gpu" ou "cpu".

const MODES := [["auto", "Automático"], ["gpu", "Placa de vídeo"], ["cpu", "Processador"]]
const SOFTWARE := ["llvmpipe", "swiftshader", "softpipe", "software", "basic render", "lavapipe"]

static var _tex := {}


static func setting() -> String:
	return str(PedroSettings.get_value("jardim", "particulas", "auto"))


static func set_setting(v: String) -> void:
	PedroSettings.set_value("jardim", "particulas", v)


## A placa de vídeo dá conta? (o que o Automático escolhe)
static func gpu_detected() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var n := (RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_vendor()).to_lower()
	if OS.has_feature("web"):   # no navegador o nome de verdade vem da página
		n += " " + str(JavaScriptBridge.eval("window.jardimGpu || ''", true)).to_lower()
	for bad in SOFTWARE:
		if n.contains(bad):
			return false
	return true


static func use_gpu(light_mode := false) -> bool:
	match setting():
		"gpu":
			return DisplayServer.get_name() != "headless"
		"cpu":
			return false
	return gpu_detected()


## Nome para o menu: "Automático (placa de vídeo)".
static func auto_label() -> String:
	return "Automático (%s)" % ("placa de vídeo" if gpu_detected() else "processador")


# ---------------------------------------------------------------- imagens prontas

## "dot": bolinha macia; "petal": losango de pétala; "shard": lasquinha.
static func tex(kind: String) -> Texture2D:
	if _tex.has(kind):
		return _tex[kind]
	var img: Image
	match kind:
		"petal":
			img = Image.create(16, 8, false, Image.FORMAT_RGBA8)
			for y in 8:
				for x in 16:
					var d := absf((x + 0.5 - 8.0) / 8.0) + absf((y + 0.5 - 4.0) / 4.0)
					img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 3.0, 0.0, 1.0)))
		"arrow":   # setinha (aponta para a direita): miolo claro com borda escura
			img = Image.create(48, 48, false, Image.FORMAT_RGBA8)
			var tri := PackedVector2Array([Vector2(44, 24), Vector2(10, 6), Vector2(18, 24), Vector2(10, 42)])
			var inner := PackedVector2Array([Vector2(38, 24), Vector2(15, 12), Vector2(21, 24), Vector2(15, 36)])
			for y in 48:
				for x in 48:
					var pt := Vector2(x + 0.5, y + 0.5)
					if Geometry2D.is_point_in_polygon(pt, inner):
						img.set_pixel(x, y, Color(1, 1, 1, 1))
					elif Geometry2D.is_point_in_polygon(pt, tri):
						img.set_pixel(x, y, Color(0.25, 0.15, 0.05, 1))
		"spinner":   # rodinha de "esperando": arco que vai sumindo (gira inteiro)
			var S := 64
			img = Image.create(S, S, false, Image.FORMAT_RGBA8)
			for y in S:
				for x in S:
					var v := Vector2(x + 0.5 - S / 2.0, y + 0.5 - S / 2.0)
					var d := v.length() / (S / 2.0)
					var ring := clampf(1.0 - absf(d - 0.78) / 0.14, 0.0, 1.0)
					var ang := fposmod(v.angle(), TAU) / TAU   # 0..1: a cauda vai apagando
					img.set_pixel(x, y, Color(1, 1, 1, clampf(ring * 1.6, 0.0, 1.0) * ang))
		"chinelo":   # chinelo de dedo visto de cima/de lado: sola azul, tira branca
			var W := 128
			var H := 64
			img = Image.create(W, H, false, Image.FORMAT_RGBA8)
			for y in H:
				for x in W:
					var u := (x + 0.5) / W * 2.0 - 1.0
					var v := (y + 0.5) / H * 2.0 - 1.0
					var wide := 0.62 + 0.25 * smoothstep(-0.2, 0.9, u)   # mais largo na frente (dedos)
					var d := Vector2(u, v / wide).length()
					if d < 1.0:
						var col := Color(0.2, 0.42, 0.85) if d < 0.86 else Color(0.12, 0.28, 0.6)
						col = col.lightened(0.15 * (1.0 - (v + 1.0) * 0.5))
						# tira em "V"
						if absf(v - (u - 0.35) * 1.1) < 0.12 and u > -0.3 and u < 0.45 or absf(v + (u - 0.35) * 1.1) < 0.12 and u > -0.3 and u < 0.45:
							col = Color(0.97, 0.97, 0.95)
						img.set_pixel(x, y, col)
		"peixe":   # peixe saltando (para a direita): corpo prateado-alaranjado, rabo, olho
			var W := 96
			var H := 48
			img = Image.create(W, H, false, Image.FORMAT_RGBA8)
			for y in H:
				for x in W:
					var u := (x + 0.5) / W * 2.0 - 1.0
					var v := (y + 0.5) / H * 2.0 - 1.0
					var body := Vector2((u - 0.1) / 0.75, v / 0.55).length() < 1.0
					var tail := u < -0.6 and absf(v) < (-0.6 - u) * 1.8 + 0.1
					if body or tail:
						var col := Color(0.95, 0.55, 0.2).lerp(Color(0.95, 0.92, 0.85), clampf(v * 0.8 + 0.4, 0.0, 1.0))
						if tail:
							col = Color(0.9, 0.45, 0.15)
						if Vector2(u - 0.55, v + 0.12).length() < 0.11:
							col = Color(0.05, 0.05, 0.08) if Vector2(u - 0.57, v + 0.12).length() < 0.07 else Color.WHITE
						img.set_pixel(x, y, col)
		"folha":   # folha seca de outono voando (laranja com nervura)
			var W := 64
			var H := 32
			img = Image.create(W, H, false, Image.FORMAT_RGBA8)
			for y in H:
				for x in W:
					var u := (x + 0.5) / W * 2.0 - 1.0
					var v := (y + 0.5) / H * 2.0 - 1.0
					var half := (1.0 - u * u) * 0.95
					if absf(v) < half:
						var col := Color(0.92, 0.5, 0.15).lerp(Color(0.85, 0.25, 0.1), clampf((u + 1.0) * 0.5, 0.0, 1.0) * 0.6)
						if absf(v) < 0.08 or absf(absf(v) - absf(u * 0.6 - 0.2) * 0.0 - 0.0) < 0.0:
							col = col.darkened(0.35)
						if absf(v) > half - 0.12:
							col = col.darkened(0.2)
						img.set_pixel(x, y, col)
		"moon_cloud":   # nuvem que passa na frente da lua (Noite no Jardim): bolotas macias
			var W := 192
			var H := 96
			img = Image.create(W, H, false, Image.FORMAT_RGBA8)
			var blobs := [[0.22, 0.62, 0.2], [0.4, 0.45, 0.27], [0.6, 0.42, 0.25], [0.78, 0.6, 0.2], [0.5, 0.68, 0.24], [0.32, 0.7, 0.2], [0.68, 0.72, 0.2]]
			for y in H:
				for x in W:
					var best := 0.0
					for b in blobs:
						var d := Vector2((x + 0.5) / W - b[0], ((y + 0.5) / H - b[1]) * 0.5).length() / float(b[2])
						best = maxf(best, clampf((1.0 - d) * 6.0, 0.0, 1.0))
					var shade := lerpf(1.0, 0.72, float(y) / H)   # mais clara em cima (a lua bate)
					img.set_pixel(x, y, Color(shade, shade, shade, best))
		"gelo":   # placa de gelo no chão (vista de cima, achatada depois): azul
			# claro transparente, borda branca de geada, rachaduras e brilhos
			var W := 128
			var H := 64
			img = Image.create(W, H, false, Image.FORMAT_RGBA8)
			for y in H:
				for x in W:
					var u := (x + 0.5) / W * 2.0 - 1.0
					var v := (y + 0.5) / H * 2.0 - 1.0
					var wob := 0.9 + 0.08 * sin(atan2(v, u) * 5.0) + 0.04 * sin(atan2(v, u) * 11.0)
					var d := Vector2(u, v).length() / wob
					if d < 1.0:
						var col := Color(0.72, 0.88, 1.0, 0.55).lerp(Color(0.95, 0.98, 1.0, 0.9), smoothstep(0.75, 1.0, d))
						col = col.lerp(Color(1, 1, 1, 0.85), clampf(1.0 - absf(v + 0.35 + u * 0.3) * 9.0, 0.0, 1.0) * 0.6 * (1.0 - d))   # reflexo
						for cr in [[0.1, 0.7], [-0.4, -1.3], [0.5, 2.2]]:   # rachaduras finas
							var ang: float = cr[1]
							var dist := absf((u - cr[0]) * sin(ang) - v * cos(ang))
							if dist < 0.025 and d < 0.85:
								col = col.lerp(Color(1, 1, 1, 0.95), 0.7)
						img.set_pixel(x, y, Color(col, col.a * clampf((1.0 - d) * 12.0, 0.0, 1.0)))
		"capsula", "capsula_aberta":   # cápsula alienígena (casca orgânica com
			# placas, luz verde nas frestas); aberta: rachada em pétalas, vazia
			var W := 64
			var H := 64 if kind == "capsula" else 48
			img = Image.create(W, H, false, Image.FORMAT_RGBA8)
			for y in H:
				for x in W:
					var u := (x + 0.5) / W * 2.0 - 1.0
					var v := (y + 0.5) / H * 2.0 - 1.0
					var col := Color(0, 0, 0, 0)
					if kind == "capsula":
						var d := Vector2(u / 0.62, v / 0.95).length()
						if d < 1.0:
							col = Color(0.42, 0.3, 0.38).lerp(Color(0.25, 0.16, 0.22), d)
							if absf(fmod(v * 3.0 + 10.0, 1.0) - 0.5) < 0.06 or absf(u) < 0.05:
								col = Color(0.55, 1.0, 0.4)   # frestas brilhando
							col = col.lightened(0.25 * clampf(1.0 - Vector2(u + 0.25, v + 0.4).length() * 2.0, 0.0, 1.0))
					else:
						var d2 := Vector2(u / 0.9, (v - 0.35) / 0.65).length()
						if d2 < 1.0 and v > -0.2 + 0.35 * absf(sin(u * 6.0)):   # casca rachada em pontas
							col = Color(0.4, 0.28, 0.36).lerp(Color(0.2, 0.12, 0.18), d2)
							if d2 < 0.55 and v > 0.2:
								col = Color(0.3, 0.6, 0.25)   # gosma verde lá dentro
					img.set_pixel(x, y, col)
		"flare_disc", "flare_ring", "flare_hex", "rays":   # brilho do sol (flare de lente)
			var S := 128 if kind == "rays" else 64
			img = Image.create(S, S, false, Image.FORMAT_RGBA8)
			for y in S:
				for x in S:
					var v := Vector2(x + 0.5, y + 0.5) - Vector2(S, S) / 2.0
					var d := v.length() / (S * 0.5)
					var al := 0.0
					match kind:
						"flare_disc":   # disco macio, um pouco mais forte na borda
							al = clampf((1.0 - d) * 3.0, 0.0, 1.0) * (0.55 + 0.45 * smoothstep(0.5, 0.9, d))
						"flare_ring":   # anel fino e macio
							al = clampf(1.0 - absf(d - 0.82) / 0.1, 0.0, 1.0)
						"flare_hex":    # hexágono macio (o diafragma da câmera)
							var ang := fposmod(atan2(v.y, v.x), TAU / 6.0) - TAU / 12.0
							var hd := d * cos(ang) / cos(TAU / 12.0)
							al = clampf((0.92 - hd) * 8.0, 0.0, 1.0) * 0.8
						"rays":         # raios finos saindo do meio, sumindo para fora
							var ang2 := atan2(v.y, v.x)
							var st := pow(absf(sin(ang2 * 9.0)) * 0.6 + absf(sin(ang2 * 5.0 + 1.3)) * 0.4, 6.0)
							al = st * clampf(1.0 - d, 0.0, 1.0) * clampf(d * 4.0, 0.0, 1.0)
					img.set_pixel(x, y, Color(1, 1, 1, al))
		"streak":   # risco de gota de chuva (fino e comprido, some nas pontas)
			img = Image.create(4, 32, false, Image.FORMAT_RGBA8)
			for y in 32:
				for x in 4:
					var ay := sin((y + 0.5) / 32.0 * PI)
					var ax := 1.0 - absf((x + 0.5 - 2.0) / 2.0)
					img.set_pixel(x, y, Color(1, 1, 1, clampf(ay * ax * 1.3, 0.0, 1.0)))
		"shard":
			img = Image.create(10, 10, false, Image.FORMAT_RGBA8)
			for y in 10:
				for x in 10:
					var inside := x + 0.5 <= 10.0 - (y + 0.5) * 0.6 and x + 0.5 >= (y + 0.5) * 0.4
					img.set_pixel(x, y, Color(1, 1, 1, 1.0 if inside else 0.0))
		_:
			img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
			for y in 16:
				for x in 16:
					var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(8, 8)) / 8.0
					img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	_tex[kind] = ImageTexture.create_from_image(img)
	return _tex[kind]


static func _fade_ramp(end_alpha := 0.0) -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, end_alpha))
	g.add_point(0.7, Color(1, 1, 1, 0.9))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## Monta o efeito como GPUParticles2D e, se for o caso, converte para CPU.
## cfg: amount, lifetime, one_shot, explosiveness, texture, dir (Vector2),
## spread, vel (Vector2 min/max), gravity (Vector2), spin (Vector2 min/max, graus/s),
## scale (Vector2 min/max), damping, box (Vector2 meia-largura) ou sphere (raio),
## preprocess, local_coords.
static func make(cfg: Dictionary, gpu: bool) -> Node2D:
	var m := ParticleProcessMaterial.new()
	m.particle_flag_disable_z = true
	var dir: Vector2 = cfg.get("dir", Vector2.UP)
	m.direction = Vector3(dir.x, dir.y, 0)
	m.spread = float(cfg.get("spread", 45.0))
	var vel: Vector2 = cfg.get("vel", Vector2(40, 80))
	m.initial_velocity_min = vel.x
	m.initial_velocity_max = vel.y
	var g: Vector2 = cfg.get("gravity", Vector2.ZERO)
	m.gravity = Vector3(g.x, g.y, 0)
	var spin: Vector2 = cfg.get("spin", Vector2.ZERO)
	m.angular_velocity_min = spin.x
	m.angular_velocity_max = spin.y
	m.angle_min = 0.0
	m.angle_max = 360.0 if spin != Vector2.ZERO else 0.0
	var sc: Vector2 = cfg.get("scale", Vector2(0.5, 1.0))
	m.scale_min = sc.x
	m.scale_max = sc.y
	var damp := float(cfg.get("damping", 0.0))
	m.damping_min = damp
	m.damping_max = damp
	m.color_ramp = _fade_ramp()
	if cfg.has("box"):
		var b: Vector2 = cfg.box
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(b.x, b.y, 1)
	elif cfg.has("sphere"):
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = float(cfg.sphere)
	var p := GPUParticles2D.new()
	p.process_material = m
	p.amount = int(cfg.get("amount", 8))
	p.lifetime = float(cfg.get("lifetime", 1.0))
	p.one_shot = bool(cfg.get("one_shot", true))
	p.explosiveness = float(cfg.get("explosiveness", 1.0 if p.one_shot else 0.0))
	p.randomness = 0.3
	p.preprocess = float(cfg.get("preprocess", 0.0))
	p.local_coords = bool(cfg.get("local_coords", false))
	p.texture = cfg.get("texture", tex("dot"))
	p.visibility_rect = Rect2(-4000, -4000, 8000, 8000)
	p.emitting = not p.one_shot
	if gpu:
		return p
	var c := CPUParticles2D.new()
	c.convert_from_particles(p)
	c.texture = p.texture
	c.emitting = not c.one_shot
	p.free()
	return c


## Dispara de novo um efeito de disparo único em `pos`, na cor `col`
## (e na direção `dir`, se vier).
static func fire(p: Node2D, pos: Vector2, col: Color, dir := Vector2.ZERO) -> void:
	p.position = pos
	p.modulate = col
	if dir != Vector2.ZERO:
		var d := dir.normalized()
		if p is GPUParticles2D:
			(p.process_material as ParticleProcessMaterial).direction = Vector3(d.x, d.y, 0)
		elif p is CPUParticles2D:
			p.direction = d
	p.restart()


## Vários emissores iguais, usados em rodízio (o mais antigo é reaproveitado).
class Pool:
	var items: Array = []
	var _next := 0

	func _init(parent: Node, cfg: Dictionary, n: int, gpu: bool) -> void:
		for i in n:
			var p := GardenFX.make(cfg, gpu)
			if p is GPUParticles2D:   # cada um com o seu material (direção própria)
				p.process_material = p.process_material.duplicate()
			parent.add_child(p)
			items.append(p)

	func fire(pos: Vector2, col: Color, dir := Vector2.ZERO) -> void:
		if items.is_empty():
			return
		var p: Node2D = items[_next]
		_next = (_next + 1) % items.size()
		if is_instance_valid(p):
			GardenFX.fire(p, pos, col, dir)

	func free_all() -> void:
		for p in items:
			if is_instance_valid(p):
				p.queue_free()
		items.clear()
