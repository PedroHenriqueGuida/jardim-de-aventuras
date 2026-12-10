class_name PedroUpdate
extends Node
## Atualização automática do PedroOS instalado (APK do Android e .exe do Windows).
##
## De tempos em tempos (6 s depois de ligar e a cada 6 h) lê o versao.json
## publicado no GitHub Pages da PedroStore. Se houver versão mais nova:
##  - Windows: baixa o .zip sozinho, confere o sha256, troca o PedroOS.exe e as .dll
##    (o Windows deixa renomear o .exe que está rodando: o velho vira .old e é
##    apagado no próximo início) e pergunta se quer reiniciar agora.
##  - Android: o sistema não deixa um app se instalar sozinho; aparece o aviso
##    com "Baixar e instalar", que abre o APK no navegador; ao tocar no download
##    o Android pede para confirmar a instalação (por cima, mantendo os dados).
## A versão Web já se atualiza sozinha (service worker) e no editor nada roda.

signal state_changed

const VERSION := "1.65"
const CODE := 66
const MANIFEST_URL := "https://pedrohenriqueguida.github.io/PedroStore/versao.json"
const CHECK_EVERY := 6.0 * 3600.0
const FIRST_CHECK := 6.0
const ZIP_PATH := "user://atualizacao.zip"

var desktop
## parado, procurando, atualizado, disponivel, baixando, pronto, erro
var state := "parado"
var message := ""
var info := {}           ## o versao.json lido
var manifest_url := MANIFEST_URL
## "android" | "windows" | "linux" | "windows32" | "linux32" | "" (testes trocam).
## 32 = versão de 32 bits, para computadores antigos sem SSE4.2: atualiza com
## o zip de 32 bits (a chave do versao.json é a mesma).
var platform := ""
var exe_path := ""       ## o PedroOS.exe que está rodando (testes trocam)
var allow_dev := false   ## testes: roda mesmo fora do app exportado
var _http: HTTPRequest
var _dl: HTTPRequest
var _timer := 0.0
var _manual := false
var banner: PanelContainer
var _banner_label: Label
var _banner_buttons: HBoxContainer


static func platform_key() -> String:
	match OS.get_name():
		"Android":
			return "android"
		"Windows":
			return "windows32" if Engine.get_architecture_name() == "x86_32" else "windows"
		"Linux":
			return "linux32" if Engine.get_architecture_name() == "x86_32" else "linux"
	return ""


## Computador (Windows ou Linux): baixa o zip e troca o executável sozinho.
func desktop_platform() -> bool:
	return platform.begins_with("windows") or platform.begins_with("linux")


## Do zip, o executável e as bibliotecas que vão ao lado dele (plugin WebRTC).
func _is_exe(f: String) -> bool:
	f = f.to_lower()
	return f.ends_with(".exe") if platform.begins_with("windows") else (f.ends_with(".x86_64") or f.ends_with(".x86_32")) and not f.ends_with(".so")


func _is_lib(f: String) -> bool:
	f = f.to_lower()
	return f.ends_with(".dll") if platform.begins_with("windows") else f.ends_with(".so")


func _ready() -> void:
	if platform == "":
		platform = platform_key()
	if exe_path == "":
		exe_path = OS.get_executable_path()
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	_http.request_completed.connect(_on_manifest)
	add_child(_http)
	_dl = HTTPRequest.new()
	_dl.request_completed.connect(_on_downloaded)
	add_child(_dl)
	_timer = CHECK_EVERY - FIRST_CHECK
	cleanup_old()


func supported() -> bool:
	return platform != "" and (OS.has_feature("template") or allow_dev)


static func auto() -> bool:
	return bool(PedroSettings.get_value("atualizacao", "auto", true))


static func set_auto(on: bool) -> void:
	PedroSettings.set_value("atualizacao", "auto", on)


func _process(delta: float) -> void:
	if state == "baixando" and _dl.get_body_size() > 0:
		var k := float(_dl.get_downloaded_bytes()) / _dl.get_body_size()
		var txt := "Baixando PedroOS %s... %d%%" % [info.get("versao", "?"), int(k * 100.0)]
		if _banner_label and banner.visible and _banner_label.text != txt:
			_banner_label.text = txt
	if not supported() or not auto():
		return
	_timer += delta
	if _timer >= CHECK_EVERY:
		_timer = 0.0
		if state in ["parado", "atualizado", "erro"]:
			check()


