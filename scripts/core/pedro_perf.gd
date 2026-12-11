class_name PedroPerf
extends Node
## Diagnóstico de desempenho (só quando pedido): no navegador, abra o PedroOS
## com #perf-missao no fim do endereço. Mede o desktop parado, depois começa a
## Missão sozinho e escreve no console a cada 2 s: FPS, tempo de processo e de
## desenho por quadro, latência do som, inimigos e tiros.

var desktop
var _t := 0.0
var _phase := "parado"
var _next_log := 2.0
var _frames := 0
var _label: Label


func _ready() -> void:
	_label = Label.new()
	_label.position = Vector2(8, 40)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color(1, 1, 0.4))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	_label.z_index = 100
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop.add_child(_label)


static func requested() -> bool:
	return PedroWeb.is_web() and str(JavaScriptBridge.eval("location.hash", true)).contains("perf")


func _process(delta: float) -> void:
	_t += delta
	if _phase == "parado" and (_t > 8.0 or desktop.world.mission != null):
		_phase = "missao"
		if desktop.world.mission != null:
			return   # a pessoa já começou uma fase: só mede, não começa outra por cima
		var w = desktop.open_app("nave")
		DesktopIcon.force_touch = true
		w.content.start_mission(int(str(JavaScriptBridge.eval("location.hash", true)).get_slice("-", 2).to_int()) if str(JavaScriptBridge.eval("location.hash", true)).get_slice_count("-") > 2 else 0)
		desktop.world.mission.invuln = 9999.0
		if str(JavaScriptBridge.eval("location.hash", true)).contains("semfundo"):
			desktop.mission_bg.process_mode = Node.PROCESS_MODE_DISABLED
			desktop.mission_bg.visible = false
	_frames += 1
	if _t >= _next_log:
		_next_log += 2.0
		_frames = 0
		var m = desktop.world.mission if desktop.world.in_mission() else null
		var line := "PERF %s t=%.0f leve=%s fps=%d proc=%.1fms fisica=%.1fms latencia_som=%.0fms inimigos=%d tiros=%d objetos=%d" % [
			_phase, _t, str(desktop.world.light_mode), Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			AudioServer.get_output_latency() * 1000.0,
			m.enemy_count() if m else 0, m.shots.size() if m else 0,
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]
		var bg = desktop.mission_bg
		if bg:
			line += " fundo=%s/%.1f/%d/%d/%d" % ["sim" if bg.is_visible_in_tree() else "nao", bg.alpha, bg.level, bg.layer_count(), bg.baked_count()]
		var jn := 0
		for w in desktop.get_windows_topmost_first():
			if w.visible:
				jn += 1
		line += " janelas=%d tela=%s vis=%s asp=%d" % [jn, str(DisplayServer.window_get_size()), str(desktop.get_tree().root.get_visible_rect().size), desktop.get_tree().root.content_scale_aspect]
		print(line)
		_label.text = line.replace(" ", "\n").replace("PERF\n", "")
