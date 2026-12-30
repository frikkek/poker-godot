## Empacota as posições do salão em poucos bytes (~20 por pessoa, em vez de ~120).
## Assim um mundo cheio (12 amigos + bichos) cabe num pacote só e não engasga a conexão.
## Quem usa é o net.gd; o resto do jogo continua vendo listas normais.
## Jogador: [x, y, z, giro, passo, braçoE, braçoD, emote, sentado, item, bêbado, mãoE, mãoD, cara dos olhos (bits), hora em que foi tirada (ms)]  (mãos: Vector3 a partir dos pés, ou null)
## Bicho:   [x, z, giro, passo, emote, falando, y, sentado, bêbado, o que leva (0 nada, 1 caneca, 2 bandeja, 3+ bandeja com o item do cardápio)]
## Brinquedo: [x, y, z, quatérnio]
## Esqueletos (ondas): [número, x, y, z, giro] em fila
extends RefCounted

const Relogio := preload("res://scripts/relogio_rede.gd")
const POS := 400.0   # 2,5 mm de precisão, até ±80 m


static func _put_pos(b: StreamPeerBuffer, v: float) -> void:
	b.put_16(clampi(roundi(v * POS), -32768, 32767))


static func _put_str(b: StreamPeerBuffer, s: String) -> void:
	var u := s.to_utf8_buffer().slice(0, 32)
	b.put_u8(u.size())
	b.put_data(u)


static func _get_str(b: StreamPeerBuffer) -> String:
	if b.get_available_bytes() < 1:
		return ""
	var n := b.get_u8()
	if n == 0 or n > b.get_available_bytes():
		return ""
	return (b.get_data(n)[1] as PackedByteArray).get_string_from_utf8()


static func _write_player(b: StreamPeerBuffer, s: Array) -> void:
	for k in 3:
		_put_pos(b, float(s[k]))
	b.put_16(roundi(wrapf(float(s[3]), -PI, PI) * 10000.0))
	b.put_u8(clampi(roundi(float(s[4]) * 20.0), 0, 255))
	b.put_u8((int(s[5]) & 15) | ((int(s[6]) & 15) << 4))
	b.put_u8((1 if bool(s[8]) else 0) | ((int(s[13]) & 63) << 1 if s.size() > 13 else 0))   # sentado + cara dos olhos
	_put_str(b, str(s[7]))
	_put_str(b, str(s[9]))
	b.put_u8(clampi(roundi((float(s[10]) if s.size() > 10 else 0.0) * 255.0), 0, 255))
	var hands := [s[11] if s.size() > 11 else null, s[12] if s.size() > 12 else null]
	b.put_u8((1 if hands[0] != null else 0) | (2 if hands[1] != null else 0))
	for h in hands:
		if h != null:
			_put_pos(b, h.x)
			_put_pos(b, h.y)
			_put_pos(b, h.z)
	b.put_u16(int(s[14]) if s.size() > 14 else Relogio.agora_ms())   # quando foi tirada: quem recebe desenha no ritmo certo


static func _read_player(b: StreamPeerBuffer) -> Array:
	if b.get_available_bytes() < 13:
		return []
	var x := b.get_16() / POS
	var y := b.get_16() / POS
	var z := b.get_16() / POS
	var yaw := b.get_16() / 10000.0
	var walk := b.get_u8() / 20.0
	var arms := b.get_u8()
	var sit_cara := b.get_u8()
	var sit := sit_cara & 1 == 1
	var emote := _get_str(b)
	var item := _get_str(b)
	if b.get_available_bytes() < 2:
		return []
	var drunk := b.get_u8() / 255.0
	var flags := b.get_u8()
	var hands := [null, null]
	for i in 2:
		if flags & (1 << i):
			if b.get_available_bytes() < 6:
				return []
			hands[i] = Vector3(b.get_16(), b.get_16(), b.get_16()) / POS
	if b.get_available_bytes() < 2:
		return []
	return [x, y, z, yaw, walk, arms & 15, arms >> 4, emote, sit, item, drunk, hands[0], hands[1], (sit_cara >> 1) & 63, b.get_u16()]


