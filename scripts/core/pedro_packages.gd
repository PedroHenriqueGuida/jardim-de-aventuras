class_name PedroPackages
extends RefCounted
## Pacotes de apps do PedroOS (.pedroapp).
##
## Formato: um ZIP com
##   app.json  -> manifesto (id, nome, versao, autor, descricao, godot, principal, permissoes)
##   app.pck   -> pacote do Godot com os arquivos em res://apps/<id>/...
## O manifesto é lido ANTES de carregar qualquer código, para mostrar ao usuário
## o que o app pede. Instalado, o .pck é carregado com o sistema rodando e o app
## entra no registro (ícone no desktop, menu, canal de som).
##
## Limites do Godot (documentados para o usuário):
## - Scripts de pacotes têm o mesmo poder do sistema: a loja precisa ser curada.
## - Um pacote carregado não é "descarregado": remover/atualizar vale ao reiniciar.

const APPS_DIR := "user://apps"
const DB_PATH := "user://apps/instalados.json"
const KNOWN_PERMISSIONS := {
	"world": "ser atingido e interagir com outros apps (World)",
	"som": "tocar sons",
	"arquivos": "ler e gravar arquivos do PedroOS",
	"rede": "usar a rede",
}

static var loaded := {}   ## id -> versão carregada nesta sessão


# ================================================================ manifesto

## Lê o manifesto de um .pedroapp sem carregar código. {} se não der.
static func read_manifest(pkg_path: String) -> Dictionary:
	var z := ZIPReader.new()
	if z.open(pkg_path) != OK:
		return {}
	var files := z.get_files()
	if not "app.json" in files or not "app.pck" in files:
		z.close()
		return {}
	var m = JSON.parse_string(z.read_file("app.json").get_string_from_utf8())
	z.close()
	return m if typeof(m) == TYPE_DICTIONARY else {}


## "" se o manifesto é válido; senão, o motivo (em português, para mostrar).
static func validate(m: Dictionary) -> String:
	if m.is_empty():
		return "pacote inválido (sem app.json/app.pck)"
	var id := str(m.get("id", ""))
	var re := RegEx.create_from_string("^[a-z][a-z0-9_]{1,30}$")
	if re.search(id) == null:
		return "id inválido: use letras minúsculas, números e _"
	if AppRegistry.is_builtin(id):
		return "o id \"%s\" é de um app do sistema" % id
	if str(m.get("nome", "")).strip_edges() == "" or str(m.get("versao", "")) == "":
		return "faltam nome ou versão"
	if not str(m.get("principal", "")).begins_with("res://apps/%s/" % id):
		return "o script principal precisa ficar em res://apps/%s/" % id
	var v := Engine.get_version_info()
	var want := "%d.%d" % [v.major, v.minor]
	if str(m.get("godot", "")) != want:
		return "feito para Godot %s; este PedroOS usa %s" % [m.get("godot", "?"), want]
	for p in m.get("permissoes", []):
		if not KNOWN_PERMISSIONS.has(p):
			return "permissão desconhecida: %s" % p
	return ""


