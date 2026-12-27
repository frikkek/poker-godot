## Coisas que acontecem do nada no salão: ataque de dança, surto, pega-ladrão, desmaio, risada que pega, bunda na fogueira.
## O host sorteia; os amigos recebem "bicho_ev" (os passos e emotes já viajam no estado do salão).
extends Node

const Toon := preload("res://scripts/toon.gd")
const Falas := preload("res://scripts/falas.gd")
const Sfx := preload("res://scripts/sfx.gd")
const TIPOS := {"emote": 5.0, "danca": 2.0, "surto": 2.5, "ladrao": 1.6, "desmaio": 1.4, "risada": 1.6, "fogueira": 1.6}
const SOLTOS := ["mortal", "flexao", "comemorar", "agachadinho", "robo", "galinha", "disco", "chorar", "facepalm", "bravo", "rir", "sapateado"]
const RAIO_FOGO := 0.55

var lobby: Node3D
var espera := 22.0
var _meu := 0.0          # segundos que EU ainda queimo


func _process(delta: float) -> void:
	_meu -= delta
	var fogo: Vector3 = lobby.casa.fogueira
	if fogo != Vector3.INF and _meu < -1.0 and not lobby.stunned and lobby.my_seat.is_empty() and _perto(lobby.player.global_position, fogo) < RAIO_FOGO + 0.1:
		queima_eu()
	if Net.is_client():
		return
	if fogo != Vector3.INF:
		for n in lobby.npcs:
			if not n.down and n.intent != "panico" and _perto(n.global_position, fogo) < RAIO_FOGO + 0.15:
				queima(n)
	espera -= delta
	if espera <= 0.0:
		espera = randf_range(16.0, 34.0)
		sorteia()


