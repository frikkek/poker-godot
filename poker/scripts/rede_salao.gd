## Empacota as posições do salão em poucos bytes (~20 por pessoa, em vez de ~120).
## Assim um mundo cheio (12 amigos + bichos) cabe num pacote só e não engasga a conexão.
## Quem usa é o net.gd; o resto do jogo continua vendo listas normais.
## Jogador: [x, y, z, giro, passo, braçoE, braçoD, emote, sentado, item]
## Bicho:   [x, z, giro, passo, emote, falando, y, sentado]
extends RefCounted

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
	b.put_u8(1 if bool(s[8]) else 0)
	_put_str(b, str(s[7]))
	_put_str(b, str(s[9]))


static func _read_player(b: StreamPeerBuffer) -> Array:
	if b.get_available_bytes() < 13:
		return []
	var x := b.get_16() / POS
	var y := b.get_16() / POS
	var z := b.get_16() / POS
	var yaw := b.get_16() / 10000.0
	var walk := b.get_u8() / 20.0
	var arms := b.get_u8()
	var sit := b.get_u8() == 1
	var emote := _get_str(b)
	return [x, y, z, yaw, walk, arms & 15, arms >> 4, emote, sit, _get_str(b)]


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
		_put_str(b, str(s[4]))
	return b.data_array


static func unpack_world(data: PackedByteArray) -> Dictionary:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	var p := {}
	var n: Array = []
	if data.is_empty():
		return {"p": p, "n": n}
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
		if b.get_available_bytes() < 11:
			break
		var x := b.get_16() / POS
		var y := b.get_16() / POS
		var z := b.get_16() / POS
		var yaw := b.get_16() / 10000.0
		var walk := b.get_u8() / 20.0
		var flags := b.get_u8()
		n.append([x, z, yaw, walk, _get_str(b), flags & 1 == 1, y, flags & 2 == 2])
	return {"p": p, "n": n}
