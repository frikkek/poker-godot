## Roleta-russa de pólvora (de desenho animado) na sala dos fundos: seis cadeiras, um revólver com UM tiro de fuligem.
## Quem está na vez puxa o gatilho no próprio nariz: "clique" passa adiante, "BUM" deixa o focinho preto e derruba da cadeira.
## Ninguém se machuca. O último limpo leva o pote. O host manda em tudo: só ele sabe onde está a bala.
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Pistola := preload("res://scripts/pistola.gd")
const Falas := preload("res://scripts/falas.gd")
const Chars := preload("res://scripts/characters.gd")
const MESA := Vector3(6.0, 0, 13.0)
const TOPO := 0.615 * 0.72
const LUGARES := 6
const APOSTA := 50
const PRAZO := 14.0        # segundos para puxar (depois puxa sozinho)

var lobby: Node3D
var cadeiras: Array = []     # assentos do salão, na ordem da mesa
var arma: Node3D
# ---- o que todos sabem
var fase := "espera"         # espera, chama, vez, puxa, fim
var quem: Array = [0, 0, 0, 0, 0, 0]   # dono de cada lugar (0 = vazio, id de jogador, -1-i = bicho)
var vivos: Array = []        # lugares ainda no jogo
var vez := -1
var pote := 0
var girou := {}              # lugar → já usou a girada
var _t := 0.0                # tempo nesta fase
# ---- só o host
var _bala := 0
var _tiro := 0
var _pensa := 0.0
var _relogio := 0.0
# ---- tela
var _pos_arma := Transform3D()
var _pagou := false
var _nome := {}


func setup(l: Node3D) -> void:
	lobby = l
	var c: Node3D = lobby.casa
	c.movel("fundos", "casa_mesa_russa", MESA)
	for k in LUGARES:
		var a := TAU * k / LUGARES
		var em := MESA + Vector3(sin(a), 0, cos(a)) * 1.13
		c.movel("fundos", "casa_cadeira", em, a + PI, 1.0, false)   # de frente para a mesa
		c.assento(em, a + PI, c.Medidas.ASSENTO, {"russa": k, "out": MESA + Vector3(sin(a), 0, cos(a)) * 1.75 + Vector3(0, 0.05, 0)}, "casa_cadeira")
		cadeiras.append(lobby.seats.back())
	c._luzinha(c.salas["fundos"], MESA + Vector3(0, 2.1, 0), Color(1, 0.78, 0.5), 1.8, 4.5)
	arma = Pistola.make()
	arma.scale = Vector3.ONE * 1.15
	add_child(arma)
	_pos_arma = _na_mesa()
	arma.global_transform = _pos_arma


func host() -> bool:
	return not Net.is_client()


func eu() -> int:
	return 1 if Net.mode == Net.Mode.SOLO else multiplayer.get_unique_id()


func boneco(dono: int) -> Node3D:
	if dono == 0:
		return null
	if dono == eu():
		return lobby.toon
	if dono < 0:
		var i := -1 - dono
		return lobby.npcs[i].toon if i < lobby.npcs.size() else null
	return lobby.remotes[dono].toon if lobby.remotes.has(dono) else null


## Meu lugar na mesa (-1 = não estou sentado nela).
func meu() -> int:
	return int(lobby.my_seat.get("russa", -1))


func minha_vez() -> bool:
	return fase == "vez" and vez >= 0 and quem[vez] == eu() and meu() == vez


## A mão direita deste dono está com o revólver? (dono 0 = eu, como nos instrumentos)
func ocupa(dono: int) -> bool:
	var d := eu() if dono == 0 else dono
	return fase in ["vez", "puxa"] and vez >= 0 and quem[vez] == d


func opcao() -> Dictionary:
	if meu() < 0:
		return {}
	if fase == "espera":
		return {"hint": "[F] Roleta-russa de pólvora (%d fichas)" % APOSTA, "act": pede.bind("comeca")}
	if minha_vez():
		return {"hint": "[F] Puxar o gatilho   " + ("" if girou.has(vez) else "[R] Girar o tambor"), "act": pede.bind("puxa")}
	return {}


func dica() -> String:
	if meu() < 0:
		return ""
	if fase == "espera":
		return str(opcao().hint)
	if fase == "chama":
		return "Esperando a mesa... %d" % ceili(maxf(0.0, 8.0 - _t))
	if minha_vez():
		return "%s   %d" % [opcao().hint, ceili(maxf(0.0, PRAZO - _t))]
	if vivos.has(meu()):
		return "Vez de %s   Pote %d" % [nome(quem[vez]) if vez >= 0 else "...", pote]
	return ""


