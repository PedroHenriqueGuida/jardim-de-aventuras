class_name EnemySprites
extends Node
## Imagens prontas dos alienígenas, geradas pelo próprio código.
##
## Regra: NENHUM inimigo é desenhado ao vivo durante o jogo. Ao começar a
## Missão, cada tipo é desenhado uma vez em vários quadros de animação, numa
## tela escondida (SubViewport), e vira uma folha de imagens. Durante o jogo
## cada inimigo custa um draw_texture_rect_region (girado quando precisa).
##
## - Olhos que seguem a nave (olhudo, Olho Supremo, vermes): a folha tem 8
##   linhas, uma para cada direção do olhar; o jogo escolhe a mais perto da nave.
## - Corpo em gomos (vermes): a cabeça é a folha acima e cada gomo é uma
##   imagem pronta de bolinha, repetida no caminho por onde a cabeça passou.
## Sem placa de vídeo (testes headless) não há como gerar: aí o desenho antigo
## (_draw_enemy_shape) é usado.

const FRAMES := 12
## Quem precisa de mais quadros (bate asa muito rápido): o dobro, no mesmo tempo.
## Mosquitos e vespas também: com 12 quadros a asa parecia bater devagar.
const FRAMES_OF := {"sapo_guloso": 24, "mosquito": 24, "olhudo": 24, "mariposa": 24, "vespinha": 24, "vespa_rainha": 24, "formiga_alada": 24, "caramujo": 8, "lesminha": 8}


## Quadros de um tipo (as vistas "_costas"/"_frente" seguem o bicho).
static func frames_of(type: String) -> int:
	var base := type.trim_suffix("_costas").trim_suffix("_frente")
	return int(FRAMES_OF.get(type, FRAMES_OF.get(base, GardenBugs3.FRAMES_OF.get(base, GardenBugs4.FRAMES_OF.get(base, FRAMES)))))
## Chefões são desenhados a 80% e esticados na tela: gastam ~36% menos memória
## de vídeo e na tela do celular a diferença quase não aparece.
const BOSS_RES := 0.8
## Largura máxima de uma folha: imagem mais larga que isto vira um quadrado
## preto em muitos celulares (limite da placa de vídeo). Quando não cabe, os
## quadros quebram em mais linhas.
const MAX_SHEET_W := 4096


static func sheet_cols(cell: int, frames: int) -> int:
	return clampi(MAX_SHEET_W / cell, 1, frames)
const DIR_FRAMES := 8        ## tipos com 8 direções de olhar usam menos quadros
const DIRS := 8
const PERIOD := TAU / 4.0     ## a maioria das animações usa sin(tempo * 4)
## Tipos que giram a imagem inteira: "spin" (e.spin) ou "dir" (para onde anda).
const ROTATE := {
	"cristal": "spin", "lasca": "spin", "imperador": "spin", "espinho": "spin",
	"bala": "spin", "pirulito": "spin", "donut": "spin",
	"mastigador": "side", "larva": "dir", "gosma": "side",
	# Jardim: bichos de perfil, espelhados para o lado em que andam / do jogador
	"olhudo": "side_ship", "rainha": "side_ship", "verme": "dir", "verme_colossal": "dir",
	"lagarta": "side", "lesminha": "side", "minhoca": "side", "minhoca_terra": "side", "lagarta_gigante": "dir",
	"mosquito": "side_ship", "caramujo": "side", "sapo": "side", "sapo_guloso": "face_r",
	"centopeia": "side", "passarinho": "side", "gaviao": "side", "tatuzinho": "side", "tatuzinho_bola": "spin",
	"grilo": "side", "morcego": "face_r",
	"mede_palmo": "side", "lesmao": "face_r",
	"rola_mel": "side", "vespinha": "side", "vespa_rainha": "face_r",
	"formiga_soldado": "side", "besouro_rino": "face_r", "larvinha": "side", "morceguinho": "side",
}
## Tipos cujo olhar acompanha a nave (folha com 8 direções).
const LOOKS := ["olho", "verme", "verme_colossal"]
## Tipos com corpo em gomos (e.trail).
const SEGMENTS := ["verme", "verme_colossal", "lagarta_gigante"]

var _tex := {}       ## chave -> {"tex", "cell", "frames", "dirs"}
var _seg := {}       ## chave -> {"tex", "size"} (gomo)
var _pending := {}   ## chaves sendo geradas
var enabled := true
## Volume "3D" nos inimigos (cópias escuras atrás + giro leve). Quantas cópias.
const STACK := 12
var stack_3d := true