## Lê o versao.json. `manual` = pedido pelo menu (mostra o resultado mesmo sem novidade).
func check(manual := false) -> void:
	_manual = manual
	if not supported():
		if manual:
			show_banner("Versão %s. %s" % [VERSION, "A versão Web se atualiza sozinha." if PedroWeb.is_web() else "Atualização automática só no app instalado (Android e Windows)."], [["OK", hide_banner]])
		return
	if state in ["procurando", "baixando"]:
		return
	_set_state("procurando", "Procurando atualização...")
	if manual:
		show_banner(message, [])
	_http.cancel_request()
	var err := _http.request("%s?t=%d" % [manifest_url, int(Time.get_unix_time_from_system())])
	if err != OK:
		_fail("Sem conexão para procurar atualização.")


func _on_manifest(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("Não deu para procurar atualização (sem internet?).")
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		_fail("Resposta estranha do servidor de atualização.")
		return
	apply_manifest(data)


## Decide o que fazer com o versao.json (separado para os testes).
func apply_manifest(data: Dictionary) -> void:
	info = data
	var entry: Dictionary = data.get(platform, {})
	var new_code := int(entry.get("codigo", data.get("codigo", 0)))
	if entry.is_empty() or new_code <= CODE:
		_set_state("atualizado", "O PedroOS está atualizado (versão %s)." % VERSION)
		if _manual:
			show_banner(message, [["OK", hide_banner]])
		else:
			hide_banner()
		return
	var v: String = data.get("versao", "?")
	var notes: String = data.get("notas", "")
	_set_state("disponivel", "PedroOS %s disponível%s" % [v, (": " + notes) if notes != "" else "."])
	if desktop_platform():
		if auto() or _manual:
			download()
		else:
			show_banner(message, [["Atualizar", download], ["Depois", hide_banner]])
	else:
		show_banner(message, [["Baixar e instalar", open_android_download], ["Depois", hide_banner]])
		PedroAudio.play_event("aviso")


func open_android_download() -> void:
	var url: String = info.get("android", {}).get("url", "")
	if url == "":
		return
	OS.shell_open(url)
	show_banner("Quando o download terminar, toque nele para instalar (os seus dados ficam).", [["OK", hide_banner]])


# ---------------------------------------------------------------- Windows e Linux

func download() -> void:
	var entry: Dictionary = info.get(platform, {})
	var url: String = entry.get("url", "")
	if url == "":
		_fail("Atualização sem endereço.")
		return
	_set_state("baixando", "Baixando PedroOS %s..." % info.get("versao", "?"))
	show_banner(message, [["Depois", hide_banner]])
	_dl.cancel_request()
	_dl.download_file = ZIP_PATH
	if _dl.request(url) != OK:
		_fail("Não deu para baixar a atualização.")


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("O download da atualização falhou.")
		return
	install_windows(ZIP_PATH, info.get(platform, {}).get("sha256", ""))


## Troca o executável (PedroOS.exe no Windows, PedroOS.x86_64 no Linux) e as
## bibliotecas que vêm junto (.dll / .so do plugin WebRTC) pelos de dentro do
## zip. Devolve true se deu certo.
func install_windows(zip_path: String, sha := "") -> bool:
	var abs_zip := ProjectSettings.globalize_path(zip_path)
	if sha != "" and FileAccess.get_sha256(abs_zip) != sha:
		_fail("A atualização chegou estragada (sha256 diferente).")
		return false
	var z := ZIPReader.new()
	if z.open(abs_zip) != OK:
		_fail("Não deu para abrir o zip da atualização.")
		return false
	var exe_name := ""
	var extras := {}   # nome -> bytes (só arquivos soltos, ao lado do .exe)
	for f in z.get_files():
		if f.ends_with("/") or "/" in f or ".." in f:
			continue
		if _is_exe(f):
			if exe_name == "":
				exe_name = f
		elif _is_lib(f):
			extras[f] = z.read_file(f)
	var bytes := z.read_file(exe_name) if exe_name != "" else PackedByteArray()
	z.close()
	if bytes.size() < 1024:
		_fail("O zip da atualização não tem o PedroOS.")
		return false
	var dir := exe_path.get_base_dir()
	# primeiro as .dll (o Windows deixa renomear a que está em uso: vira .old)
	for name in extras:
		if not _replace_file(dir.path_join(name), extras[name]):
			_fail("Não deu para gravar %s (está numa pasta protegida?)." % name)
			return false
	if not _replace_file(exe_path, bytes):
		_fail("Sem permissão para trocar o PedroOS (está numa pasta protegida?).")
		return false
	if platform.begins_with("linux"):   # no Linux o arquivo novo precisa poder rodar
		FileAccess.set_unix_permissions(exe_path, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER
			| FileAccess.UNIX_EXECUTE_OWNER | FileAccess.UNIX_READ_GROUP | FileAccess.UNIX_EXECUTE_GROUP
			| FileAccess.UNIX_READ_OTHER | FileAccess.UNIX_EXECUTE_OTHER)
	DirAccess.remove_absolute(abs_zip)
	_set_state("pronto", "PedroOS %s instalado. Reiniciar agora?" % info.get("versao", "?"))
	show_banner(message, [["Reiniciar agora", restart], ["Depois", hide_banner]])
	PedroAudio.play_event("instalar")
	return true


## Grava `bytes` em `path`; se já existe, o antigo vira path.old (apagado no
## início seguinte). Se der errado, volta o antigo.
func _replace_file(path: String, bytes: PackedByteArray) -> bool:
	var old := path + ".old"
	var had := FileAccess.file_exists(path)
	if had:
		if FileAccess.file_exists(old):
			DirAccess.remove_absolute(old)
		if DirAccess.rename_absolute(path, old) != OK:
			return false
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		if had:
			DirAccess.rename_absolute(old, path)
		return false
	f.store_buffer(bytes)
	f.close()
	return true


## O .exe velho (renomeado na atualização) é apagado no início seguinte.
func cleanup_old() -> void:
	if not desktop_platform() or exe_path == "":
		return
	var dir := exe_path.get_base_dir()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".old") and (_is_exe(f.get_basename()) or _is_lib(f.get_basename())):
			DirAccess.remove_absolute(dir.path_join(f))