func nome(dono: int) -> String:
	if dono < 0 and -1 - dono < lobby.npcs.size():
		return str(Chars.by_id(lobby.npcs[-1 - dono].look).get("name", "?"))
	return str(lobby.remotes[dono].name) if lobby.remotes.has(dono) else "você"


## Pedido de quem está sentado: vai para o host.
func pede(o: String) -> void:
	if o == "comeca" and Settings.fichas < APOSTA:
		Settings.fichas_para_jogar()
	if host():
		_pedido(o, eu())
	else:
		Net.lobby_event_send("rr", [o])


func _lugar_de(dono: int) -> int:
	return quem.find(dono)


func _pedido(o: String, de: int) -> void:
	_ve_cadeiras()
	var k := _lugar_de(de)
	if k < 0:
		return
	match o:
		"comeca":
			if fase == "espera":
				_muda(["chama"])
				_convida(3)
		"puxa":
			if fase == "vez" and k == vez:
				_puxa()
		"gira":
			if fase == "vez" and k == vez and not girou.has(k):
				_bala = randi() % 6
				_tiro = 0
				_muda(["gira", k])


## Bichos livres por perto vêm sentar (também no meio: jogam a próxima rodada).
func _convida(quantos: int) -> void:
	var l: Array = lobby.npcs.filter(func(n): return not n.down and n.seat.is_empty() and n.intent != "conversa" and (n.prog.is_empty() or n.prog.tipo != "piano"))
	l.sort_custom(func(a, b): return a.global_position.distance_to(MESA) < b.global_position.distance_to(MESA))
	for n in l:
		if quantos <= 0:
			return
		for k in LUGARES:
			var s: Dictionary = cadeiras[k]
			if s.who == null and quem[k] == 0 and not lobby._seat_taken(s):
				n.vai_sentar(s, 40.0)
				quantos -= 1
				break


## Quem está sentado em cada cadeira (só o host pergunta; os outros recebem a lista).
func _ve_cadeiras() -> void:
	var q: Array = []
	for k in LUGARES:
		var d := 0
		if meu() == k:
			d = eu()
		for id in lobby.remotes:
			var r: Dictionary = lobby.remotes[id]
			if r.toon.sitting and (r.target as Vector3).distance_to(cadeiras[k].pos) < 0.35:
				d = id
		for i in lobby.npcs.size():
			var n: Node3D = lobby.npcs[i]
			if d == 0 and n.toon.sitting and not n.seat.is_empty() and int(n.seat.get("russa", -1)) == k:
				d = -1 - i
		q.append(d)
	if q != quem:
		quem = q
		Net.lobby_event_send("rr", ["mesa"] + q)


## Aplica e conta para todo mundo.
func _muda(d: Array) -> void:
	_aplica(d)
	Net.lobby_event_send("rr", d)


func evento(d: Array, de: int) -> void:
	if d.is_empty() or d.size() > 9:
		return
	var o := str(d[0])
	if host():
		if o in ["comeca", "puxa", "gira"] and d.size() == 1:
			_pedido(o, de)
		return
	if de != 1:   # só o host manda na mesa
		return
	if o == "mesa" and d.size() == 7:
		quem = d.slice(1).map(func(x): return int(x))
	else:
		_aplica(d)


