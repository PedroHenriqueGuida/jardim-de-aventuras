class_name PedroAudio
extends Node
## AUDIO — subsistema de som do PedroOS (documento mestre, seção 13).
##
## - Sons gerados por síntese no próprio código (sem arquivos): tiro, explosão,
##   bip, impacto, pedra, voar, clique.
## - Um canal (bus) por app, mais "Sistema", todos indo para o "Master".
##   Volume e mudo de cada canal ficam salvos.
## - Som posicional: tocado na posição do desktop, sai mais à esquerda ou à
##   direita conforme o lugar da tela.
## Apps não falam com o AudioServer direto: chamam PedroAudio.play(...).

const RATE := 22050
const VOICES := 24
const SYSTEM_BUS := "Sistema"
const THEME_PATH := "res://sons/tema_sonoro.json"
## Som sintetizado usado quando o evento não tem trecho no tema.
const EVENT_FALLBACK := {"abrir_janela": "clique", "fechar_janela": "clique", "aviso": "bip", "erro": "impacto",
	"minimizar": "clique", "maximizar": "clique", "instalar": "bip", "conectar": "voar"}

static var instance: PedroAudio

var sounds := {}            ## nome -> AudioStreamWAV
var _players: Array[AudioStreamPlayer2D] = []
var _next := 0
var voice_limit := 0   ## > 0: só usa essas vozes (modo econômico: menos som para misturar)
var _started: Array[float] = []   ## quando cada voz começou (para roubar a mais velha)
var _last_play := {}              ## "som|canal" -> último instante tocado
var _last_boom := ""              ## última explosão sorteada (para variar)
## Intervalo mínimo entre repetições do mesmo som no mesmo canal (s). Na Missão
## chegam dezenas de tiros/impactos por segundo: tocar todos soma volume demais
## (distorce) e corta as vozes no meio (estala).
const MIN_GAP := 0.05
const RETRO_CHANCE := 0.15     ## chance da explosão retrô (é a mais chamativa)
const MIN_GAP_BY_SOUND := {"tiro": 0.09, "tiro_rapido": 0.055, "impacto": 0.07, "explosao": 0.12}
## Ganho fixo por som (dB), somado ao volume de cada chamada. As explosões tocam
## o tempo todo: ficam bem mais baixas para os tiros e os itens aparecerem.
const SOUND_GAIN_DB := {"explosao": -8.0, "explosao_estalo": -8.0, "explosao_retro": -17.0}
var theme_stream: AudioStream     ## música do tema sonoro (ex.: Arrebenta Porta 4)
var theme_events := {}            ## evento -> {"inicio", "fim", "fade"}
var theme_boot := {}              ## tempos da animação de abertura (contagem, entrada, batida)
var _event_player := {}           ## evento -> player que está tocando o trecho
var _theme_players: Array[AudioStreamPlayer] = []
var _theme_next := 0
var history: Array = []     ## últimos sons tocados {"name", "bus"} (diagnóstico/testes)


func _ready() -> void:
	instance = self
	_make_sounds()
	for i in VOICES:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 6000.0
		p.attenuation = 0.4
		add_child(p)
		_players.append(p)
		_started.append(-100.0)
	for i in 3:
		var tp := AudioStreamPlayer.new()
		tp.bus = SYSTEM_BUS
		add_child(tp)
		_theme_players.append(tp)
	load_sound_theme()


func _exit_tree() -> void:
	if instance == self:
		instance = null


# ================================================================ canais

static func app_bus(app_id: String) -> String:
	return "App:" + app_id


## Cria Sistema + um canal por app registrado, e aplica volumes salvos.
func setup_buses(app_ids: Array) -> void:
	for name in [SYSTEM_BUS] + app_ids.map(func(id): return app_bus(id)):
		if AudioServer.get_bus_index(name) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, name)
			AudioServer.set_bus_send(i, "Master")
	_ensure_limiter()
	for name in bus_names():
		set_volume(name, PedroSettings.get_value("audio", name, 80.0), false)
		set_muted(name, PedroSettings.get_value("audio", "mudo:" + name, false), false)


## Limitador no Master: muitos sons juntos não passam do teto (sem distorção).
func _ensure_limiter() -> void:
	var m := AudioServer.get_bus_index("Master")
	for i in AudioServer.get_bus_effect_count(m):
		if AudioServer.get_bus_effect(m, i) is AudioEffectHardLimiter:
			return
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.8
	lim.pre_gain_db = -2.0
	AudioServer.add_bus_effect(m, lim)


