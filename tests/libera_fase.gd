extends SceneTree
## Joga a fase 2 e depois a 3: as folhas da fase 2 têm de sair da memória.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(2, 3)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	await create_timer(3.0).timeout
	var sp = d.world.sprites
	print("FASE2 folhas=", sp._tex.size(), " sapo=", sp._tex.has("sapo_guloso@63"))
	d.world.mission.level = 3
	d.world.mission.cur = PedroMission.LEVELS[3]
	sp.bake_all(d.world.mission)
	await create_timer(1.0).timeout
	print("FASE3 folhas=", sp._tex.size(), " sapo=", sp._tex.has("sapo_guloso@63"), " aranha_tecela=", sp._tex.keys().filter(func(k): return k.begins_with("aranha_tecela")))
	quit()
