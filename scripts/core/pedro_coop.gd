class_name PedroCoop
extends Node
## Jogo em grupo na Nave Espacial: uma SALA de até 8 naves.
##
## - Quem chama vira o ANFITRIÃO: roda a missão de verdade (inimigos, tiros,
##   colisões, pontos) e simula as naves dos convidados com os comandos deles.
## - Quem entra vira CONVIDADO: pilota a própria nave na hora (sem atraso),
##   manda posição/mira/tiro ~30×/s e recebe uma "foto" da missão 20×/s, que
##   desenha com o mesmo código do jogo (PedroMission em modo réplica).
## - Cada nave tem tudo seu: arma, escudo, inventário, bombas, vidas e pontos
##   (o anfitrião guarda os dos convidados em mission.kits). Sem vidas, vira
##   fantasminha (voa e atira, mas não acerta) até a fase seguinte.
## - Dá para entrar no meio: quem pede ("coop_join") espera o anfitrião
##   aceitar. As salas abertas aparecem na lista do "Jogar junto".
## - O campo do anfitrião é encaixado na tela do convidado sem distorcer
##   (escala única + centralizado): to_guest() / to_host().
## Dois transportes com a mesma interface: PedroNet (Wi-Fi, UDP) e PedroOnline
## (internet: WebRTC direto ou ponte pelo Supabase). O id de cada um diz qual.

signal invited(peer_id: String, name: String)          ## alguém me chamou
signal join_requested(peer_id: String, name: String)   ## (anfitrião) alguém quer entrar
signal started(role: String)                           ## "host" ou "guest"
signal joined(peer_id: String, name: String)           ## (anfitrião) entrou mais um
signal left(peer_id: String, name: String)             ## (anfitrião) alguém saiu
signal ended(reason: String)
signal status(text: String)                            ## mensagens para a tela
signal lobby_changed()                                 ## sala de espera mudou (entrou/saiu/trocou inseto)

const MAX_PLAYERS := 8
const SNAP_EVERY := 0.05     ## anfitrião → convidados: 20 fotos por segundo
const INPUT_EVERY := 0.033   ## convidado → anfitrião: ~30 comandos por segundo
const TIMEOUT := 30.0        ## sem notícias: saiu (no relógio de "acordado", ver _now). Wi-Fi ruim
                             ## às vezes some uns segundos: espera voltar em vez de acabar o jogo
const SHAKY := 2.5           ## sem notícias por isso: "conexão ruim, esperando..." (o jogo segue)
const BUSY_GRACE := 45.0     ## carregando a fase (celular lento trava uns segundos): os outros esperam até isso
const INVITE_TIMEOUT := 25.0
const ROOM_EVERY := 2.0      ## anfitrião avisa no Wi-Fi que a sala está aberta
const ROOM_FRESH := 6.0
const MAX_RELAY := 2         ## no máximo 2 pela ponte do Supabase (economia)
const HOST_ID := "anf"       ## o anfitrião nas fotos
## Cores das naves (o anfitrião é a 0; os convidados, na ordem em que entram).
const COLORS := [Color(1.0, 0.65, 0.3), Color(1.0, 0.45, 0.78), Color(0.55, 0.95, 0.4), Color(1.0, 0.92, 0.35),
	Color(0.45, 0.85, 1.0), Color(1.0, 0.4, 0.35), Color(0.75, 0.55, 1.0), Color(0.92, 0.92, 0.92)]

var world               ## PedroWorld
var net: PedroNet          ## Wi-Fi (ids normais)
var online: PedroOnline    ## internet (ids "web:...")
var role := ""          ## "", "inviting", "joining", "host", "guest"
var peer := ""          ## convidado: o anfitrião
var partner_name := ""  ## convidado: nome do anfitrião
## Anfitrião: as naves dos convidados, nas coordenadas do anfitrião.
## id -> {pos, aim, fire, cool, piloto, ci, seen_bomb, seen_tap, last_recv}
var players := {}
var rooms := {}         ## salas abertas vistas no Wi-Fi: id -> {n, piloto, grupo, gnome, t}
## Grupo de fases da sala (chave de PedroGroups: "base", "missoes2"...). O
## anfitrião escolhe no "Jogar junto"; vai no convite e no aviso de sala.
var group_key := PedroGroups.BASE
var invite_info := {}   ## convites recebidos: id -> {grupo, gnome}
## Convidado: campo do anfitrião (para encaixar) e a última foto.
var host_area := Rect2()
var last_snap := {}
var _pending := {}      ## convites que eu mandei: id -> segundos esperando
## Anfitrião: números de cada um na sala toda (passam de fase): id ("" = eu)
## -> {abates, reviveu, combos}. Vão no placar da equipe do fim.
var stats := {}
var _join_t := 0.0
var _snap_t := 0.0
var _in_t := 0.0
var _room_t := 0.0
var _relay_t := 0.0
var _last_recv := 0.0
var _events: Array = []   ## anfitrião: explosões, números, golpes a mandar na próxima foto
var _bomb_req := 0        ## convidado: bombas pedidas (contador)
var _tap_req := 0
var _wsel := [0, -1]      ## convidado: [nº do pedido, posição escolhida] (troca de arma)
var _helper_off := PedroMission.GUIDED_START   ## convidado: onde pôs o ajudante guiado (coord. do anfitrião)

# ---- sala com código (sala de espera antes de voar)
var code := ""          ## anfitrião: o código da minha sala ("" = sala antiga, por convite)
var via := "wifi"       ## como a sala liga: "wifi" (mesma rede, direto e rápido) ou "internet" (de longe)
var lobby := {}         ## convidado: o que o anfitrião mandou da sala de espera
## "Só servidor": quem criou a sala não joga (sem inseto); só cuida da partida
## (bichos, tiros, pontos) e manda tudo para os outros. Bom para um celular
## antigo que fica parado só servindo.
var server_only := false
## Fase escolhida na sala para começar (-1 = a primeira do grupo).
var start_level := -1
## A partida acabou e todos voltaram para a sala de espera (a sala continua).
signal room_back
var _ignore_snap_t := 0.0
var _backing := false   ## convidado: ignora fotos atrasadas depois de voltar para a sala
var _seek := ""         ## convidado: código que estou procurando
var _seek_t := 0.0
var _lobby_t := 0.0
const SEEK_TIMEOUT := 15.0
const CODE_WORDS := ["FLOR", "SAPO", "MEL", "LAGO", "NINHO", "TREVO", "BROTO", "FOLHA", "GOTA", "SOL", "RAIZ", "GRAMA", "ABELHA", "JOANINHA"]