func has_limiter() -> bool:
	var m := AudioServer.get_bus_index("Master")
	for i in AudioServer.get_bus_effect_count(m):
		if AudioServer.get_bus_effect(m, i) is AudioEffectHardLimiter:
			return true
	return false


## Põe um analisador de espectro no canal (para visualizadores).
func add_spectrum(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1 or AudioServer.get_bus_effect_count(i) > 0:
		return
	var fx := AudioEffectSpectrumAnalyzer.new()
	fx.buffer_length = 0.1
	AudioServer.add_bus_effect(i, fx, 0)


## Canais na ordem do mixer: Master, Sistema, apps.
func bus_names() -> Array:
	var out := []
	for i in AudioServer.bus_count:
		out.append(AudioServer.get_bus_name(i))
	return out


## Volume 0..100 (curva perceptiva).
func set_volume(bus: String, v: float, save := true) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	v = clampf(v, 0.0, 100.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(pow(v / 100.0, 2.0)) if v > 0.0 else -80.0)
	if save:
		PedroSettings.set_value("audio", bus, v)


func get_volume(bus: String) -> float:
	return PedroSettings.get_value("audio", bus, 80.0)


func set_muted(bus: String, m: bool, save := true) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, m)
	if save:
		PedroSettings.set_value("audio", "mudo:" + bus, m)


func is_muted(bus: String) -> bool:
	var i := AudioServer.get_bus_index(bus)
	return i != -1 and AudioServer.is_bus_mute(i)


# ================================================================ tocar

## Toca um som na posição do desktop, no canal indicado.
## Jogo em grupo (anfitrião): quem quer saber de cada som que tocou (para
## mandar aos convidados). Vazio = ninguém.
static var mirror := Callable()

static func play(name: String, global_pos := Vector2.INF, bus := SYSTEM_BUS, pitch := 1.0, volume_db := 0.0) -> void:
	if instance:
		instance._play(name, global_pos, bus, pitch, volume_db)


## Toca um texto como melodia curta: em binário, "1" agudo e "0" grave;
## outros caracteres viram notas pela posição do caractere.
static func play_text(text: String, global_pos: Vector2, bus := SYSTEM_BUS) -> void:
	if instance == null or not instance.is_inside_tree():
		return
	for i in mini(text.length(), 12):
		var ch := text[i]
		var p := 1.5 if ch == "1" else (1.0 if ch == "0" else 0.9 + float(ch.unicode_at(0) % 12) / 12.0)
		if i == 0:
			PedroAudio.play("bip", global_pos, bus, p, -6.0)
		else:
			instance.get_tree().create_timer(i * 0.06).timeout.connect(
				func(): PedroAudio.play("bip", global_pos, bus, p, -6.0))


func _play(name: String, global_pos: Vector2, bus: String, pitch: float, volume_db: float) -> void:
	if not sounds.has(name):
		return
	if AudioServer.get_bus_index(bus) == -1:
		bus = SYSTEM_BUS
	var now := Time.get_ticks_msec() / 1000.0
	var key := name + "|" + bus
	if now - float(_last_play.get(key, -100.0)) < float(MIN_GAP_BY_SOUND.get(name, MIN_GAP)):
		return   # o mesmo som acabou de tocar: não empilha
	_last_play[key] = now
	if mirror.is_valid():
		mirror.call(name, global_pos, pitch, volume_db)
	if name == "explosao":   # sorteia: a retrô é rara (~15%), as outras se alternam
		if _last_boom != "explosao_retro" and randf() < RETRO_CHANCE:
			name = "explosao_retro"
		else:
			name = "explosao_estalo" if _last_boom == "explosao" else "explosao"
			if _last_boom != name and _last_boom != "explosao_estalo" and randf() < 0.5:
				name = "explosao_estalo"
		_last_boom = name
	# voz livre primeiro; se todas tocando, rouba a que começou há mais tempo
	var nv := _players.size() if voice_limit <= 0 else mini(voice_limit, _players.size())
	var vi := -1
	for k in nv:
		var j := (_next + k) % nv
		if not _players[j].playing:
			vi = j
			break
	if vi == -1:
		vi = 0
		for j in nv:
			if _started[j] < _started[vi]:
				vi = j
	_next = (vi + 1) % nv
	_started[vi] = now
	var p := _players[vi]
	p.stop()
	p.stream = sounds[name]
	p.bus = bus
	p.pitch_scale = pitch * randf_range(0.95, 1.05)   # leve variação: menos repetitivo
	p.volume_db = volume_db + float(SOUND_GAIN_DB.get(name, 0.0))
	var vp := get_viewport().get_visible_rect()
	p.global_position = global_pos if global_pos != Vector2.INF else vp.get_center()
	p.play()
	history.append({"name": name, "bus": bus})
	if history.size() > 50:
		history.pop_front()