func _aplica(d: Array) -> void:
	_t = 0.0
	match str(d[0]):
		"chama":
			fase = "chama"
		"rodada":   # começou: [máscara de quem joga]
			vivos = []
			girou = {}
			for k in LUGARES:
				if int(d[1]) >> k & 1:
					vivos.append(k)
			pote = APOSTA * vivos.size()
			_pagou = vivos.has(meu()) and quem[meu()] == eu()
			if _pagou:
				Settings.set_fichas(maxi(0, Settings.fichas - APOSTA))
			lobby._play_at(Sfx.get_sound("tambor"), MESA + Vector3(0, TOPO, 0), 1.6, 0.0)
		"vez":
			fase = "vez"
			vez = clampi(int(d[1]), 0, LUGARES - 1)
		"gira":
			fase = "vez"
			girou[int(d[1])] = true
			lobby._play_at(Sfx.get_sound("tambor"), arma.global_position, 1.6, 2.0)
			var t := arma.find_child("Tambor", true, false) as Node3D
			if t != null:
				create_tween().tween_property(t, "rotation:z", t.rotation.z + TAU * 5.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		"puxa":
			fase = "puxa"
			vez = clampi(int(d[1]), 0, LUGARES - 1)
			Net.after(self, 1.1, _estoura.bind(vez, int(d[2]) == 1))
		"fim":
			fase = "fim"
			var g := clampi(int(d[1]), 0, LUGARES - 1)
			var t := boneco(quem[g])
			if t != null:
				t.react("win")
				var em: Vector3 = t.global_position + Vector3(0, 1.7, 0)
				lobby.toys.confetti(em, 45)
				lobby._play_at(Sfx.get_sound("moedas"), em, 1.7)
				lobby.crowd(em, ["win", "palmas"])
			if quem[g] == eu() and _pagou:
				Settings.set_fichas(Settings.fichas + pote)
				lobby.toys.popup("+%s" % Settings.fmt(pote), MESA + Vector3(0, 1.5, 0), Color(1, 0.85, 0.3))
			elif quem[g] < 0:
				_fala(quem[g], Falas.RUSSA_GANHOU)
			vivos = []
		"nada":
			fase = "espera"
			vez = -1
			vivos = []


## O cão bateu: clique ou BUM.
func _estoura(k: int, bum: bool) -> void:
	if fase != "puxa":
		return
	var t := boneco(quem[k])
	var boca := arma.find_child("Boca", true, false) as Node3D
	Pistola.fire_anim(arma)
	if not bum:
		lobby._play_at(Sfx.get_sound("clique"), boca.global_position, 0.0, 4.0)
		if t != null:
			t.react("palmas")
			_fala(quem[k], Falas.RUSSA_ALIVIO)
		return
	if t == null:
		return
	var cara: Vector3 = t.head.global_transform * Vector3(0, 0.15, -0.15)
	Pistola.efeito(lobby, boca.global_position, cara, quem[k] != eu(), lobby.camera, func() -> Variant: return boca.global_position)
	t.scorch(4.0)
	vivos.erase(k)
	var tras: Vector3 = t.global_basis.z.normalized()   # cai para trás, com cadeira e tudo
	lobby._play_at(Sfx.cartoon("queda"), t.global_position + Vector3(0, 0.5, 0), 1.4)
	lobby.crowd(t.global_position, ["shock", "rir"])
	if quem[k] == eu():
		lobby._knock_me(tras * 3.2 + Vector3(0, 2.4, 0), cara)
	elif quem[k] < 0 and host():
		var i: int = -1 - quem[k]
		var n: Node3D = lobby.npcs[i]
		var p := tras * 3.2 + Vector3(0, 2.4, 0)
		Net.after(n, 0.4, func(): n.say(Chars.line(n.look, "tiro"), 1.8))
		n.knock(p, cara)
		Net.lobby_event_send("knock", [i, p.x, p.y, p.z] + lobby._ponto(cara, n.global_position))


func _fala(dono: int, lista: Array) -> void:
	if dono >= 0 or -1 - dono >= lobby.npcs.size() or randf() > 0.7:
		return
	var n: Node3D = lobby.npcs[-1 - dono]
	n.say(n._papo(lista), 2.4)


func _puxa() -> void:
	var bum := _tiro == _bala
	_tiro += 1
	_muda(["puxa", vez, 1 if bum else 0])
	if bum:
		_bala = randi() % 6
		_tiro = 0


func _proximo() -> void:
	var l: Array = vivos.filter(func(k): return quem[k] != 0)
	if l.size() <= 1:
		_muda(["fim", l[0]] if l.size() == 1 else ["nada"])
		return
	for d in range(1, LUGARES + 1):
		var k := (vez + d) % LUGARES
		if l.has(k):
			_pensa = randf_range(1.6, 3.6)
			_muda(["vez", k])
			if quem[k] < 0 and randf() < 0.45:
				_fala(quem[k], Falas.RUSSA_VEZ)
			return


## O host cuida do relógio e dos bichos.
func _juiz(delta: float) -> void:
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = 0.35
		_ve_cadeiras()
	for k in LUGARES:   # quem está jogando não levanta no meio
		if quem[k] < 0 and (vivos.has(k) or fase == "chama"):
			var n: Node3D = lobby.npcs[-1 - quem[k]]
			n._stay = maxf(n._stay, 4.0)
	match fase:
		"chama":
			var l: Array = range(LUGARES).filter(func(k): return quem[k] != 0)
			if not l.any(func(k): return quem[k] > 0):
				_muda(["nada"])
			elif _t > 8.0 and l.size() >= 2 or _t > 3.0 and l.size() >= 4:
				_bala = randi() % 6
				_tiro = 0
				var m := 0
				for k in l:
					m |= 1 << k
				_muda(["rodada", m])
				vez = l.pick_random()
				_proximo()
			elif _t > 25.0:
				_muda(["nada"])
			elif int(_t) % 6 == 5 and _t - delta < floorf(_t):
				_convida(1)
		"vez":
			if quem[vez] == 0 or not vivos.has(vez):   # levantou da mesa: está fora
				vivos.erase(vez)
				_proximo()
			elif quem[vez] < 0 and _t > _pensa:
				if not girou.has(vez) and _tiro >= 3 and randf() < 0.6:
					_pedido_bicho_gira()
				else:
					_puxa()
			elif _t > PRAZO:
				_puxa()
		"puxa":
			if _t > 3.0:
				_proximo()
		"fim":
			if _t > 4.0:
				_muda(["nada"])


func _pedido_bicho_gira() -> void:
	_bala = randi() % 6
	_tiro = 0
	_pensa = 1.8
	_muda(["gira", vez])


## A mesa toda se encara: olham para quem está com o revólver; quem está com ele olha para o próximo da roda.
var _encara := {}      # lugar → [quem ele olha, até quando]


func _olhares(delta: float) -> void:
	var gente: Array = range(LUGARES).filter(func(k): return quem[k] != 0)
	for k in gente:
		var t := boneco(quem[k])
		if t == null or not t.sitting or t.mole != null or gente.size() < 2:
			continue
		var e: Array = _encara.get(k, [-1, 0.0])
		if vez >= 0 and fase in ["vez", "puxa"] and vez != k and quem[vez] != 0:
			e = [vez, 0.0]
		elif Time.get_ticks_msec() / 1000.0 > float(e[1]) or not gente.has(e[0]) or e[0] == k:   # conversa de olhares
			e = [gente.filter(func(x): return x != k).pick_random(), Time.get_ticks_msec() / 1000.0 + randf_range(1.2, 3.0)]
		_encara[k] = e
		if fase == "puxa" and vez == k:
			continue   # encara o cano
		var b := boneco(quem[e[0]])
		if b == null:
			continue
		if quem[k] == eu():   # a minha cabeça segue a minha câmera
			continue
		var ate: Vector3 = b.olhos_mundo() if quem[e[0]] != eu() or lobby.third else lobby.camera.global_position
		t.olhar_para(ate, 0.3)
		var l: Vector3 = t.global_basis.orthonormalized().inverse() * (ate - t.olhos_mundo())
		t.head.rotation.y = lerp_angle(t.head.rotation.y, clampf(atan2(-l.x, -l.z), -1.2, 1.2), minf(1.0, delta * 7.0))
		t.head.rotation.x = lerp_angle(t.head.rotation.x, clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.5, 0.4), minf(1.0, delta * 7.0))


