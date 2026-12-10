extends SceneTree
## Preparação para o APK: nomes "content://" do seletor do Android, tipo descoberto
## pelo conteúdo quando o nome não tem extensão, e recusa de tipo errado.

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _ok(name: String, cond: bool) -> void:
	if not cond: fails += 1
	print(("PASS " if cond else "FAIL ") + name)

func _run() -> void:
	_ok("nome de content:// com pasta", PedroFS.device_name("content://com.android.externalstorage.documents/document/primary%3ADownload%2Fminha%20m%C3%BAsica.mp3") == "minha música.mp3")
	_ok("nome de content:// sem nome", PedroFS.device_name("content://com.android.providers.media.documents/document/image%3A1234") == "1234")
	_ok("caminho comum continua igual", PedroFS.device_name("/sdcard/Download/foto.png") == "foto.png")
	var media := ProjectSettings.globalize_path("res://tests/media/")
	var expect := {"png": "png", "jpg": "jpg", "svg": "svg", "mp3": "mp3", "ogg": "ogg", "wav": "wav"}
	for f in DirAccess.get_files_at(media):
		var e := f.get_extension().to_lower()
		if expect.has(e):
			_ok("reconhece %s pelo conteúdo" % f, PedroFS.sniff_ext(FileAccess.get_file_as_bytes(media + f)) == expect[e])
	# arquivo sem extensão (como vem do Android)
	var tmp := OS.get_temp_dir().path_join("1234")
	var src := ""
	for f in DirAccess.get_files_at(media):
		if f.get_extension() == "png":
			src = media + f
	var fa := FileAccess.open(tmp, FileAccess.WRITE)
	fa.store_buffer(FileAccess.get_file_as_bytes(src))
	fa.close()
	var dest := PedroFS.import_external(tmp, "/Imagens", PackedStringArray(["png", "jpg"]))
	_ok("importa sem extensão e dá a certa (%s)" % dest, dest.begins_with("/Imagens/1234") and dest.ends_with(".png"))
	_ok("recusa tipo que o app não abre", PedroFS.import_external(tmp, "/Música", PackedStringArray(["mp3", "ogg", "wav"])) == "")
	_ok("sem lista aceita qualquer coisa", PedroFS.import_external(tmp, "/Documentos") != "")
	PedroFS.remove(dest)
	# bytes vindos do seletor do navegador (versão Web)
	var d2 := PedroFS.import_bytes("foto do celular", FileAccess.get_file_as_bytes(src), "/Imagens", PackedStringArray(["png", "jpg"]))
	_ok("import_bytes (navegador): nome sem extensão ganha .png", d2 == "/Imagens/foto do celular.png")
	_ok("import_bytes recusa vazio", PedroFS.import_bytes("x.png", PackedByteArray(), "/Imagens") == "")
	PedroFS.remove(d2)
	_ok("fora do navegador não abre seletor web", not PedroWeb.pick_files("image/*", true, func(_a, _b): pass, func(_c): pass))
	for f in PedroFS.list("/Documentos"):
		if f.name.begins_with("1234"):
			PedroFS.remove("/Documentos/" + f.name)
	print("RESULT fails=", fails)
	quit()
