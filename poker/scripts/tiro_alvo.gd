## Tiro ao alvo no quintal de faroeste: 45 segundos, bandidos de tábua nas janelas, patos no trilho, latas e garrafas na cerca.
## Todo mundo joga junto e vê os mesmos alvos (a lista nasce de uma semente). Quem atira decide o próprio acerto e avisa.
## Bichos do salão também entram para competir. Cada ponto vira uma ficha.
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Pistola := preload("res://scripts/pistola.gd")
const Falas := preload("res://scripts/falas.gd")
const UITema := preload("res://scripts/ui/ui_theme.gd")
const Casa := preload("res://scripts/casa.gd")
const DURA := 45.0
const LINHA := 12.3            # z do balcão
const JANELAS := [-1.55, -2.65, -3.75, -4.94, -7.04, -8.23, -9.33, -10.43]
const CERCA := [-9.4, -8.25, -7.1, -5.95, -4.8, -3.65, -2.5]
const Z_CERCA := 16.4
const Z_PATO := 18.1
const PONTOS := {"bandido": 25, "pato": 15, "garrafa": 10, "lata": 10}
const MEIO := {"bandido": [0.48, 0.34], "pato": [0.19, 0.2], "garrafa": [0.15, 0.13], "lata": [0.08, 0.12]}   # [altura do meio, raio]

var lobby: Node3D
var fase := "parado"           # parado, conta, vai
var tempo := 0.0
var alvos: Array = []          # {tipo, t, dura, x, sentido, no, morto}
var pontos := {}               # dono → pontos
var balas := 6
var _recarga := 0.0
var _bichos := {}              # bicho → {t, arma}
var _painel: Control
var _marca := 0.0              # X da mira depois de acertar
var _ult := 0


func setup(l: Node3D) -> void:
	lobby = l
	var c: Node3D = lobby.casa
	var s: Node3D = c.salas["faroeste"]
	var mad := preload("res://scripts/materiais.gd").wood(Color(0.46, 0.29, 0.16))
	c.caixa(s, Vector3(7.0, 0.07, 0.42), Vector3(-6, 0.6, LINHA), mad)          # balcão de onde se atira
	for x in [-9.3, -7.1, -4.9, -2.7]:
		c.caixa(s, Vector3(0.12, 0.58, 0.12), Vector3(x, 0.29, LINHA), mad)
	c.caixa(s, Vector3(7.0, 0.24, 0.04), Vector3(-6, 0.44, LINHA + 0.12), mad)
	c.parede_fis(s, Vector3(7.0, 0.63, 0.42), Vector3(-6, 0.315, LINHA))
	c.caixa(s, Vector3(7.7, 0.07, 0.2), Vector3(-6, 0.86, Z_CERCA), mad)         # cerca das latas
	for x in [-9.7, -7.2, -4.8, -2.3]:
		c.caixa(s, Vector3(0.12, 0.86, 0.1), Vector3(x, 0.43, Z_CERCA), mad)
	c.caixa(s, Vector3(9.0, 0.42, 0.06), Vector3(-6, 0.21, Z_PATO - 0.12), mad)  # os patos passam atrás desta tábua


func eu() -> int:
	return 1 if Net.mode == Net.Mode.SOLO else multiplayer.get_unique_id()


func jogando() -> bool:
	return fase == "vai" and lobby.item in ["pistola", "escopeta"] and Casa.sala_de(lobby.player.global_position) == "faroeste"


func opcao() -> Dictionary:
	var p: Vector3 = lobby.player.global_position
	if fase != "parado" or absf(p.x + 6.0) > 3.9 or p.z < LINHA - 1.9 or p.z > LINHA:
		return {}
	return {"hint": "[F] Tiro ao alvo", "act": comeca}


func comeca() -> void:
	if not lobby.item in ["pistola", "escopeta"]:
		lobby._equip("pistola")
	if Net.is_client():
		Net.lobby_event_send("ta", ["pede"])
	else:
		_abre()


func _abre() -> void:   # host
	if fase != "parado":
		return
	var s := randi() % 1000000
	_inicio(s)
	Net.lobby_event_send("ta", ["vai", s])
	var l: Array = lobby.npcs.filter(func(n): return not n.down and n.seat.is_empty() and n.intent != "conversa" and n.prog.is_empty())
	l.sort_custom(func(a, b): return a.global_position.distance_to(Vector3(-6, 0, 11)) < b.global_position.distance_to(Vector3(-6, 0, 11)))
	for k in mini(2, l.size()):
		l[k].vai_programa({"alvo": Vector3([-8.6, -3.4][k], 0, LINHA - 0.55), "olha": Vector3([-8.6, -3.4][k], 0, 18), "sala": "faroeste", "tipo": "tiro"}, DURA + 6.0)
		_bichos[lobby.npcs.find(l[k])] = {"t": randf_range(4.0, 6.0), "arma": null}