func _na_mesa() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI / 2), MESA + Vector3(0, TOPO + 0.045, 0))


func _process(delta: float) -> void:
	if lobby == null or lobby.player == null or not is_inside_tree():
		return
	_t += delta
	if host():
		_juiz(delta)
	var alvo := _na_mesa()
	var t: Node3D = boneco(quem[vez]) if vez >= 0 and fase in ["vez", "puxa"] else null
	if t != null and (vivos.has(vez) or fase == "puxa") and t.sitting:
		var b := t.global_basis.orthonormalized()
		var cara: Vector3 = t.head.global_transform * Vector3(0, 0.16, -0.1)
		if quem[vez] == eu() and not lobby.third:   # nos meus olhos: ele vira para mim
			b = lobby.camera.global_basis.orthonormalized()
			cara = lobby.camera.global_position
		var p := t.global_transform * Vector3(0.12, 0.42, -0.5)
		var olha := MESA + Vector3(0, 0.9, 0)
		if fase == "puxa" and _t < 1.75:   # sobe tremendo até a frente do focinho
			p = cara - b.z * (0.47 if quem[vez] != eu() or lobby.third else 0.5) + b.x * 0.05 - b.y * 0.05
			p += Vector3(sin(_t * 61.0), cos(_t * 53.0), 0) * 0.004
			olha = cara
		var z := (p - olha).normalized()   # o cano aponta para -Z
		var x := Vector3.UP.cross(z).normalized()
		alvo = Transform3D(Basis(x, z.cross(x), z), p)
	_olhares(delta)
	_pos_arma = _pos_arma.interpolate_with(alvo, clampf(delta * 7.0, 0.0, 1.0))
	arma.global_transform = _pos_arma.scaled_local(Vector3.ONE * 1.15)
	if t != null and t.sitting:   # mão no cabo
		var g := _pos_arma.basis
		t.agarra(1, _pos_arma * (Vector3(0.013, -0.052, 0.126) * 1.15), (-g.z - g.y * 0.3 - g.x * 0.3), -g.x, "arma")
