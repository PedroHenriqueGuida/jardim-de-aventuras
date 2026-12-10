class_name MusicApp
extends VBoxContainer
## App "Música": player de MP3, OGG e WAV guardados em /Música (PedroFS).
## Toca no próprio canal (App:musica), então o app Volume controla o som dele.
## Tem um visualizador de espectro; um tiro nele dá um "scratch" na música.

const MUSIC_DIR := "/Música"
const EXTENSIONS := ["mp3", "ogg", "wav"]
const DEMO_NAME := "Tema do PedroOS.wav"

var desktop
var player: AudioStreamPlayer
var current_path := ""
var playlist: Array[String] = []
var list: ItemList
var viz: Visualizer
var _title: Label
var _time: Label
var _seek: HSlider
var _play_btn: Button
var _dialog: FileDialog
var _paused_at := 0.0


static func app_info() -> Dictionary:
	return {"id": "musica", "title": "Música", "icon_label": "Música",
		"size": Vector2(430, 400), "interaction": PedroWorld.Interaction.WORLD,
		"opens": EXTENSIONS, "audio_spectrum": true}


static func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	var col := Color(1.0, 0.55, 0.75)
	PedroDraw.dot(ci, c + Vector2(-10, 14), 8, col)
	PedroDraw.dot(ci, c + Vector2(12, 9), 8, col)
	ci.draw_line(c + Vector2(-3, 14), c + Vector2(-3, -18), col, 3.0)
	ci.draw_line(c + Vector2(19, 9), c + Vector2(19, -23), col, 3.0)
	ci.draw_line(c + Vector2(-3, -18), c + Vector2(19, -23), col, 5.0)


func pedro_init(_world, _window, p_desktop) -> void:
	desktop = p_desktop


func _ready() -> void:
	PedroFS.ensure()
	_write_demo_once()

	player = AudioStreamPlayer.new()
	player.bus = PedroAudio.app_bus("musica")
	player.finished.connect(next_track)
	add_child(player)

	_title = Label.new()
	_title.clip_text = true
	_title.add_theme_font_size_override("font_size", 16)
	add_child(_title)

	viz = Visualizer.new()
	viz.app = self
	viz.custom_minimum_size = Vector2(0, 70)
	add_child(viz)

	var seek_row := HBoxContainer.new()
	add_child(seek_row)
	_seek = HSlider.new()
	_seek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seek.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_seek.step = 0.1
	_seek.focus_mode = Control.FOCUS_NONE
	_seek.value_changed.connect(_on_seek)
	seek_row.add_child(_seek)
	_time = Label.new()
	_time.custom_minimum_size = Vector2(96, 0)
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	seek_row.add_child(_time)

	var bar := HBoxContainer.new()
	add_child(bar)
	for item in [["<<", prev_track], ["Tocar", toggle_play], [">>", next_track], ["Importar", _open_import]]:
		var b := HitButton.new()
		b.text = item[0]
		b.custom_minimum_size = Vector2(52, 0)
		b.pressed.connect(item[1])
		bar.add_child(b)
		if item[0] == "Tocar":
			_play_btn = b

	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.focus_mode = Control.FOCUS_NONE
	list.item_clicked.connect(func(i, _p, _b):
		if DisplayServer.is_touchscreen_available():
			play_index(i))
	list.item_activated.connect(play_index)
	add_child(list)

	refresh_playlist()
	if current_path == "" and not playlist.is_empty():
		load_track(playlist[0])
	_update_labels()


# ---------------------------------------------------------------- playlist

func refresh_playlist() -> void:
	playlist.clear()
	list.clear()
	for e in PedroFS.list(MUSIC_DIR):
		if not e.is_dir and e.name.get_extension().to_lower() in EXTENSIONS:
			playlist.append(PedroFS.join(MUSIC_DIR, e.name))
			list.add_item(e.name.get_basename())
	if playlist.is_empty():
		list.add_item("(sem músicas: use Importar)")
		list.set_item_disabled(0, true)
	_select_current()


func _select_current() -> void:
	var i := playlist.find(current_path)
	if i >= 0:
		list.select(i)


func play_index(i: int) -> void:
	if i >= 0 and i < playlist.size():
		open_file(playlist[i])


## Abre e toca (chamado também pelo app Arquivos via desktop).
func open_file(path: String) -> void:
	if load_track(path):
		play()


func next_track() -> void:
	if playlist.is_empty():
		return
	var i := (playlist.find(current_path) + 1) % playlist.size()
	open_file(playlist[i])