func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless"


static func key_of(type: String, r: float) -> String:
	return "%s@%d" % [type, roundi(r)]


func has(type: String, r: float) -> bool:
	return _tex.has(key_of(type, r))


## Desenha o inimigo a partir da imagem pronta. Devolve false se ainda não há
## (e pede para gerar: no próximo instante já existe).
func draw(ci: CanvasItem, mission, e: Dictionary, c: Vector2, ship: Vector2, modulate := Color.WHITE, volume := true) -> bool:
	if not enabled:
		return false
	var r0: float = e.get("r0", e.r)   # bicho de chão: a imagem é do tamanho base; e.r muda com a perspectiva
	var tp: String = e.get("view", e.type)   # Jardim: "rainha_costas", "olhudo_frente"... (indo para longe / vindo)
	var k := key_of(tp, r0)
	var s: Dictionary = _tex.get(k, {})
	if s.is_empty():
		request(mission, tp, e.boss, r0)
		return false
	var persp: float = e.r / r0 * float(e.get("zs", 1.0))   # chão (perspectiva) × profundidade (eixo Z)
	var rot := 0.0
	var mirror := false   ## modo "side": desenho de perfil virado para a esquerda
	match ROTATE.get(tp, GardenBugs3.ROTATE.get(tp, GardenBugs4.ROTATE.get(tp, "") if GardenBugs4.ROTATE.has(tp) else mission.sprite_hint(tp).get("rotate", "") if mission.has_method("sprite_hint") else "")):
		"spin":
			rot = e.spin
		"side":
			var vx: float = e.vel.x
			if absf(vx) > 3.0:
				e["face"] = -1.0 if vx < 0.0 else 1.0   # guarda: parado não fica trocando de lado
			mirror = float(e.get("face", 1.0)) < 0.0
		"side_ship":
			mirror = ship.x < c.x
		"face":   # o próprio bicho decide para que lado olha (e.face: 1 = direita); a folha olha para a esquerda
			mirror = float(e.get("face", 1.0)) > 0.0
		"face_r":   # igual, mas a folha olha para a direita
			mirror = float(e.get("face", 1.0)) < 0.0
		"dir":
			var v: Vector2 = e.vel
			if v.length() > 5.0:
				rot = v.angle()
			elif e.get("win") != null and is_instance_valid(e.win):
				rot = (e.win.get_global_rect().get_center() - e.pos).angle()
			else:
				rot = (ship - c).angle()
	# corpo em gomos: imagem de bolinha repetida pelo caminho
	if e.type in SEGMENTS:
		var g: Dictionary = _seg.get(k, {})
		var tr: Array = e.get("trail", [])
		if not g.is_empty() and not tr.is_empty():
			var off: Vector2 = c - e.pos
			var n := tr.size()
			for j in range(n - 1, -1, -1):
				var sr: float = e.r * (1.0 - float(j) / (n + 2) * 0.6)
				var dk := 1.0 - 0.03 * j
				ci.draw_texture_rect(g.tex, Rect2(tr[j] + off - Vector2(sr, sr), Vector2(sr, sr) * 2.0), false, Color(dk, dk, dk) * modulate)
	var frames: int = s.frames
	var cell: int = s.cell
	var res: float = s.get("res", 1.0)
	var i := posmod(int(mission.time * frames / PERIOD) + int(float(e.seed) * 7.0), frames)
	var row := 0
	if s.dirs > 1 and ship.distance_to(c) > 1.0:
		row = posmod(roundi(angle_difference(rot, (ship - c).angle()) / (TAU / s.dirs)), s.dirs)
	var cols: int = s.get("cols", frames)
	var rows: int = s.get("rows", 1)
	var src := Rect2((i % cols) * cell, (row * rows + i / cols) * cell, cell, cell)
	var dst := Rect2(-cell / 2.0, -cell / 2.0, cell, cell)
	if res != 1.0:
		persp /= res
	# resolução bem baixa (celular fraco): bichinho um pouco maior e com
	# contorno escuro, para não virar manchinha (chefão já é grande)
	var ow := 0.0
	if not e.boss and mission.world and mission.world.has_method("small_boost"):
		persp *= mission.world.small_boost()
		ow = mission.world.outline_px()
	if persp != 1.0:
		dst = Rect2(dst.position * persp, dst.size * persp)
	# "3D" de mentira (sprite stacking): cópias mais escuras atrás formam a
	# lateral, como se o alienígena fosse extrudado; ele gira um pouquinho em
	# volta de si (a largura encolhe) e a lateral aparece do lado para onde virou.
	var ph: float = mission.time * 0.9 + float(e.seed) * 5.0
	var yaw: float = sin(ph) * 1.0            # vira para os lados
	var pitch: float = sin(ph * 0.7 + 1.0) * 0.55   # e um pouco para cima/baixo
	var sx := cos(yaw)
	var sy := cos(pitch)
	var layers := 0
	var vol: bool = stack_3d and volume
	# espessura total ~ 45% do raio, espalhada pelas cópias
	var depth: float = clampf(e.r * 0.65, 7.0, 34.0)
	if vol:
		# uma cópia a cada ~2,5 px de espessura (degraus que não aparecem): bicho
		# pequeno usa 3-5 cópias, chefão até 12. Antes eram sempre 12 (cada cópia
		# é a imagem inteira desenhada de novo: pesava na placa de vídeo).
		layers = clampi(int(depth / 2.5), 3, STACK)
		if mission.world and mission.world.light_mode:
			layers = mini(layers, 2 if mission.world.eco else 4)
	var side := Vector2(-sin(yaw), 0.3 - sin(pitch) * 0.8) * (depth / maxf(1.0, layers))
	var profile: bool = ROTATE.get(tp, GardenBugs3.ROTATE.get(tp, GardenBugs4.ROTATE.get(tp, ""))) in ["side", "side_ship"] or tp != e.type
	if profile:
		# de perfil: sem girar nem encolher; só uma "espessura" fininha para trás e
		# para cima (o lado de lá do bicho), sem borrar o desenho
		sx = 1.0
		sy = 1.0
		layers = mini(layers, 4)
		side = Vector2(-0.1 if not mirror else 0.1, -0.22) * (depth / maxf(1.0, layers))
	if mirror:
		sx = -sx
	if ow > 0.0:   # contorno: a silhueta escura 4 vezes, um pouquinho deslocada
		var oc := Color(0.05, 0.03, 0.02, 0.85 * modulate.a)
		var osc := Vector2(sx, sy) if stack_3d else Vector2(-1.0 if mirror else 1.0, 1.0)
		for d in [Vector2(ow, ow), Vector2(-ow, ow), Vector2(ow, -ow), Vector2(-ow, -ow)]:
			ci.draw_set_transform(c + d, rot, osc)
			ci.draw_texture_rect_region(s.tex, dst, src, oc)
	for j in range(layers, 0, -1):
		var dk := 0.25 + 0.45 * (1.0 - float(j) / layers)   # o fundo mais escuro
		ci.draw_set_transform(c + side * j, rot, Vector2(sx, sy))
		ci.draw_texture_rect_region(s.tex, dst, src, Color(dk, dk, dk, modulate.a) * Color(modulate, 1.0))
	ci.draw_set_transform(c, rot, Vector2(sx, sy) if stack_3d else Vector2(-1.0 if mirror else 1.0, 1.0))   # a sombra gira junto
	ci.draw_texture_rect_region(s.tex, dst, src, modulate)
	ci.draw_set_transform(Vector2.ZERO)
	return true


