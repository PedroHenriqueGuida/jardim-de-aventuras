class_name PedroGroups
extends RefCounted
## Grupos de fases da Nave: o Grupo 1 (de fábrica) e um por pacote de missões
## ("missoes2" = Grupo 2, ...). Serve para escolher em que grupo a sala começa
## e para baixar o grupo que falta (de quem foi chamado, ou no fim das fases).
##
## Baixar: primeiro a cópia que vem DENTRO do PedroOS (res://loja, instantâneo
## e sem internet); se esta versão do PedroOS ainda não conhece o grupo, busca
## na PedroStore pela internet.

const BASE := "base"
const STORE_INDEX := "https://raw.githubusercontent.com/PedroHenriqueGuida/PedroStore/main/index.json"
const STORE_BASE := "https://raw.githubusercontent.com/PedroHenriqueGuida/PedroStore/main/"


## [{key, nome, first (índice da 1ª fase, -1 se não instalado), count, instalado, versao}]
static func all() -> Array:
	var out: Array = [{"key": BASE, "nome": "Grupo 1", "first": 0, "count": PedroMission.LEVELS.size(),
		"instalado": true, "versao": ""}]
	var lv := PedroMission.levels()
	var seen := {}
	for i in lv.size():
		var pk = lv[i].get("pack")
		if pk == null:
			continue
		var id := str(pk.pack_info().get("id", ""))
		if seen.has(id):
			out[seen[id]].count += 1
			continue
		seen[id] = out.size()
		out.append({"key": id, "nome": short_name(str(pk.pack_info().get("nome", id))), "first": i, "count": 1,
			"instalado": true, "versao": PedroPackages.installed_version(id)})
	for k in PedroMission.known_packs():
		if not seen.has(k.id) and not k.instalado:
			out.append({"key": k.id, "nome": short_name(str(k.nome)), "first": -1, "count": 0, "instalado": false, "versao": ""})
	return out


static func short_name(nome: String) -> String:
	return nome.replace("Missões: ", "")


static func find(key: String) -> Dictionary:
	for g in all():
		if g.key == key:
			return g
	return {}


static func installed(key: String) -> bool:
	return key == BASE or AppRegistry.find(key) != null


## Índice da primeira fase do grupo (0 se não achar).
static func first_level(key: String) -> int:
	var g := find(key)
	return maxi(int(g.get("first", 0)), 0)


## Grupo de uma fase (chave).
static func of_level(lv: Dictionary) -> String:
	var pk = lv.get("pack")
	return BASE if pk == null else str(pk.pack_info().get("id", BASE))


## Índice da fase com essa id (-1 se este PedroOS não tem).
static func level_index(id: String) -> int:
	var lv := PedroMission.levels()
	for i in lv.size():
		if str(lv[i].get("id", str(i))) == id:
			return i
	return -1


## Grupos conhecidos que ainda não estão instalados (na ordem da loja).
static func missing() -> Array:
	return all().filter(func(g): return not g.instalado)


## Baixa e instala o grupo `key` (se já tem, só confirma). `host` é um nó
## qualquer da árvore (para o download pela internet). Devolve "" se deu
## certo, ou o motivo.
static func ensure(key: String, host: Node) -> String:
	if installed(key):
		return ""
	# 1) a cópia que vem dentro do PedroOS
	var e := _entry_local(key)
	if not e.is_empty():
		var r := PedroPackages.install("res://loja/" + str(e.pacote), str(e.get("sha256", "")))
		if r.ok:
			return _done(host, r)
	# 2) a PedroStore pela internet (a edição Play nunca baixa: só o que veio no app)
	if PedroEdition.play():
		return "esta versão do jogo ainda não tem o %s: atualize o app na Play Store" % short_name(str(e.get("nome", key)))
	var idx = await _get_json(STORE_INDEX, host)
	if not idx is Dictionary:
		return "sem internet para baixar o %s" % short_name(str(e.get("nome", key)))
	for a in idx.get("apps", []):
		if str(a.get("id", "")) == key:
			var path := "user://baixado_%s.pedroapp" % key.validate_filename()
			var ok = await _download(STORE_BASE + str(a.pacote), path, host)
			if not ok:
				return "não deu para baixar o %s" % short_name(str(a.get("nome", key)))
			var r2 := PedroPackages.install(path, str(a.get("sha256", "")))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			if not r2.ok:
				return "não instalou: %s" % r2.erro
			return _done(host, r2)
	return "a loja não tem esse grupo de fases"


static func _done(host: Node, r: Dictionary) -> String:
	if r.get("reiniciar", false):
		return "atualizado: reinicie o PedroOS para usar a versão nova"
	var desk = host.get_tree().root.find_child("Desktop", true, false) if host and host.is_inside_tree() else null
	if desk and desk.has_method("refresh_apps"):
		desk.refresh_apps()
	PedroAudio.play_event("instalar")
	return ""


static func _entry_local(key: String) -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://loja/index.json"))
	if data is Dictionary:
		for a in data.get("apps", []):
			if str(a.get("id", "")) == key:
				return a
	return {}


static func _get_json(url: String, host: Node):
	var h := HTTPRequest.new()
	h.timeout = 15.0
	host.add_child(h)
	if h.request(url) != OK:
		h.queue_free()
		return null
	var res: Array = await h.request_completed
	h.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return null
	return JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())


static func _download(url: String, path: String, host: Node) -> bool:
	var h := HTTPRequest.new()
	h.timeout = 60.0
	h.accept_gzip = false
	host.add_child(h)
	if h.request(url) != OK:
		h.queue_free()
		return false
	var res: Array = await h.request_completed
	h.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		return false
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(res[3])
	f.close()
	return true
