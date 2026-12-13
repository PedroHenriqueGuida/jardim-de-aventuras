class_name PedroWallpaper
extends Control
## Papel de parede do desktop (fica embaixo de tudo).
##   {"tipo": "tema"}                          gradiente das cores do tema (o padrão)
##   {"tipo": "animado", "valor": "pantano"}   um cenário em parallax da Missão
##   {"tipo": "imagem", "valor": "/Imagens/x.png"}   imagem do PedroFS, cobrindo a tela
## Guardado em PedroSettings ui/papel. Imagem que sumiu → volta para o tema.

const ANIMATED := [["pantano", "Jardim"], ["nebulosa", "Nebulosa"], ["frota", "Frota"], ["abismo", "Abismo"], ["cristal", "Cristal"]]
const IMAGE_EXTS := ["png", "jpg", "jpeg", "webp"]

var spec := {"tipo": "tema"}
var texture: Texture2D
var anim: MissionParallax


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anim = MissionParallax.new()
	anim.name = "Animado"
	anim.is_wallpaper = true
	anim.set_anchors_preset(Control.PRESET_FULL_RECT)
	anim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(anim)


func set_world(w) -> void:
	anim.world = w


## Aplica um papel de parede. Devolve false se não deu (imagem inválida).
func apply(p_spec: Dictionary) -> bool:
	var tipo: String = p_spec.get("tipo", "tema")
	texture = null
	anim.forced = -1
	anim.alpha = 0.0   # troca na hora (sem esperar o fade do anterior)
	anim.level = -1
	anim.visible = false
	match tipo:
		"animado":
			var i := MissionParallax.THEMES.find(p_spec.get("valor", ""))
			if i < 0:
				return apply({"tipo": "tema"})
			anim.forced = i
		"imagem":
			var img := load_image(p_spec.get("valor", ""))
			if img == null:
				spec = {"tipo": "tema"}
				queue_redraw()
				return false
			texture = ImageTexture.create_from_image(img)
		_:
			tipo = "tema"
	spec = p_spec.duplicate()
	spec.tipo = tipo
	queue_redraw()
	return true


static func load_image(path: String) -> Image:
	if path == "" or not PedroFS.exists(path) or not path.get_extension().to_lower() in IMAGE_EXTS:
		return null
	var img := Image.load_from_file(PedroFS.real(path))
	if img == null or img.is_empty():
		return null
	# telas grandes não precisam de mais que isto (economiza memória no celular)
	var k := minf(1.0, 2048.0 / maxf(img.get_width(), img.get_height()))
	if k < 1.0:
		img.resize(int(img.get_width() * k), int(img.get_height() * k), Image.INTERPOLATE_BILINEAR)
	return img


## Nome curto para mostrar ("Cores do tema", "Pântano", "praia.png").
static func label_of(s: Dictionary) -> String:
	match s.get("tipo", "tema"):
		"animado":
			for a in ANIMATED:
				if a[0] == s.get("valor", ""):
					return a[1] + " (animado)"
		"imagem":
			return str(s.get("valor", "")).get_file()
	return "Cores do tema"


func _draw() -> void:
	if texture == null:
		return
	# "cobrir": preenche a tela toda mantendo a proporção (corta as sobras)
	var ts := texture.get_size()
	var k := maxf(size.x / ts.x, size.y / ts.y)
	var ds := ts * k
	draw_texture_rect(texture, Rect2((size - ds) / 2.0, ds), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.12))   # ajuda a ler os nomes dos ícones
