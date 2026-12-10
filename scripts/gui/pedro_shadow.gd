class_name PedroShadow
extends RefCounted
## Sombra macia que acompanha o contorno da nave, dos alienígenas e dos tiros.
## Quem desenha é o PedroWorld (_on_shadow_draw): repete o desenho de cada um
## num nó atrás de tudo, com modulate preto semitransparente (vira silhueta),
## em algumas passadas deslocadas — somam no meio e somem nas bordas, ficando
## macia como uma sombra desfocada. A luz vem de cima: a sombra cai para baixo.

## Deslocamentos de cada passada (px). O primeiro é o centro da sombra.
const PASSES_FULL := [Vector2(3, 6), Vector2(4, 9)]
## No navegador cada passada pesa (o desenho roda em GDScript no WebAssembly):
## uma passada só, para não roubar tempo do som.
const PASSES_WEB := [Vector2(3, 7)]
static var PASSES: Array = PASSES_WEB if OS.has_feature("web") else PASSES_FULL
static var strength := 0.75     ## 0 = sem sombra, 1 = bem escura
const LEVELS := [[0.0, "Nenhuma"], [0.45, "Leve"], [0.75, "Suave"], [1.0, "Forte"]]


## Lê a força escolhida em Configurações (PedroSettings jogo/sombra).
static func load_setting() -> void:
	strength = float(PedroSettings.get_value("jogo", "sombra", 0.75))


static func set_strength(k: float) -> void:
	strength = k
	PedroSettings.set_value("jogo", "sombra", k)