# ================================================================ tema sonoro

## Lê o tema sonoro: um arquivo de música + trechos por evento.
func load_sound_theme(path := THEME_PATH) -> bool:
	theme_stream = null
	theme_events = {}
	if not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or not data.has("arquivo"):
		return false
	theme_stream = load(data.arquivo) if ResourceLoader.exists(data.arquivo) else null
	if theme_stream == null:
		return false
	theme_boot = data.get("abertura", {})
	for ev in data.get("eventos", {}):
		var c: Dictionary = data.eventos[ev]
		if float(c.get("fim", 0)) > float(c.get("inicio", 0)):
			theme_events[ev] = {"inicio": float(c.inicio), "fim": float(c.fim), "fade": float(c.get("fade", 0.2))}
			# trecho já cortado (tools/cortar_tema.sh): toca sem procurar no MP3
			var clip := "res://sons/eventos/%s.ogg" % ev
			if ResourceLoader.exists(clip):
				theme_events[ev]["clip"] = load(clip)
	return true


## Toca o som de um evento do sistema: trecho da música do tema, ou o som
## sintetizado de reserva. Devolve a duração (0 se não tocou nada).
static func play_event(ev: String) -> float:
	if instance == null:
		return 0.0
	return instance._play_event(ev)


func _play_event(ev: String) -> float:
	history.append({"name": "evento:" + ev, "bus": SYSTEM_BUS})
	if theme_stream and theme_events.has(ev):
		var c: Dictionary = theme_events[ev]
		var dur: float = c.fim - c.inicio
		var p := _theme_players[_theme_next]
		_theme_next = (_theme_next + 1) % _theme_players.size()
		p.stop()
		p.volume_db = 0.0
		if c.has("clip"):
			p.stream = c.clip
			p.play()
		else:
			p.stream = theme_stream
			p.play(c.inicio)
		_event_player[ev] = p
		# fade no fim do trecho e para
		var tw := p.create_tween()
		tw.tween_interval(maxf(dur - c.fade, 0.0))
		tw.tween_property(p, "volume_db", -60.0, maxf(c.fade, 0.01))
		tw.tween_callback(p.stop)
		return dur
	if EVENT_FALLBACK.has(ev):
		_play(EVENT_FALLBACK[ev], Vector2.INF, SYSTEM_BUS, 1.0, -4.0)
		return 0.2
	return 0.0


## Quantos segundos do trecho do evento já tocaram (-1 se não está tocando).
## A tela de abertura usa isto para ficar no ritmo da música.
func event_position(ev: String) -> float:
	if not _event_player.has(ev) or not theme_events.has(ev):
		return -1.0
	var p: AudioStreamPlayer = _event_player[ev]
	var c: Dictionary = theme_events[ev]
	if not p.playing:
		return -1.0
	if c.has("clip") and p.stream == c.clip:
		return p.get_playback_position()   # trecho cortado começa no zero
	if p.stream != theme_stream:
		return -1.0
	return p.get_playback_position() - c.inicio


# ================================================================ síntese

