class_name HitTextEdit
extends TextEdit
## Área de texto que "queima" as letras onde o tiro acerta.
## Usa set_line(), que entra no histórico de undo: Ctrl+Z (ou "Desfazer") conserta.

## Emitido na hora em que o texto queima (text_changed do TextEdit chega só
## no fim do frame; este sinal garante a ordem certa no desfazer geral).
signal burned

## Cada impacto degrada o caractere um passo: letra -> * -> . -> espaço
func _degrade(ch: String) -> String:
	match ch:
		" ":
			return " "
		"*":
			return "."
		".":
			return " "
		_:
			return "*"


## Só aceita o impacto onde há um caractere visível; no espaço vazio o tiro passa.
func accepts_world_hit(global_pt: Vector2) -> bool:
	var lc := get_line_column_at_pos(Vector2i(get_global_transform().affine_inverse() * global_pt), false)
	if lc.x < 0 or lc.y < 0:
		return false
	var s := get_line(lc.y)
	return lc.x < s.length() and s[lc.x] != " "


func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
	var local := get_global_transform().affine_inverse() * global_pt
	var lc := get_line_column_at_pos(Vector2i(local), false)   # x = coluna, y = linha
	if lc.y >= 0 and lc.x >= 0:
		burn(lc.y, lc.x)
	_flash()


func burn(line: int, col: int) -> void:
	var s := get_line(line)
	if col >= s.length():
		return
	var chars := s
	for c in range(col - 1, col + 2):
		if c >= 0 and c < s.length():
			chars[c] = _degrade(s[c])
	chars[col] = _degrade(chars[col]) if s[col] != " " else " "   # centro queima mais
	var cl := get_caret_line()
	var cc := get_caret_column()
	set_line(line, chars)
	set_caret_line(cl)
	set_caret_column(cc)
	burned.emit()


func _flash() -> void:
	modulate = Color(1.0, 0.5, 0.4)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.35)
