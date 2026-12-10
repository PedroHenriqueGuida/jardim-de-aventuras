extends SceneTree
## Atualização automática: versão, versao.json, troca do .exe (Windows), aviso (Android).

var fails := 0
var d
var srv_pid := -1
var tmp := ""
var _sha_linux := ""

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _wait_state(u: PedroUpdate, states: Array, secs := 10.0) -> void:
	var t := 0.0
	while not u.state in states and t < secs:
		await create_timer(0.1).timeout
		t += 0.1

func _manifest(code: int, sha: String) -> void:
	var m := {"versao": "9.9", "codigo": code, "notas": "teste",
		"android": {"codigo": code, "url": "http://127.0.0.1:8767/PedroOS.apk"},
		"windows": {"codigo": code, "url": "http://127.0.0.1:8767/PedroOS-windows.zip", "sha256": sha},
		"linux": {"codigo": code, "url": "http://127.0.0.1:8767/PedroOS-linux.zip", "sha256": _sha_linux},
		"windows32": {"codigo": code, "url": "http://127.0.0.1:8767/PedroOS-windows.zip", "sha256": sha}}
	var f := FileAccess.open(tmp.path_join("versao.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(m))
	f.close()

func _run() -> void:
	# versão igual em todo lugar
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	_ok("código igual ao do APK", int(cfg.get_value("preset.0.options", "version/code")) == PedroUpdate.CODE)
	_ok("nome igual ao do APK", cfg.get_value("preset.0.options", "version/name") == PedroUpdate.VERSION)
	_ok("versão do Windows", str(cfg.get_value("preset.1.options", "application/file_version")).begins_with(PedroUpdate.VERSION + "."))
	_ok("versão no project.godot", ProjectSettings.get_setting("application/config/version") == PedroUpdate.VERSION)

	tmp = OS.get_temp_dir().path_join("pedroos_update_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	# zip com um PedroOS.exe "novo"
	var new_exe := PackedByteArray()
	new_exe.resize(4096)
	for i in new_exe.size():
		new_exe[i] = (i * 7) % 251
	var zp := ZIPPacker.new()
	zp.open(tmp.path_join("PedroOS-windows.zip"))
	zp.start_file("PedroOS.exe")
	zp.write_file(new_exe)
	zp.close_file()
	zp.start_file("libwebrtc_native.windows.template_release.x86_64.dll")   # plugin junto
	zp.write_file("dll-nova".to_utf8_buffer())
	zp.close_file()
	zp.close()
	var sha := FileAccess.get_sha256(tmp.path_join("PedroOS-windows.zip"))
	# zip do Linux: PedroOS.x86_64 + a .so do plugin
	zp = ZIPPacker.new()
	zp.open(tmp.path_join("PedroOS-linux.zip"))
	zp.start_file("PedroOS.x86_64")
	zp.write_file(new_exe)
	zp.close_file()
	zp.start_file("libwebrtc_native.linux.template_release.x86_64.so")
	zp.write_file("so-nova".to_utf8_buffer())
	zp.close_file()
	zp.close()
	_sha_linux = FileAccess.get_sha256(tmp.path_join("PedroOS-linux.zip"))
	srv_pid = OS.create_process("python3", ["-m", "http.server", "8767", "--bind", "127.0.0.1", "--directory", tmp])
	await create_timer(1.0).timeout

	d = load("res://main.tscn").instantiate()
	d.restore_session = false
	d.show_boot = false
	root.add_child(d)
	await process_frame
	var u: PedroUpdate = d.updater
	_ok("desktop tem o atualizador", u != null)
	_ok("no editor não procura sozinho", not u.supported())
	u.check(true)
	_ok("procurar no editor só avisa", u.banner_text().contains("Versão " + PedroUpdate.VERSION) and u.state == "parado")
	u.hide_banner()
	d._refresh_menu()
	_ok("menu mostra a versão", d._quick.get_item_text(d._quick.get_item_index(d.Menu.UPDATE_CHECK)).contains(PedroUpdate.VERSION))
	_ok("menu mostra atualização automática", d._quick.get_item_text(d._quick.get_item_index(d.Menu.UPDATE_AUTO)).begins_with("Atualização automática: "))

	# --- Windows: baixa, confere e troca o .exe
	var exe := tmp.path_join("PedroOS.exe")
	var f := FileAccess.open(exe, FileAccess.WRITE)
	f.store_string("velho")
	f.close()
	var dll := tmp.path_join("libwebrtc_native.windows.template_release.x86_64.dll")
	DirAccess.remove_absolute(dll)
	DirAccess.remove_absolute(dll + ".old")
	u.allow_dev = true
	u.platform = "windows"
	u.exe_path = exe
	u.manifest_url = "http://127.0.0.1:8767/versao.json"
	var saved_auto := PedroUpdate.auto()
	PedroUpdate.set_auto(true)

	_manifest(PedroUpdate.CODE, sha)
	u.check()
	await _wait_state(u, ["atualizado", "erro"])
	_ok("mesma versão: atualizado (%s)" % u.message, u.state == "atualizado" and u.banner_text() == "")

	_manifest(PedroUpdate.CODE + 1, "0000")
	u.check()
	await _wait_state(u, ["pronto", "erro"])
	_ok("sha256 errado não instala", u.state == "erro" and FileAccess.get_file_as_string(exe) == "velho")

	_manifest(PedroUpdate.CODE + 1, sha)
	u.check()
	await _wait_state(u, ["pronto", "erro"])
	_ok("versão nova: baixa e instala sozinho (%s)" % u.message, u.state == "pronto")
	_ok("PedroOS.exe trocado", FileAccess.get_file_as_bytes(exe) == new_exe)
	_ok("o velho ficou como .old", FileAccess.get_file_as_string(exe + ".old") == "velho")
	_ok("a .dll do plugin veio junto", FileAccess.get_file_as_string(dll) == "dll-nova")
	_ok("pergunta se reinicia", u.banner_buttons() == ["Reiniciar agora", "Depois"])
	u.press("Depois")
	_ok("Depois esconde o aviso", u.banner_text() == "")
	u.cleanup_old()
	_ok("próximo início apaga o .old", not FileAccess.file_exists(exe + ".old"))

	# sem atualização automática: pergunta antes de baixar
	PedroUpdate.set_auto(false)
	u.state = "parado"
	u.check()
	await _wait_state(u, ["disponivel", "erro"])
	await create_timer(0.3).timeout
	_ok("sem automático: pergunta (%s)" % [u.banner_buttons()], u.state == "disponivel" and u.banner_buttons() == ["Atualizar", "Depois"])
	PedroUpdate.set_auto(true)
	u.hide_banner()

	# --- Linux: igual ao Windows (executável + .so), e o novo pode rodar
	var lexe := tmp.path_join("PedroOS.x86_64")
	var lf := FileAccess.open(lexe, FileAccess.WRITE)
	lf.store_string("velho")
	lf.close()
	var so := tmp.path_join("libwebrtc_native.linux.template_release.x86_64.so")
	DirAccess.remove_absolute(so)
	u.platform = "linux"
	u.exe_path = lexe
	u.state = "parado"
	_manifest(PedroUpdate.CODE + 1, sha)
	u.check()
	await _wait_state(u, ["pronto", "erro"])
	_ok("Linux: baixa e instala sozinho (%s)" % u.message, u.state == "pronto")
	_ok("Linux: PedroOS.x86_64 trocado", FileAccess.get_file_as_bytes(lexe) == new_exe)
	_ok("Linux: a .so do plugin veio junto", FileAccess.get_file_as_string(so) == "so-nova")
	_ok("Linux: o novo pode rodar (permissão de execução)", FileAccess.get_unix_permissions(lexe) & FileAccess.UNIX_EXECUTE_OWNER != 0)
	u.cleanup_old()
	_ok("Linux: próximo início apaga o .old", not FileAccess.file_exists(lexe + ".old"))
	u.hide_banner()
	u.exe_path = exe

	# --- Windows de 32 bits (computador antigo): usa a entrada "windows32"
	f = FileAccess.open(exe, FileAccess.WRITE)
	f.store_string("velho32")
	f.close()
	u.platform = "windows32"
	u.state = "parado"
	_manifest(PedroUpdate.CODE + 1, sha)
	u.check()
	await _wait_state(u, ["pronto", "erro"])
	_ok("32 bits: atualiza pelo zip de 32 bits (%s)" % u.message, u.state == "pronto" and FileAccess.get_file_as_bytes(exe) == new_exe)
	u.hide_banner()
	u.cleanup_old()

	# --- Android: avisa com o botão de baixar
	u.platform = "android"
	u.state = "parado"
	u.check()
	await _wait_state(u, ["disponivel", "erro"])
	_ok("Android: aviso com Baixar e instalar", u.state == "disponivel" and u.banner_buttons() == ["Baixar e instalar", "Depois"] and u.banner_text().contains("9.9"))
	u.hide_banner()

	# --- sem internet
	u.manifest_url = "http://127.0.0.1:8799/versao.json"
	u.state = "parado"
	u.check(true)
	await _wait_state(u, ["erro"])
	_ok("sem conexão: erro com aviso (%s)" % u.message, u.state == "erro" and u.banner_text() != "")

	PedroUpdate.set_auto(saved_auto)
	OS.kill(srv_pid)
	for n in ["PedroOS.exe", "PedroOS.exe.old", "PedroOS-windows.zip", "versao.json", "PedroOS.x86_64", "PedroOS.x86_64.old",
			"PedroOS-linux.zip", "libwebrtc_native.linux.template_release.x86_64.so", "libwebrtc_native.linux.template_release.x86_64.so.old"]:
		DirAccess.remove_absolute(tmp.path_join(n))
	print("RESULT fails=", fails)
	quit(1 if fails else 0)