## Gera as imagens dos tipos da missão. Chefão: só o desta fase (os outros, se
## aparecerem, são gerados na hora em que surgirem).
func bake_all(mission) -> void:
	if not enabled:
		return
	# só os bichos das ondas desta fase + o chefão (os outros, se aparecerem,
	# carregam na hora: com as imagens prontas do projeto é instantâneo)
	var jobs := needed(mission)
	var keep := {}
	for j in jobs:
		keep[key_of(j[0], j[2])] = true
	release_except(keep)
	for j in jobs:
		request(mission, j[0], j[1], j[2])
	bake_pickups(mission)


## Libera da memória de vídeo as folhas que não são desta fase (senão, jogando
## as fases seguidas, as imagens de todas iam se acumulando).
func release_except(keep: Dictionary) -> void:
	for k in _tex.keys():
		if keep.has(k) or _pending.has(k):
			continue
		var vp = _tex[k].get("vp")
		if vp != null and is_instance_valid(vp):
			vp.queue_free()
		_tex.erase(k)
		_seg.erase(k)


## Lista [tipo, chefão?, raio] das folhas que a fase usa.
func needed(mission) -> Array:
	var out: Array = []
	var used := {}
	for w in mission.cur.get("waves", []):
		for x in w:
			if x is String and mission.types.has(x):
				used[x] = true
	if used.is_empty():
		for t in mission.types:
			used[t] = true
	var b: String = str(mission.cur.get("boss", ""))
	for sp in GardenBugs.BOSS_SPAWNS.get(b, GardenBugs3.BOSS_SPAWNS.get(b, GardenBugs4.BOSS_SPAWNS.get(b, []))):   # filhotes que o chefão solta
		if mission.types.has(sp):
			used[sp] = true
	for t in used:
		var r := float(mission.types[t].r)
		out.append([t, false, r])
		for xv in GardenBugs.EXTRA_VIEWS.get(t, []):   # tatuzinho enrolado...
			out.append([xv, false, r])
		if t in mission.VIEW_TYPES or t in mission.GROUND:   # vistas de costas e de frente
			for v in ["_costas", "_frente"]:
				out.append([t + v, false, r])
	if mission.bosses.has(b):
		var br := float(mission.bosses[b].r)
		out.append([b, true, br])
		if b in mission.VIEW_TYPES:
			for v in ["_costas", "_frente"]:
				out.append([b + v, true, br])
	return out


