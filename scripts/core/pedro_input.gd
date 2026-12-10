class_name PedroInput
extends RefCounted
## Entrada virtual (controle na tela). Os apps somam isto ao teclado.

static var move := Vector2.ZERO   ## direcional: -1..1 em cada eixo (como WASD)
static var fire := false          ## botão de tiro (como Espaço)


static func reset() -> void:
	move = Vector2.ZERO
	fire = false
