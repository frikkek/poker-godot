## Bicho do salão. Tem uma "intenção" de cada vez (decidida no host):
##  - passear: anda até um ponto qualquer;
##  - mesa: vai assistir um jogo, em pé em volta da mesa, olhando o meio (bate palmas, pensa);
##  - bar: encosta no balcão um tempo;
##  - sentar: senta numa cadeira livre da mesa (assistindo), numa banqueta do bar ou no sofá/poltrona;
##  - conversa: chama outro bicho livre, os dois se encontram e ficam frente a frente
##    revezando a fala (boca mexendo, cabeça balançando, risada de vez em quando);
##  - acenar: quando você chega perto pela primeira vez em um tempo, para e acena.
## Cabeça sempre procura quem está perto (a câmera). Garrafada = ragdoll, como antes.
## No cliente (puppet) só segue posição, giro, passo, emote e fala que o host manda.
extends CharacterBody3D

const Toon := preload("res://scripts/toon.gd")
const Casa := preload("res://scripts/casa.gd")
const Passos := preload("res://scripts/passos.gd")
const Chars := preload("res://scripts/characters.gd")
const Fala := preload("res://scripts/fala.gd")
## Papo de salão (falado em voz alta só quando você está perto).
const CHAT_LINES := [
	"Ontem eu blefei com um sete e dois. Ganhei. Não me pergunte como.",
	"Você viu a Madame Felina? Ela conta as cartas até dormindo.",
	"Esse lustre ainda vai cair na cabeça de alguém.",
	"Eu não perco, eu só ganho devagar.",
	"Quem pediu suco de cevadinha sem cevadinha?",
	"Minha estratégia é simples: all in e reza.",
	"A sinuca tá torta, juro que a bola fez curva!",
	"Já te contei da vez que eu fiz um royal flush? Foi num sonho.",
	"Shhh, ninguém pode saber que eu tô sem ficha.",
	"Esse tapete é novo? Combina com o meu chapéu.",
	"Dizem que o Jubisco aposta até o sapato.",
	"Bora uma partidinha? Prometo não chorar dessa vez.",
	"Nossa, que calor. Deve ser a minha sorte esquentando.",
	"Eu aprendi poker vendo pombo jogar dominó.",
	"Hoje eu tô com cara de quem vai ganhar. Ou de fome.",
	"Alguém viu meu baralho da sorte? É o que tem uma carta faltando.",
]
const SEAT_LINES := ["Ahh, que cadeira gostosa.", "Daqui eu vejo todo mundo perdendo.", "Só vou descansar um minutinho.", "Ai minhas costas."]

## Papo do salão: metade com o sotaque do bicho, metade conversa geral.
func _chat_line() -> String:
	if toon.bebado > 0.35 and randf() < 0.6:
		return _papo(BEBADO_LINES + Falas.BEBADO)
	if randf() < 0.55:
		var l := Chars.line(look, ["idle", "greet", "taunt", "idle"].pick_random())
		if l != "":
			return l
	return _papo(CHAT_LINES + Falas.CONVERSA)


const Falas := preload("res://scripts/falas.gd")


func _papo(lista: Array) -> String:
	var id := str(look).split("#")[0]
	return Chars._nova(id, Falas.parte(id, lista))


const BEBADO_LINES := ["Eu... hic... eu te amo, cara.", "Quem tá girando esse salão?", "Mais uma! Hic! Quer dizer... meia.", "Eu não tô bêbado, o chão é que tá torto.",
	"Essa garrafa piscou pra mim.", "Garçom, me vê um chão mais firme!", "Hic! Desculpa, foi o tapete.", "Eu consigo andar em linha reta. As duas linhas."]
const BAR_LINES := ["Desce mais um chope!", "Põe na conta do Jubisco.", "À nossa, que a deles já foi!", "Esse coquetel tem mais abacaxi que álcool.", "Cachaça da Vó Cida? Essa é braba.", "Brinde a quem ainda tem ficha!"]
const CANECA := 10
const SPEED := 1.5
var _ritmo := 0.0   # velocidade agora: arranca e freia macio
const Dialogos := preload("res://scripts/dialogos.gd")
const CHAT_GAP := 0.9            # distância entre os dois na conversa

