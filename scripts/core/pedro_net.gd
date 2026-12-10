class_name PedroNet
extends Node
## NETWORK — rede local do PedroOS (documento mestre, seção 15).
##
## - Descoberta: cada PedroOS anuncia "hello" por broadcast UDP na rede local.
##   Também dá para conectar digitando o IP (útil quando o broadcast é bloqueado).
## - Ligação: um PedroOS pede para ficar de um lado do outro (esquerda, direita,
##   cima, baixo). O outro precisa ACEITAR. Sem aceite, nada atravessa.
## - Objetos: o que sai pela borda ligada (tiros, asteroides) é enviado e
##   reaparece na borda oposta do outro desktop.
## - Segurança: só aceita objetos de quem está ligado, valida tudo, limita a
##   quantidade por segundo e o tamanho das mensagens. Nada chega aos apps
##   além de corpos do World (que respeitam NONE/LOCAL/WORLD normalmente).

const BASE_PORT := 47800
const PORT_RANGE := 4
const HELLO_EVERY := 2.0
const PEER_TIMEOUT := 7.0
const MAX_PACKET := 1024
const MAX_OBJ_PER_SEC := 40
const MAX_SPEED := 2000.0
const KINDS := ["bullet", "rock"]
const OPPOSITE := {"left": "right", "right": "left", "top": "bottom", "bottom": "top"}
const SIDE_NAMES := {"left": "esquerda", "right": "direita", "top": "cima", "bottom": "baixo"}

signal peers_changed
signal link_requested(peer_id: String, side: String)   ## side = de que lado DESTE desktop o outro ficaria
signal linked(peer_id: String, side: String)   ## ligação confirmada dos dois lados
signal object_received(kind: String, edge: String, f: float, vel: Vector2, extra: Dictionary)
## Jogo em dupla (PedroCoop): mensagens "coop_*" de PedroOS conhecidos.
signal coop_message(peer_id: String, msg: Dictionary)

const COOP_MAX_PACKET := 60000   ## a "foto" da missão (binária, compactada)
const COOP_TAG := 67             ## primeiro byte "C" = pacote binário do coop

var my_id := ""
var my_name := ""
var port := 0
var peers := {}     ## id -> {name, ip, port, seen, side ("" = não ligado), out_side (pedido enviado)}
var pending := {}   ## id -> side (pedidos recebidos esperando aceite)
var _udp := PacketPeerUDP.new()
var _hello_t := 0.0
var _rate := {}     ## id -> {"t0", "n"}


func _ready() -> void:
	my_id = PedroSettings.get_value("rede", "id", "")
	if my_id == "":
		my_id = "%08x%08x" % [randi(), randi()]
		PedroSettings.set_value("rede", "id", my_id)
	my_name = PedroSettings.get_value("rede", "nome", "PedroOS-%s-%03d" % [OS.get_name(), randi() % 1000])
	PedroSettings.set_value("rede", "nome", my_name)


## Abre a porta UDP (tenta BASE_PORT..BASE_PORT+3). Devolve true se conseguiu.
func start(preferred := -1) -> bool:
	var ports := [preferred] if preferred > 0 else range(BASE_PORT, BASE_PORT + PORT_RANGE)
	for p in ports:
		if _udp.bind(p, "*") == OK:
			port = p
			_udp.set_broadcast_enabled(true)
			broadcast_hello()
			return true
	return false


func is_running() -> bool:
	return port != 0


func _exit_tree() -> void:
	for id in peers:
		if peers[id].side != "":
			_send(id, {"t": "unlink"})
	_udp.close()


## IPs desta máquina na rede local (para mostrar no app Rede).
static func local_ips() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


# ================================================================ envio

func _send_to(ip: String, p: int, msg: Dictionary) -> void:
	if not is_running():
		return
	msg["id"] = my_id
	var data := JSON.stringify(msg).to_utf8_buffer()
	if data.size() > MAX_PACKET:
		return
	_udp.set_dest_address(ip, p)
	_udp.put_packet(data)


