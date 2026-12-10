class_name PedroPlacar
extends Node
## Placar dos melhores pilotos da Nave Espacial.
## Sempre guarda um placar local (PedroSettings). Se SUPABASE_URL e
## SUPABASE_KEY estiverem preenchidos, também lê e grava no banco online
## (tabela `placar` no Supabase; o SQL está em docs/placar_supabase.sql).
## A chave "anon" do Supabase é pública de propósito: quem protege o banco são
## as regras (RLS) — o jogo só consegue inserir e ler, nunca apagar ou editar.

signal updated(rows: Array, online: bool)

const SUPABASE_URL := "https://zuwkewqsezxbasvnmgfu.supabase.co"
const SUPABASE_KEY := "sb_publishable_JYyItmbUM7UztAVgcNQpZg_cFSxhv4F"   ## chave pública (publishable)
const TOP := 10
const MAX_NAME := 12

var rows: Array = []      ## [{nome, pontos, fase}] já ordenado
var online := false
var busy := false
var _get: HTTPRequest
var _post: HTTPRequest


static func is_configured() -> bool:
	# nos testes automáticos (headless) nunca fala com o banco de verdade
	# Jardim de Aventuras: ainda sem tabela própria no banco; não mistura com o placar da Nave
	return false


static func pilot_name() -> String:
	var n: String = str(PedroSettings.get_value("nave", "piloto", ""))
	return PedroEdition.safe_name(n) if n.strip_edges() != "" else "Piloto"


static func set_pilot_name(n: String) -> void:
	PedroSettings.set_value("nave", "piloto", clean_name(n))


static func clean_name(n: String) -> String:
	n = n.strip_edges().replace("\n", " ")
	return PedroEdition.safe_name(n.substr(0, MAX_NAME)) if n != "" else "Piloto"


static func local_rows() -> Array:
	var r: Array = PedroSettings.get_value("nave", "placar_local", [])
	return r.duplicate(true)


## Guarda no placar local (só os TOP melhores). Devolve a posição (1..TOP) ou 0.
static func add_local(entry: Dictionary) -> int:
	var r := local_rows()
	r.append(entry)
	r.sort_custom(func(a, b): return int(a.pontos) > int(b.pontos))
	var pos := r.find(entry) + 1
	r.resize(mini(r.size(), TOP))
	PedroSettings.set_value("nave", "placar_local", r)
	return pos if pos <= TOP else 0


func _ready() -> void:
	_get = HTTPRequest.new()
	_get.timeout = 8.0
	_get.request_completed.connect(_on_get)
	add_child(_get)
	_post = HTTPRequest.new()
	_post.timeout = 8.0
	_post.request_completed.connect(_on_post)
	add_child(_post)
	rows = local_rows()


func _headers() -> PackedStringArray:
	return PackedStringArray(["apikey: " + SUPABASE_KEY, "Authorization: Bearer " + SUPABASE_KEY,
		"Content-Type: application/json"])


## Atualiza a tabela: mostra o local na hora e, se tiver banco, busca o online.
func refresh() -> void:
	rows = local_rows()
	online = false
	updated.emit(rows, false)
	if not is_configured() or busy:
		return
	busy = true
	var url := SUPABASE_URL + "/rest/v1/placar?select=nome,pontos,fase&order=pontos.desc&limit=%d" % TOP
	if _get.request(url, _headers()) != OK:
		busy = false


func _on_get(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if data is Array:
		rows = data
		for r in rows:
			if r is Dictionary and r.has("nome"):
				r.nome = PedroEdition.safe_name(str(r.nome))
		online = true
		updated.emit(rows, true)


## Fim de uma partida: guarda local e manda para o banco. Devolve a posição local.
func submit(points: int, fase: String) -> int:
	if points <= 0:
		return 0
	var entry := {"nome": pilot_name(), "pontos": points, "fase": fase.substr(0, 40)}
	var pos := add_local(entry)
	if is_configured():
		var body := entry.duplicate()
		body["versao"] = PedroUpdate.VERSION
		var h := _headers()
		h.append("Prefer: return=minimal")
		_post.request(SUPABASE_URL + "/rest/v1/placar", h, HTTPClient.METHOD_POST, JSON.stringify(body))
	else:
		refresh()
	return pos


func _on_post(_result: int, _code: int, _h: PackedStringArray, _body: PackedByteArray) -> void:
	refresh()