func prev_track() -> void:
	if playlist.is_empty():
		return
	# no começo da música: volta para a anterior; no meio: reinicia
	if player.playing and player.get_playback_position() > 3.0:
		player.seek(0.0)
		return
	var i := playlist.find(current_path) - 1
	open_file(playlist[i if i >= 0 else playlist.size() - 1])


# ---------------------------------------------------------------- reprodução

## Carrega MP3/OGG/WAV do PedroFS. Devolve false se o formato não abriu.
static func load_stream(path: String) -> AudioStream:
	var real := PedroFS.real(path)
	match path.get_extension().to_lower():
		"mp3":
			var mp3 := AudioStreamMP3.new()
			mp3.data = FileAccess.get_file_as_bytes(real)
			return mp3 if not mp3.data.is_empty() else null
		"ogg":
			return AudioStreamOggVorbis.load_from_file(real)
		"wav":
			return AudioStreamWAV.load_from_file(real)
	return null


## Música renomeada no app Arquivos: atualiza a lista e o caminho da que está tocando.
func on_file_renamed(old_path: String, new_path: String) -> void:
	if current_path == old_path:
		current_path = new_path
	elif current_path.begins_with(old_path + "/"):
		current_path = new_path + current_path.substr(old_path.length())
	refresh_playlist()
	_update_labels()


func load_track(path: String) -> bool:
	var stream := load_stream(path)
	if stream == null:
		_title.text = "Não consegui abrir " + PedroFS.file_name(path)
		PedroAudio.play_event("erro")
		return false
	player.stop()
	player.stream = stream
	current_path = path
	_paused_at = 0.0
	_seek.max_value = maxf(stream.get_length(), 0.1)
	_seek.set_value_no_signal(0.0)
	_select_current()
	_update_labels()
	return true


func play() -> void:
	if player.stream == null:
		return
	player.play(_paused_at)
	_update_labels()


func pause() -> void:
	_paused_at = player.get_playback_position()
	player.stop()
	_update_labels()


func toggle_play() -> void:
	if player.playing:
		pause()
	else:
		play()


func _on_seek(v: float) -> void:
	_paused_at = v
	if player.playing:
		player.seek(v)


func _process(_delta: float) -> void:
	if player and player.playing:
		_seek.set_value_no_signal(player.get_playback_position())
		_update_time()


func _update_labels() -> void:
	if _title == null:
		return
	_title.text = ("  " + PedroFS.file_name(current_path).get_basename()) if current_path != "" else "  Nenhuma música"
	_play_btn.text = "Pausar" if player.playing else "Tocar"
	_update_time()


func _update_time() -> void:
	var pos := player.get_playback_position() if player.playing else _paused_at
	var total := player.stream.get_length() if player.stream else 0.0
	_time.text = "%s / %s" % [_fmt(pos), _fmt(total)]


