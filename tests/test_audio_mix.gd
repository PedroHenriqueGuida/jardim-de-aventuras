extends SceneTree
## Muitos sons juntos (Missão): não empilha o mesmo som, não corta vozes à toa,
## limitador no Master.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _count(a: PedroAudio, n: String) -> int:
	return a.history.filter(func(h): return h.name == n).size()

func _run() -> void:
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var a: PedroAudio = d.audio
	_ok("limitador no Master", a.has_limiter())
	a.history.clear()
	for i in 30:
		PedroAudio.play("impacto", Vector2(100, 100))
	_ok("30 impactos no mesmo instante tocam 1 (%d)" % _count(a, "impacto"), _count(a, "impacto") == 1)
	PedroAudio.play("bip", Vector2(100, 100))
	_ok("som diferente toca junto", _count(a, "bip") == 1)
	a.history.clear()
	var t := 0.0
	while t < 1.0:
		PedroAudio.play("tiro", Vector2(50, 50), PedroAudio.SYSTEM_BUS)
		await create_timer(0.02).timeout
		t += 0.02
	var n := _count(a, "tiro")
	_ok("tiro a cada 20 ms vira no máximo ~11 por segundo (%d)" % n, n >= 6 and n <= 12)
	# vozes livres primeiro: 5 sons diferentes não se cortam
	for v in a._players:
		v.stop()
	await process_frame
	for s in ["bip", "clique", "pedra", "voar", "explosao"]:
		PedroAudio.play(s, Vector2.INF)
	var playing := a._players.filter(func(p): return p.playing).size()
	_ok("cada som numa voz livre (%d tocando)" % playing, playing == 5)
	# explosões variam: 3 sons diferentes, nunca o mesmo duas vezes seguidas
	a.history.clear()
	var names := []
	seed(7)
	for i in 120:
		a._last_play.clear()
		PedroAudio.play("explosao", Vector2(10, 10))
	for h in a.history:
		if str(h.name).begins_with("explosao"):
			names.append(h.name)
	var distinct := {}
	var repeat := false
	for i in names.size():
		distinct[names[i]] = true
		if i > 0 and names[i] == names[i - 1]:
			repeat = true
	_ok("explosão sorteia entre 3 sons (%s)" % [distinct.keys()], distinct.size() == 3 and not repeat)
	var retro := names.count("explosao_retro")
	_ok("explosão retrô é rara (%d de %d)" % [retro, names.size()], retro > 0 and retro < names.size() * 0.25)
	# metralhadora: um som a cada tiro (65 ms), sem ser barrado pelo intervalo
	a._last_play.clear()
	var played := 0
	var t0 := Time.get_ticks_msec()
	for k in 10:
		var before: float = float(a._last_play.get("tiro_rapido|" + PedroAudio.SYSTEM_BUS, -1.0))
		PedroAudio.play("tiro_rapido", Vector2(10, 10))
		if float(a._last_play.get("tiro_rapido|" + PedroAudio.SYSTEM_BUS, -1.0)) != before:
			played += 1
		await create_timer(0.065).timeout
	_ok("metralhadora toca em todos os tiros (%d/10)" % played, played == 10)
	_ok("som da metralhadora é curtinho", a.sounds["tiro_rapido"].get_length() < 0.07)
	print("RESULT fails=", fails)
	quit(1 if fails else 0)