func _inicio(semente: int) -> void:
	_limpa()
	pontos = {}
	balas = 6
	_recarga = 0.0
	tempo = -3.2
	fase = "conta"
	_ult = 4
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var t := 0.2
	while t < DURA - 1.8:
		var k := t / DURA
		var tipo: String = ["bandido", "bandido", "pato", "garrafa", "lata"][r.randi() % 5]
		var a := {"tipo": tipo, "t": t, "dura": lerpf(2.7, 1.6, k), "x": 0.0, "sentido": 1.0 if r.randf() < 0.5 else -1.0, "no": null, "morto": false}
		match tipo:
			"bandido": a.x = JANELAS[r.randi() % JANELAS.size()]
			"pato": a.dura = lerpf(6.0, 3.6, k)
			_:
				a.x = CERCA[r.randi() % CERCA.size()]
				a.dura += 1.4
		for b in alvos:   # não nasce dois no mesmo lugar
			if b.tipo != "pato" and tipo != "pato" and absf(b.x - a.x) < 0.3 and b.t + b.dura > t and (b.tipo == "bandido") == (tipo == "bandido"):
				a.t = b.t + b.dura + 0.15
		if a.t + a.dura < DURA + 1.0:
			alvos.append(a)
		t += r.randf_range(0.65, 1.15) * lerpf(1.15, 0.6, k)


func _limpa() -> void:
	for a in alvos:
		if a.no != null and is_instance_valid(a.no):
			a.no.queue_free()
	alvos = []


## Onde o alvo está agora (chão do modelo).
func _onde(a: Dictionary) -> Vector3:
	var u := (tempo - float(a.t)) / float(a.dura)
	if a.tipo == "bandido":
		var h := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.86, 1.0, u))
		return Vector3(a.x, lerpf(0.0, 0.84, h), 19.5)
	if a.tipo == "pato":
		return Vector3(-6.0 + (u - 0.5) * 8.6 * float(a.sentido), 0.34 + absf(sin(tempo * 7.0)) * 0.04, Z_PATO)
	return Vector3(a.x, 0.895, Z_CERCA)


func pode_atirar() -> bool:
	if not jogando():
		return true
	if balas <= 0 or _recarga > 0.0:
		lobby._play_at(Sfx.get_sound("clique"), lobby.camera.global_position, 0.0, 0.0)
		recarrega()
		return false
	return true


func recarrega() -> void:
	if jogando() and _recarga <= 0.0 and balas < 6:
		_recarga = 1.0
		lobby._play_at(Sfx.get_sound("tambor"), lobby.player.global_position + Vector3(0, 1, 0), 1.0, -2.0)


## Atirei: acertou algum alvo? (raio contra uma bola no meio de cada alvo)
func tiro(o: Vector3, dir: Vector3, bate: Vector3, gasta := true) -> bool:
	if not jogando():
		return false
	if gasta:
		balas -= 1
	var melhor := -1
	var md := INF
	for i in alvos.size():
		var a: Dictionary = alvos[i]
		if a.morto or tempo < a.t or tempo > a.t + a.dura:
			continue
		var c: Vector3 = _onde(a) + Vector3(0, MEIO[a.tipo][0], 0)
		var d := (c - o).dot(dir)
		if d > 0.0 and d < md and d < o.distance_to(bate) + 0.6 and (o + dir * d).distance_to(c) < float(MEIO[a.tipo][1]):
			md = d
			melhor = i
	if melhor < 0:
		return false
	_acerta(melhor, eu())
	_marca = 0.18
	Net.lobby_event_send("ta", ["acerta", melhor])
	return true


