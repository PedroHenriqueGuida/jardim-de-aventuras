extends SceneTree
## Tela em pé: o placar vai para as faixas pretas; a bolinha de pausa (na
## faixa de cima) e as bombinhas (na de baixo) continuam funcionando.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	DisplayServer.window_set_size(Vector2i(390, 844))
	root.size = Vector2i(390, 844)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.5).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(0, 3)
	await create_timer(6.0).timeout
	var w = d.world
	print("RETRATO faixa=", d._portrait_fit, " jogo=", d.get_global_rect(), " placar=", w.hud_area(), " pausa=", w._pause_btn.get_global_rect())
	var bs: Array = w.mission.bomb_slots()
	print("RETRATO bomba_em=", bs[0] if bs.size() > 0 else "-", " fora_do_jogo=", bs.size() > 0 and not d.get_global_rect().has_point(bs[0]))
	quit()