func _send(peer_id: String, msg: Dictionary) -> void:
	if peers.has(peer_id):
		_send_to(peers[peer_id].ip, peers[peer_id].port, msg)


func _hello_msg() -> Dictionary:
	return {"t": "hello", "name": my_name}


func broadcast_hello() -> void:
	for p in range(BASE_PORT, BASE_PORT + PORT_RANGE):
		_send_to("255.255.255.255", p, _hello_msg())


## Conecta digitando o IP de outro PedroOS.
func connect_ip(ip: String) -> void:
	if not ip.is_valid_ip_address():
		return
	for p in range(BASE_PORT, BASE_PORT + PORT_RANGE):
		_send_to(ip, p, _hello_msg())


# ================================================================ ligação

## Pede para o outro PedroOS ficar do lado `side` deste desktop.
func request_link(peer_id: String, side: String) -> void:
	if not peers.has(peer_id) or not OPPOSITE.has(side):
		return
	# um lado só pode ter um vizinho
	var other := peer_for_side(side)
	if other != "" and other != peer_id:
		unlink(other)
	peers[peer_id].out_side = side
	_send(peer_id, {"t": "link_req", "side": OPPOSITE[side]})   # do ponto de vista dele
	peers_changed.emit()


func accept_link(peer_id: String) -> void:
	if not pending.has(peer_id) or not peers.has(peer_id):
		return
	var side: String = pending[peer_id]
	pending.erase(peer_id)
	var other := peer_for_side(side)
	if other != "" and other != peer_id:
		unlink(other)
	peers[peer_id].side = side
	_send(peer_id, {"t": "link_ok"})
	peers_changed.emit()
	linked.emit(peer_id, side)


func refuse_link(peer_id: String) -> void:
	pending.erase(peer_id)
	_send(peer_id, {"t": "link_no"})
	peers_changed.emit()


func unlink(peer_id: String) -> void:
	if peers.has(peer_id):
		peers[peer_id].side = ""
		peers[peer_id].out_side = ""
		_send(peer_id, {"t": "unlink"})
		peers_changed.emit()


## Id do PedroOS ligado neste lado ("" se nenhum).
func peer_for_side(side: String) -> String:
	for id in peers:
		if peers[id].side == side:
			return id
	return ""


func is_online(peer_id: String) -> bool:
	return peers.has(peer_id) and Time.get_ticks_msec() / 1000.0 - peers[peer_id].seen < PEER_TIMEOUT


# ================================================================ objetos

## Manda um corpo do World que saiu pela borda `side`. f = posição ao longo da
## borda (0..1). Devolve true se havia alguém ligado ali para receber.
func send_object(side: String, kind: String, f: float, vel: Vector2, extra := {}) -> bool:
	var id := peer_for_side(side)
	if id == "" or not is_online(id):
		return false
	var msg := {"t": "obj", "kind": kind, "f": snappedf(f, 0.001), "vx": snappedf(vel.x, 0.1), "vy": snappedf(vel.y, 0.1)}
	if extra.has("r"):
		msg["r"] = snappedf(float(extra.r), 0.1)
	_send(id, msg)
	return true