func _ready() -> void:
	if net:
		net.coop_message.connect(_on_message)
	if online:
		online.coop_message.connect(_on_message)


# ============================================================ transporte

func _tx(id: String):
	return online if id.begins_with(PedroOnline.PREFIX) else net


func _send(id: String, msg: Dictionary, binary := false) -> void:
	var t = _tx(id)
	if t:
		t.send_coop(id, msg, binary)


func _has(id: String) -> bool:
	if id.begins_with(PedroOnline.PREFIX):
		return online != null and online.has_peer(id)
	return net != null and net.peers.has(id)


func _peer_name(id: String) -> String:
	if id.begins_with(PedroOnline.PREFIX):
		return str(online.peers.get(id, {}).get("name", "Piloto")) if online else "Piloto"
	return str(net.peers.get(id, {}).get("name", "PedroOS")) if net else "PedroOS"


## Código só com letras e números, maiúsculo ("flor-27 " → "FLOR27").
static func clean_code(s: String) -> String:
	var out := ""
	for ch in s.to_upper():
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out.left(12)


## Para mostrar: palavra e número separados ("FLOR27" → "FLOR 27").
static func pretty_code(c: String) -> String:
	for i in c.length():
		if c[i] >= "0" and c[i] <= "9":
			return c.left(i) + " " + c.substr(i)
	return c


## Anfitrião: abre uma sala de espera com código. Ainda não voa: quem tem o
## código entra direto; o anfitrião aperta VOAR! quando todos chegarem.
func open_room(p_via := "wifi", p_server := false) -> void:
	if active():
		return
	via = p_via
	server_only = p_server
	if server_only:
		keep_screen_on(true)
	role = "host"
	code = CODE_WORDS[randi() % CODE_WORDS.size()] + str(randi_range(10, 99))
	group_key = chosen_group()
	_last_recv = _now()
	_room_t = ROOM_EVERY   # avisa já
	status.emit("Sala aberta (%s)! Código: %s" % ["mesmo Wi-Fi" if via == "wifi" else "pela internet", pretty_code(code)])
	lobby_changed.emit()


## Anfitrião: acaba a partida e volta TODOS para a sala de espera (a sala
## continua aberta: dá para escolher outra fase e jogar de novo).
func back_to_room() -> void:
	if role != "host":
		return
	_backing = true   # já não manda fotos da fase que está acabando
	for id in players:
		_send(id, {"t": "coop_back"})
	await _back_local()
	_backing = false


func _back_local() -> void:
	last_snap = {}
	_ignore_snap_t = _now() + 3.0
	if world and world.mission != null:
		world.keep_room = true
		await world.exit_mission()
		world.keep_room = false
	last_snap = {}
	room_back.emit()
	lobby_changed.emit()


## Servidor: manda um recado escrito para todos (aparece grande na tela deles).
func send_notice(txt: String) -> bool:
	txt = PedroChat.clean(txt)
	if txt == "" or role != "host":
		return false
	for id in players:
		_send(id, {"t": "coop_aviso", "tx": txt})
	return true


## Celular servidor: pede ao navegador para não apagar a tela (apagada, o
## Android pausa a página e a partida pararia para todo mundo).
func keep_screen_on(on: bool) -> void:
	if not OS.has_feature("web"):
		return
	if on:
		JavaScriptBridge.eval("""(function(){
			if (!navigator.wakeLock) return;
			var ask = function(){ navigator.wakeLock.request('screen').then(function(l){ window.__jardimTela = l; }).catch(function(){}); };
			ask();
			if (!window.__jardimTelaOuve) { window.__jardimTelaOuve = true;
				document.addEventListener('visibilitychange', function(){ if (window.__jardimTelaQuer && document.visibilityState === 'visible') ask(); }); }
			window.__jardimTelaQuer = true;
		})()""", true)
	else:
		JavaScriptBridge.eval("window.__jardimTelaQuer = false; if (window.__jardimTela) { window.__jardimTela.release(); window.__jardimTela = null; }", true)


## Convidado: entra na sala de quem tem esse código (procura por uns segundos:
## a lista de quem está online demora um pouco para chegar).
func join_code(c: String) -> void:
	c = clean_code(c)
	if c.length() < 3 or active():
		status.emit("Digite o código da sala.")
		return
	_seek = c
	_seek_t = 0.0
	status.emit("Procurando a sala %s..." % pretty_code(c))
	_try_seek()


func _try_seek() -> bool:
	for p in available():
		if str(p.get("code", "")) == _seek and int(p.sala) > 0:
			var c := _seek
			_seek = ""
			role = "joining"
			peer = p.id
			partner_name = str(p.name)
			_join_t = 0.0
			_send(p.id, {"t": "coop_join", "piloto": PedroPlacar.pilot_name(), "code": c, "ins": InsectArt.current()})
			status.emit("Entrando na sala de %s..." % partner_name)
			return true
	return false


func seeking() -> bool:
	return _seek != ""


func cancel_seek() -> void:
	_seek = ""


## Sala de espera: está nela (ainda sem missão)?
func in_lobby() -> bool:
	return active() and (world == null or world.mission == null)