var toon: Node3D
var target := Vector3.ZERO
var wait := 0.0
var down := false
var bounds := Vector2(8, 6)
var pois := {}                   # {"tables": [Vector3 centro], "bar": Vector3} (no mundo)
var others: Array = []           # os outros bichos (para conversar)
var intent := "passear"
var _quase := 0.0        # segundos colado no destino sem conseguir pisar nele
var partner: Node3D = null
var face_to := Vector3.INF       # para onde olhar quando parado
var _stay := 0.0                 # quanto tempo fica fazendo a intenção depois de chegar
var _arrived := false
var _stuck := 0.0
var _talk_t := 0.0               # próxima fala na conversa
var _dlg: Array = []             # conversa escrita que estou conduzindo: [qual, próxima fala]
var _conta := 0.0
var talking := false
var _greet_cd := 0.0
var _tag: Label3D
var _shape: CollisionShape3D
var seat: Dictionary = {}        # assento escolhido (intenção sentar)
var look := ""                   # id do personagem (tom da voz)
var _say: Label3D                 # balãozinho de fala
var puppet := false              # cliente: só segue a posição que o host manda
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_walk := 0.0
var net_hora := -1
var _trilho := preload("res://scripts/relogio_rede.gd").new()
var net_emote := ""
var net_talk := false
var salao: Node3D                # o lobby.gd (gole, brindes)
var give_hand := 0.0             # segundos com a mão levantada (toca aqui)
var _sip_t := 0.0
var prog := {}                   # programa da casa que está fazendo (casa.gd)
var _usando := ""                # torneira ou fogão que este bicho ligou
var _rota: Array = []            # quinas do caminho até o alvo
var _rota_de := Vector3.INF
var lider: Node3D = null         # quem este bicho está seguindo
var cansaco := randf() * 0.6     # vontades (0 a 1): sentar, beber, conversar
var sede := randf() * 0.6
var solidao := randf() * 0.6
var _antes := ""
var _pensa := 0.0
var _passo := Vector3.ZERO
var _passo_t := 0.0
var levando := 0                  # o que carrega (ver leva)
var garcom := false               # trabalha no restaurante (só o host sabe)
var _mandado := false             # cumprindo um pedido: não para para acenar nem desiste no caminho


var quer_ser := ""                # outro personagem, quando um jogador entra com o meu


## O nome fica acima do chapéu e das orelhas de quem está ali.
func _poe_nome() -> void:
	if _tag != null:
		_tag.position = Vector3(0, clampf(toon.topo() + 0.1, 1.45, 2.2), 0)


func _corpo(look_id: String) -> void:
	var antes := toon
	toon = Toon.new()
	toon.standing = true
	toon.setup(Chars.by_id(look_id), 1)
	toon.scale = Vector3.ONE * 1.25
	add_child(toon)
	toon.para_ao_andar = true
	Passos.liga(toon, Casa.piso_em, func(): return not toon.sitting, -5.0)
	_poe_nome()
	if antes != null:
		toon.transform = antes.transform
		remove_child(antes)
		antes.queue_free()


## Troca de personagem quando está de mãos livres e em pé (nunca no meio de uma queda, um gole ou uma dança).
func _vira_outro() -> void:
	var id := quer_ser.get_slice("#", 0)
	if id == look or down or toon.mole != null or toon.sitting or toon.carry != null or toon.emote != "" or levando != 0:
		return
	_corpo(quer_ser)
	look = id
	_tag.text = str(Chars.by_id(quer_ser).get("name", ""))


func setup(look_id: String, area: Vector2) -> void:
	bounds = area
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.45
	cs.shape = cap
	cs.position = Vector3(0, 0.725, 0)
	add_child(cs)
	_shape = cs
	_corpo(look_id)
	quer_ser = look_id
	_tag = Label3D.new()
	_tag.text = str(Chars.by_id(look_id).get("name", ""))
	_tag.font_size = 36
	_tag.pixel_size = 0.0027
	_tag.outline_size = 8
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_poe_nome()
	_tag.add_to_group("rotulo")
	_tag.add_to_group("nomes")
	add_child(_tag)
	look = look_id.get_slice("#", 0)
	floor_snap_length = 0.25
	_say = Label3D.new()
	_say.font_size = 30
	_say.pixel_size = 0.0029
	_say.outline_size = 10
	_say.modulate = Color(1, 0.95, 0.8)
	_say.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_say.width = 380
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say.position = Vector3(0, 2.0, 0)
	_say.visible = false
	_say.add_to_group("rotulo")
	add_child(_say)
	_greet_cd = randf_range(0.0, 6.0)
	_choose_intent()


## Fala uma frase: balão em cima da cabeça e, se você estiver perto, voz falada.
func say(text: String, secs: float) -> void:
	toon.talk(secs)
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 5.0 or Settings.talk_level == 0:
		return
	if Settings.fala_no_chat:
		preload("res://scripts/ui/papo.gd").diz(get_tree().current_scene, look, text, true)
	else:
		_say.text = text
		_say.visible = true
		var my := text
		Net.after(self, maxf(secs, 2.5), func():
			if _say.text == my:
				_say.visible = false)
	Fala.speak(self, text, float(Chars.by_id(look).get("pitch", 1.0)), secs, look, self)


## Caneca de chope na mão (ou guarda).
func mug(on: bool) -> void:
	if garcom and not on:   # garçom não larga a bandeja
		return
	leva(1 if on else 0)


## O que está na mão: 0 nada, 1 caneca, 2 bandeja vazia, 3+k bandeja com o item k do cardápio (garcons.gd). Vai na rede assim.
func leva(c: int) -> void:
	if c == levando:
		return
	levando = c
	if toon.carry != null:
		toon.carry.queue_free()
		toon.carry = null
	if c > 0:
		var g: Node3D = preload("res://scripts/bebida.gd").garrafa(CANECA) if c == 1 else preload("res://scripts/garcons.gd").bandeja(c - 3)
		add_child(g)
		g.top_level = true
		toon.carry = g
		toon.carry_grip = 0.07 if c == 1 else 0.0


## Botão vermelho: dança um tempo onde está.
func party(secs: float) -> void:
	_leave_seat()
	mug(false)
	intent = "acenar"
	target = global_position
	_arrived = true
	face_to = Vector3.INF
	_stay = secs
	toon.play_emote(Toon.DANCES.pick_random())


