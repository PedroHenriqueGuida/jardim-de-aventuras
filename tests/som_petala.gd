extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	var a = PedroAudio.new()
	root.add_child(a)
	await process_frame
	for nm in ["petala", "petala2"]:
		var w: AudioStreamWAV = a.sounds[nm]
		var peak := 0
		for i in range(0, w.data.size(), 2):
			peak = maxi(peak, absi(w.data.decode_s16(i)))
		print(nm, " peak ", peak, " len ", w.data.size() / 2)
		w.save_to_wav("/home/claude/shots/%s.wav" % nm)
	quit()