func _acerta(i: int, dono: int) -> void:
	if i < 0 or i >= alvos.size() or alvos[i].morto:
		return
	var a: Dictionary = alvos[i]
	a.morto = true
	var em := _onde(a) + Vector3(0, MEIO[a.tipo][0], 0)
	pontos[dono] = int(pontos.get(dono, 0)) + int(PONTOS[a.tipo])
	lobby.toys.popup("+%d" % PONTOS[a.tipo], em + Vector3(0, 0.35, -0.2), Color(1, 0.85, 0.3) if dono == eu() else Color(0.85, 0.9, 1))
	lobby._play_at(Sfx.get_sound({"lata": "lata", "garrafa": "vidro", "pato": "sino", "bandido": "madeira"}[a.tipo]), em, 1.2, 2.0)
	if a.no == null or not is_instance_valid(a.no):
		return
	var n: Node3D = a.no
	a.no = null
	var tw := n.create_tween()
	match a.tipo:
		"lata":
			var v := Vector3(randf_range(-0.6, 0.6), 0, randf_range(0.8, 1.6))
			var p0 := n.position
			tw.tween_method(func(u: float):
				n.position = p0 + v * u + Vector3(0, 3.4 * u - 4.6 * u * u, 0)
				n.rotation = Vector3(u * 14.0, 0, u * 9.0), 0.0, 0.95, 0.95)
		"garrafa":
			lobby._shatter(em, (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0))
			tw.tween_interval(0.01)
		_:   # tábua tomba para trás
			tw.tween_property(n, "rotation:x", -1.5 if a.tipo == "bandido" else 1.5, 0.18).set_trans(Tween.TRANS_BACK)
			tw.tween_property(n, "position:y", -0.6, 0.25)
	tw.tween_callback(n.queue_free)


func evento(d: Array, de: int) -> void:
	if d.is_empty():
		return
	match str(d[0]):
		"pede":
			if not Net.is_client():
				_abre()
		"vai":
			if de == 1 and d.size() == 2:
				_inicio(int(d[1]))
		"acerta":
			if d.size() == 2 and fase == "vai":
				_acerta(int(d[1]), de)
		"bicho":
			if de == 1 and d.size() == 4:
				_bicho_atira(int(d[1]), int(d[2]), int(d[3]) == 1)


## Um bicho dá um tiro (o host sorteia; todos veem).
func _bicho_atira(i: int, k: int, acertou: bool) -> void:
	if i < 0 or i >= lobby.npcs.size() or k < 0 or k >= alvos.size():
		return
	if not _bichos.has(i):
		_bichos[i] = {"t": 9.0, "arma": null}
	var t: Node3D = lobby.npcs[i].toon
	if _bichos[i].arma == null or not is_instance_valid(_bichos[i].arma):
		_bichos[i].arma = lobby._gun_on_toon(t)
	t.arm_pose[1] = 4
	t.arm_kick = 0.4
	var g: Node3D = _bichos[i].arma
	var boca := g.find_child("Boca", true, false) as Node3D
	var em := _onde(alvos[k]) + Vector3(0, MEIO[alvos[k].tipo][0], 0)
	g.dispara(em)
	lobby._gun_fx(boca.global_position, em if acertou else em + Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 0.7), 0), true)
	if acertou:
		_acerta(k, -1 - i)


func _process(delta: float) -> void:
	_marca -= delta
	if fase == "parado" or lobby == null:
		if _painel != null:
			_painel.visible = false
		return
	tempo += delta
	if _recarga > 0.0:
		_recarga -= delta
		if _recarga <= 0.0:
			balas = 6
	if fase == "conta":
		var c := ceili(-tempo)
		if c < _ult and c >= 0:
			_ult = c
			lobby._play_at(Sfx.get_sound("sino" if c == 0 else "tique"), Vector3(-6, 2, 15), 1.2, 0.0 if c == 0 else 8.0)
		if tempo >= 0.0:
			fase = "vai"
	for a in alvos:
		if a.morto:
			continue
		var on: bool = tempo >= a.t and tempo <= a.t + a.dura
		if on and a.no == null:
			a.no = lobby.casa._peca(lobby.casa.salas["faroeste"], "casa_alvo_" + str(a.tipo), _onde(a), PI if a.tipo != "pato" or a.sentido > 0.0 else 0.0)
			if a.tipo == "bandido":
				lobby._play_at(Sfx.get_sound("madeira"), _onde(a), 0.3, -14.0)
		elif not on and a.no != null:
			a.no.queue_free()
			a.no = null
		if a.no != null:
			(a.no as Node3D).position = _onde(a)
	if fase == "vai" and not Net.is_client():
		for i in _bichos:
			var n: Node3D = lobby.npcs[i]
			if n.down or not n._arrived or n.prog.is_empty() or n.prog.tipo != "tiro":
				continue
			_bichos[i].t -= delta
			if _bichos[i].t <= 0.0:
				_bichos[i].t = randf_range(1.3, 2.6)
				var l: Array = range(alvos.size()).filter(func(k): return not alvos[k].morto and tempo > alvos[k].t + 0.4 and tempo < alvos[k].t + alvos[k].dura - 0.2)
				if not l.is_empty():
					var k: int = l.pick_random()
					var bom := randf() < 0.55
					_bicho_atira(i, k, bom)
					Net.lobby_event_send("ta", ["bicho", i, k, 1 if bom else 0])
	if tempo > DURA:
		_acaba()
	_desenha()