func busy() -> bool:
	return down or _mandado or ouvindo != null or intent in ["conversa", "acenar", "seguir", "parado", "papo", "foge", "panico", "fogo", "garcom"]


# ---------------------------------------------------------------- intenções (host)

func _choose_intent() -> void:
	_mandado = false
	if puppet:   # no PC do amigo quem decide é o host (antes ele "reservava" cadeiras para sempre)
		return
	_leave_seat()
	_larga_programa()
	mug(false)
	_arrived = false
	_stuck = 0.0
	face_to = Vector3.INF
	partner = null
	talking = false
	if garcom:   # para onde vai quem diz é o garcons.gd
		intent = "garcom"
		_stay = 1e9
		return
	var tables: Array = pois.get("tables", [])
	# vontades: quem anda muito quer sentar, quem está com sede vai ao bar, quem ficou sozinho procura conversa
	var pesos := {"sentar": 0.35 + cansaco * 1.8, "mesa": 0.28, "bar": 0.2 + sede * 1.6, "conversa": 0.45 + solidao * 1.8, "casa": 0.8, "visita": 0.45, "passear": 0.25}
	if _antes in pesos:   # não repete o que acabou de fazer
		pesos[_antes] *= 0.2
	while not pesos.is_empty():
		var soma := 0.0
		for k in pesos:
			soma += pesos[k]
		var x := randf() * soma
		var qual := ""
		for k in pesos:
			qual = k
			x -= pesos[k]
			if x <= 0.0:
				break
		if _tenta(qual, tables):
			_antes = qual
			return
		pesos.erase(qual)
	intent = "passear"
	target = global_position
	_stay = 1.0


func _tenta(qual: String, tables: Array) -> bool:
	match qual:
		"sentar":
			return _pick_seat()
		"mesa":
			if tables.is_empty():
				return false
			intent = "mesa"
			var c: Vector3 = tables.pick_random()
			var ang := randf() * TAU
			target = c + Vector3(cos(ang), 0, sin(ang)) * randf_range(1.75, 2.0)
			face_to = c
			_stay = randf_range(7.0, 15.0)
			return true
		"bar":
			if not pois.has("bar"):
				return false
			intent = "bar"
			var b: Vector3 = pois.bar
			target = b + Vector3(0, 0, randf_range(-1.8, 1.8))
			face_to = target + Vector3(-1, 0, 0)
			_stay = randf_range(9.0, 18.0)
			_sip_t = randf_range(1.5, 3.0)
			sede = 0.0
			return true
		"conversa":
			return _start_chat()
		"casa":
			return pois.has("casa") and _programa()
		"visita":   # vai ver outra sala
			if not pois.has("casa"):
				return false
			intent = "passear"
			target = pois.casa.lugar(pois.casa.SALAS.keys().pick_random())
			_stay = randf_range(3.0, 9.0)
			return true
	intent = "passear"
	target = Vector3(randf_range(-bounds.x, bounds.x), 0, randf_range(-bounds.y, bounds.y))
	_stay = randf_range(0.5, 3.0)
	return true


# ---------------------------------------------------------------- pedidos dos jogadores ("me segue", "fica parado"...)

var ouvindo: Node3D           # com quem estou conversando (jogador)
var _ouve := 0.0


func pode_ouvir() -> bool:
	if down or prog.get("tipo", "") == "tiro":   # no meio de um jogo não larga
		return false
	return salao == null or salao.russa.fase == "espera" or not salao.russa.cadeiras.has(seat)


## Falaram comigo: para onde está, vira para a pessoa e fica na conversa. Sentado, tocando ou seguindo alguém, só olha.
func atende(quem: Node3D, secs := 16.0) -> void:
	if not pode_ouvir() or not is_instance_valid(quem):
		return
	ouvindo = quem
	_ouve = secs
	if toon.emote == "dormir":
		return
	if toon.sitting or intent in ["seguir", "parado"] or (_mandado and not _arrived):
		_stay = maxf(_stay, secs)
		return
	if toon.emote != "":
		toon.stop_emote()
	if intent == "conversa" and is_instance_valid(partner) and partner.partner == self:   # larga o papo com o outro bicho
		partner.partner = null
	_larga_tudo("papo", secs)
	target = global_position
	_arrived = true
	face_to = quem.global_position


## Cumpre um pedido. "dono" é o boneco de quem pediu. Devolve false se não deu.
func obedece(pedido: String, dono: Node3D) -> bool:
	if down or not is_instance_valid(dono):
		return false
	if toon.emote != "":
		toon.stop_emote()
	lider = null
	match pedido:
		"segue":
			_larga_tudo("seguir", 180.0)
			lider = dono
			target = global_position
		"para":   # larga o que estiver fazendo (piano, dança, seguir) e fica ali
			_larga_tudo("parado", 12.0)
			target = global_position
			_arrived = true
			face_to = dono.global_position
		"fica":
			_larga_tudo("parado", 120.0)
			target = global_position
			_arrived = true
			face_to = dono.global_position
		"vem":
			_larga_tudo("parado", 20.0)
			var d := global_position - dono.global_position
			d.y = 0
			target = pois.casa.solto(dono.global_position + d.normalized() * minf(1.15, d.length()))
			_mandado = true
			face_to = dono.global_position
		"senta":
			var perto := {}
			var md := 9.0
			for s in pois.get("seats", []):
				var d: float = (s.out as Vector3).distance_to(global_position)
				if s.who == null and not s.has("piano") and not s.has("deita") and d < md and not pois.taken.call(s):
					md = d
					perto = s
			if perto.is_empty():
				return false
			vai_sentar(perto, 60.0)
			_mandado = true
		"danca":
			party(16.0)
		"toca":
			for g in pois.casa.programas:
				if g.tipo == "piano" and (not is_instance_valid(g.get("quem")) or g.quem == self):
					vai_programa(g, 20.0)
					_mandado = true
					return true
			return false
		"solta":
			ouvindo = null
			_choose_intent()
	return true