static func _perto(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() if absf(a.y - b.y) < 1.0 else 99.0


func livres() -> Array:
	return lobby.npcs.filter(func(n): return not n.down and not n.toon.sitting and n.prog.is_empty() and not n._mandado and not n.intent in ["panico", "seguir", "parado", "foge", "conversa", "acenar"] and n.toon.emote == "")


func sorteia(qual := "") -> String:
	var ls := livres()
	if ls.is_empty():
		return ""
	if qual == "":
		var x := randf() * 15.7
		for k in TIPOS:
			qual = k
			x -= TIPOS[k]
			if x <= 0.0:
				break
	var n: Node3D = ls.pick_random()
	match qual:
		"emote":
			n.party(4.5)
			n.toon.play_emote(SOLTOS.pick_random())
			if randf() < 0.6:
				_diz(n, Falas.DO_NADA)
		"danca":   # um puxa, quem está perto entra no passo
			var d: String = Toon.DANCES.pick_random()
			for o in _roda(n, ls, 5.0, 4):
				o.party(9.0)
				o.toon.play_emote(d)
			_diz(n, Falas.PUXA_DANCA)
		"surto":
			corre(n, randf_range(5.0, 8.0), false)
			_diz(n, Falas.SURTO)
			for o in _roda(n, ls, 5.0, 3).slice(1):   # quem está perto corre junto sem saber por quê
				if randf() < 0.55:
					Net.after(o, randf_range(0.6, 1.4), func():
						if not o.down and not o.toon.sitting:
							corre(o, randf_range(3.0, 5.0), false)
							_diz(o, Falas.SURTO_JUNTO))
		"ladrao":
			var dois := _roda(n, ls, 25.0, 2)
			if dois.size() < 2:
				return ""
			corre(n, 8.0, false)
			corre(dois[1], 7.6, false, n)
			_diz(dois[1], Falas.PEGA)
		"desmaio":
			_diz(n, Falas.DESMAIO)
			Net.after(n, 1.3, func():
				if not n.down and not n.toon.sitting:
					var v: Vector3 = -n.toon.global_basis.z * 1.6 + Vector3(0, 0.6, 0)
					n.knock(v)
					Net.lobby_event_send("knock", [lobby.npcs.find(n), v.x, v.y, v.z, 0.0, -99.0, 0.0])
					lobby.crowd(n.global_position, ["shock", "rir", "facepalm"], 5.0))
		"risada":
			var k := 0
			for o in _roda(n, ls, 5.0, 5):
				Net.after(o, k * 0.7, func():
					if not o.down and not o.toon.sitting:
						o.party(3.5)
						o.toon.play_emote("rir"))
				k += 1
			_diz(n, Falas.RISADA)
		"fogueira":
			if lobby.casa.fogueira == Vector3.INF:
				return ""
			ls.sort_custom(func(a, b): return a.global_position.distance_squared_to(lobby.casa.fogueira) < b.global_position.distance_squared_to(lobby.casa.fogueira))
			ls[0].vai_no_fogo(lobby.casa.fogueira)
			n = ls[0]
			_diz(n, Falas.FRIO)
	return qual


## O bicho e os livres mais perto dele, até "quantos".
func _roda(n: Node3D, ls: Array, raio: float, quantos: int) -> Array:
	var r := ls.filter(func(o): return o != n and o.global_position.distance_to(n.global_position) < raio)
	r.sort_custom(func(a, b): return a.global_position.distance_squared_to(n.global_position) < b.global_position.distance_squared_to(n.global_position))
	return [n] + r.slice(0, quantos - 1)


func corre(n: Node3D, secs: float, fogo: bool, presa: Node3D = null) -> void:
	n.entra_em_panico(secs, presa)
	_mostra(n.toon, secs, fogo, presa == null)
	Net.lobby_event_send("bicho_ev", [lobby.npcs.find(n), secs, fogo, presa == null])


func queima(n: Node3D) -> void:
	corre(n, randf_range(5.0, 7.0), true)
	_diz(n, Falas.QUEIMA)
	lobby.crowd(n.global_position, ["rir", "shock", "facepalm"], 6.0)


func queima_eu() -> void:
	_meu = 5.0
	_mostra(lobby.toon, 5.0, true, true)
	Net.lobby_event_send("bicho_ev", [-1, 5.0, true, true])
	Net.toast("Sua bunda está pegando fogo! Corre que apaga!", 3.5)
	if not Net.is_client():
		lobby.crowd(lobby.player.global_position, ["rir", "shock", "palmas"], 7.0)


func queimando() -> bool:
	return _meu > 0.0


func _mostra(t: Node3D, secs: float, fogo: bool, grita: bool) -> void:
	t.panico(secs, fogo)
	if grita:
		lobby._play_at(Sfx.cartoon("grito"), t.global_position + Vector3(0, 1, 0), 1.8, -3.0)
	if fogo:
		lobby._play_at(Sfx.get_sound("chama"), t.global_position + Vector3(0, 0.6, 0), 1.2, -2.0)


## Chegou pela rede: do host (um bicho) ou de um amigo que pisou na fogueira (-1).
func recebe(data: Array, de: int) -> void:
	if data.size() != 4 or not (data[1] is float or data[1] is int):
		return
	var i := int(data[0])
	var secs := clampf(float(data[1]), 0.5, 10.0)
	if i == -1:
		if lobby.remotes.has(de):
			_mostra(lobby.remotes[de].toon, secs, bool(data[2]), true)
			if Net.is_host():
				lobby.crowd(lobby.remotes[de].node.global_position, ["rir", "shock", "palmas"], 7.0)
	elif Net.is_client() and i >= 0 and i < lobby.npcs.size():
		_mostra(lobby.npcs[i].toon, secs, bool(data[2]), bool(data[3]))


func _diz(n: Node3D, lista: Array) -> void:
	var s: String = Falas.parte(n.look, lista).pick_random()
	n.say(s, 2.6)
	Net.lobby_event_send("resposta", [lobby.npcs.find(n), "", s])
