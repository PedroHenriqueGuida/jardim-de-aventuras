class_name HitButton
extends Button
## Botão que reage quando é atingido por algo vindo do World.

var _base_text := ""
var _tw: Tween


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE   # não rouba o teclado (o Espaço da nave)


func on_world_hit(_pt: Vector2, _dir: Vector2) -> void:
	if _base_text == "":
		_base_text = text
	if _tw:
		_tw.kill()
	pivot_offset = size / 2
	text = "AI!"
	modulate = Color(1.0, 0.3, 0.2)
	_tw = create_tween()
	_tw.tween_property(self, "rotation", randf_range(-0.4, 0.4), 0.06)
	_tw.tween_property(self, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(self, "modulate", Color.WHITE, 0.5)
	_tw.tween_callback(func(): text = _base_text)