# ================================================================ itens (doces, peças)
# Na fase bônus ficam 100+ itens na tela. Desenhar cada um com polígonos custava
# caro (no navegador do celular, principalmente). Agora cada tipo vira UMA
# imagem pronta e todos os itens daquele tipo saem num lote só (MultiMesh):
# uma chamada de desenho por tipo, sem triangular nada a cada quadro.

const PK_CELL := 34
const LOOT_CELL := 48   ## o chip tem um brilho grande em volta
const SWEET_COLORS := 5
var _pk := {}            ## chave -> Texture2D
var _pk_mm := {}         ## chave -> MultiMesh
var _pk_pending := false
var batch_pickups := true   ## false = desenha cada item do jeito antigo (comparação)


func bake_pickups(mission) -> void:
	if not enabled or _pk_pending:
		return
	var keys := []
	for i in SWEET_COLORS:
		if not _pk.has("doce%d" % i):
			keys.append(["doce%d" % i, null, float(i) / 10.0 + 0.001])
	for kind in mission.LOOT:   # tesouros da chuva do chefão
		if not _pk.has("loot:" + kind):
			keys.append(["loot:" + kind, "loot", kind])
	for k in mission.type_pack:
		if str(k).begins_with("@"):
			var kind := str(k).substr(1)
			for v in 2:   # 2 variações (o pacote escolhe pela semente: par/ímpar)
				var key := "%s:%d" % [kind, v]
				if not _pk.has(key):
					keys.append([key, mission.type_pack[k], v * 0.1 + 0.001])
	if keys.is_empty():
		return
	_pk_pending = true
	_bake_pickups.call_deferred(mission, keys)


func _bake_pickups(mission, keys: Array) -> void:
	PedroWorld.keep_awake(1.0)
	var vp := SubViewport.new()
	vp.size = Vector2i(LOOT_CELL * keys.size(), LOOT_CELL)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(func():
		for i in keys.size():
			var c := Vector2(LOOT_CELL * (i + 0.5), LOOT_CELL * 0.5)
			if keys[i][1] is String:
				mission.draw_loot_icon(painter, c, keys[i][2])
				continue
			var p := {"kind": "", "t": 0.0, "seed": keys[i][2], "pos": Vector2.ZERO, "value": 0}
			if keys[i][1] == null:
				mission._draw_sweet(painter, c, p)
			else:
				keys[i][1].draw_pickup(painter, c, p, mission))
	vp.add_child(painter)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	_pk_pending = false
	if img == null or img.is_empty():
		return
	for i in keys.size():
		var cell := LOOT_CELL if keys[i][1] is String else PK_CELL
		var o := (LOOT_CELL - cell) / 2
		_pk[keys[i][0]] = ImageTexture.create_from_image(img.get_region(Rect2i(LOOT_CELL * i + o, o, cell, cell)))


