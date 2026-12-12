extends SceneTree
## Gera as IMAGENS PRONTAS do jogo em res://gerado/ (rodar com tela, não headless):
##   xvfb-run -a godot --rendering-driver opengl3 --path . -s tools/gerar_imagens.gd
## - folhas de quadros de todos os bichos e chefões (e vistas de costas/frente),
##   com o índice em gerado/sprites.json
## - os 4 insetos jogáveis (de cima e de perfil, 8 quadros de asa)
## - as cabeças das flores e a faixa da grama da frente
## No jogo, carregar PNG é instantâneo; desenhar tudo isso no celular levava ~10 s.
## Rodar de novo sempre que mudar um desenho (e depois tools/exportar_web.sh).

const DIR := "res://gerado/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var abs_dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	for f in DirAccess.get_files_at(abs_dir):   # começa limpo (sem imagens velhas)
		if f.ends_with(".png") or f.ends_with(".json"):
			DirAccess.remove_absolute(abs_dir + f)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await create_timer(1.0).timeout
	var game = null
	for n in d.find_children("*", "ShipGame", true, false):
		game = n
	game.start_mission(0, 3)
	await create_timer(0.5).timeout
	var m: PedroMission = d.world.mission
	var sp: EnemySprites = d.world.sprites
	var meta := {}
	var jobs: Array = []
	for t in m.types:
		jobs.append([t, false, float(m.types[t].r)])
		for xv in GardenBugs.EXTRA_VIEWS.get(t, []):
			jobs.append([xv, false, float(m.types[t].r)])
		if t in m.VIEW_TYPES or t in m.GROUND:
			for v in ["_costas", "_frente"]:
				jobs.append([t + v, false, float(m.types[t].r)])
	var level_bosses := {}   # só os chefões das fases (os antigos da nave não entram)
	for lv in PedroMission.LEVELS:
		level_bosses[str(lv.get("boss", ""))] = true
	for b in m.bosses:
		if not level_bosses.has(b):
			continue
		jobs.append([b, true, float(m.bosses[b].r)])
		if b in m.VIEW_TYPES:
			for v in ["_costas", "_frente"]:
				jobs.append([b + v, true, float(m.bosses[b].r)])
	for j in jobs:
		var info: Dictionary = await sp.export_sheet(m, j[0], j[1], j[2], abs_dir)
		if not info.is_empty():
			meta[EnemySprites.key_of(j[0], j[2])] = info
	var f := FileAccess.open(abs_dir + "sprites.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	print("bichos: %d folhas" % meta.size())
	await InsectArt.export_sheets(root, abs_dir)
	print("insetos: ok")
	for kind in MissionParallax.HEAD_COLORS:   # flores, verduras da horta...
		for i in 4:
			MissionParallax._make_head_tex(kind, i).get_image().save_png(abs_dir + "%s_%d.png" % [kind, i])
	await MissionParallax.export_front(root, abs_dir)
	print("flores e grama: ok")
	await GardenScene.export(root, abs_dir)
	print("fundo do menu: ok")
	quit()
