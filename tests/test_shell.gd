extends SceneTree
## App PedroShell (pacote): instala, comandos de arquivo, Lixeira com desfazer,
## eco > arquivo, calc, apps/executar, atirar/asteroide, Tab, histórico, tiro corrompe
## a linha e desfazer conserta, sessão.

var fails := 0
var app

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _screen() -> String:
	var t := []
	for l in app._term.lines:
		t.append(l[0])
	return "\n".join(t)

func _last(n := 1) -> String:
	var t := []
	for l in app._term.lines.slice(maxi(0, app._term.lines.size() - n)):
		t.append(l[0])
	return "\n".join(t)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	if PedroPackages.installed_version("shell") != "":
		PedroPackages.uninstall("shell")
	PedroFS.remove("/Documentos/shtest")
	PedroFS.remove("/Lixeira")
	var d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	d.set_ui_scale(1.0)

	var pkg := OS.get_temp_dir().path_join("shell-teste.pedroapp")
	var sha := PedroPackages.build_package(ProjectSettings.globalize_path("res://sdk/PedroOS-App-SDK/apps/shell"), pkg)
	var r := PedroPackages.install(pkg, sha)
	d.refresh_apps()
	_ok("pacote PedroShell instala (%s)" % r.erro, r.ok and AppRegistry.find("shell") != null)
	var w = d.open_app("shell")
	w.position = Vector2(660, 120)
	w.size = Vector2(580, 420)
	await process_frame
	await process_frame
	app = w.content
	_ok("abre com boas-vindas e prompt", _screen().contains("PedroShell 1.0") and app._prompt.text == "pedro:/Documentos$ ")

	app.run("ajuda")
	_ok("ajuda lista comandos", _screen().contains("atirar [graus] [n]"))
	app.run("comandoquenaoexiste")
	_ok("comando errado avisa", _last().contains("comando desconhecido"))

	# arquivos
	app.run("mkdir shtest")
	app.run("cd shtest")
	_ok("mkdir + cd", app.cwd == "/Documentos/shtest" and app._prompt.text == "pedro:/Documentos/shtest$ ")
	app.run("eco olá mundo > nota.txt")
	app.run("echo segunda linha >> nota.txt")
	_ok("eco > e >>", PedroFS.read_text("/Documentos/shtest/nota.txt") == "olá mundo\nsegunda linha\n")
	app.run("cat nota.txt")
	_ok("ver mostra o texto", _last(3).contains("olá mundo") and _last(3).contains("segunda linha"))
	app.run("touch \"com espaço.md\"")
	_ok("aspas em nomes com espaço", PedroFS.exists("/Documentos/shtest/com espaço.md"))
	app.run("ls")
	_ok("ls lista arquivos com tamanho", _last(2).contains("com espaço.md") and _last(2).contains("nota.txt") and _last(2).contains("25 B"))
	app.run("cd ..")
	_ok("cd .. volta", app.cwd == "/Documentos")
	app.run("cd /naoexiste")
	_ok("cd em pasta que não existe avisa", _last().contains("não é uma pasta") and app.cwd == "/Documentos")
	app.run("pwd")
	_ok("pwd", _last() == "/Documentos")

	# renomear / mover com desfazer
	app.run("mv shtest/nota.txt shtest/notas.txt")
	_ok("renomear", PedroFS.exists("/Documentos/shtest/notas.txt") and not PedroFS.exists("/Documentos/shtest/nota.txt"))
	app.run("mkdir shtest/sub")
	app.run("mv shtest/notas.txt shtest/sub")
	_ok("mover para pasta", PedroFS.exists("/Documentos/shtest/sub/notas.txt"))
	app.pedro_undo()
	_ok("desfazer mover", PedroFS.exists("/Documentos/shtest/notas.txt"))
	app.run("mv shtest shtest/sub/x")
	_ok("não move pasta para dentro dela", _last().contains("dentro dela mesma"))

	# apagar vai para a Lixeira
	app.run("rm shtest/notas.txt")
	_ok("apagar manda para a Lixeira", not PedroFS.exists("/Documentos/shtest/notas.txt") and PedroFS.exists("/Lixeira/notas.txt"))
	app.run("rm /Documentos")
	_ok("não apaga pastas do sistema", _last().contains("não posso apagar") and PedroFS.exists("/Documentos"))
	app.run("lixeira")
	_ok("lixeira lista", _last().contains("notas.txt"))
	d.undo_global()
	_ok("desfazer geral traz o arquivo de volta", PedroFS.exists("/Documentos/shtest/notas.txt") and not PedroFS.exists("/Lixeira/notas.txt"))
	app.run("rm shtest/notas.txt")
	app.run("esvaziar")
	_ok("esvaziar pede confirmação", PedroFS.exists("/Lixeira/notas.txt"))
	app.run("esvaziar sim")
	_ok("esvaziar sim apaga de vez", not PedroFS.exists("/Lixeira/notas.txt"))
	_ok("depois de esvaziar não há o que desfazer do arquivo", app._undo.filter(func(u): return u.type == "mover" and u.para.begins_with("/Lixeira")).is_empty())

	# contas, data, apps
	app.run("calc (2+3)*4^2")
	_ok("calc com ^", _last() == "= 80")
	app.run("= 7/2")
	_ok("= como atalho e decimal com vírgula", _last() == "= 3,5")
	app.run("calc 1,5*2")
	_ok("calc aceita vírgula", _last() == "= 3")
	app.run("calc 2+")
	_ok("calc errada avisa", _last().contains("não entendi"))
	app.run("calc sqrt(16)")
	_ok("calc com funções do Godot", _last() == "= 4")
	app.run("data")
	_ok("data", RegEx.create_from_string("\\d\\d/\\d\\d/\\d{4} \\d\\d:\\d\\d").search(_last()) != null)
	app.run("apps")
	_ok("apps lista instalados", _screen().contains("Calculadora") and _screen().contains("shell"))
	app.run("executar calculadora")
	await process_frame
	_ok("executar abre o app", d.get_app_content("calc") != null)

	# abrir
	app.run("abrir shtest/\"com espaço.md\"")
	app.run("abrir \"shtest/com espaço.md\"")
	await process_frame
	_ok("abrir usa o app certo", d.get_app_content("editor") != null or d.get_app_content("documentos") != null)

	# histórico e Tab
	app._input.text = ""
	app.history_step(-1)
	_ok("seta para cima traz o último comando", app._input.text == "abrir \"shtest/com espaço.md\"")
	app._input.text = "cd sht"
	app.complete()
	_ok("Tab completa pasta", app._input.text == "cd shtest/")
	app._input.text = "lixe"
	app.complete()
	_ok("Tab completa comando", app._input.text == "lixeira ")

	# World: atirar e asteroide
	var before_p: int = d.world.projectile_count()
	app.run("atirar 180 3")
	_ok("atirar 3 tiros", d.world.projectile_count() - before_p == 3)
	var before_r: int = d.world.rock_count()
	app.run("asteroide 2")
	_ok("asteroide 2", d.world.rock_count() - before_r == 2)
	await create_timer(1.5).timeout

	# tiro corrompe a linha
	d.close_all()
	await process_frame
	w = d.open_app("shell")
	w.position = Vector2(660, 120)
	w.size = Vector2(580, 420)
	await process_frame
	await process_frame
	app = w.content
	app.run("limpar")
	for i in 30:
		app.out("linha %02d ABCDEFGHIJKLMNOPQRSTUVWXYZ" % i)
	await process_frame
	var snap := []
	for l in app._term.lines:
		snap.append(l[0])
	var nw = d.open_app("nave")
	nw.position = Vector2(40, 160)
	await process_frame
	var game = nw.content
	var target: Vector2 = app._term.get_global_rect().get_center()
	game.aim = (target - game.get_global_transform() * game.ship).normalized()
	game.fire()
	await create_timer(1.2).timeout
	var changed := 0
	for i in app._term.lines.size():
		if app._term.lines[i][0] != snap[i]:
			changed += 1
	_ok("tiro corrompe uma linha", changed == 1)
	var noisy := false
	for l in app._term.lines:
		for n in app.NOISE:
			if l[0].contains(n): noisy = true
	_ok("linha tem ruído", noisy)
	d.undo_global()
	var same := true
	for i in app._term.lines.size():
		if app._term.lines[i][0] != snap[i]: same = false
	_ok("desfazer conserta a linha", same)

	# sessão
	app.run("cd shtest")
	var st: Dictionary = JSON.parse_string(JSON.stringify(app.pedro_save_state()))
	app.cwd = "/"
	app._term.lines.clear()
	app.history = []
	app.pedro_load_state(st)
	_ok("sessão volta pasta, histórico e tela", app.cwd == "/Documentos/shtest" and app.history.has("cd shtest") and _screen().contains("linha 05"))

	app.run("sair")
	await process_frame
	_ok("sair fecha a janela", d.get_app_content("shell") == null)

	d.close_all()
	PedroPackages.uninstall("shell")
	PedroFS.remove("/Documentos/shtest")
	PedroFS.remove("/Lixeira")
	print("RESULT fails=", fails)
	quit()