## Atrás de quem chamou: fica a um passo e meio, corre se ficou longe e reaparece perto se a pessoa sumiu pelo mapa.
func _segue(delta: float) -> void:
	if not is_instance_valid(lider):
		_choose_intent()
		return
	_stay = maxf(_stay, 1.0)   # não cansa de seguir
	var fila: int = 0
	for o in others:
		if o == self:
			break
		if o.intent == "seguir" and o.lider == lider:
			fila += 1
	var d := lider.global_position - global_position
	d.y = 0
	_pensa -= delta
	if d.length() > 13.0 or _stuck > 4.0:
		var lados := Vector3(cos(fila * 1.3), 0, sin(fila * 1.3)) * 1.3
		global_position = pois.casa.solto(lider.global_position + lados)
		target = global_position
		_stuck = 0.0
	elif d.length() > 1.7 + fila * 0.55:
		if _pensa <= 0.0 or _arrived:
			_pensa = 0.35
			var alvo := lider.global_position - d.normalized() * (1.2 + fila * 0.5)
			if alvo.distance_to(target) > 0.4:
				target = Vector3(alvo.x, 0, alvo.z)
			_arrived = false
	else:
		_arrived = true
		target = global_position
	face_to = lider.global_position


## Tiro por perto: corre para longe e reclama.
func assusta(onde: Vector3) -> void:
	if down or toon.sitting or not prog.is_empty() or intent in ["acenar", "foge", "sentar"] or global_position.distance_to(onde) > 6.5:
		return
	var seguia := lider if intent == "seguir" else null
	if seguia != null:   # quem segue é leal: só se abaixa
		toon.react("shock")
		return
	var f := global_position - onde
	f.y = 0
	_larga_tudo("foge", randf_range(1.5, 3.0))
	target = pois.casa.solto(global_position + f.normalized() * randf_range(3.5, 5.5)) if pois.has("casa") else global_position + f.normalized() * 3.0
	face_to = onde
	toon.react("shock")


var _panico := 0.0
var _presa: Node3D = null


## Sai correndo sem rumo (ou atrás de alguém).
func entra_em_panico(secs: float, presa: Node3D = null) -> void:
	_larga_tudo("panico", secs)
	_panico = secs
	_presa = presa
	target = _corre_para()


func _corre_para() -> Vector3:
	if is_instance_valid(_presa):
		return _presa.global_position
	var a := randf() * TAU
	return pois.casa.solto(global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 6.0))


## Vai se esquentar perto demais da fogueira.
func vai_no_fogo(onde: Vector3) -> void:
	_larga_tudo("fogo", 1.5)
	target = pois.casa.solto(onde + (global_position - onde).slide(Vector3.UP).normalized() * 1.1)
	face_to = onde


## Escolhe um assento livre a até 9 m: vai até o lado de fora dele e senta.
func _pick_seat() -> bool:
	var free: Array = []
	for s in pois.get("seats", []):
		if s.who == null and not s.has("piano") and not pois.taken.call(s) and (s.out as Vector3).distance_to(global_position) < 9.0:
			free.append(s)
	if free.is_empty():
		return false
	seat = free.pick_random()
	seat.who = self
	intent = "sentar"
	target = seat.out
	face_to = Vector3.INF
	_stay = randf_range(10.0, 25.0)
	return true


## Alguém chamou para uma mesa: vai até a cadeira e senta.
func vai_sentar(s: Dictionary, secs: float) -> void:
	_larga_tudo("sentar", secs)
	seat = s
	s.who = self
	target = s.out


## Alguém chamou para fazer uma coisa (tiro ao alvo): larga o que fazia e vai.
func vai_programa(p: Dictionary, secs: float) -> void:
	_larga_tudo("casa", secs)
	prog = p
	prog["quem"] = self
	target = p.alvo
	face_to = p.olha


func _larga_tudo(novo: String, secs: float) -> void:
	_mandado = false
	_leave_seat()
	_larga_programa()
	mug(false)
	partner = null
	talking = false
	intent = novo
	_arrived = false
	_stuck = 0.0
	face_to = Vector3.INF
	_stay = secs


## Coisas da casa: ler, cozinhar, tomar banho, ver o fogo... (uma pessoa por vez em cada lugar)
func _programa() -> bool:
	var livres: Array = []
	for g in pois.casa.programas:
		if g.tipo == "piano" and int(pois.casa.estado.get("tv", 0)) > 0:   # TV ligada ao lado: os dois sons brigam
			continue
		if not is_instance_valid(g.get("quem")) or g.quem == self:
			livres.append(g)
	if livres.is_empty():
		return false
	prog = livres.pick_random()
	prog["quem"] = self
	intent = "casa"
	target = prog.alvo
	face_to = prog.olha
	_stay = randf_range(7.0, 16.0)
	return true