## Põe o item no lote do tipo dele. false = não tem imagem pronta (desenha do jeito antigo).
func pickup_batch(batch: Dictionary, p: Dictionary, c: Vector2, mission) -> bool:
	var key := ""
	var base := 0.0   # ângulo em que a imagem foi desenhada
	var seed: float = p.seed
	var cell := PK_CELL
	if mission.LOOT.has(p.kind):
		key = "loot:" + str(p.kind)
		if not _pk.has(key):
			return false
		var mo: Array = mission.loot_motion(p)
		_push(batch, key, c, mo[0], mo[1] * LOOT_CELL)
		return true
	if p.kind == "doce":
		var ci := int(seed * 10.0) % SWEET_COLORS
		key = "doce%d" % ci
		base = float(ci) / 10.0 + 0.001
	elif mission.type_pack.has("@" + str(p.kind)):
		var v := int(seed * 10.0) % 2
		key = "%s:%d" % [p.kind, v]
		base = v * 0.1 + 0.001
	else:
		return false
	if not _pk.has(key):
		return false
	_push(batch, key, c, p.t * 3.0 + seed - base, Vector2(cell, cell))   # o mesmo giro do desenho original
	return true


## Um item no lote: posição, giro e tamanho (em pixels) da imagem.
func _push(batch: Dictionary, key: String, c: Vector2, a: float, size: Vector2) -> void:
	if not batch.has(key):
		batch[key] = []   # Array (referência); vira PackedFloat32Array no flush
	var cs := cos(a)
	var sn := sin(a)
	(batch[key] as Array).append_array([cs * size.x, -sn * size.y, 0.0, c.x, sn * size.x, cs * size.y, 0.0, c.y, 1.0, 1.0, 1.0, 1.0])


func flush_pickups(ci: CanvasItem, batch: Dictionary) -> void:
	for key in batch:
		var buf := PackedFloat32Array(batch[key])
		var n := buf.size() / 12
		var mm: MultiMesh = _pk_mm.get(key)
		if mm == null:
			mm = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_2D
			mm.use_colors = true
			var q := QuadMesh.new()
			q.size = Vector2(1, -1)   # QuadMesh nasce de cabeça para baixo no 2D
			mm.mesh = q
			_pk_mm[key] = mm
		if mm.instance_count < n:
			var cap := maxi(n, 64)
			buf.resize(cap * 12)   # sobra zerada = escala 0 (invisível)
			mm.instance_count = cap
		elif buf.size() < mm.instance_count * 12:
			buf.resize(mm.instance_count * 12)
		mm.buffer = buf
		mm.visible_instance_count = n
		ci.draw_multimesh(mm, _pk[key])


## Imagens já prontas no projeto (geradas por tools/gerar_imagens.gd na hora
## de exportar): carregar um PNG é instantâneo; desenhar no celular, não.
const GEN_DIR := "res://gerado/"
static var _gen: Dictionary = {}
static var _gen_loaded := false


static func gen_meta() -> Dictionary:
	if not _gen_loaded:
		_gen_loaded = true
		if FileAccess.file_exists(GEN_DIR + "sprites.json"):
			var d = JSON.parse_string(FileAccess.get_file_as_string(GEN_DIR + "sprites.json"))
			if d is Dictionary:
				_gen = d
	return _gen


func request(mission, type: String, boss: bool, r: float) -> void:
	var k := key_of(type, r)
	if _tex.has(k) or _pending.has(k):
		return
	var m: Dictionary = gen_meta().get(k, {})
	if not m.is_empty():
		var tex = load(GEN_DIR + str(m.file))
		if tex is Texture2D:
			var cols: int = int(m.get("cols", m.frames))
			var rows: int = ceili(float(m.frames) / cols)
			_tex[k] = {"tex": tex, "cell": int(m.cell), "frames": int(m.frames), "dirs": int(m.dirs), "cols": cols, "rows": rows, "res": float(m.get("res", 1.0))}
			if int(m.get("seg", 0)) > 0:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = _seg_rect(int(m.cell), int(m.frames), cols, int(m.dirs), int(m.seg))
				_seg[k] = {"tex": at, "size": int(m.seg)}
			return
	_pending[k] = true
	_bake.call_deferred(mission, type, boss, r, k)


## Onde fica o gomo na folha: no fim da linha (folha antiga, de uma linha só)
## ou numa linha própria embaixo (folha quebrada em várias linhas).
static func _seg_rect(cell: int, frames: int, cols: int, dirs: int, seg: int) -> Rect2:
	if cols >= frames:
		return Rect2(cell * frames, 0, seg, seg)
	return Rect2(0, cell * dirs * ceili(float(frames) / cols), seg, seg)