static func sha256_file(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while not f.eof_reached():
		ctx.update(f.get_buffer(65536))
	return ctx.finish().hex_encode()


# ================================================================ banco de instalados

static func db() -> Dictionary:
	if not FileAccess.file_exists(DB_PATH):
		return {"apps": {}, "remover": []}
	var d = JSON.parse_string(FileAccess.get_file_as_string(DB_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return {"apps": {}, "remover": []}
	d.merge({"apps": {}, "remover": []})
	return d


static func _save_db(d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(APPS_DIR)
	var f := FileAccess.open(DB_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d, " "))


static func installed_version(id: String) -> String:
	var d := db()
	return str(d.apps[id].manifesto.versao) if d.apps.has(id) else ""


# ================================================================ instalar / remover

## Instala um .pedroapp. `expected_sha` (da loja) confere se o arquivo é o original.
## Devolve {"ok", "erro", "id", "reiniciar"}.
static func install(pkg_path: String, expected_sha := "") -> Dictionary:
	var res := {"ok": false, "erro": "", "id": "", "reiniciar": false}
	if expected_sha != "" and sha256_file(pkg_path) != expected_sha.to_lower():
		res.erro = "o arquivo baixado não confere (sha256 diferente)"
		return res
	var m := read_manifest(pkg_path)
	var why := validate(m)
	if why != "":
		res.erro = why
		return res
	var id: String = m.id
	res.id = id
	var z := ZIPReader.new()
	z.open(pkg_path)
	var pck := z.read_file("app.pck")
	z.close()
	var dir := APPS_DIR + "/" + id
	DirAccess.make_dir_recursive_absolute(dir)
	var pck_path := "%s/%s.pck" % [dir, str(m.versao).validate_filename()]
	var f := FileAccess.open(pck_path, FileAccess.WRITE)
	if f == null:
		res.erro = "não consegui gravar o pacote"
		return res
	f.store_buffer(pck)
	f.close()

	var d := db()
	var old_pck := ""
	if d.apps.has(id):
		old_pck = d.apps[id].pck
	d.apps[id] = {"pck": pck_path, "manifesto": m}
	d.remover.erase(pck_path)
	if old_pck != "" and old_pck != pck_path:
		d.remover.append(old_pck)
	_save_db(d)

	if loaded.has(id):
		# já há uma versão carregada nesta sessão: a nova vale ao reiniciar
		res.ok = true
		res.reiniciar = loaded[id] != str(m.versao)
		if not res.reiniciar:
			AppRegistry.restore(id)
		return res
	var err := _load(id, pck_path, m)
	if err != "":
		res.erro = err
		d.apps.erase(id)
		d.remover.append(pck_path)
		_save_db(d)
		return res
	res.ok = true
	return res


## Remove: some do desktop agora; os arquivos são apagados ao reiniciar.
static func uninstall(id: String) -> bool:
	var d := db()
	if not d.apps.has(id):
		return false
	d.remover.append(d.apps[id].pck)
	d.apps.erase(id)
	_save_db(d)
	AppRegistry.unregister(id)
	return true


## Na inicialização: apaga o que ficou para remover e carrega os instalados.
static func load_all() -> Array:
	var errors := []
	var d := db()
	for p in d.remover:
		DirAccess.remove_absolute(p)
	d.remover = []
	_save_db(d)
	for id in d.apps:
		if loaded.has(id):
			AppRegistry.restore(id)
			continue
		var e: Dictionary = d.apps[id]
		var why := validate(e.manifesto)
		if why == "":
			why = _load(id, e.pck, e.manifesto)
		if why != "":
			errors.append("%s: %s" % [id, why])
	return errors


static func _load(id: String, pck_path: String, m: Dictionary) -> String:
	if not ProjectSettings.load_resource_pack(pck_path, false):
		return "o Godot não conseguiu abrir o .pck"
	var main_path: String = m.principal
	if not ResourceLoader.exists(main_path):
		return "o pacote não tem %s" % main_path
	var s = load(main_path)
	if not (s is Script) or not s.can_instantiate():
		return "o script principal não carregou"
	if not s.has_method("app_info") or str(s.app_info().get("id", "")) != id:
		return "app_info() do script precisa ter o mesmo id do manifesto"
	loaded[id] = str(m.versao)
	AppRegistry.register(s, m)
	return ""


# ================================================================ empacotar

## Monta um .pedroapp a partir de uma pasta de app (absoluta), ex.:
## .../PedroOS-App-SDK/apps/tinta  (precisa ter app.json). Usado pelos testes e
## pelo SDK. Devolve o sha256 do pacote ("" se falhou).
static func build_package(app_dir_abs: String, out_path: String) -> String:
	var m = JSON.parse_string(FileAccess.get_file_as_string(app_dir_abs.path_join("app.json")))
	if typeof(m) != TYPE_DICTIONARY:
		return ""
	var id: String = m.id
	var tmp_pck := OS.get_temp_dir().path_join("%s_%d.pck" % [id, Time.get_ticks_usec()])
	var packer := PCKPacker.new()
	if packer.pck_start(tmp_pck) != OK:
		return ""
	for rel in _walk(app_dir_abs, ""):
		if rel.ends_with(".import") or rel.ends_with(".uid") or rel == "app.json":
			continue
		packer.add_file("res://apps/%s/%s" % [id, rel], app_dir_abs.path_join(rel))
	packer.add_file("res://apps/%s/app.json" % id, app_dir_abs.path_join("app.json"))
	packer.flush()
	var zp := ZIPPacker.new()
	if zp.open(out_path) != OK:
		return ""
	zp.start_file("app.json")
	zp.write_file(JSON.stringify(m, " ").to_utf8_buffer())
	zp.close_file()
	zp.start_file("app.pck")
	zp.write_file(FileAccess.get_file_as_bytes(tmp_pck))
	zp.close_file()
	zp.close()
	DirAccess.remove_absolute(tmp_pck)
	return sha256_file(out_path)


static func _walk(root: String, rel: String) -> Array:
	var out := []
	var d := DirAccess.open(root.path_join(rel))
	if d == null:
		return out
	for f in d.get_files():
		out.append(rel.path_join(f) if rel != "" else f)
	for sub in d.get_directories():
		out.append_array(_walk(root, rel.path_join(sub) if rel != "" else sub))
	return out