## Quem está na sala: [[nome, inseto, índice da cor, é o anfitrião, ligação]].
## Ligação (só a minha com cada um): "wifi"/"direto" (rápida), "ponte" (lenta,
## pela internet do Supabase), "" (eu mesmo / ainda ligando).
func lobby_players() -> Array:
	if role == "host":
		var out: Array = [] if server_only else [[PedroPlacar.pilot_name().left(12), InsectArt.current(), 0, true, ""]]
		for id in players:
			out.append([players[id].piloto, str(players[id].get("ins", "joaninha")), int(players[id].ci), false, link_of(id)])
		return out
	if role == "guest":
		var out2: Array = []
		for p in lobby.get("pl", []):
			var q: Array = p.duplicate()
			while q.size() < 5:
				q.append("")
			q[4] = link_of(peer) if q[3] else ""   # a minha ligação é com quem criou a sala
			out2.append(q)
		return out2
	return []


## Como estou ligado com `id`: "wifi" (rede local), "direto" (WebRTC), "ponte" ou "".
func link_of(id: String) -> String:
	if not id.begins_with(PedroOnline.PREFIX):
		return "wifi"
	if not online:
		return ""
	var m := online.link_mode(id)
	if m == "ponte" and online.link_age(id) < PedroOnline.RTC_WAIT:
		return "ligando"   # ainda tentando ligar direto
	return m


## A ligação de alguém está lenta (pela ponte) faz tempo?
func slow_link() -> bool:
	if not online:
		return false
	if role == "guest":
		return peer.begins_with(PedroOnline.PREFIX) and online.link_mode(peer) == "ponte" and online.link_age(peer) > PedroOnline.RTC_WAIT
	for id in players:
		if id.begins_with(PedroOnline.PREFIX) and online.link_mode(id) == "ponte" and online.link_age(id) > PedroOnline.RTC_WAIT:
			return true
	return false


## Quem dá para chamar agora: [{id, name, via ("wifi"|"internet"), sala (n ou 0)}].
## Quem aparece pelos dois caminhos fica só no Wi-Fi (mais rápido, sem cota).
## `sala` > 0: essa pessoa está com uma sala aberta (dá para pedir para entrar).
func available() -> Array:
	var out: Array = []
	var lan := {}
	var now := _now()
	if net and net.is_running():
		for id in net.peers:
			if net.is_online(id):
				lan[id] = true
				var r: Dictionary = rooms.get(id, {})
				var n := int(r.get("n", 0)) if now - float(r.get("t", -99.0)) < ROOM_FRESH else 0
				out.append({"id": id, "name": str(r.get("piloto", net.peers[id].name)) if n > 0 else str(net.peers[id].name), "via": "wifi", "sala": n,
					"grupo": str(r.get("grupo", PedroGroups.BASE)), "gnome": str(r.get("gnome", "Grupo 1")), "code": str(r.get("code", "")) if n > 0 else ""})
	if online:
		for id in online.peers:
			var dev := str(online.peers[id].get("dev", ""))
			if lan.has(dev):
				continue
			var op: Dictionary = online.peers[id]
			var gk := str(op.get("grupo", ""))
			out.append({"id": id, "name": str(op.name), "via": "internet", "sala": int(op.get("sala", 0)),
				"grupo": gk if gk != "" else PedroGroups.BASE, "gnome": str(op.get("gnome", "")) if gk != "" else "Grupo 1",
				"code": str(op.get("code", ""))})
	return out


func is_host() -> bool:
	return role == "host"


func is_guest() -> bool:
	return role == "guest"


func active() -> bool:
	return role == "host" or role == "guest"


## Quantas naves na sala (eu incluído). Fora de sala: 1.
func player_count() -> int:
	if role == "host":
		return players.size() + (0 if server_only else 1)
	if role == "guest":
		return maxi(int(last_snap.get("n", 2)), 2)
	return 1


func room_full() -> bool:
	return player_count() >= MAX_PLAYERS


# ============================================================ convite / entrada

## Grupo de fases escolhido para a próxima sala (lembrado nas configurações).
static func chosen_group() -> String:
	var k := str(PedroSettings.get_value("nave", "grupo_sala", PedroGroups.BASE))
	return k if PedroGroups.installed(k) else PedroGroups.BASE


static func set_chosen_group(key: String) -> void:
	PedroSettings.set_value("nave", "grupo_sala", key)


func group_name() -> String:
	return str(PedroGroups.find(group_key).get("nome", "Grupo 1"))


## Chama alguém da lista para jogar (pode chamar vários; com a missão rolando
## também: quem aceitar entra no meio).
func invite(peer_id: String) -> void:
	if not _has(peer_id) or role in ["guest", "joining"] or room_full() or players.has(peer_id):
		return
	if role == "":
		role = "inviting"
		group_key = chosen_group()
	_pending[peer_id] = 0.0
	_send(peer_id, {"t": "coop_inv", "piloto": PedroPlacar.pilot_name(), "grupo": group_key, "gnome": group_name()})
	status.emit("Chamando %s..." % _peer_name(peer_id))


## Aceita o convite de `peer_id` (vira convidado).
func accept(peer_id: String) -> void:
	if not _has(peer_id) or active():
		return
	_become_guest(peer_id)
	_send(peer_id, {"t": "coop_ok", "piloto": PedroPlacar.pilot_name()})
	started.emit("guest")


func refuse(peer_id: String) -> void:
	_send(peer_id, {"t": "coop_no"})


## Pede para entrar na sala aberta de `peer_id` (o anfitrião decide).
func ask_join(peer_id: String) -> void:
	if not _has(peer_id) or active():
		return
	role = "joining"
	peer = peer_id
	partner_name = _peer_name(peer_id)
	_join_t = 0.0
	_send(peer_id, {"t": "coop_join", "piloto": PedroPlacar.pilot_name()})
	status.emit("Pedindo para entrar na sala de %s..." % partner_name)


## Anfitrião: deixa entrar quem pediu.
func admit(peer_id: String, piloto := "") -> void:
	if role != "host" or room_full() or players.has(peer_id):
		_send(peer_id, {"t": "coop_no", "ocupado": true})
		return
	_send(peer_id, {"t": "coop_go", "piloto": PedroPlacar.pilot_name()})
	_add_player(peer_id, piloto if piloto != "" else _peer_name(peer_id))


