extends Node
## Teste do WebRTC direto no NAVEGADOR (dois Chrome): só o transporte PedroOnline.
## Exportar o Web com esta cena como principal e passar: -- host|guest <rodada> [ws da ponte]
## Papel e rodada vêm dos argumentos: -- host|guest <rodada>
func _ready() -> void:
	_run.call_deferred()
func _log(s: String) -> void:
	print("RTCTEST ", s)
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var role: String = args[0] if args.size() > 0 else "host"
	var run: String = args[1] if args.size() > 1 else "0"
	var o := PedroOnline.new()
	add_child(o)
	o.my_id = "rtc-%s-%s" % [role, run]
	var other := "web:rtc-%s-%s" % ["guest" if role == "host" else "host", run]
	if args.size() > 2:
		o.server_override = args[2]   # ponte de teste local
	o.start()
	var got := []
	o.coop_message.connect(func(id, m): got.append(m))
	_log("rtc_available=%s" % PedroOnline.rtc_available())
	var t := 0.0
	while not o.peers.has(other) and t < 30.0:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
	_log("viu o outro=%s" % o.peers.has(other))
	if role == "host":
		o.send_coop(other, {"t": "coop_inv", "piloto": "A"})
	else:
		while not got.any(func(m): return m.t == "coop_inv") and t < 40.0:
			await get_tree().create_timer(0.1).timeout
			t += 0.1
		o.send_coop(other, {"t": "coop_ok", "piloto": "B"})
	t = 0.0
	while o.link_mode() != "direto" and t < 25.0:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
	_log("modo=%s em %.1fs" % [o.link_mode(), t])
	# troca: anfitrião manda fotos binárias, convidado manda comandos
	for i in 120:
		if role == "host":
			o.send_coop(other, {"t": "coop_snap", "n": i, "big": PackedFloat32Array(range(500))}, true)
		else:
			o.send_coop(other, {"t": "coop_in", "n": i})
		await get_tree().create_timer(0.05).timeout
	await get_tree().create_timer(1.0).timeout
	var want := "coop_in" if role == "host" else "coop_snap"
	var n := got.filter(func(m): return m.t == want).size()
	_log("recebeu %d de 120 (%s)" % [n, want])
	_log("FIM modo=%s recebidos=%d" % [o.link_mode(), n])
