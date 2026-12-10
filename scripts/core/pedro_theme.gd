class_name PedroTheme
extends RefCounted
## Temas de cores do PedroOS. Desktop, janelas e ícones leem as cores daqui.

const THEMES := {
	"Noite": {
		"bg_top": Color(0.08, 0.12, 0.25), "bg_bottom": Color(0.28, 0.1, 0.36),
		"mark": Color(1, 1, 1, 0.12), "icon_text": Color.WHITE,
		"title_on": Color(0.25, 0.45, 0.85), "title_off": Color(0.3, 0.32, 0.38),
		"title_text": Color.WHITE, "body": Color(0.16, 0.17, 0.2),
	},
	"Aurora": {
		"bg_top": Color(0.02, 0.18, 0.2), "bg_bottom": Color(0.05, 0.35, 0.25),
		"mark": Color(0.7, 1, 0.9, 0.14), "icon_text": Color(0.9, 1, 0.95),
		"title_on": Color(0.1, 0.6, 0.5), "title_off": Color(0.2, 0.3, 0.3),
		"title_text": Color.WHITE, "body": Color(0.1, 0.16, 0.16),
	},
	"Templo": {   # homenagem ao TempleOS: fundo claro, azul e amarelo
		"bg_top": Color(1, 1, 1), "bg_bottom": Color(0.85, 0.88, 1),
		"mark": Color(0.1, 0.1, 0.65, 0.18), "icon_text": Color(0.1, 0.1, 0.55),
		"title_on": Color(0.1, 0.1, 0.65), "title_off": Color(0.45, 0.45, 0.6),
		"title_text": Color(1, 1, 0.4), "body": Color(0.1, 0.1, 0.65),
	},
}

static var current := "Noite"


static func names() -> Array:
	return THEMES.keys()


static func c(key: String) -> Color:
	return THEMES[current][key]