func deny(peer_id: String) -> void:
	_send(peer_id, {"t": "coop_no"})


func _become_guest(host_id: String) -> void:
	role = "guest"
	peer = host_id
	partner_name = _peer_name(host_id)
	_last_recv = _now()
	last_snap = {}
	_bomb_req = 0
	_tap_req = 0
	_wsel = [0, -1]
	_pending.clear()


func _add_player(id: String, piloto: String) -> void:
	var used := {}
	for p in players.values():
		used[int(p.ci)] = true
	var ci := 1
	while used.has(ci) and ci < COLORS.size() - 1:
		ci += 1
	players[id] = {"pos": Vector2.INF, "aim": Vector2.UP, "fire": false, "cool": 0.0,
		"piloto": PedroPlacar.clean_name(piloto).left(12), "ci": ci, "seen_bomb": 0, "seen_tap": 0, "last_recv": _now(), "ins": "joaninha"}
	if world and world.mission != null:
		world.mission.add_player(id)
	if role == "inviting":
		role = "host"
		_last_recv = _now()
		started.emit("host")
	joined.emit(id, players[id].piloto)
	status.emit("%s entrou na sala (%d/%d)." % [players[id].piloto, player_count(), MAX_PLAYERS])
	_room_t = ROOM_EVERY   # avisa já
	_lobby_t = 1.0
	lobby_changed.emit()


## Placar da equipe: [[nome, cor (índice), pontos, abates, reviveu, combos]],
## do que fez mais pontos para o que fez menos. O anfitrião monta; o
## convidado recebe na foto ("eq") quando a fase acaba.
func team_table() -> Array:
	if role == "guest":
		return last_snap.get("eq", [])
	if role != "host" or world == null or world.mission == null:
		return []
	var m: PedroMission = world.mission
	var rows: Array = []
	var st: Dictionary = stats.get("", {})
	if not server_only:
		rows.append([PedroPlacar.pilot_name().left(12), 0, m.my_score, int(st.get("abates", 0)), int(st.get("reviveu", 0)), int(st.get("combos", 0))])
	for id in players:
		st = stats.get(id, {})
		rows.append([players[id].piloto, int(players[id].ci), int(m.kits.get(id, {}).get("my_score", 0)),
			int(st.get("abates", 0)), int(st.get("reviveu", 0)), int(st.get("combos", 0))])
	rows.sort_custom(func(a, b): return int(a[2]) > int(b[2]))
	return rows


## Destaque da missão: pontos + 150 por amigo revivido + 30 por combo.
static func mvp(rows: Array) -> int:
	var best := -1
	var bv := -1
	for i in rows.size():
		var v := int(rows[i][2]) + 150 * int(rows[i][4]) + 30 * int(rows[i][5])
		if v > bv:
			bv = v
			best = i
	return best


func stat(id: String, key: String) -> void:
	var st: Dictionary = stats.get_or_add(id, {"abates": 0, "reviveu": 0, "combos": 0})
	st[key] = int(st.get(key, 0)) + 1


func _remove_player(id: String, reason: String) -> void:
	if not players.has(id):
		return
	var nm: String = players[id].piloto
	players.erase(id)
	if online and id.begins_with(PedroOnline.PREFIX):
		online.close_link(id)
	if world and world.mission != null:
		world.mission.remove_player(id)
	left.emit(id, nm)
	status.emit(reason % nm)
	_room_t = ROOM_EVERY
	lobby_changed.emit()


## Encerra (anfitrião: a sala inteira; convidado: só eu saio).
func end(reason := "") -> void:
	if role == "":
		return
	if role == "host":
		for id in players:
			_send(id, {"t": "coop_end"})
	elif peer != "" and role in ["guest", "joining"]:
		_send(peer, {"t": "coop_end"})
	for id in _pending:
		_send(id, {"t": "coop_end"})
	_finish(reason)


func _finish(reason: String) -> void:
	var was := role
	role = ""
	# fecha os canais particulares na internet (senão o próximo convite iria
	# por um canal onde o outro já não está)
	if online:
		online.close_link()
		online.set_room(0)
	players.clear()
	_pending.clear()
	stats.clear()
	if server_only:
		keep_screen_on(false)
	server_only = false
	last_snap = {}
	lobby = {}
	code = ""
	peer = ""
	lobby_changed.emit()
	_events.clear()
	if was == "host" or was == "guest":
		ended.emit(reason)
	elif reason != "":
		status.emit(reason)


# ============================================================ mensagens