func _acaba() -> void:
	fase = "parado"
	_limpa()
	var meus: int = pontos.get(eu(), 0)
	var maior := 0
	var ganhou := 0
	for d in pontos:
		if int(pontos[d]) > maior:
			maior = pontos[d]
			ganhou = d
	if meus > 0:
		Settings.set_fichas(Settings.fichas + meus)
		var novo: bool = meus > int(Settings.recordes.get("alvo", 0))
		if novo:
			Settings.recordes["alvo"] = meus
			Settings.save_settings()
		Net.toast("%d pontos  +%d fichas%s" % [meus, meus, "  Recorde!" if novo else ""])
		if ganhou == eu():
			lobby.toys.confetti(lobby.player.global_position + Vector3(0, 1.6, 0), 40)
			lobby.toon.react("win")
	lobby._play_at(Sfx.get_sound("sino"), Vector3(-6, 2, 15), 1.5)
	for i in _bichos:
		var n: Node3D = lobby.npcs[i]
		if _bichos[i].arma != null and is_instance_valid(_bichos[i].arma):
			_bichos[i].arma.queue_free()
		n.toon.arm_pose[1] = 0
		if ganhou == -1 - i and not Net.is_client():
			n.say(n._papo(Falas.ALVO_GANHOU), 2.4)
			n.toon.react("win")
		n._stay = minf(n._stay, 2.0)
	_bichos = {}


## Placar pequeno no alto: tempo, balas e pontos de cada um.
func _desenha() -> void:
	var perto: bool = Casa.sala_de(lobby.player.global_position) == "faroeste"
	if _painel == null:
		_painel = Control.new()
		_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
		_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_painel.draw.connect(_pinta)
		var cl := CanvasLayer.new()
		cl.layer = 3
		add_child(cl)
		cl.add_child(_painel)
	_painel.visible = perto and fase != "parado"
	_painel.queue_redraw()


func _pinta() -> void:
	var f: Font = _painel.get_theme_default_font()
	var w := _painel.size.x
	var centro := func(t: String, y: float, tam: int, c: Color):
		t = tr(t)
		var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		_painel.draw_string_outline(f, Vector2(w / 2 - l / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0.08, 0.04, 0.03, 0.9))
		_painel.draw_string(f, Vector2(w / 2 - l / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)
	if fase == "conta":
		centro.call(str(maxi(1, ceili(-tempo))), _painel.size.y * 0.32, 90, Color(1, 0.85, 0.4))
		return
	var resta := maxf(0.0, DURA - tempo)
	_painel.draw_rect(Rect2(w / 2 - 110, 18, 220, 8), Color(0, 0, 0, 0.5))
	_painel.draw_rect(Rect2(w / 2 - 110, 18, 220 * resta / DURA, 8), Color(1, 0.8, 0.35) if resta > 8.0 else Color(1, 0.35, 0.25))
	centro.call(str(int(pontos.get(eu(), 0))), 66, 40, Color.WHITE)
	var y := 90.0
	var l: Array = pontos.keys().filter(func(d): return d != eu())
	l.sort_custom(func(a, b): return pontos[a] > pontos[b])
	for d in l.slice(0, 4):
		centro.call("%s  %d" % [lobby.russa.nome(d), pontos[d]], y, 15, Color(1, 0.92, 0.75))
		y += 19
	if lobby.item == "pistola":
		for k in 6:   # balas
			var c := Vector2(w / 2 - 50 + k * 20, _painel.size.y - 118)
			var on := k < balas and _recarga <= 0.0
			_painel.draw_circle(c, 6.5, Color(0.08, 0.05, 0.04, 0.8))
			_painel.draw_circle(c, 4.6, Color(1, 0.8, 0.35) if on else Color(0.35, 0.28, 0.22, 0.7))
		if balas <= 0 or _recarga > 0.0:
			centro.call("[R]" if _recarga <= 0.0 else "...", _painel.size.y - 132, 17, Color(1, 0.6, 0.4))
	if _marca > 0.0:
		var m := _painel.size / 2.0
		for s in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_painel.draw_line(m + s * 7.0, m + s * 15.0, Color(1, 0.35, 0.25), 3.0)