static func _fmt(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


# ---------------------------------------------------------------- importar

func _open_import() -> void:
	# navegador: seletor do próprio navegador
	if desktop and desktop.has_method("import_from_device") and desktop.import_from_device(MUSIC_DIR, PackedStringArray(EXTENSIONS), "audio/*,.mp3,.ogg,.wav", _after_import):
		return
	if _dialog == null:
		_dialog = FileDialog.new()
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
		# no Android (APK) o seletor do próprio sistema: não precisa de permissão de armazenamento
		_dialog.use_native_dialog = OS.get_name() == "Android"
		_dialog.title = "Importar músicas para o PedroOS"
		_dialog.filters = PackedStringArray(["*.mp3, *.ogg, *.wav ; Áudio ; audio/*"])
		_dialog.files_selected.connect(import_files)
		add_child(_dialog)
	var start := OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
	if start == "" or not DirAccess.dir_exists_absolute(start):
		start = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	_dialog.current_dir = start
	_dialog.popup_centered_ratio(0.8)


## Copia músicas do aparelho/PC para /Música. Devolve quantas entraram.
func import_files(paths: PackedStringArray) -> int:
	var n := 0
	var first := ""
	var got: Array = []
	for p in paths:
		# o nome pode não ter extensão (endereço content:// do Android): o PedroFS descobre pelo conteúdo
		var dest := PedroFS.import_external(p, MUSIC_DIR, PackedStringArray(EXTENSIONS))
		if dest != "":
			got.append(dest)
	return _after_import(got)


## Depois de importar (do FileDialog ou do navegador): lista, som e toca a primeira.
func _after_import(got: Array) -> int:
	var n := got.size()
	var first: String = got[0] if n > 0 else ""
	refresh_playlist()
	PedroAudio.play_event("aviso" if n > 0 else "erro")
	if first != "" and not player.playing:
		load_track(first)
	return n


# ---------------------------------------------------------------- sessão

func pedro_save_state() -> Dictionary:
	var pos := player.get_playback_position() if player.playing else _paused_at
	return {"path": current_path, "pos": pos}


func pedro_load_state(s: Dictionary) -> void:
	var p: String = s.get("path", "")
	if p != "" and PedroFS.exists(p) and load_track(p):
		_paused_at = float(s.get("pos", 0.0))
		_seek.set_value_no_signal(_paused_at)
		_update_labels()


# ---------------------------------------------------------------- música de exemplo

## Na primeira vez, grava uma musiquinha original em /Música para já ter o que tocar.
func _write_demo_once() -> void:
	if PedroSettings.get_value("musica", "demo_escrita", false):
		return
	make_demo_track().save_to_wav(PedroFS.real(PedroFS.join(MUSIC_DIR, DEMO_NAME)))
	PedroSettings.set_value("musica", "demo_escrita", true)


## Tema do PedroOS: melodia em onda quadrada + baixo, ~7 s, feita por código.
static func make_demo_track() -> AudioStreamWAV:
	var rate := 22050
	var step := 60.0 / 140.0 / 2.0   # colcheia a 140 bpm
	var lead := [76, 79, 81, 79, 76, 74, 72, 74, 76, 79, 84, 83, 81, 79, 76, 79,
		77, 81, 84, 81, 77, 76, 74, 76, 79, 77, 76, 74, 72, 71, 72, 0]
	var bass := [48, 45, 41, 43, 48, 45, 43, 48]   # uma nota a cada 4 colcheias
	var n := int(lead.size() * step * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var k := int(t / step)
		var in_note := fmod(t, step) / step
		var v := 0.0
		var m: int = lead[mini(k, lead.size() - 1)]
		if m > 0:
			var f := 440.0 * pow(2.0, (m - 69) / 12.0)
			v += (0.22 if fmod(t * f, 1.0) < 0.5 else -0.22) * (1.0 - in_note * 0.7)
		var b: int = bass[mini(k / 4, bass.size() - 1)]
		var fb := 440.0 * pow(2.0, (b - 69) / 12.0)
		v += (absf(fmod(t * fb, 1.0) * 4.0 - 2.0) - 1.0) * 0.3   # triângulo
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


## Barras de espectro. Um tiro aqui dá um "scratch" (a música desafina e volta).
class Visualizer extends Control:
	var app: MusicApp
	var _bars := PackedFloat32Array()
	var _tw: Tween

	func _ready() -> void:
		_bars.resize(24)

	func _process(_delta: float) -> void:
		var spec := _analyzer()
		for i in _bars.size():
			var target := 0.0
			if spec and app.player.playing:
				var f0 := 60.0 * pow(2.0, i * 0.4)
				var mag: Vector2 = spec.get_magnitude_for_frequency_range(f0, f0 * 1.32)
				target = clampf((linear_to_db((mag.x + mag.y) * 0.5) + 60.0) / 60.0, 0.0, 1.0)
			_bars[i] = lerpf(_bars[i], target, 0.3)
		queue_redraw()

	func _analyzer() -> AudioEffectSpectrumAnalyzerInstance:
		var idx := AudioServer.get_bus_index(app.player.bus)
		if idx == -1 or AudioServer.get_bus_effect_count(idx) == 0:
			return null
		return AudioServer.get_bus_effect_instance(idx, 0) as AudioEffectSpectrumAnalyzerInstance

	func on_world_hit(_pt: Vector2, _dir: Vector2) -> void:
		if _tw:
			_tw.kill()
		app.player.pitch_scale = 0.45
		modulate = Color(1, 0.5, 0.8)
		_tw = create_tween()
		_tw.tween_property(app.player, "pitch_scale", 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tw.parallel().tween_property(self, "modulate", Color.WHITE, 0.5)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.08))
		var w := size.x / _bars.size()
		for i in _bars.size():
			var h := maxf(2.0, _bars[i] * (size.y - 6))
			var col := Color.from_hsv(0.85 - i * 0.025, 0.7, 1.0)
			draw_rect(Rect2(i * w + 2, size.y - 3 - h, w - 4, h), col)