func _make_sounds() -> void:
	sounds["tiro"] = _synth(0.13, func(t, k):
		var f := lerpf(1400.0, 300.0, k)
		return (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.35 * (1.0 - k))
	# metralhadora (power-up R): estalo curtinho, toca em cada tiro (a cada 65 ms)
	sounds["tiro_rapido"] = _synth(0.05, func(t, k):
		var f := lerpf(1900.0, 700.0, k)
		return (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.3 * (1.0 - k) * (1.0 - k))
	# três explosões bem diferentes (não só o tom): "explosao" sorteia uma delas
	sounds["explosao"] = _noise(0.55, 0.92, 0.9)          # ronco grave
	sounds["explosao_estalo"] = _crack_boom(0.7)          # estalo seco + baque fundo
	sounds["explosao_retro"] = _retro_crunch(0.5)         # chiado picotado de fliperama
	sounds["pedra"] = _noise(0.25, 0.6, 0.7)
	sounds["bip"] = _synth(0.06, func(t, k): return sin(TAU * 880.0 * t) * 0.4 * (1.0 - k))
	# pegou luz (vaga-lume amigo): três notinhas subindo com brilho
	sounds["luz"] = _synth(0.42, func(t, k):
		var f: float = [660.0, 880.0, 1320.0][mini(2, int(k * 3.0))]
		var env := 1.0 - fmod(k * 3.0, 1.0) * 0.6
		return (sin(TAU * f * t) * 0.32 + sin(TAU * f * 2.0 * t) * 0.08) * env * (1.0 - k * 0.5))
	sounds["clique"] = _synth(0.025, func(t, k): return sin(TAU * 1800.0 * t) * 0.3 * (1.0 - k))
	sounds["impacto"] = _synth(0.18, func(t, k):
		return sin(TAU * lerpf(140.0, 50.0, k) * t) * 0.8 * (1.0 - k))
	# Jardim: tiro na flor. Ruído marrom (só graves, sem chiado agudo): uma
	# batida seca e curta nas pétalas + um sopro de vento que vem e vai
	sounds["petala"] = _petal(0.32, 11)
	sounds["petala2"] = _petal(0.28, 29)
	# Jardim: passando no mel / teia / baba: lama escorrendo (bolhinhas
	# gordas estourando devagar + um chiado grave e molhado)
	sounds["lama"] = _goo(0.55, 7)
	sounds["lama2"] = _goo(0.5, 41)
	# Grupo 4: plasma (bolha que sobe com vibrato), feixe de luz (zumbido que
	# carrega e estala), cápsula caindo (assobio descendo), ordem do Cérebro
	# (ronco com tremido), tromba sugando, corte das lâminas
	sounds["plasma"] = _synth(0.4, func(t, k):
		var f := lerpf(180.0, 620.0, sqrt(k)) * (1.0 + 0.08 * sin(TAU * 28.0 * t))
		return (sin(TAU * f * t) * 0.45 + sin(TAU * f * 1.5 * t) * 0.12) * sin(PI * minf(1.0, k * 1.3)))
	sounds["feixe"] = _synth(1.3, func(t, k):
		if k < 0.7:   # carregando: zumbido subindo
			var f: float = lerpf(300.0, 1400.0, k / 0.7)
			return sin(TAU * f * t) * 0.25 * (k / 0.7) + (1.0 if fmod(t * 60.0, 1.0) < 0.5 else -1.0) * 0.04
		var kk: float = (k - 0.7) / 0.3   # o feixe: chiado brilhante caindo
		return (sin(TAU * 1800.0 * t) * 0.3 + (1.0 if fmod(t * 900.0, 1.0) < 0.5 else -1.0) * 0.18) * (1.0 - kk))
	sounds["meteoro"] = _synth(1.4, func(t, k):
		var f := lerpf(1500.0, 300.0, k)
		return sin(TAU * f * t + sin(TAU * 7.0 * t) * 2.0) * 0.28 * sin(PI * k))
	sounds["ordem"] = _synth(0.9, func(t, k):
		var trem := 0.6 + 0.4 * sin(TAU * 9.0 * t)
		return (sin(TAU * 95.0 * t) * 0.5 + sin(TAU * 190.0 * t) * 0.2 + sin(TAU * 760.0 * t) * 0.08 * sin(PI * k)) * trem * sin(PI * minf(1.0, k * 1.5)))
	sounds["suga"] = _synth(1.2, func(t, k):
		var f := lerpf(70.0, 260.0, k)
		return (sin(TAU * f * t) * 0.4 + sin(TAU * f * 3.01 * t) * 0.12) * sin(PI * k) * (0.7 + 0.3 * sin(TAU * 13.0 * t)))
	sounds["corte"] = _synth(0.22, func(t, k):
		var f := lerpf(2600.0, 600.0, k)
		return (sin(TAU * f * t) * 0.3 + (1.0 if fmod(t * f * 0.5, 1.0) < 0.5 else -1.0) * 0.1) * (1.0 - k) * minf(1.0, k * 20.0))
	sounds["voar"] = _synth(0.45, func(t, k):
		return sin(TAU * lerpf(200.0, 900.0, k) * t) * 0.25 * sin(PI * k))


## Gera um som a partir de f(tempo, progresso 0..1) -> amostra -1..1.
func _synth(dur: float, f: Callable) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v: float = clampf(f.call(float(i) / RATE, float(i) / n), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	return _wav(data)


## Explosão "estalo + baque": um estalo agudo bem curto, depois um baque grave
## que desce de tom (seno 70→32 Hz) com um rabo de ruído abafado.
func _crack_boom(dur: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lo := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := float(i) / n
		var crack := rng.randf_range(-1.0, 1.0) * exp(-t * 90.0) * 0.9
		ph += TAU * lerpf(70.0, 32.0, minf(1.0, k * 1.5)) / RATE
		var thump := sin(ph) * exp(-t * 7.0) * 0.95
		lo = lo * 0.96 + rng.randf_range(-1.0, 1.0) * 0.04
		var tail := lo * 5.0 * pow(1.0 - k, 1.5) * 0.6
		data.encode_s16(i * 2, int(clampf(crack + thump + tail, -1.0, 1.0) * 32000.0))
	return _wav(data)


## Explosão "de fliperama": ruído que só troca de valor a cada N amostras, com
## N crescendo (o chiado vai ficando grave e picotado), bem 8 bits.
func _retro_crunch(dur: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var held := 0.0
	var count := 0
	for i in n:
		var k := float(i) / n
		var hold := int(lerpf(2.0, 26.0, k * k))
		count += 1
		if count >= hold:
			count = 0
			held = 1.0 if rng.randf() > 0.5 else -1.0
		var v := held * 0.3 * pow(1.0 - k, 1.3)   # onda quadrada soa alta: volume menor
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _wav(data)


## Ruído filtrado (explosões). `smooth` perto de 1 = mais grave.
func _noise(dur: float, smooth: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var y := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	for i in n:
		var k := float(i) / n
		y = y * smooth + rng.randf_range(-1.0, 1.0) * (1.0 - smooth)
		var v := clampf(y * 6.0 * gain * pow(1.0 - k, 2.0), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	return _wav(data)


## Pétala: ruído marrom (branco integrado com vazamento = quase só graves),
## passado de novo por um filtro para tirar o que sobrou de agudo.
## Batida: envelope bem rápido (seco). Vento: o mesmo ruído mais lento,
## subindo e descendo (seno), mais baixo. Um "tum" curtinho de 150 Hz embaixo.
func _petal(dur: float, seed: int) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var brown := 0.0
	var lo := 0.0
	var wind := 0.0
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / RATE
		var k := float(i) / n
		var white := rng.randf_range(-1.0, 1.0)
		brown = brown * 0.985 + white * 0.09
		lo = lo * 0.82 + brown * 0.18                       # tira os agudos
		wind = wind * 0.996 + white * 0.03                  # bem grave, o "vento"
		var attack := minf(1.0, t / 0.004)
		var hit := lo * exp(-t * 26.0) * attack * 2.6
		var air := wind * pow(sin(PI * k), 1.6) * 2.2
		var tum := sin(TAU * 150.0 * t) * exp(-t * 45.0) * 0.25 * attack
		buf[i] = hit + air + tum
	# normaliza: pico em 75% (sem estourar)
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	for i in n:
		data.encode_s16(i * 2, int(buf[i] / peak * 0.75 * 32000.0))
	return _wav(data)


## "Lama escorrendo": 4-5 bolhas (um "blop" que sobe de tom, cada vez mais
## grave e mais fraco) em cima de um ruído grave e úmido que escorre.
func _goo(dur: float, seed: int) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var blops: Array = []
	var at := 0.0
	for b in 5:
		blops.append([at, rng.randf_range(90.0, 150.0) * (1.0 - b * 0.08), rng.randf_range(0.05, 0.09), 1.0 - b * 0.14])
		at += rng.randf_range(0.07, 0.12)
	var brown := 0.0
	var lo := 0.0
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / RATE
		var k := float(i) / n
		var white := rng.randf_range(-1.0, 1.0)
		brown = brown * 0.99 + white * 0.07
		lo = lo * 0.9 + brown * 0.1
		var v := lo * 1.6 * sin(PI * k) * (0.6 + 0.4 * sin(TAU * 7.0 * t))   # o "escorrer"
		for bl in blops:
			var tb: float = t - float(bl[0])
			var d: float = bl[2]
			if tb >= 0.0 and tb < d:
				var kb := tb / d
				var f: float = float(bl[1]) * (1.0 + 2.2 * kb * kb)   # bolha: o tom sobe rápido no fim
				v += sin(TAU * f * tb) * sin(PI * kb) * 0.55 * float(bl[3])
		buf[i] = v
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	for i in n:
		var fade := minf(1.0, (1.0 - float(i) / n) * 8.0)
		data.encode_s16(i * 2, int(buf[i] / peak * 0.7 * fade * 32000.0))
	return _wav(data)


func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
