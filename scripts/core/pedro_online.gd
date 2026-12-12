class_name PedroOnline
extends Node
## "Jogar junto" pela internet.
##
## - Saguão: um canal do Supabase Realtime (WebSocket, protocolo Phoenix) onde
##   cada PedroOS aberto aparece (presença) com o nome do piloto. Os convites
##   viajam por ali também (broadcast com "to").
## - Dupla formada: os dois entram num canal só deles ("pedroos-dupla-A-B") e
##   tentam ligar DIRETO com WebRTC (o canal da dupla serve de sinalização).
##   Ligou: o jogo vai pelo WebRTC (rápido, não gasta a cota do Supabase).
##   Não ligou (ou o app não tem o plugin WebRTC): o próprio canal da dupla
##   serve de ponte (mais lento: fotos ~8/s, comandos ~12/s).
## - Mesma interface do PedroNet para o PedroCoop: peers, send_coop() e o
##   sinal coop_message. Os ids daqui começam com "web:".

signal peers_changed
signal coop_message(peer_id: String, msg: Dictionary)
signal link_changed(peer_id: String, mode: String)   ## "direto" | "ponte" | ""

const PREFIX := "web:"
const LOBBY := "jardim-de-aventuras"
const HEARTBEAT := 25.0
const RECONNECT := [2.0, 5.0, 10.0, 30.0]
const RTC_WAIT := 8.0            ## sem WebRTC aberto até aqui: usa a ponte
const RELAY_SNAP_EVERY := 0.12   ## ponte: fotos ~8/s
const RELAY_INPUT_EVERY := 0.08  ## ponte: comandos ~12/s
const STUN := [{"urls": ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302"]}]
const TAG_BIN := 66   ## "B": foto binária pelo WebRTC
const TAG_JSON := 74  ## "J": mensagem de texto pelo WebRTC

var my_id := ""          ## igual ao id do PedroNet (para juntar com o Wi-Fi)
var peers := {}          ## "web:<id>" -> {name, dev, rtc, plat}
var _ws := WebSocketPeer.new()
var _state := "off"      ## off | connecting | open
var _ref := 0
var _hb_t := 0.0
var _retry_t := 0.0
var _retries := 0
var _joined := {}        ## topic -> true quando o join foi aceito
var _join_refs := {}     ## topic -> join_ref
var _pending_out: Array = []   ## mensagens esperando o socket abrir
var _wanted := false
var _debug := OS.get_environment("ONLINE_DEBUG") != ""   ## imprime o protocolo (testes)
var server_override := ""   ## só para testes (ex.: ws://127.0.0.1:8765)
## Dupla ativa (só uma por vez).
## Ligações ativas (sala: o anfitrião tem uma por convidado):
## peer -> {peer, topic, pc, ctl, game, rtc_t, mode, offerer, offered, last_snap_t, last_in_t}
var _links := {}
var _room := 0           ## sala aberta (quantos) avisada na presença
var _room_code := ""     ## código da sala (quem tem o código entra sem pedir)
var _room_group := ""    ## e o grupo de fases dela (chave, nome)
var _room_gname := ""


func _ready() -> void:
	my_id = PedroSettings.get_value("rede", "id", "")
	if my_id == "":
		my_id = "%08x%08x" % [randi(), randi()]
		PedroSettings.set_value("rede", "id", my_id)


## O WebRTC funciona aqui? No navegador sempre; no app só com o plugin.
static var _rtc_ok := -1
static func rtc_available() -> bool:
	if _rtc_ok == -1:
		if OS.has_feature("web"):
			_rtc_ok = 1
		else:
			# no app o WebRTC vem do plugin (GDExtension "webrtc"); sem ele, só a ponte
			_rtc_ok = 0
			for e in GDExtensionManager.get_loaded_extensions():
				if "webrtc" in str(e).to_lower():
					_rtc_ok = 1
	return _rtc_ok == 1


func is_connected_online() -> bool:
	return _state == "open" and _joined.has(_topic(LOBBY))


## Liga no saguão (fica tentando reconectar sozinho).
func start() -> void:
	if PedroPlacar.SUPABASE_URL == "" or PedroPlacar.SUPABASE_KEY == "":
		return
	_wanted = true
	if _state == "off":
		_connect()


func stop() -> void:
	_wanted = false
	close_link()
	_room = 0
	_ws.close()
	_state = "off"
	_joined.clear()
	if not peers.is_empty():
		peers.clear()
		peers_changed.emit()


func _connect() -> void:
	var host := PedroPlacar.SUPABASE_URL.replace("https://", "wss://")
	if server_override != "":
		host = server_override
	var url := "%s/realtime/v1/websocket?apikey=%s&vsn=1.0.0" % [host, PedroPlacar.SUPABASE_KEY]
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 20
	_ws.outbound_buffer_size = 1 << 20
	_ws.max_queued_packets = 4096
	if _ws.connect_to_url(url) != OK:
		_schedule_retry()
		return
	_state = "connecting"


func _schedule_retry() -> void:
	_state = "off"
	_joined.clear()
	_retry_t = RECONNECT[mini(_retries, RECONNECT.size() - 1)]
	_retries += 1
	if not peers.is_empty():
		peers.clear()
		peers_changed.emit()


func _topic(name: String) -> String:
	return "realtime:" + name


func _push(topic: String, event: String, payload: Dictionary, join_ref = null) -> void:
	_ref += 1
	var m := {"topic": topic, "event": event, "payload": payload, "ref": str(_ref)}
	if join_ref != null:
		m["join_ref"] = join_ref
	elif _join_refs.has(topic):
		m["join_ref"] = _join_refs[topic]
	if _state != "open":
		_pending_out.append(m)
		return
	if _debug:
		print(">> ", JSON.stringify(m).left(200))
	_ws.send_text(JSON.stringify(m))


func _join(name: String, presence := false) -> void:
	var topic := _topic(name)
	_ref += 1
	_join_refs[topic] = str(_ref)
	var cfg := {"broadcast": {"self": false, "ack": false}, "presence": {"key": my_id if presence else ""}, "private": false}
	var m := {"topic": topic, "event": "phx_join", "payload": {"config": cfg}, "ref": str(_ref), "join_ref": str(_ref)}
	if _state == "open":
		_ws.send_text(JSON.stringify(m))


func _leave(name: String) -> void:
	var topic := _topic(name)
	if _state == "open" and _joined.has(topic):
		_push(topic, "phx_leave", {})
	_joined.erase(topic)
	_join_refs.erase(topic)


func _track() -> void:
	_push(_topic(LOBBY), "presence", {"type": "presence", "event": "track", "payload": {
		"nome": PedroPlacar.pilot_name(), "rtc": rtc_available(), "plat": OS.get_name(), "sala": _room,
		"grupo": _room_group, "gnome": _room_gname, "code": _room_code}})


## Avisa (pela presença) que tenho uma sala aberta com `n` naves (0 = fechada).
## Só manda de novo quando muda (cada aviso conta na cota do Supabase).
func set_room(n: int, group := "", gname := "", code := "") -> void:
	if n == _room and group == _room_group and code == _room_code:
		return
	_room = n
	_room_group = group
	_room_gname = gname
	_room_code = code
	if is_connected_online():
		_track()


func _broadcast(name: String, event: String, payload: Dictionary) -> void:
	_push(_topic(name), "broadcast", {"type": "broadcast", "event": event, "payload": payload})


# ============================================================ laço

func _process(delta: float) -> void:
	if _state == "off":
		if _wanted:
			_retry_t -= delta
			if _retry_t <= 0.0:
				_connect()
		return
	_ws.poll()
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN and _state == "connecting":
		_state = "open"
		_retries = 0
		_hb_t = 0.0
		_join(LOBBY, true)
		for l in _links.values():
			_join(l.topic)
		for m in _pending_out:
			if m.topic == "phoenix" or _join_refs.has(m.topic):
				_ws.send_text(JSON.stringify(m))
		_pending_out.clear()
	elif st == WebSocketPeer.STATE_CLOSED:
		_schedule_retry()
		return
	if _state != "open":
		return
	while _ws.get_available_packet_count() > 0:
		var txt := _ws.get_packet().get_string_from_utf8()
		var m = JSON.parse_string(txt)
		if m is Dictionary:
			_on_frame(m)
	_hb_t += delta
	if _hb_t >= HEARTBEAT:
		_hb_t = 0.0
		_push("phoenix", "heartbeat", {})
	for id in _links.keys():
		if _links.has(id):
			_poll_link(_links[id], delta)


func _on_frame(m: Dictionary) -> void:
	if _debug:
		print("<< ", JSON.stringify(m).left(200))
	var topic := str(m.get("topic", ""))
	var ev := str(m.get("event", ""))
	var pl = m.get("payload", {})
	if not pl is Dictionary:
		return
	match ev:
		"phx_reply":
			if str(m.get("ref", "")) == str(_join_refs.get(topic, "-")):
				if str(pl.get("status", "")) == "ok":
					_joined[topic] = true
					if topic == _topic(LOBBY):
						_track()
					else:
						# canal particular: avisa que cheguei (a oferta WebRTC só
						# sai quando os dois estão no canal, senão ela se perde)
						for l in _links.values():
							if _topic(l.topic) == topic:
								_broadcast(l.topic, "sig", {"from": my_id, "k": "pronto"})
				else:
					push_warning("PedroOnline: entrada recusada em %s: %s" % [topic, pl])
		"presence_state":
			if topic == _topic(LOBBY):
				peers.clear()
				_presence_add(pl)
				peers_changed.emit()
		"presence_diff":
			if topic == _topic(LOBBY):
				for k in pl.get("leaves", {}):
					peers.erase(PREFIX + str(k))
				_presence_add(pl.get("joins", {}))
				peers_changed.emit()
		"broadcast":
			_on_broadcast(topic, str(pl.get("event", "")), pl.get("payload", {}))
		"phx_error", "phx_close":
			_joined.erase(topic)
			if _state == "open" and _join_refs.has(topic):
				_join(topic.trim_prefix("realtime:"), topic == _topic(LOBBY))


func _presence_add(state: Dictionary) -> void:
	for k in state:
		var key := str(k)
		if key == my_id or key == "":
			continue
		var metas = state[k].get("metas", []) if state[k] is Dictionary else []
		if metas is Array and not metas.is_empty() and metas[-1] is Dictionary:
			var meta: Dictionary = metas[-1]
			peers[PREFIX + key] = {"name": PedroPlacar.clean_name(str(meta.get("nome", "Piloto"))),
				"dev": key, "rtc": bool(meta.get("rtc", false)), "plat": str(meta.get("plat", "")),
				"sala": int(meta.get("sala", 0)), "grupo": str(meta.get("grupo", "")).left(40),
				"gnome": PedroPlacar.clean_name(str(meta.get("gnome", ""))).left(30),
				"code": PedroCoop.clean_code(str(meta.get("code", "")))}


func _on_broadcast(topic: String, event: String, p) -> void:
	if not p is Dictionary:
		return
	var from := str(p.get("from", ""))
	if from == "" or from == my_id:
		return
	if topic == _topic(LOBBY):
		if event == "msg" and str(p.get("to", "")) == my_id and p.get("m") is Dictionary:
			# o convite pode chegar antes da presença de quem chamou
			if not peers.has(PREFIX + from):
				peers[PREFIX + from] = {"name": PedroPlacar.clean_name(str(p.m.get("piloto", "Piloto"))),
					"dev": from, "rtc": bool(p.get("rtc", false)), "plat": ""}
				peers_changed.emit()
			_deliver(PREFIX + from, p.m)
		return
	var l: Dictionary = _links.get(PREFIX + from, {})
	if l.is_empty() or topic != _topic(l.topic):
		return
	match event:
		"msg":
			if p.get("m") is Dictionary:
				_deliver(l.peer, p.m)
		"snap":
			var raw := Marshalls.base64_to_raw(str(p.get("d", "")))
			_deliver_bin(l.peer, raw)
		"sig":
			_on_signal(l, p)


func _deliver(id: String, msg: Dictionary) -> void:
	var t := str(msg.get("t", ""))
	if not t.begins_with("coop"):
		return
	if t == "coop_ok":
		open_link(id, true)    # aceitaram o meu convite: abre o canal com ele
	elif t == "coop_go":
		open_link(id, false)   # o anfitrião me deixou entrar: abre o canal
	coop_message.emit(id, msg)
	if t == "coop_end" and _links.has(id):
		close_link(id)


func _deliver_bin(id: String, data: PackedByteArray) -> void:
	var raw := data.decompress_dynamic(4 * 1024 * 1024, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty():
		return
	var msg = bytes_to_var(raw)   # sem objetos: só dados
	if msg is Dictionary:
		_deliver(id, msg)


# ============================================================ envio (interface do PedroCoop)

func has_peer(id: String) -> bool:
	return peers.has(id) or _links.has(id)


## Como a ligação com `peer_id` está agora: "direto", "ponte" ou "".
## Sem `peer_id`: a primeira (convidado só tem uma).
## Há quanto tempo (s) a ligação com `peer_id` está no modo atual.
func link_age(peer_id: String) -> float:
	var l: Dictionary = _links.get(peer_id, {})
	return Time.get_ticks_msec() / 1000.0 - float(l.get("since", Time.get_ticks_msec() / 1000.0))


func link_mode(peer_id := "") -> String:
	if peer_id == "":
		return "" if _links.is_empty() else str(_links.values()[0].mode)
	return str(_links.get(peer_id, {}).get("mode", ""))


## Ligações que estão na ponte há mais de RTC_WAIT além das `limit` primeiras
## (as mais antigas ficam). O anfitrião tira essas da sala: economia da cota.
func relay_overflow(limit: int) -> Array:
	var now := Time.get_ticks_msec() / 1000.0
	var relay: Array = _links.values().filter(func(l): return l.mode == "ponte" and now - float(l.since) > RTC_WAIT)
	relay.sort_custom(func(a, b): return float(a.since) < float(b.since))
	return relay.slice(limit).map(func(l): return l.peer)


func send_coop(peer_id: String, msg: Dictionary, binary := false) -> void:
	if not peer_id.begins_with(PREFIX):
		return
	var dev := peer_id.trim_prefix(PREFIX)
	var t := str(msg.get("t", ""))
	# convite/aceite: abre (ou fecha) o canal com essa pessoa
	if t == "coop_inv" or t == "coop_join":
		close_link(peer_id)   # convite novo: nada de canal velho (vai sempre pelo saguão)
	elif t == "coop_ok":
		close_link(peer_id)
		open_link(peer_id, false)
	elif t == "coop_go":
		close_link(peer_id)
		open_link(peer_id, true)
	var l: Dictionary = _links.get(peer_id, {})
	if not l.is_empty() and l.mode == "direto":
		if binary:
			var d := PackedByteArray([TAG_BIN])
			d.append_array(var_to_bytes(msg).compress(FileAccess.COMPRESSION_DEFLATE))
			l.game.put_packet(d)
		else:
			var d2 := PackedByteArray([TAG_JSON])
			d2.append_array(JSON.stringify(msg).to_utf8_buffer())
			(l.game if t == "coop_in" else l.ctl).put_packet(d2)
	elif not l.is_empty() and _joined.has(_topic(l.topic)) and t not in ["coop_ok", "coop_go"]:
		# ponte pelo Supabase: menos fotos/comandos por segundo
		var now := Time.get_ticks_msec() / 1000.0
		if binary:
			if now - l.last_snap_t < RELAY_SNAP_EVERY:
				return
			l.last_snap_t = now
			var z := var_to_bytes(msg).compress(FileAccess.COMPRESSION_DEFLATE)
			_broadcast(l.topic, "snap", {"from": my_id, "d": Marshalls.raw_to_base64(z)})
		else:
			if t == "coop_in":
				if now - l.last_in_t < RELAY_INPUT_EVERY:
					return
				l.last_in_t = now
			_broadcast(l.topic, "msg", {"from": my_id, "m": msg})
	elif not binary and t != "coop_in":
		_broadcast(LOBBY, "msg", {"from": my_id, "to": dev, "rtc": rtc_available(), "m": msg})
	if (t == "coop_end" or t == "coop_no") and not l.is_empty():
		close_link.call_deferred(peer_id)


# ============================================================ dupla: WebRTC + ponte

## Abre o canal particular com `peer_id` (anfitrião↔convidado). Quem convida
## (ou deixa entrar) faz a oferta WebRTC (offerer=true).
func open_link(peer_id: String, offerer: bool) -> void:
	if _links.has(peer_id):
		return
	var pair := [my_id, peer_id.trim_prefix(PREFIX)]
	pair.sort()
	var l := {"peer": peer_id, "topic": "pedroos-dupla-%s-%s" % pair, "pc": null, "ctl": null, "game": null,
		"rtc_t": 0.0, "mode": "ponte", "offerer": offerer, "last_snap_t": 0.0, "last_in_t": 0.0, "offered": false,
		"since": Time.get_ticks_msec() / 1000.0}
	_links[peer_id] = l
	_join(l.topic)
	var both_rtc: bool = rtc_available() and bool(peers.get(peer_id, {}).get("rtc", false))
	if both_rtc:
		var pc := WebRTCPeerConnection.new()
		if pc.initialize({"iceServers": STUN}) == OK:
			pc.session_description_created.connect(_on_sdp.bind(peer_id))
			pc.ice_candidate_created.connect(_on_ice.bind(peer_id))
			l.ctl = pc.create_data_channel("ctl", {"negotiated": true, "id": 1})
			l.game = pc.create_data_channel("jogo", {"negotiated": true, "id": 2, "ordered": false, "maxRetransmits": 0})
			if l.ctl and l.game:
				l.ctl.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
				l.game.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
				l.pc = pc
	link_changed.emit(peer_id, "ponte")


## Fecha a ligação com `peer_id` (sem: todas).
func close_link(peer_id := "") -> void:
	var ids: Array = _links.keys() if peer_id == "" else ([peer_id] if _links.has(peer_id) else [])
	for id in ids:
		var l: Dictionary = _links[id]
		if l.pc:
			l.pc.close()
		_leave(l.topic)
		_links.erase(id)
		link_changed.emit(id, "")


func _poll_link(l: Dictionary, delta: float) -> void:
	var pc: WebRTCPeerConnection = l.pc
	if pc == null:
		return
	pc.poll()
	l.rtc_t += delta
	var open: bool = l.ctl.get_ready_state() == WebRTCDataChannel.STATE_OPEN \
		and l.game.get_ready_state() == WebRTCDataChannel.STATE_OPEN
	if open and l.mode != "direto":
		l.mode = "direto"
		link_changed.emit(l.peer, "direto")
	elif not open and l.mode == "direto":
		l.mode = "ponte"   # caiu o direto: volta para a ponte
		l.since = Time.get_ticks_msec() / 1000.0
		link_changed.emit(l.peer, "ponte")
	if open:
		for ch in [l.ctl, l.game]:
			while ch.get_available_packet_count() > 0:
				var d: PackedByteArray = ch.get_packet()
				if d.is_empty():
					continue
				if d[0] == TAG_BIN:
					_deliver_bin(l.peer, d.slice(1))
				elif d[0] == TAG_JSON:
					var m = JSON.parse_string(d.slice(1).get_string_from_utf8())
					if m is Dictionary:
						_deliver(l.peer, m)
				if not _links.has(l.peer):
					return   # a mensagem fechou esta ligação
	elif l.rtc_t > RTC_WAIT * 4.0 and pc.get_connection_state() == WebRTCPeerConnection.STATE_FAILED:
		pc.close()   # não deu: fica só na ponte
		l.pc = null


func _on_sdp(type: String, sdp: String, peer_id: String) -> void:
	var l: Dictionary = _links.get(peer_id, {})
	if l.is_empty() or l.pc == null:
		return
	l.pc.set_local_description(type, sdp)
	_broadcast(l.topic, "sig", {"from": my_id, "k": type, "sdp": sdp})


func _on_ice(media: String, index: int, cname: String, peer_id: String) -> void:
	var l: Dictionary = _links.get(peer_id, {})
	if l.is_empty():
		return
	_broadcast(l.topic, "sig", {"from": my_id, "k": "ice", "media": media, "i": index, "c": cname})


func _on_signal(l: Dictionary, p: Dictionary) -> void:
	var pc: WebRTCPeerConnection = l.pc
	if pc == null:
		return
	var k := str(p.get("k", ""))
	if k == "pronto":
		# o outro chegou no canal: quem oferece, oferece agora; quem responde,
		# avisa de volta (caso tenha chegado antes e o aviso dele se perdeu)
		if l.offerer and not l.offered:
			l.offered = true
			pc.create_offer()
		elif not l.offerer and not l.get("replied", false):
			l.replied = true
			_broadcast(l.topic, "sig", {"from": my_id, "k": "pronto"})
		return
	if k == "offer" or k == "answer":
		pc.set_remote_description(k, str(p.get("sdp", "")))   # oferta: a resposta sai sozinha
	elif k == "ice":
		pc.add_ice_candidate(str(p.get("media", "")), int(p.get("i", 0)), str(p.get("c", "")))