func restart() -> void:
	if desktop and desktop.has_method("save_session"):
		desktop.save_session()
	OS.create_process(exe_path, [])
	get_tree().quit()


# ---------------------------------------------------------------- aviso na tela

func _set_state(s: String, msg: String) -> void:
	state = s
	message = msg
	state_changed.emit()


func _fail(msg: String) -> void:
	_set_state("erro", msg)
	if _manual or banner and banner.visible:
		show_banner(msg, [["OK", hide_banner]])


func show_banner(text: String, buttons: Array) -> void:
	if banner == null:
		_build_banner()
	_banner_label.text = text
	for c in _banner_buttons.get_children():
		c.queue_free()
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(b[1])
		_banner_buttons.add_child(btn)
	_banner_buttons.visible = not buttons.is_empty()
	banner.visible = true
	banner.reset_size()
	_place_banner()


func hide_banner() -> void:
	if banner:
		banner.visible = false


func banner_text() -> String:
	return _banner_label.text if banner and banner.visible else ""


func banner_buttons() -> Array:
	var out := []
	if banner and banner.visible:
		for c in _banner_buttons.get_children():
			if not c.is_queued_for_deletion():
				out.append(c.text)
	return out


func press(label: String) -> void:
	for c in _banner_buttons.get_children():
		if c.text == label and not c.is_queued_for_deletion():
			c.pressed.emit()
			return


func _build_banner() -> void:
	banner = PanelContainer.new()
	banner.name = "AvisoAtualizacao"
	banner.z_index = 50
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.96)
	sb.border_color = Color(0.45, 0.75, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	banner.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	banner.add_child(box)
	_banner_label = Label.new()
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_label.custom_minimum_size = Vector2(320, 0)
	box.add_child(_banner_label)
	_banner_buttons = HBoxContainer.new()
	_banner_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_buttons.add_theme_constant_override("separation", 10)
	box.add_child(_banner_buttons)
	var host: Node = desktop if desktop else self
	host.add_child(banner)
	if host.has_signal("resized"):
		host.resized.connect(_place_banner)


func _place_banner() -> void:
	if banner == null or not banner.is_inside_tree():
		return
	var host = banner.get_parent()
	var w: float = host.size.x if host is Control else 800.0
	banner.position = Vector2((w - banner.size.x) / 2.0, 12.0)