func _larga_programa() -> void:
	if prog.is_empty():
		return
	if _usando != "" and salao != null:   # fecha a torneira ao sair
		salao.casa.muda(_usando, 0)
	_usando = ""
	if prog.tipo == "piano" and salao != null:
		salao.instr.bicho_para()
	prog["quem"] = null
	prog = {}


## Chegou: usa a coisa.
func _usa_programa() -> void:
	var t: String = prog.tipo
	if t in ["pia0", "pia1", "chuveiro", "fogao"]:
		if int(salao.casa.estado.get(t, 0)) == 0:
			_usando = t
			salao.casa.muda(t, 1)
	elif t in ["descarga", "geladeira"]:
		salao.casa.muda(t, 1)
		_stay = minf(_stay, 4.0)
	elif t == "piano":   # senta e toca uma música inteira
		_stay = 0.5
		for s in pois.get("seats", []):
			if s.has("piano") and s.who == null and not pois.taken.call(s):
				seat = s
				s.who = self
				_no_assento(true)
				var _de := toon.global_transform
				global_position = s.pos
				toon.rotation.y = s.yaw
				toon.desliza(_de)
				toon.sitting = true
				_stay = salao.instr.bicho_toca(self)
	elif t in ["fogo", "livro", "roupa", "olhar", "churrasco"]:
		toon.play_emote("pensar")
	elif t.begins_with("parque:"):
		_stay = maxf(_stay, 9.0)
		salao.parque.bicho_joga(self, t.substr(7))
	elif t in ["danca", "goleiro"]:
		toon.play_emote(Toon.DANCES.pick_random() if t == "danca" else "acenar")


## Sentado ou deitado: ninguém esbarra nele, mas tiro e garrafa acertam (camada 4, a mesma dos amigos).
func _no_assento(on: bool) -> void:
	collision_layer = 8 if on else 1


## A cápsula que leva os tiros acompanha quem está deitado (dos pés à cabeça).
static func molda(cs: CollisionShape3D, t: Node3D) -> void:
	if t.emote == "dormir":
		var c: Vector3 = (cs.get_parent() as Node3D).to_local(t.head.global_position)
		cs.position = c * 0.5
		cs.quaternion = Quaternion(Vector3.UP, c.normalized())
	elif cs.quaternion != Quaternion.IDENTITY:
		cs.quaternion = Quaternion.IDENTITY
		cs.position = Vector3(0, 0.725, 0)


func _sit_down() -> void:
	_no_assento(true)
	toon.walk_speed = 0.0
	var de := toon.global_transform
	global_position = seat.pos
	toon.rotation.y = seat.yaw
	toon.desliza(de)
	toon.sitting = not seat.has("deita")
	if seat.has("deita"):
		toon.play_emote("dormir")
		_stay = randf_range(18.0, 40.0)
		return
	if randf() < 0.35:
		say(_papo(SEAT_LINES + Falas.CADEIRA), 2.0)


func _leave_seat() -> void:
	if seat.is_empty():
		return
	if toon.sitting or toon.emote == "dormir":
		if toon.emote == "dormir":
			toon.stop_emote()
		toon.sitting = false
		var de := toon.global_transform
		global_position = seat.out
		toon.desliza(de, false)
		_no_assento(false)
	seat.who = null
	seat = {}


## Chama um bicho livre para conversar: os dois vão para o ponto do meio.
func _start_chat() -> bool:
	var free: Array = []
	for o in others:
		if o != self and is_instance_valid(o) and not o.busy() and o.global_position.distance_to(global_position) < 7.0:
			free.append(o)
	if free.is_empty():
		return false
	var o: Node3D = free.pick_random()
	# quem tem conversa escrita com você vem primeiro (scripts/dialogos.gd); as que ainda não tocaram, antes de todas
	_dlg = []
	for repetida in [false, true]:
		var com := free.filter(func(x):
			var d := Dialogos.escolhe(look, x.look)
			return not d.is_empty() and d[1] == repetida)
		if not com.is_empty() and (not repetida or randf() < 0.35):
			o = com.pick_random()
			_dlg = [int(Dialogos.escolhe(look, o.look)[0]), 0]
			break
	var mid := (global_position + o.global_position) / 2.0
	mid.y = 0
	var axis := (o.global_position - global_position)
	axis.y = 0
	axis = axis.normalized() if axis.length() > 0.01 else Vector3.RIGHT
	var stay := randf_range(7.0, 13.0)
	join_chat(o, mid - axis * CHAT_GAP / 2.0, mid, stay)
	o.join_chat(self, mid + axis * CHAT_GAP / 2.0, mid, stay)
	_talk_t = 0.0   # quem chamou fala primeiro
	o._dlg = []
	if not _dlg.is_empty():
		_stay = 45.0
		o._stay = 45.0
		_conta = 0.6
	return true