## Jogo em dupla: mensagem pequena (texto JSON) ou a "foto" grande da missão
## (binary = true: var_to_bytes compactado com deflate, prefixo "C").
func send_coop(peer_id: String, msg: Dictionary, binary := false) -> void:
	if not peers.has(peer_id):
		return
	msg["id"] = my_id
	if not binary:
		msg["t"] = str(msg.get("t", "coop"))
		_send(peer_id, msg)
		return
	var raw := var_to_bytes(msg)
	var data := PackedByteArray([COOP_TAG])
	data.append_array(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	if data.size() > COOP_MAX_PACKET:
		return
	_udp.set_dest_address(peers[peer_id].ip, peers[peer_id].port)
	_udp.put_packet(data)


func _handle_coop_binary(data: PackedByteArray, ip: String) -> void:
	var raw := data.slice(1).decompress_dynamic(4 * 1024 * 1024, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty():
		return
	var msg = bytes_to_var(raw)   # sem objetos: só dados
	if typeof(msg) != TYPE_DICTIONARY or typeof(msg.get("id")) != TYPE_STRING:
		return
	var id: String = msg.id
	if id == my_id or not peers.has(id) or peers[id].ip != ip:
		return
	coop_message.emit(id, msg)


# ================================================================ recebimento

func _process(delta: float) -> void:
	if not is_running():
		return
	_hello_t += delta
	if _hello_t >= HELLO_EVERY:
		_hello_t = 0.0
		broadcast_hello()
	while _udp.get_available_packet_count() > 0:
		var data := _udp.get_packet()
		var ip := _udp.get_packet_ip()
		var p := _udp.get_packet_port()
		if data.size() > 1 and data[0] == COOP_TAG and data.size() <= COOP_MAX_PACKET:
			_handle_coop_binary(data, ip)
		elif data.size() <= MAX_PACKET:
			_handle(data.get_string_from_utf8(), ip, p)


func _handle(text: String, ip: String, p: int) -> void:
	var msg = JSON.parse_string(text)
	if typeof(msg) != TYPE_DICTIONARY or typeof(msg.get("id")) != TYPE_STRING or typeof(msg.get("t")) != TYPE_STRING:
		return
	var id: String = msg.id
	if id == my_id or id.length() > 32:
		return
	match msg.t:
		"hello":
			var is_new := not peers.has(id)
			if is_new:
				peers[id] = {"name": "", "ip": ip, "port": p, "seen": 0.0, "side": "", "out_side": ""}
			var nm = msg.get("name", "PedroOS")
			peers[id].name = str(nm).left(40)
			peers[id].ip = ip
			peers[id].port = p
			peers[id].seen = Time.get_ticks_msec() / 1000.0
			if is_new:
				_send(id, _hello_msg())   # responde direto: os dois se conhecem
				peers_changed.emit()
		"link_req":
			var side: String = str(msg.get("side", ""))
			if peers.has(id) and OPPOSITE.has(side):
				pending[id] = side
				link_requested.emit(id, side)
				peers_changed.emit()
		"link_ok":
			if peers.has(id) and peers[id].out_side != "":
				peers[id].side = peers[id].out_side
				peers[id].out_side = ""
				peers_changed.emit()
				linked.emit(id, peers[id].side)
		"link_no":
			if peers.has(id):
				peers[id].out_side = ""
				peers_changed.emit()
		"unlink":
			if peers.has(id):
				peers[id].side = ""
				peers[id].out_side = ""
				pending.erase(id)
				peers_changed.emit()
		"obj":
			_handle_object(id, msg)
		_:
			if str(msg.t).begins_with("coop") and peers.has(id):
				coop_message.emit(id, msg)


func _handle_object(id: String, msg: Dictionary) -> void:
	# só de quem está ligado, e no lado em que ele está
	if not peers.has(id) or peers[id].side == "":
		return
	if not _rate_ok(id):
		return
	var kind := str(msg.get("kind", ""))
	if not kind in KINDS:
		return
	for k in ["f", "vx", "vy"]:
		if not (msg.get(k) is float or msg.get(k) is int):
			return
	var f := clampf(float(msg.f), 0.0, 1.0)
	var vel := Vector2(float(msg.vx), float(msg.vy)).limit_length(MAX_SPEED)
	var extra := {}
	if kind == "rock":
		extra["r"] = clampf(float(msg.get("r", 16.0)), 4.0, 40.0)
	object_received.emit(kind, peers[id].side, f, vel, extra)


func _rate_ok(id: String) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var r: Dictionary = _rate.get(id, {"t0": now, "n": 0})
	if now - r.t0 >= 1.0:
		r = {"t0": now, "n": 0}
	r.n += 1
	_rate[id] = r
	return r.n <= MAX_OBJ_PER_SEC
