## Voz comprimida: mono, 24 kHz (voz "HD"; antes era 12 kHz e 8 bits, som de telefone), pedaços de 40 ms.
## Usa o compressor QOA que já vem no Godot (AudioStreamWAV): cerca de 10 KB/s por pessoa falando, quase o mesmo de antes.
## Pacote: [número do pedaço, 1 byte][quadro QOA]. Cada pedaço leva 20 amostras do próximo, para emendar sem estalo.
extends RefCounted

const RATE := 24000
const PEDACO := 960                 # 40 ms
const REALCE := 0.6
const SOBRA := 20                   # amostras a mais, para emendar com o pedaço seguinte
const EMENDA := 12                  # quantas da sobra valem (as últimas o tocador não devolve inteiras)
const TOTAL := PEDACO + SOBRA       # o que o decode devolve
const AQUECE := 60                  # amostras de antes, só para o compressor pegar o jeito da voz (o decode joga fora)
const ENTRADA := AQUECE + TOTAL     # o que o encode recebe
const TAMANHO := 1 + 24 + 8 * (ENTRADA / 20)   # bytes de um pacote certo


## samples: ENTRADA amostras (-1..1): AQUECE já enviadas antes + PEDACO + SOBRA.
static func encode(samples: PackedFloat32Array, numero := 0) -> PackedByteArray:
	var n := ENTRADA
	var h := PackedByteArray()
	h.resize(44 + n * 2)
	h.encode_u32(0, 0x46464952)      # "RIFF"
	h.encode_u32(4, 36 + n * 2)
	h.encode_u32(8, 0x45564157)      # "WAVE"
	h.encode_u32(12, 0x20746d66)     # "fmt "
	h.encode_u32(16, 16)
	h.encode_u16(20, 1)
	h.encode_u16(22, 1)
	h.encode_u32(24, RATE)
	h.encode_u32(28, RATE * 2)
	h.encode_u16(32, 2)
	h.encode_u16(34, 16)
	h.encode_u32(36, 0x61746164)     # "data"
	h.encode_u32(40, n * 2)
	var antes := samples[0] if not samples.is_empty() else 0.0
	for i in mini(n, samples.size()):   # realça o agudo antes e desfaz depois: o chiado fica escondido embaixo da voz
		var v := samples[i]
		h.encode_s16(44 + i * 2, int(clampf(v - REALCE * antes, -1.0, 1.0) * 32767.0))
		antes = v
	var w := AudioStreamWAV.load_from_buffer(h, {"compress/mode": 2})
	var out := PackedByteArray([numero & 255])
	out.append_array(w.data.slice(8))   # sem o cabeçalho do arquivo (é sempre o mesmo)
	return out


## Devolve PEDACO + SOBRA amostras, ou vazio se o pacote não presta.
static func decode(pacote: PackedByteArray) -> PackedFloat32Array:
	if _atraso < 0:
		_mede()
	return _abre(pacote, _atraso)


static var _atraso := -1             # o tocador do Godot começa umas amostras depois: medido uma vez só


static func _mede() -> void:
	var x := PackedFloat32Array()
	x.resize(ENTRADA)
	for i in ENTRADA:
		x[i] = 0.5 * sin(i * 0.21) + 0.3 * sin(i * 0.043)
	var y := _abre(encode(x), 0)
	var melhor := INF
	for a in 8:
		var e := 0.0
		for i in range(200, 700):
			e += absf(y[i + a] - x[i + AQUECE])
		if e < melhor:
			melhor = e
			_atraso = a


static func _abre(pacote: PackedByteArray, atraso: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if pacote.size() != TAMANHO or pacote[1] != 1 or pacote.decode_u8(5) != ENTRADA >> 8 or pacote.decode_u8(6) != ENTRADA & 255:
		return out
	var d := PackedByteArray([0x71, 0x6f, 0x61, 0x66, 0, 0, ENTRADA >> 8, ENTRADA & 255])
	d.append_array(pacote.slice(1))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_QOA
	w.data = d
	w.mix_rate = int(AudioServer.get_mix_rate())   # mesma taxa da saída = devolve as amostras exatas, sem mexer
	var pb := w.instantiate_playback()
	pb.start(0.0)
	var f := pb.mix_audio(1.0, ENTRADA)
	out.resize(TOTAL)
	var ac := 0.0
	for i in f.size() - atraso:
		ac = f[i + atraso].x + REALCE * ac
		if i >= AQUECE and i - AQUECE < TOTAL:
			out[i - AQUECE] = ac
	return out


static func numero(pacote: PackedByteArray) -> int:
	return pacote[0] if not pacote.is_empty() else 0
