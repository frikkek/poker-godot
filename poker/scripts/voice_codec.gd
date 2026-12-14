## Compressão simples da voz: mono, 12 kHz, 8 bits "mu-law" (a mesma ideia do telefone).
## Fica ~12 KB/s por pessoa falando; só envia enquanto a pessoa fala.
extends RefCounted

const RATE := 12000
const MU := 255.0


static func encode(samples: PackedFloat32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(samples.size())
	for i in samples.size():
		var x: float = clamp(samples[i], -1.0, 1.0)
		var y: float = sign(x) * log(1.0 + MU * abs(x)) / log(1.0 + MU)
		out[i] = int(round((y + 1.0) * 127.5))
	return out


static func decode(data: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(data.size())
	for i in data.size():
		var y: float = data[i] / 127.5 - 1.0
		out[i] = sign(y) * (pow(1.0 + MU, abs(y)) - 1.0) / MU
	return out