static func pack_player(state: Array) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	_write_player(b, state)
	return b.data_array


## Devolve [] se o pacote veio estragado.
static func unpack_player(data: PackedByteArray) -> Array:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	return _read_player(b)


static func pack_world(states: Dictionary) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	var p: Dictionary = states.get("p", {})
	var n: Array = states.get("n", [])
	b.put_u16(Relogio.agora_ms())
	b.put_u8(p.size())
	for id in p:
		b.put_32(int(id))
		_write_player(b, p[id])
	b.put_u8(n.size())
	for s in n:
		_put_pos(b, float(s[0]))
		_put_pos(b, float(s[6]))
		_put_pos(b, float(s[1]))
		b.put_16(roundi(wrapf(float(s[2]), -PI, PI) * 10000.0))
		b.put_u8(clampi(roundi(float(s[3]) * 20.0), 0, 255))
		b.put_u8((1 if bool(s[5]) else 0) | (2 if bool(s[7]) else 0))
		b.put_u8(clampi(roundi((float(s[8]) if s.size() > 8 else 0.0) * 255.0), 0, 255))
		b.put_u8(clampi(int(s[9]), 0, 255) if s.size() > 9 else 0)
		_put_str(b, str(s[4]))
	var o: Array = states.get("o", [])
	b.put_u8(o.size())
	for t in o:
		for k in 3:
			_put_pos(b, float(t[k]))
		for k in range(3, 7):
			b.put_8(clampi(roundi(float(t[k]) * 127.0), -127, 127))
	if states.has("z"):
		var z: PackedFloat32Array = states.z
		b.put_u8(z.size() / 5)
		for k in range(0, z.size() - 4, 5):
			b.put_32(int(z[k]))
			for i in range(1, 4):
				_put_pos(b, z[k + i])
			b.put_16(roundi(wrapf(z[k + 4], -PI, PI) * 10000.0))
	return b.data_array


static func unpack_world(data: PackedByteArray) -> Dictionary:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	var p := {}
	var n: Array = []
	if data.size() < 3:
		return {"p": p, "n": n}
	var hora := b.get_u16()
	for _k in b.get_u8():
		if b.get_available_bytes() < 4:
			break
		var id := b.get_32()
		var s := _read_player(b)
		if s.is_empty():
			break
		p[id] = s
	if b.get_available_bytes() < 1:
		return {"p": p, "n": n}
	for _k in b.get_u8():
		if b.get_available_bytes() < 13:
			break
		var x := b.get_16() / POS
		var y := b.get_16() / POS
		var z := b.get_16() / POS
		var yaw := b.get_16() / 10000.0
		var walk := b.get_u8() / 20.0
		var flags := b.get_u8()
		var drunk := b.get_u8() / 255.0
		var mao := b.get_u8()
		n.append([x, z, yaw, walk, _get_str(b), flags & 1 == 1, y, flags & 2 == 2, drunk, mao])
	var o: Array = []
	if b.get_available_bytes() >= 1:
		for _k in b.get_u8():
			if b.get_available_bytes() < 10:
				break
			var t: Array = []
			for k in 3:
				t.append(b.get_16() / POS)
			for k in 4:
				t.append(b.get_8() / 127.0)
			o.append(t)
	if b.get_available_bytes() >= 1:
		var z := PackedFloat32Array()
		for _k in b.get_u8():
			if b.get_available_bytes() < 12:
				break
			z.append_array([float(b.get_32()), b.get_16() / POS, b.get_16() / POS, b.get_16() / POS, b.get_16() / 10000.0])
		return {"p": p, "n": n, "o": o, "z": z, "t": hora}
	return {"p": p, "n": n, "o": o, "t": hora}