## Conversa escrita: quem chamou conduz, cada um fala a sua vez e o outro escuta e reage.
func _dialogo(delta: float) -> void:
	_conta -= delta
	if _conta > 0.0:
		return
	var d: Array = Dialogos.LISTA[_dlg[0]]
	var k: int = _dlg[1]
	if k >= d[2].size():
		_dlg = []
		talking = false
		partner.talking = false
		_stay = 1.2
		partner._stay = 0.8
		if randf() < 0.6:
			(self if randf() < 0.5 else partner).toon.play_emote(["rir", "acenar", "joinha"].pick_random())
		return
	if k == 0:
		Dialogos.usou(_dlg[0])
	var quem: Node3D = self if d[k % 2] == look else partner
	var ouve: Node3D = partner if quem == self else self
	var secs: float = salao.fala_dialogo(quem, _dlg[0], k)
	quem.talking = true
	ouve.talking = false
	if randf() < 0.4:
		ouve.toon.react(["call", "raise"].pick_random())
	_dlg[1] = k + 1
	_conta = secs + randf_range(0.25, 0.6)


func join_chat(other: Node3D, spot: Vector3, mid: Vector3, stay: float) -> void:
	intent = "conversa"
	partner = other
	target = spot
	face_to = mid
	_larga_programa()
	_stay = stay
	_arrived = false
	_stuck = 0.0
	_talk_t = randf_range(1.5, 2.5)


func _end_intent() -> void:
	_leave_seat()
	_dlg = []
	if intent == "conversa" and is_instance_valid(partner) and partner.partner == self:
		partner.partner = null
		partner._stay = minf(partner._stay, 0.3)
	_choose_intent()


# ---------------------------------------------------------------- quadro a quadro

func _process(delta: float) -> void:
	# vira a cabeça para quem chega perto (a câmera do jogador) ou para quem está falando
	if down or toon == null:
		return
	var cam := get_viewport().get_camera_3d()
	var look_at_pos := Vector3.INF
	if intent == "conversa" and is_instance_valid(partner) and _arrived:
		look_at_pos = partner.toon.olhos_mundo()
	var voce: Vector3 = toon.rosto_jogador(self) if cam != null else Vector3.INF   # seu rosto (3ª pessoa: o do boneco, não a câmera)
	if voce != Vector3.INF and voce.distance_to(global_position) < 4.5:
		look_at_pos = voce
	if ouvindo != null:
		_ouve -= delta
		if not is_instance_valid(ouvindo) or _ouve <= 0.0 or ouvindo.global_position.distance_to(global_position) > 6.0:   # acabou o assunto ou a pessoa foi embora
			ouvindo = null
			if intent == "papo":
				_stay = minf(_stay, 0.5)
		else:
			look_at_pos = ouvindo.global_position + Vector3(0, 1.05, 0)
			if intent == "papo":
				face_to = ouvindo.global_position
	var yaw := 0.0
	var pitch := 0.0
	if look_at_pos != Vector3.INF:
		toon.olhar_para(look_at_pos)
		var local := toon.to_local(look_at_pos) - toon.to_local(toon.head.global_position + Vector3(0, 0.24, 0))
		yaw = clampf(atan2(-local.x, -local.z), -1.2, 1.2)
		pitch = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.5)
	toon.head.rotation.y = lerp_angle(toon.head.rotation.y, yaw, delta * 5.0)
	toon.head.rotation.x = lerp_angle(toon.head.rotation.x, pitch, delta * 5.0)


## Nome e balão ficam em cima da cabeça, também quando o corpo sai voando ou está caído.
func _texto_na_cabeca() -> void:
	var solto: bool = toon.mole != null
	var c: Vector3 = toon.head.global_position if solto else global_position
	_tag.global_position = c + Vector3(0, 0.55 if solto else 1.45, 0)
	_say.global_position = c + Vector3(0, 0.8 if solto else 2.0, 0)