func _on_message(id: String, msg: Dictionary) -> void:
	var t := str(msg.get("t", ""))
	match t:
		"coop_inv":
			if role == "":
				invite_info[id] = {"grupo": str(msg.get("grupo", PedroGroups.BASE)).left(40),
					"gnome": PedroPlacar.clean_name(str(msg.get("gnome", "Grupo 1"))).left(30)}
				invited.emit(id, PedroPlacar.clean_name(str(msg.get("piloto", _peer_name(id)))).left(16))
			else:
				_send(id, {"t": "coop_no", "ocupado": true})
		"coop_ok":
			if _pending.has(id) and role in ["inviting", "host"]:
				_pending.erase(id)
				if room_full():
					_send(id, {"t": "coop_end"})
				else:
					_add_player(id, str(msg.get("piloto", _peer_name(id))))
		"coop_join":
			if role == "host" and not room_full() and not players.has(id):
				var nm := PedroPlacar.clean_name(str(msg.get("piloto", _peer_name(id)))).left(16)
				if code != "" and clean_code(str(msg.get("code", ""))) == code:
					admit(id, nm)   # tem o código: entra direto
					var ins := str(msg.get("ins", ""))
					if players.has(id) and ins in InsectArt.ids():
						players[id].ins = ins
				elif code != "":   # sala com código: sem o código certo não entra
					_send(id, {"t": "coop_no"})
				else:
					join_requested.emit(id, nm)
			else:
				_send(id, {"t": "coop_no", "ocupado": true})
		"coop_go":
			if role == "joining" and id == peer:
				_become_guest(id)
				started.emit("guest")
		"coop_no":
			if _pending.has(id):
				_pending.erase(id)
				status.emit("%s %s." % [_peer_name(id), "está ocupado" if msg.get("ocupado", false) else "recusou"])
				if role == "inviting" and _pending.is_empty():
					role = ""
			elif role == "joining" and id == peer:
				role = ""
				status.emit("%s %s." % [partner_name, "não pode receber agora" if msg.get("ocupado", false) else "não deixou entrar"])
		"coop_end":
			if role == "host" and players.has(id):
				_remove_player(id, "%s saiu da sala.")
			elif id == peer and role in ["guest", "joining"]:
				_finish("%s encerrou a sala." % partner_name)
			elif _pending.has(id):
				_pending.erase(id)
		"coop_in":
			if role == "host" and players.has(id):
				players[id].last_recv = _now()
				_on_input(id, msg)
		"coop_dar":
			if role == "host" and players.has(id) and world and world.mission != null:
				world.mission.give_nearest(id)
		"coop_marca":
			if role == "host" and players.has(id) and world and world.chat and (msg.get("x") is float or msg.get("x") is int):
				world.chat.on_guest_mark(id, Vector2(float(msg.x), float(msg.get("y", 0.0))))
		"coop_fala":
			if role == "host" and players.has(id) and world and world.chat:
				world.chat.on_guest_said(id, str(msg.get("txt", "")))
		"coop_aviso":   # mensagem escrita no painel do servidor
			if role == "guest" and id == peer:
				var tx := PedroChat.clean(str(msg.get("tx", "")))
				if tx != "":
					if world and world.mission != null:
						world.mission._banner(tx, "Mensagem do servidor", 4.5)
					else:
						status.emit("Servidor: " + tx)
		"coop_snap":
			if role == "guest" and id == peer:
				_last_recv = _now()
				if _now() >= _ignore_snap_t:   # (foto atrasada da fase que acabou: não entra de novo)
					last_snap = msg
		"coop_back":   # o anfitrião voltou todo mundo para a sala de espera
			if role == "guest" and id == peer:
				_last_recv = _now()
				_back_local()
		"coop_lobby":   # convidado na sala de espera: quem está e o grupo
			if role == "guest" and id == peer:
				_last_recv = _now()
				var pl: Array = []
				for p in msg.get("pl", []):
					if p is Array and p.size() >= 4:
						pl.append([PedroPlacar.clean_name(str(p[0])).left(12), str(p[1]) if str(p[1]) in InsectArt.ids() else "joaninha", int(p[2]), bool(p[3])])
				lobby = {"pl": pl, "gnome": PedroPlacar.clean_name(str(msg.get("gnome", ""))).left(30), "code": clean_code(str(msg.get("code", ""))),
					"via": "internet" if str(msg.get("via", "")) == "internet" else "wifi", "srv": msg.get("srv", false) == true,
					"sn": PedroPlacar.clean_name(str(msg.get("sn", ""))).left(12)}
				lobby_changed.emit()
		"coop_busy":   # o outro vai carregar a fase (ou acabou): espera mais por ele
			var grace := BUSY_GRACE if msg.get("on", false) == true else 0.0
			if role == "host" and players.has(id):
				players[id].last_recv = _now() + grace
			elif role == "guest" and id == peer:
				_last_recv = _now() + grace
		"coop_hi":   # anfitrião: convidado na sala de espera, com o inseto dele
			if role == "host" and players.has(id):
				players[id].last_recv = _now()
				var ins2 := str(msg.get("ins", ""))
				if ins2 in InsectArt.ids() and ins2 != str(players[id].get("ins", "")):
					players[id].ins = ins2
					lobby_changed.emit()
		"coop_room":
			rooms[id] = {"n": int(msg.get("n", 0)), "piloto": PedroPlacar.clean_name(str(msg.get("piloto", ""))).left(16), "code": clean_code(str(msg.get("code", ""))),
				"grupo": str(msg.get("grupo", PedroGroups.BASE)).left(40), "gnome": PedroPlacar.clean_name(str(msg.get("gnome", "Grupo 1"))).left(30), "t": _now()}


func _on_input(id: String, msg: Dictionary) -> void:
	for k in ["x", "y", "ax", "ay"]:
		if not (msg.get(k) is float or msg.get(k) is int):
			return
	var pl: Dictionary = players[id]
	var pos := Vector2(float(msg.x), float(msg.y))
	if world and world.mission != null:
		pos = pos.clamp(world.play_area().position, world.play_area().end)
	pl.pos = pos
	pl.aim = Vector2(float(msg.ax), float(msg.ay)).normalized()
	if pl.aim == Vector2.ZERO:
		pl.aim = Vector2.UP
	pl.fire = bool(msg.get("f", false))
	var ins := str(msg.get("ins", ""))
	if ins in InsectArt.ids():
		pl["ins"] = ins   # o inseto que ele escolheu
	pl["auto"] = bool(msg.get("af", false))
	pl["aa"] = bool(msg.get("aa", false))
	var b := int(msg.get("b", 0))
	if b > int(pl.seen_bomb):
		pl.seen_bomb = b
		if world and world.mission != null:
			var m: PedroMission = world.mission
			m.as_player(id, m.use_bomb.bind(pl.pos))   # sai das bombas DELE
	var ho = msg.get("ho", [])
	if ho is Array and ho.size() == 2 and world and world.mission != null:
		var kit2: Dictionary = world.mission.kits.get(id, {})
		if not kit2.is_empty():
			kit2["helper_off"] = Vector2(float(ho[0]), float(ho[1])).limit_length(2000.0)
	var ws = msg.get("ws", [])
	if ws is Array and ws.size() == 2 and int(ws[0]) > int(pl.get("seen_ws", 0)):
		pl["seen_ws"] = int(ws[0])
		if world and world.mission != null:
			var m2: PedroMission = world.mission
			m2.as_player(id, m2.select_weapon.bind(int(ws[1])))   # troca a arma DELE
	var tp := int(msg.get("tap", 0))
	if tp > int(pl.seen_tap):
		pl.seen_tap = tp
		if world and world.mission != null and world.mission.wants_tap():
			world.mission.on_tap()


