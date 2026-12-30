## Alto-falante da voz de um jogador: fica na cabeça do boneco (som 3D vindo do lado certo da mesa).
## Também mede o volume para mexer a boca do boneco e mostrar o "🔊" de quem está falando.
## A internet entrega os pedaços fora de ritmo: por isso guarda um respiro antes de tocar. Se faltou som no meio
## da fala, o respiro aumenta; com a conexão boa ele diminui de novo.
extends Node3D

const VoiceCodec := preload("res://scripts/voice_codec.gd")
const VOZ := preload("res://scripts/settings.gd")
const FOLGA_MIN := 0.07
const FOLGA_MAX := 0.28
const GUARDA := 1.0        # segundos que cabem na fila

var plano := false         # sem 3D (telefone e teste do microfone)
var player: Node           # AudioStreamPlayer3D (ou AudioStreamPlayer, se plano)
var level := 0.0           # 0..1, cai sozinho quando a pessoa para de falar
var last_heard := -10.0    # segundos (Time) do último pedaço recebido
var folga := FOLGA_MIN     # respiro atual, em segundos
var pulados := 0           # pedaços jogados fora para não ficar atrasado (diagnóstico)
var fila := 0.0            # quanto som está esperando a vez: é o atraso que este PC põe na voz (diagnóstico)
var falhas := 0            # vezes que faltou som no meio da fala (diagnóstico)
var _fim := PackedFloat32Array()      # sobra do pedaço anterior, para emendar
var _ultimo := PackedFloat32Array()
var _num := -1
var _total := 0            # quantas amostras cabem na fila
var _alvo := 0.0


func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = VoiceCodec.RATE
	gen.buffer_length = GUARDA
	if plano:
		player = AudioStreamPlayer.new()
	else:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 3.2
		p.add_to_group("abafa")   # acustica.gd: distância, portas e paredes
		p.max_db = 6.0
		p.attenuation_filter_cutoff_hz = 20500.0   # sem abafar a voz com a distância
		player = p
	player.stream = gen
	player.bus = "Voice"
	add_child(player)


func push(data: PackedByteArray, volume: float) -> void:
	if volume <= 0.001:
		return
	if _num >= 0 and Time.get_ticks_msec() / 1000.0 - last_heard < 0.4:   # com a rede ruim cada pedaço vem duas vezes
		var d := (VoiceCodec.numero(data) - _num) & 255
		if d == 0 or d > 200:
			return
	var x := VoiceCodec.decode(data)
	if x.is_empty():
		return
	player.volume_db = linear_to_db(volume)
	if not player.playing:
		player.play()
	var pb := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var agora := Time.get_ticks_msec() / 1000.0
	if _total == 0:
		_total = pb.get_frames_available()
	var na_fila := float(_total - pb.get_frames_available()) / VoiceCodec.RATE
	fila = na_fila
	var seguida := agora - last_heard < 0.4
	var n := VoiceCodec.numero(data)
	var pulou := (n - _num - 1) & 255 if _num >= 0 and seguida else 0
	if na_fila < 0.004:   # fila vazia: começou a falar agora, ou a internet atrasou
		if seguida:
			falhas += 1
			folga = minf(folga * 1.5 + 0.02, FOLGA_MAX)
		else:
			folga = maxf(folga * 0.92, FOLGA_MIN)
		# quem começa a falar manda junto o 0,12 s de antes (para não cortar a palavra): isso já é quase todo o respiro
		_silencio(pb, folga if seguida else maxf(folga - 0.06, 0.02))
		_fim = PackedFloat32Array()
	elif na_fila > folga + 0.22 or (na_fila > folga + 0.05 and _baixinho(x)):   # acumulou (o começo da fala, ou a internet engasgou e soltou tudo): pula um pedaço, de preferência numa pausa da fala
		_num = n
		pulados += 1
		return
	if pulou == 1 and _ultimo.size() == VoiceCodec.TOTAL and not _fim.is_empty():   # perdeu um pedaço: repete o anterior sumindo
		var r := _ultimo.duplicate()
		for i in r.size():
			r[i] *= 0.7 * (1.0 - float(i) / r.size())
		_toca(pb, r)
	_num = n
	_ultimo = x
	_toca(pb, x, 1.0 if na_fila < folga + 0.035 else (1.04 if na_fila < folga + 0.1 else 1.08))   # sobrando fila: um tico mais rápido até alcançar a pessoa
	var soma := 0.0
	for v in x:
		soma += v * v
	_alvo = VOZ.volume_da_voz(sqrt(soma / x.size()))
	last_heard = agora


static func _baixinho(x: PackedFloat32Array) -> bool:
	var s := 0.0
	for i in range(0, x.size(), 4):
		s += x[i] * x[i]
	return sqrt(s * 4.0 / x.size()) < 0.02


func _silencio(pb: AudioStreamGeneratorPlayback, s: float) -> void:
	var z := PackedVector2Array()
	z.resize(int(s * VoiceCodec.RATE))
	pb.push_buffer(z)


func _toca(pb: AudioStreamGeneratorPlayback, x: PackedFloat32Array, pressa := 1.0) -> void:
	var f := PackedVector2Array()
	f.resize(VoiceCodec.PEDACO)
	for i in VoiceCodec.PEDACO:
		f[i] = Vector2(x[i], x[i])
	if _fim.is_empty():   # primeiro pedaço: entra suave
		for i in VoiceCodec.EMENDA:
			f[i] *= float(i) / VoiceCodec.EMENDA
	else:
		for i in VoiceCodec.EMENDA:
			var k := float(i) / VoiceCodec.EMENDA
			var v := lerpf(_fim[i], x[i], k)
			f[i] = Vector2(v, v)
	_fim = x.slice(VoiceCodec.PEDACO)
	if pressa > 1.0:
		var g := PackedVector2Array()
		g.resize(int(f.size() / pressa))
		for i in g.size():
			var q := float(i) * (f.size() - 1) / (g.size() - 1)
			var k := int(q)
			g[i] = f[k].lerp(f[mini(k + 1, f.size() - 1)], q - k)
		f = g
	if pb.can_push_buffer(f.size()):
		pb.push_buffer(f)


## Voz enrolada quando a pessoa está bêbada (canal "Bebado": tom mais grave, arrastado e tremido).
func drunk(on: bool) -> void:
	var bus := "Bebado" if on else "Voice"
	if player == null:
		return
	player.set_meta("canal", bus)
	if not player.has_meta("abafo") and player.bus != bus:
		player.bus = bus


func talking() -> bool:
	return Time.get_ticks_msec() / 1000.0 - last_heard < 0.35


func _process(delta: float) -> void:
	if not talking():
		_alvo = 0.0
	level = lerpf(level, _alvo, clampf(delta * (22.0 if _alvo > level else 10.0), 0.0, 1.0))