func _physics_process(delta: float) -> void:
	_texto_na_cabeca()
	if quer_ser.get_slice("#", 0) != look:
		_vira_outro()
	if down:
		toon.walk_speed = 0.0
		return
	molda(_shape, toon)
	if puppet:
		_no_assento(toon.sitting or toon.emote == "dormir")
	give_hand -= delta
	if give_hand <= 0.0:   # mão da caneca na frente do peito; sem caneca, solta
		if salao == null or not salao.cel.ocupa(-1 - salao.npcs.find(self)):
			toon.hold[1] = toon.global_transform * (Vector3(0.17, 0.52, -0.27) if levando == 1 else Vector3(0.22, 0.74, -0.42)) if toon.carry != null else null
	if not puppet:
		toon.bebado = maxf(0.0, toon.bebado - delta * 0.006)
	if puppet:
		if net_hora >= 0:
			_trilho.guarda(net_hora, Time.get_ticks_msec() / 1000.0, net_pos, net_yaw)
			net_hora = -1
		var ja: Array = _trilho.onde(Time.get_ticks_msec() / 1000.0, delta)
		if ja.is_empty():
			ja = [net_pos, net_yaw]
		global_position = ja[0] if global_position.distance_to(ja[0]) < 0.6 else global_position.lerp(ja[0], clampf(delta * 10.0, 0.0, 1.0))
		toon.rotation.y = lerp_angle(toon.rotation.y, ja[1], clampf(delta * 20.0, 0.0, 1.0))
		toon.walk_speed = net_walk
		if net_emote != toon.emote and net_emote != "":
			toon.play_emote(net_emote)
		elif net_emote == "" and (toon.emote in Toon.DANCES or toon.emote == "dormir"):
			toon.stop_emote()
		if net_talk and not talking:
			if randf() < 0.5:
				say(_chat_line(), 2.5)
			else:
				toon.talk(0.5)
		talking = net_talk
		return
	cansaco = clampf(cansaco + (-delta / 14.0 if toon.sitting else delta / 100.0), 0.0, 1.0)
	sede = minf(1.0, sede + delta / 160.0)
	solidao = clampf(solidao + (-delta / 10.0 if intent == "conversa" and _arrived else delta / 110.0), 0.0, 1.0)
	if intent == "seguir":
		_segue(delta)
	elif intent == "panico":
		_panico -= delta
		if _panico <= 0.0:
			_presa = null
			_choose_intent()
		elif _arrived or is_instance_valid(_presa) and target.distance_to(_presa.global_position) > 1.0:
			_arrived = false
			target = _corre_para()
	_greet_cd -= delta
	_check_greet()
	var to := target - global_position
	to.y = 0
	if not _arrived:
		_quase = _quase + delta if to.length() < 0.6 and not intent in ["seguir", "panico", "foge"] else 0.0
		if to.length() < 0.25 or _quase > 3.0:   # tem alguém no lugar exato: ali do lado serve
			_quase = 0.0
			_arrived = true
			if intent == "sentar":
				_sit_down()
			elif intent == "casa" and not prog.is_empty():
				_usa_programa()
		else:
			if pois.has("casa"):   # segue as quinas do caminho (passa pelas portas, desvia das mesas)
				if _rota_de != target:
					_rota_de = target
					_rota = pois.casa.rota(global_position, target)
				while _rota.size() > 1 and Vector2(_rota[0].x - global_position.x, _rota[0].z - global_position.z).length() < 0.22:
					_rota.pop_front()
				if not _rota.is_empty():
					to = _rota[0] - global_position
					to.y = 0
			var dir := to.normalized().rotated(Vector3.UP, sin(Time.get_ticks_msec() / 600.0 + position.x) * 0.8 * toon.bebado)
			var pace: float = SPEED * (1.0 - 0.45 * toon.bebado)
			if intent == "seguir":
				pace = clampf(lider.global_position.distance_to(global_position) * 1.05, SPEED, 3.9) if is_instance_valid(lider) else pace
			elif intent == "foge":
				pace = 3.2
			elif intent == "garcom":
				pace = 2.3
			elif intent == "panico":
				pace = 3.5 if is_instance_valid(_presa) else 3.8
			var vira := clampf((-toon.global_basis.z).normalized().dot(dir) * 0.8 + 0.35, 0.12, 1.0)   # primeiro vira, depois anda: ninguém sai andando de lado
			var fim := clampf(Vector2(target.x - global_position.x, target.z - global_position.z).length() / 0.6, 0.45, 1.0) if intent != "seguir" else 1.0
			_ritmo = move_toward(_ritmo, pace * vira * fim, delta * 7.0)
			pace = maxf(_ritmo, 0.15)
			velocity = dir * pace
			toon.rotation.y = lerp_angle(toon.rotation.y, atan2(-dir.x, -dir.z), delta * 6.0)
			toon.walk_speed = pace
			_passo_t += delta
			if _passo_t > 0.4:   # preso numa cadeira ou em alguém: quase não saiu do lugar (o chão também conta como batida, por isso mede o passo)
				var andou := Vector2(global_position.x - _passo.x, global_position.z - _passo.z).length()
				_stuck = _stuck + _passo_t if andou < _passo_t * pace * 0.3 else 0.0
				_passo = global_position
				_passo_t = 0.0
				if _stuck > 0.0 and _stuck < 1.3:   # tenta contornar por outro lado
					_rota_de = Vector3.INF
				if _stuck > 0.3 and pois.has("casa") and pois.casa.apertado(global_position):   # entalado num móvel: sai para o chão livre
					_stuck = 0.0
					var de := toon.global_transform
					global_position = pois.casa.solto(global_position)
					toon.desliza(de, false)
					_passo = global_position
					_rota_de = Vector3.INF
				if intent != "seguir" and _stuck > 1.6:
					_stuck = 0.0
					if intent == "panico":
						_arrived = true
					elif intent == "conversa":
						_arrived = true   # conversa de onde parou mesmo
					elif _mandado or intent == "fogo":   # pediram: dá um passo por cima do que está no caminho em vez de desistir
						var ate: Vector3 = target if _rota.is_empty() else _rota[0]
						global_position = pois.casa.solto(global_position.move_toward(Vector3(ate.x, global_position.y, ate.z), 0.6))
						_rota_de = Vector3.INF
					else:
						_choose_intent()
	if _arrived:
		velocity = Vector3.ZERO
		_ritmo = 0.0
		toon.walk_speed = 0.0
		if face_to != Vector3.INF:
			var f := face_to - global_position
			if f.length() > 0.05:
				toon.rotation.y = lerp_angle(toon.rotation.y, atan2(-f.x, -f.z), delta * 4.0)
		_do_intent(delta)
		if intent == "fogo" and _stay < 0.8:   # dá aquele passinho a mais e senta no fogo
			global_position = global_position.move_toward(Vector3(face_to.x, global_position.y, face_to.z), delta * 1.4)
			return
	if toon.sitting or toon.emote == "dormir":   # sentado: fica parado no assento (sem física)
		return
	velocity.y = 0.0 if is_on_floor() else -3.5   # (no chão não empurra para baixo: senão não sobe a escada do porão)
	move_and_slide()