# ============================================================ a cada quadro

func _process(delta: float) -> void:
	# relógio que só anda com o jogo "acordado": se este aparelho travou
	# (preparando a fase num celular lento), o tempo travado não conta como
	# "o outro sumiu" — as mensagens dele estavam esperando na fila
	_clock += minf(delta, 0.5)
	for id in _pending.keys():
		_pending[id] += delta
		if _pending[id] > INVITE_TIMEOUT:
			_pending.erase(id)
			status.emit("%s não respondeu." % _peer_name(id))
			if role == "inviting" and _pending.is_empty():
				role = ""
	if _seek != "":   # procurando a sala do código
		_seek_t += delta
		if not _try_seek() and _seek_t > SEEK_TIMEOUT:
			status.emit("Não achei a sala %s. Confira o código e se a sala está aberta." % pretty_code(_seek))
			_seek = ""
	if role == "joining":
		_join_t += delta
		if _join_t > INVITE_TIMEOUT:
			role = ""
			status.emit("%s não respondeu." % partner_name)
		return
	if role == "host":
		_host_tick(delta)
	elif role == "guest":
		_guest_tick(delta)


func _host_tick(delta: float) -> void:
	var now := _now()
	for id in players.keys():
		var quiet: float = now - float(players[id].last_recv)
		if quiet > TIMEOUT:
			_remove_player(id, "A conexão com %s caiu.")
		elif quiet > SHAKY and world and world.mission != null:
			# conexão ruim: o inseto dele fica parado e protegido até voltar
			players[id].fire = false
			var kit: Dictionary = world.mission.kits.get(id, {})
			if not kit.is_empty():
				kit.invuln = maxf(float(kit.get("invuln", 0.0)), 0.5)
			if not players[id].get("shaky", false):
				players[id].shaky = true
				status.emit("Conexão ruim com %s. Esperando voltar..." % players[id].piloto)
		elif players[id].get("shaky", false):
			players[id].shaky = false
			status.emit("%s voltou!" % players[id].piloto)
	# economia do Supabase: no máximo MAX_RELAY pela ponte; os outros saem
	_relay_t += delta
	if _relay_t > 1.0 and online:
		_relay_t = 0.0
		for id in online.relay_overflow(MAX_RELAY):
			if players.has(id):
				_send(id, {"t": "coop_end"})
				_remove_player(id, "%s não conseguiu ligar direto (a ponte da internet já está cheia).")
	# avisa que a sala está aberta (Wi-Fi: mensagem; internet: presença)
	_room_t += delta
	if _room_t >= ROOM_EVERY:
		_room_t = 0.0
		var n := player_count()
		if net and net.is_running():
			for id in net.peers:
				if not players.has(id) and net.is_online(id):
					net.send_coop(id, {"t": "coop_room", "n": maxi(1, n), "piloto": PedroPlacar.pilot_name(), "grupo": group_key, "gnome": group_name(), "code": code})
		if online:   # "Só servidor" sem ninguém ainda conta 1: com 0 a sala parecia fechada e o código não achava
			online.set_room(maxi(1, n), group_key, group_name(), code)
	# sala de espera: conta para os convidados quem está (e mantém a ligação viva)
	_lobby_t += delta
	if _lobby_t >= 0.5 and (world == null or world.mission == null) and not players.is_empty():
		_lobby_t = 0.0
		var lp := lobby_players()
		for id in players:
			_send(id, {"t": "coop_lobby", "pl": lp.map(func(p): return p.slice(0, 4)), "gnome": group_name(), "code": code, "via": via,
				"srv": server_only, "sn": PedroPlacar.pilot_name().left(12)})
	_snap_t += delta
	if _snap_t >= SNAP_EVERY and world and world.mission != null and not players.is_empty() and not _backing:
		_snap_t = 0.0
		var base := snapshot()
		if world.mission.state in ["won", "over"]:
			base["eq"] = team_table()   # placar da equipe no fim da fase
		for id in players:
			_send(id, for_player(base, id), true)


func _guest_tick(delta: float) -> void:
	var quiet := _now() - _last_recv
	if quiet > TIMEOUT:
		_finish("A conexão com %s caiu." % partner_name)
		return
	if quiet > SHAKY and world and world.mission != null:   # o jogo segue esperando
		world._show_res_msg("Conexão ruim... esperando %s (%d s)" % ["o servidor" if lobby.get("srv", false) == true else partner_name, roundi(TIMEOUT - quiet)])
		_shaky_shown = true
	elif _shaky_shown and world:   # voltou: tira o aviso
		_shaky_shown = false
		world._res_msg_t = minf(world._res_msg_t, 0.2)
	_in_t += delta
	if _in_t >= 0.5 and world and not world.is_ship_flying():   # sala de espera: "estou aqui"
		_in_t = 0.0
		_send(peer, {"t": "coop_hi", "ins": InsectArt.current()})
	if _in_t >= INPUT_EVERY and world and world.is_ship_flying() and host_area.has_area():
		_in_t = 0.0
		var s: Dictionary = world.ship_state
		var hp := to_host(s.pos)
		_send(peer, {"t": "coop_in", "x": snappedf(hp.x, 0.1), "y": snappedf(hp.y, 0.1),
			"ax": snappedf(s.aim.x, 0.01), "ay": snappedf(s.aim.y, 0.01), "f": world.coop_guest_firing(), "af": world._guest_auto, "aa": world._guest_aa,
			"b": _bomb_req, "tap": _tap_req, "ws": _wsel, "ho": [_helper_off.x, _helper_off.y], "ins": InsectArt.current()})


var _clock := 0.0
var _shaky_shown := false

func _now() -> float:
	return _clock


