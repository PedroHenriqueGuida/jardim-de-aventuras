class_name UndoIconButton
extends Button
## Botão com o desenho de "desfazer" (seta curva para a esquerda).
## Desenhado à mão para não depender de a fonte ter o símbolo.

func _ready() -> void:
	text = ""
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Desfazer"


func _draw() -> void:
	var c := size / 2 + Vector2(1, 2)
	var r := minf(size.x, size.y) * 0.26
	var col := Color(1, 1, 1, 0.9) if not disabled else Color(1, 1, 1, 0.3)
	# arco de ~260° terminando no alto à esquerda
	var a0 := deg_to_rad(-200.0)
	var a1 := deg_to_rad(60.0)
	draw_arc(c, r, a0, a1, 20, col, 2.0, true)
	# ponta da seta no início do arco, apontando para a esquerda/baixo
	var tip := c + Vector2.from_angle(a0) * r
	var tang := Vector2.from_angle(a0 - PI / 2)   # tangente no sentido de "voltar"
	var side := Vector2(-tang.y, tang.x)
	draw_colored_polygon(PackedVector2Array([tip + tang * r * 0.7, tip + side * r * 0.55, tip - side * r * 0.55]), col)