func _do_intent(delta: float) -> void:
	_stay -= delta
	match intent:
		"mesa":
			if randf() < 0.003:
				toon.play_emote(["palmas", "pensar", "joinha"].pick_random())
		"bar":
			mug(true)
			_sip_t -= delta
			if _sip_t <= 0.0:
				_sip_t = randf_range(3.5, 6.0)
				if salao != null:
					salao._sip(toon, CANECA)
					Net.lobby_event_send("bicho_gole", [salao.npcs.find(self), CANECA])
				toon.bebado = minf(1.0, toon.bebado + 0.17)
				if randf() < 0.45:
					say(_papo(BEBADO_LINES + Falas.BEBADO if toon.bebado > 0.4 else BAR_LINES + Falas.BAR), 2.4)
		"garcom":
			pass
		"sentar":
			if levando == 1:   # o garçom trouxe um chope
				_sip_t -= delta
				if _sip_t <= 0.0:
					_sip_t = randf_range(4.0, 7.0)
					salao._sip(toon, CANECA)
					Net.lobby_event_send("bicho_gole", [salao.npcs.find(self), CANECA])
			elif randf() < 0.002 and toon.emote != "dormir":
				toon.play_emote(["rir", "pensar", "palmas", "joinha"].pick_random())
		"conversa":
			if not is_instance_valid(partner) or partner.partner != self:
				_stay = minf(_stay, 0.0)
			elif not partner._dlg.is_empty():
				pass   # o outro conduz a conversa
			elif partner._arrived and not _dlg.is_empty():
				_dialogo(delta)
			elif partner._arrived:
				_talk_t -= delta
				if _talk_t <= 0.0:   # minha vez de falar; o outro escuta
					var secs := randf_range(1.2, 2.6)
					if randf() < 0.55:
						var line: String = _chat_line()
						secs = clampf(line.length() * 0.06, 1.5, 4.5)
						say(line, secs)
					else:
						toon.talk(secs)
					talking = true
					partner.talking = false
					partner._talk_t = secs + randf_range(0.3, 0.8)
					_talk_t = 999.0
					if randf() < 0.25:
						partner.toon.play_emote(["rir", "pensar"].pick_random())
					elif randf() < 0.3:
						partner.toon.react("call")   # balança a cabeça concordando
		"acenar", "parado", "seguir", "foge":
			if intent == "seguir" and randf() < 0.0008:
				say(_papo(Falas.CADEIRA), 2.0)
		_:
			if _na_pista():   # na discoteca ninguém fica parado
				if toon.emote == "":
					toon.play_emote(Toon.DANCES.pick_random())
			elif randf() < 0.002 and not toon.sitting:
				toon.play_emote(["acenar", Toon.DANCES.pick_random(), "rir", "pensar", "palmas"].pick_random())
	if _stay <= 0.0:
		_end_intent()


func _na_pista() -> bool:
	return not toon.sitting and _arrived and pois.has("casa") and pois.casa.sala_de(global_position) == "disco"


## Jogador chegou perto: um aceno de cabeça, de vez em quando.
func _check_greet() -> void:
	if not prog.is_empty() and prog.tipo == "piano":
		return
	if _greet_cd > 0.0 or _mandado or garcom or intent in ["conversa", "acenar", "seguir", "parado", "papo", "foge", "panico", "fogo"]:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := cam.global_position - global_position
	d.y = 0
	if toon.emote == "dormir":
		return
	if d.length() < 2.2:   # só acompanha com o olhar e balança a cabeça, sem parar o que faz (pedido dele, 28/12)
		_greet_cd = randf_range(30.0, 60.0)
		if toon.emote == "":
			toon.react("call")


## Levou uma pancada: corpo mole na direção do golpe, a partir do ponto que ele pegou.
func knock(impulse: Vector3, onde := Vector3.INF) -> void:
	if down:
		return
	if intent == "conversa":
		_end_intent()
	down = true
	var fora: Array[RID] = [get_rid()]
	get_parent().cai_mole(toon, impulse, onde, fora, global_position.y)   # sentado: despenca do próprio assento
	if not seat.is_empty():
		toon.sitting = false
		global_position = seat.out   # só o ponto de onde ele vai levantar; o corpo já está solto
		_no_assento(false)
	_leave_seat()
	_larga_programa()
	leva(0)
	if intent in ["sentar", "casa"]:
		intent = "passear"
	_tag.visible = false
	_shape.disabled = true
	Net.after(self, 3.0, _get_up)


## Levanta devagar de onde parou e volta a andar.
func _get_up() -> void:
	if not down or toon.mole == null:
		return
	var fora: Array[RID] = [get_rid()]
	var spot: Vector3 = get_parent().lugar_livre(toon.onde_caiu(), global_position, fora)
	global_position = spot
	net_pos = spot
	toon.levanta()
	Net.after(self, 1.0, func():
		_shape.disabled = false
		_tag.visible = true
		down = false
		_choose_intent())