## Vou ficar ocupado (carregar a fase) / acabei: avisa os outros para não
## desistirem de mim enquanto a tela estiver travada.
func announce_busy(on: bool) -> void:
	var msg := {"t": "coop_busy", "on": on}
	if role == "host":
		for id in players:
			_send(id, msg)
	elif role == "guest":
		_send(peer, msg)


## Convidado pediu bomba / tocou para continuar: vai no próximo comando.
func request_bomb() -> void:
	_bomb_req += 1


func request_tap() -> void:
	_tap_req += 1


## Convidado arrastou o ajudante guiado (deslocamento já em coordenadas do anfitrião).
func set_helper_off(off: Vector2) -> void:
	_helper_off = off


## Convidado trocou de arma (slot: posição no inventário, -1 = tiro normal).
func request_weapon(slot: int) -> void:
	_wsel = [int(_wsel[0]) + 1, slot]


## Dá meu power-up para a nave viva mais perto (o anfitrião é quem faz).
func give_nearest() -> void:
	if role == "host" and world and world.mission != null:
		world.mission.give_nearest("")
	elif role == "guest":
		_send(peer, {"t": "coop_dar"})


## Anfitrião: guarda um acontecimento para a próxima foto.
func event(ev: Array) -> void:
	if role == "host" and not players.is_empty() and _events.size() < 60:
		_events.append(ev)


## Nome do jogador `id` (anfitrião) para mostrar.
func player_name(id: String) -> String:
	return str(players.get(id, {}).get("piloto", "Piloto"))


func player_color(id: String) -> Color:
	return COLORS[int(players.get(id, {}).get("ci", 0)) % COLORS.size()]


# ============================================================ coordenadas

func _fit() -> Array:
	var ga: Rect2 = world.play_area()
	if not host_area.has_area():
		return [1.0, ga.position]
	var s := minf(ga.size.x / host_area.size.x, ga.size.y / host_area.size.y)
	var off := ga.position + (ga.size - host_area.size * s) / 2.0
	return [s, off]


func scale() -> float:
	return float(_fit()[0])


func to_guest(p: Vector2) -> Vector2:
	var f := _fit()
	return f[1] + (p - host_area.position) * f[0]


func to_host(p: Vector2) -> Vector2:
	var f := _fit()
	return host_area.position + (p - f[1]) / f[0]


## Convidado: o campo do anfitrião dentro da tela dele.
func guest_field() -> Rect2:
	var f := _fit()
	return Rect2(f[1], host_area.size * f[0])


# ============================================================ a "foto" da missão

