class_name VolumeApp
extends VBoxContainer
## App "Volume": mixer do PedroOS. Uma linha por canal (Geral, Sistema e cada app)
## com volume, mudo e um botão para testar o som naquele canal.

var desktop
var rows := {}   ## nome do canal -> {"slider", "mute"}


static func app_info() -> Dictionary:
	return {"id": "volume", "title": "Volume", "icon_label": "Volume",
		"size": Vector2(400, 330), "interaction": PedroWorld.Interaction.WORLD}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var col := Color(0.85, 0.95, 1.0)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -7), c + Vector2(-10, -7), c + Vector2(2, -18),
		c + Vector2(2, 18), c + Vector2(-10, 7), c + Vector2(-20, 7)]), col)
	for i in 3:
		var r := 9.0 + i * 7.0
		ci.draw_arc(c + Vector2(2, 0), r, -0.8, 0.8, 12, col, 2.5, true)


func pedro_init(_world, _window, p_desktop) -> void:
	desktop = p_desktop


func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)
	if PedroAudio.instance == null:
		return
	for bus in PedroAudio.instance.bus_names():
		box.add_child(_make_row(bus))


## Nome amigável do canal.
static func bus_title(bus: String) -> String:
	if bus == "Master":
		return "Geral"
	if bus.begins_with("App:"):
		var app := AppRegistry.find(bus.substr(4))
		return app.app_info().title if app else bus.substr(4)
	return bus


func _make_row(bus: String) -> Control:
	var audio := PedroAudio.instance
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = bus_title(bus)
	label.custom_minimum_size = Vector2(110, 0)
	label.clip_text = true
	row.add_child(label)

	var slider := MixerSlider.new()
	slider.bus = bus
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = audio.get_volume(bus)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(v): audio.set_volume(bus, v))
	row.add_child(slider)

	var mute := Button.new()
	mute.toggle_mode = true
	mute.focus_mode = Control.FOCUS_NONE
	mute.button_pressed = audio.is_muted(bus)
	mute.text = "mudo" if mute.button_pressed else "som"
	mute.custom_minimum_size = Vector2(58, 0)
	mute.toggled.connect(func(on):
		audio.set_muted(bus, on)
		mute.text = "mudo" if on else "som")
	row.add_child(mute)

	var test := Button.new()
	test.text = "testar"
	test.focus_mode = Control.FOCUS_NONE
	test.pressed.connect(func():
		var target := "Sistema" if bus == "Master" else bus
		PedroAudio.play_text("101", test.get_global_rect().get_center(), target))
	row.add_child(test)

	rows[bus] = {"slider": slider, "mute": mute}
	return row


## Barra de volume que reage ao World: treme e "canta" o próprio volume em binário.
class MixerSlider extends HSlider:
	var bus := ""
	var _tw: Tween

	func on_world_hit(global_pt: Vector2, _dir: Vector2) -> void:
		PedroAudio.play_text(String.num_int64(int(value), 2), global_pt, bus)
		if _tw:
			_tw.kill()
		modulate = Color(0.5, 1.0, 0.7)
		_tw = create_tween()
		_tw.tween_property(self, "modulate", Color.WHITE, 0.5)
