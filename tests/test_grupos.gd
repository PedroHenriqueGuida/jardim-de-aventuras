extends SceneTree
## Grupos de fases: listar, baixar o que falta (da cópia que vem no PedroOS),
## sala começando no grupo escolhido, convite levando o grupo, troca de grupo
## e "baixar o próximo grupo e continuar?" no fim das fases instaladas.
var out := []
func _ok(n: String, c: bool) -> void:
	out.append(("PASS " if c else "FAIL ") + n)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1280, 720)
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var had := PedroGroups.installed("missoes2")
	if had:
		PedroPackages.uninstall("missoes2")
		d.refresh_apps()
	_ok("sem o Grupo 2 instalado", not PedroGroups.installed("missoes2"))
	var gs := PedroGroups.all()
	_ok("lista: Grupo 1 instalado + Grupo 2 para baixar", gs.size() >= 2 and gs[0].key == "base" and gs.any(func(g): return g.key == "missoes2" and not g.instalado))
	_ok("falta o Grupo 2", PedroGroups.missing().any(func(g): return g.key == "missoes2"))
	_ok("escolha da sala volta para o Grupo 1 se o escolhido não está instalado", (func():
		PedroCoop.set_chosen_group("missoes2")
		return PedroCoop.chosen_group() == "base").call())

	# --- fim das fases que tem: pergunta e baixa
	var w = d.open_app("nave")
	await process_frame
	var world: PedroWorld = d.world
	await world.start_mission(w.content, 4)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	var m: PedroMission = world.mission
	m.state = "wave"
	m._win()
	_ok("fim das fases que tem: oferece o Grupo 2 (%s)" % m.banner_sub, "baixar o Grupo 2" in m.banner_sub)
	m.on_tap()
	await process_frame
	var dlg: ConfirmationDialog = null
	for c in d.get_children():
		if c is ConfirmationDialog and "Grupo 2" in c.dialog_text:
			dlg = c
	_ok("pergunta 'Baixar o Grupo 2 e continuar?'", dlg != null)
	if dlg:
		dlg.confirmed.emit()
	for i in 10:
		await process_frame
	_ok("Grupo 2 baixado e instalado", PedroGroups.installed("missoes2"))
	_ok("continuou na primeira fase do Grupo 2 (%s)" % str(world.mission.cur.get("id", "?") if world.mission else "-"),
		world.mission != null and str(world.mission.cur.get("id", "")) == "g2_b" and world.mission.state != "won")
	_ok("primeira fase do Grupo 2 = %d" % PedroGroups.first_level("missoes2"), PedroGroups.first_level("missoes2") == PedroMission.LEVELS.size())
	_ok("acha fase pela id", PedroGroups.level_index("g2_1") == PedroMission.LEVELS.size() + 1 and PedroGroups.level_index("nao_existe") == -1)
	world.dock_ship()
	await process_frame

	# --- troca de grupo no meio: avisa
	await world.start_mission(w.content, 4)
	await create_timer(0.2).timeout   # covered: começa depois da tela de espera
	for i in 3:
		await process_frame
	world.mission.state = "wave"
	world.mission._win()
	_ok("troca de grupo avisada (%s / %s)" % [world.mission.banner, world.mission.banner_sub], "Fim do Grupo 1" in world.mission.banner and "Grupo 2" in world.mission.banner_sub)
	world.dock_ship()
	await process_frame

	# --- convite leva o grupo; a sala começa nele
	PedroCoop.set_chosen_group("missoes2")
	_ok("escolheu o Grupo 2 para a sala", PedroCoop.chosen_group() == "missoes2")
	var co: PedroCoop = world.coop
	var on: PedroOnline = world.online
	on.peers["web:x"] = {"name": "X", "dev": "x", "rtc": false, "plat": "", "sala": 0}
	on._pending_out.clear()
	co.invite("web:x")
	var inv = on._pending_out.filter(func(x): return str(x.payload.payload.get("m", {}).get("t", "")) == "coop_inv")
	_ok("convite diz o grupo", not inv.is_empty() and inv[0].payload.payload.m.grupo == "missoes2" and inv[0].payload.payload.m.gnome == "Grupo 2")
	co._on_message("web:x", {"t": "coop_ok", "piloto": "X"})
	for i in 4:
		await process_frame
	_ok("sala começou no Grupo 2 (%s)" % str(world.mission.cur.get("id", "?") if world.mission else "-"),
		world.mission != null and PedroGroups.of_level(world.mission.cur) == "missoes2")
	var sn := co.snapshot()
	_ok("foto diz a fase pela id e o grupo", sn.lid == str(world.mission.cur.id) and sn.gk == "missoes2")
	co.end()
	world.dock_ship()
	PedroCoop.set_chosen_group("base")
	if not had:
		PedroPackages.uninstall("missoes2")

	for l in out: print(l)
	print("RESULT fails=%d" % out.filter(func(l): return l.begins_with("FAIL")).size())
	quit()