## Monta a tela escondida que desenha a folha de quadros de um bicho.
## Devolve [vp, cell, frames, dirs, seg (0 = sem gomo)].
func _make_vp(mission, type: String, boss: bool, r: float) -> Array:
	var looks: bool = type in LOOKS or (mission.has_method("sprite_hint") and mission.sprite_hint(type).get("looks", false))
	var frames: int = DIR_FRAMES if looks else frames_of(type)
	var dirs := DIRS if looks else 1
	var res: float = BOSS_RES if boss else 1.0
	var cell := int(ceil((ceil(r * 4.2) + 8) * res))
	var seg := int(ceil((ceil(r * 2.0) + 4) * res))
	var lc := cell / res   # tamanho do quadro na escala do desenho
	var segs: bool = type in SEGMENTS
	var cols := sheet_cols(cell, frames)
	var rows := ceili(float(frames) / cols)
	var vp := SubViewport.new()
	if cols >= frames:
		vp.size = Vector2i(cell * frames + (seg if segs else 0), cell * dirs)
	else:
		vp.size = Vector2i(cell * cols, cell * dirs * rows + (seg if segs else 0))
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.scale = Vector2(res, res)   # desenha no tamanho normal; a folha sai menor
	painter.draw.connect(func():
		var saved_time: float = mission.time
		for row in dirs:
			var look := Vector2.from_angle(TAU * row / dirs) * 100.0
			for i in frames:
				mission.time = i * PERIOD / frames
				var e := {"type": type, "boss": boss, "r": r, "t": 1.0, "flash": 0.0, "seed": 0.0,
					"spin": 0.0, "vel": Vector2(100, 0), "trail": [], "win": null, "phase": 1,
					"hp": 1, "maxhp": 1, "pos": Vector2.ZERO, "goal": Vector2.ZERO}
				var c := Vector2(lc * (i % cols + 0.5), lc * (row * rows + i / cols + 0.5))
				mission._draw_enemy_shape(painter, e, c, c + look)
		mission.time = saved_time
		if segs:   # o gomo: bolinha com miolo mais claro (igual ao desenho antigo)
			var col: Color = mission._color_of(type)
			var sc := _seg_rect(cell, frames, cols, dirs, seg).get_center() / res
			painter.draw_circle(sc, r, col.darkened(0.1))
			painter.draw_circle(sc, r * 0.6, col.lightened(0.15)))
	vp.add_child(painter)
	add_child(vp)
	return [vp, cell, frames, dirs, seg if segs else 0, cols, res]


func _bake(mission, type: String, boss: bool, r: float, k: String) -> void:
	PedroWorld.keep_awake(1.0)   # precisa de quadros desenhados para a imagem sair
	var made := _make_vp(mission, type, boss, r)
	var vp: SubViewport = made[0]
	var cell: int = made[1]
	var frames: int = made[2]
	var dirs: int = made[3]
	var seg: int = made[4]
	var segs := seg > 0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	# SEM ler a imagem de volta (get_image trava o navegador e picota o som):
	# a tela escondida fica viva, desenhada uma vez só, e a própria textura
	# dela é usada para desenhar (fica tudo na placa de vídeo)
	_pending.erase(k)
	if not is_instance_valid(vp):
		return
	var vt := vp.get_texture()
	var cols: int = made[5]
	_tex[k] = {"tex": vt, "cell": cell, "frames": frames, "dirs": dirs, "vp": vp, "cols": cols, "rows": ceili(float(frames) / cols), "res": made[6]}
	if segs:
		var at := AtlasTexture.new()
		at.atlas = vt
		at.region = _seg_rect(cell, frames, cols, dirs, seg)
		_seg[k] = {"tex": at, "size": seg}


## Para tools/gerar_imagens.gd: desenha e SALVA a folha (PNG) de um bicho.
## Devolve os dados para o sprites.json.
func export_sheet(mission, type: String, boss: bool, r: float, dir: String) -> Dictionary:
	var made := _make_vp(mission, type, boss, r)
	var vp: SubViewport = made[0]
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty() or img.is_invisible():
		return {}
	var k := key_of(type, r)
	var file := "sprite_" + k.replace("@", "_") + ".png"
	img.save_png(dir + file)
	return {"file": file, "cell": made[1], "frames": made[2], "dirs": made[3], "seg": made[4], "cols": made[5], "res": made[6]}


func pending_count() -> int:
	return _pending.size() + (1 if _pk_pending else 0)


func count() -> int:
	return _tex.size()