## A parte da foto que é igual para todos os convidados.
func snapshot() -> Dictionary:
	var m: PedroMission = world.mission
	var a: Rect2 = world.play_area()
	var names := PackedStringArray()
	var ef := PackedFloat32Array()
	var trails := {}
	var boss_i := -1
	# jardim (3 por bicho): minhoca saindo da terra (-1 = não é minhoca),
	# marcas (1 tatuzinho enrolado, 2 debaixo da terra, 4 rasteiro) e o lado para onde olha
	var e2 := PackedFloat32Array()
	for i in m.enemies.size():
		var e: Dictionary = m.enemies[i]
		names.append(e.type)
		var fl := (1 if e.get("roll", false) else 0) | (2 if e.get("under", false) else 0) | (4 if e.get("low", false) else 0)
		e2.append_array([float(e.get("pop", -1.0)), float(fl), float(e.get("face", 1.0))])
		ef.append_array([e.pos.x, e.pos.y, e.r, e.get("flash", 0.0), e.get("spin", 0.0), e.vel.x, e.vel.y, e.seed, e.t, float(e.hp), float(e.maxhp),
			float(e.get("z", 0.0)), float(e.get("r0", 0.0))])
		var tr: Array = e.get("trail", [])
		if not tr.is_empty():
			var tf := PackedFloat32Array()
			for q in tr:
				tf.append_array([q.x, q.y])
			trails[i] = tf
		if e == m.boss:
			boss_i = i
	var sf := PackedFloat32Array()
	var sc := PackedInt32Array()
	for s in m.shots:
		sf.append_array([s.pos.x, s.pos.y, s.vel.x, s.vel.y, s.r])
		sc.append((s.color as Color).to_rgba32())
	var pf := PackedFloat32Array()
	var po := PackedStringArray()   # dono do tiro do próprio inseto (o dono já desenhou o dele)
	for p in world._projectiles:
		var fl := 0
		if p.get("pierce", false): fl |= 1
		if p.get("homing", false): fl |= 2
		if p.has("bounce"): fl |= 4
		if p.get("frag", false): fl |= 8
		if p.get("mini", false): fl |= 16
		if p.get("ghost", false): fl |= 32
		pf.append_array([p.pos.x, p.pos.y, p.vel.x, p.vel.y, float(fl)])
		po.append(str(p.get("owner", "")) if p.get("main", false) else "")
	var kn := PackedStringArray()
	var kf := PackedFloat32Array()
	for p in m.pickups:
		kn.append(p.kind)
		kf.append_array([p.pos.x, p.pos.y, p.t, p.life, float(p.value), p.seed])
	var lz := PackedFloat32Array()
	var lz2 := PackedFloat32Array()   # língua de sapo: [é língua, comprimento]
	for l in m.lasers:
		lz.append_array([l.from.x, l.from.y, l.dir.x, l.dir.y, l.t, l.warn, l.dur])
		lz2.append_array([1.0 if l.get("tongue", false) else (2.0 if l.get("bolt", false) else (3.0 if l.get("light", false) else 0.0)), float(l.get("len", 0.0))])
	# perigo da fase: [estado, tempo, lado, x, relógio] e as teias [x, y, t, vida, giro]
	var hz: Dictionary = m.hazard
	var hza := [str(hz.get("st", "")), float(hz.get("t", 0.0)), float(hz.get("dir", 1.0)), float(hz.get("x", 0.0)), float(hz.get("time", 0.0)), float(hz.get("flash", 0.0))]
	var wb := PackedFloat32Array()
	for w in hz.get("webs", []):
		wb.append_array([w.pos.x, w.pos.y, w.t, w.life, w.rot])
	var slf := PackedFloat32Array()   # baba do Lesmão
	for q in hz.get("slime", []):
		slf.append_array([q.pos.x, q.pos.y, q.t, q.life, 1.0 if str(q.get("k", "")) == "mel" else (2.0 if str(q.get("k", "")) == "fedor" else 0.0)])
	var wlf := PackedFloat32Array()   # paredes do labirinto
	for q in hz.get("walls", []):
		wlf.append_array([q.x, q.gy, q.t, q.life])
	var crf := PackedFloat32Array()   # terra para cair do teto
	for q in hz.get("cracks", []):
		crf.append_array([q.x, q.t, 1.0 if q.get("fell", false) else 0.0])
	var dpf := PackedFloat32Array()   # pingos de mel avisando lá em cima
	for q in hz.get("drips", []):
		dpf.append_array([q.x, q.y, q.t, 1.0 if q.get("fell", false) else 0.0])
	var ev := _events.duplicate()
	_events.clear()
	# todas as naves: [id, x, y, mira x, mira y, cor, nome, fantasma, escudo, arma]
	var sp: Vector2 = world.ship_state.get("pos", Vector2.ZERO)
	var sa: Vector2 = world.ship_state.get("aim", Vector2.UP)
	var hg := m.my_guided_pos() if m.weapon == "guiado" else Vector2.INF
	var pl: Array = [] if server_only else [[HOST_ID, sp.x, sp.y, sa.x, sa.y, 0, PedroPlacar.pilot_name().left(12), m.lives <= 0, m.shield, m.weapon,
		float(m.revive.get("", 0.0)) / PedroMission.REVIVE_T, hg.x if hg != Vector2.INF else 0.0, hg.y if hg != Vector2.INF else 0.0, hg != Vector2.INF,
		m.reflect_t, float(world.ship_state.get("charge", 0.0)) / PedroWorld.CHARGE_FULL, InsectArt.current()]]
	for id in players:
		var p: Dictionary = players[id]
		if p.pos == Vector2.INF:
			continue
		var kit: Dictionary = m.kits.get(id, {})
		var gp := Vector2.INF
		if str(kit.get("weapon", "")) == "guiado":
			gp = m.guided_pos(id, p.pos, kit.get("helper_off", PedroMission.GUIDED_START))
		pl.append([id, p.pos.x, p.pos.y, p.aim.x, p.aim.y, int(p.ci), p.piloto,
			int(kit.get("lives", 1)) <= 0, bool(kit.get("shield", false)), str(kit.get("weapon", "")),
			float(m.revive.get(id, 0.0)) / PedroMission.REVIVE_T, gp.x if gp != Vector2.INF else 0.0, gp.y if gp != Vector2.INF else 0.0, gp != Vector2.INF,
			float(kit.get("reflect_t", 0.0)), float(p.get("charge", 0.0)) / PedroWorld.CHARGE_FULL, str(p.get("ins", "joaninha"))])
	return {
		"t": "coop_snap", "fa": [a.position.x, a.position.y, a.size.x, a.size.y],
		"lv": m.level, "lid": str(m.cur.get("id", str(m.level))), "gk": PedroGroups.of_level(m.cur), "st": m.state, "sc": m.score, "rt": m.run_total, "n": player_count(),
		"bn": m.banner, "bs": m.banner_sub, "bt": m.banner_t, "wa": m.wave, "tm": m.timer,
		"en": names, "e": ef, "tr": trails, "bi": boss_i, "s": sf, "sc2": sc, "p": pf, "_po": po,
		"h3": GardenBugs3.pack(m) if str(m.cur.get("hazard", "")) in ["chinelo", "peixe", "folhas", "fios", "marcha"] else PackedFloat32Array(),
		"h4": GardenBugs4.pack(m) if str(m.cur.get("hazard", "")) in ["gelo", "balanco", "meteoro", "feixe", "ordens"] else PackedFloat32Array(),
		"kn": kn, "k": kf, "lz": lz, "lz2": lz2, "hz": hza, "wb": wb, "sl": slf, "dp": dpf, "wl": wlf, "cr": crf, "e2": e2, "ev": ev, "pl": pl,
		"bm": [m.beam_on(), m.beam_from.x, m.beam_from.y, m.beam_dir.x, m.beam_dir.y],
	}


## A foto de um convidado: a comum + o equipamento/vidas/pontos DELE, e as
## outras naves (menos a dele, que ele desenha sozinho).
func for_player(base: Dictionary, id: String) -> Dictionary:
	var m: PedroMission = world.mission
	var s := base.duplicate()
	var kit: Dictionary = m.kits.get(id, m.new_kit())
	s["me"] = {"w": kit.weapon, "wt": kit.weapon_t, "in": kit.inventory, "it": kit.get("inv_t", []), "rf": kit.get("reflect_t", 0.0), "sh": kit.shield, "bo": kit.bombs,
		"li": kit.lives, "iv": kit.invuln, "ms": kit.my_score, "ci": int(players.get(id, {}).get("ci", 1)),
		"rv": float(m.revive.get(id, 0.0)) / PedroMission.REVIVE_T}
	s["pl"] = (base.pl as Array).filter(func(p): return p[0] != id)
	# o som do próprio tiro ele já toca na hora; não manda de novo atrasado
	s["ev"] = (base.get("ev", []) as Array).filter(func(e): return not (e is Array and e.size() >= 7 and str(e[0]) == "s" and str(e[6]) == id))
	s["eu"] = id   # (o convidado sabe qual é ele nas falas)
	# tiros: tira os do próprio inseto dele (ele já desenha os seus na hora)
	var po: PackedStringArray = s.get("_po", PackedStringArray())
	s.erase("_po")
	if id in po:
		var pf: PackedFloat32Array = s.get("p", PackedFloat32Array())
		var out := PackedFloat32Array()
		for j in po.size():
			if po[j] != id:
				out.append_array(pf.slice(j * 5, j * 5 + 5))
		s["p"] = out
	return s
