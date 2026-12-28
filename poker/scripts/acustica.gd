## Como o som anda pela casa: longe perde brilho, atrás de porta fechada fica abafado, atrás de parede quase some.
## Todo AudioStreamPlayer3D do grupo "abafa" passa por aqui; cada um que precisa ganha um canal só dele com filtro e volume.
## O som procura o melhor caminho pelas portas (abertas ou não); se for pior que atravessar a parede, atravessa.
extends Node

const Casa := preload("res://scripts/casa.gd")
const VAGAS := 16
const LIMPO := 20000.0
const PORTA_FECHADA := [-13.0, 2.9]    # [dB, quanto abafa]: 20000·e^-peso Hz
const PORTA_ABERTA := [-1.2, 0.3]
const PAREDE := [-21.0, 3.9]
const PAREDE_EXTRA := [-8.0, 0.5]

var casa: Node3D
var lobby: Node3D
var _vagas: Array = []       # [{bus, filtro, forca, p (quem usa), db, hz, alvo, t}]
## Quanto cada sala ecoa: [tamanho, molhado]. Fora da lista = sem eco (quintal e praça são a céu aberto).
const ECO := {"cassino": [0.55, 0.13], "musica": [0.4, 0.08], "corredor": [0.35, 0.14], "quarto1": [0.2, 0.05], "quarto2": [0.2, 0.05], "banheiro": [0.4, 0.26],
	"cozinha": [0.3, 0.13], "faroeste": [0.5, 0.1], "fundos": [0.35, 0.08], "deposito": [0.45, 0.16], "pavio": [0.6, 0.24], "descida": [0.5, 0.24], "disco": [0.75, 0.2]}
var _ecos: Array = []        # um AudioEffectReverb em cada canal de voz
var _dos_canais := {}        # canal fixo (Music, Inst3...) → {filtro, forca, db, hz, alvo, t}


func setup(l: Node3D) -> void:
	lobby = l
	casa = l.casa
	for i in VAGAS:
		var nome := "Abafa%d" % i
		if AudioServer.get_bus_index(nome) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nome)
		var v := _efeitos(nome)
		v["bus"] = nome
		v["p"] = null
		_vagas.append(v)
	for nome in ["Voice", "Bichos"]:
		var b := AudioServer.get_bus_index(nome)
		if b == -1:
			continue
		var eco: AudioEffectReverb
		for i in AudioServer.get_bus_effect_count(b):
			var e := AudioServer.get_bus_effect(b, i)
			if e is AudioEffectReverb and e.resource_name == "eco":
				eco = e
		if eco == null:
			eco = AudioEffectReverb.new()
			eco.resource_name = "eco"
			eco.damping = 0.6
			eco.hipass = 0.25   # sem embolar o grave
			eco.predelay_msec = 20.0
			eco.predelay_feedback = 0.0
			eco.spread = 0.8
			AudioServer.add_bus_effect(b, eco)
		eco.wet = 0.0
		_ecos.append(eco)


func _exit_tree() -> void:
	for e in _ecos:
		e.wet = 0.0
	for v in _vagas:
		_solta(v)
	for n in _dos_canais:   # a jukebox e os instrumentos voltam ao som limpo nos jogos
		_poe(_dos_canais[n], 0.0, LIMPO)


## Filtro e volume no fim do canal (reaproveita se já existirem).
func _efeitos(nome: String) -> Dictionary:
	var b := AudioServer.get_bus_index(nome)
	var f: AudioEffectLowPassFilter
	var a: AudioEffectAmplify
	for i in AudioServer.get_bus_effect_count(b):
		var e := AudioServer.get_bus_effect(b, i)
		if e is AudioEffectLowPassFilter and e.resource_name == "abafa": f = e
		elif e is AudioEffectAmplify and e.resource_name == "abafa": a = e
	if f == null:
		f = AudioEffectLowPassFilter.new()
		f.resource_name = "abafa"
		f.db = AudioEffectFilter.FILTER_12DB
		f.resonance = 0.4
		AudioServer.add_bus_effect(b, f)
	if a == null:
		a = AudioEffectAmplify.new()
		a.resource_name = "abafa"
		AudioServer.add_bus_effect(b, a)
	f.cutoff_hz = LIMPO
	a.volume_db = 0.0
	return {"filtro": f, "forca": a, "db": 0.0, "hz": LIMPO, "alvo": [0.0, LIMPO], "t": 0.0}


func _poe(v: Dictionary, db: float, hz: float) -> void:
	v.db = db
	v.hz = hz
	(v.filtro as AudioEffectLowPassFilter).cutoff_hz = hz
	(v.forca as AudioEffectAmplify).volume_db = db


func _segue(v: Dictionary, delta: float) -> void:
	var k := clampf(delta * 9.0, 0.0, 1.0)
	_poe(v, lerpf(v.db, v.alvo[0], k), exp(lerpf(log(float(v.hz)), log(float(v.alvo[1])), k)))


func _solta(v: Dictionary) -> void:
	if v.p != null and is_instance_valid(v.p):
		v.p.bus = v.p.get_meta("canal", "SFX")
		v.p.remove_meta("abafo")
	v.p = null


func ouvido() -> Vector3:
	return lobby.player.global_position + Vector3(0, 1.4, 0)


func _process(delta: float) -> void:
	if lobby == null or lobby.player == null:
		return
	var orelha := ouvido()
	var q: Array = ECO.get(Casa.sala_de(orelha), [0.3, 0.0])
	for e in _ecos:
		e.room_size = lerpf(e.room_size, q[0], clampf(delta * 2.0, 0.0, 1.0))
		e.wet = move_toward(e.wet, q[1] if Settings.eco_voz else 0.0, delta * 0.4)
	canal("Music", preload("res://scripts/musica.gd").pega().origem(), delta)
	for v in _vagas:
		if v.p == null:
			continue
		if not is_instance_valid(v.p) or not v.p.playing:
			_solta(v)
			continue
		v.t -= delta
		if v.t <= 0.0:
			v.t = 0.08
			v.alvo = som(v.p.global_position, orelha)
		_segue(v, delta)
	for p in get_tree().get_nodes_in_group("abafa"):
		if not p.playing or p.has_meta("abafo"):
			continue
		var s := som(p.global_position, orelha)
		if s[0] > -0.4 and s[1] > 13000.0:
			continue
		for v in _vagas:
			if v.p == null:
				if not p.has_meta("canal"):
					p.set_meta("canal", p.bus)
				AudioServer.set_bus_send(AudioServer.get_bus_index(v.bus), p.get_meta("canal"))
				p.set_meta("abafo", true)
				p.bus = v.bus
				v.p = p
				v.alvo = s
				v.t = 0.08
				_poe(v, s[0], s[1])
				break


## Um canal inteiro que sai de um lugar da casa (jukebox, instrumento de alguém). Chamar a cada quadro.
func canal(nome: String, de: Vector3, delta: float) -> void:
	if not _dos_canais.has(nome):
		if AudioServer.get_bus_index(nome) == -1:
			return
		_dos_canais[nome] = _efeitos(nome)
	var v: Dictionary = _dos_canais[nome]
	v.t -= delta
	if v.t <= 0.0:
		v.t = 0.08
		v.alvo = som(de, ouvido())
	_segue(v, delta)


## [volume a mais (dB, sempre <= 0), corte do filtro (Hz)] de um som em "de" para quem ouve em "para".
func som(de: Vector3, para: Vector3) -> Array:
	var reto := de.distance_to(para)
	var a: String = Casa.sala_de(de)
	var b: String = Casa.sala_de(para)
	var db := 0.0
	var peso := 0.0
	var anda := reto
	if a != "" and b != "" and a != b:
		var m := [INF, 0.0, 0.0, 0.0, 9]   # [custo, dB, peso, metros, portas]
		_caminho(de, a, para, b, 0.0, 0.0, 0.0, Vector3.ZERO, [a], m)
		var n := int(m[4]) - 1   # paredes no meio do caminho direto
		var pdb: float = PAREDE[0] + PAREDE_EXTRA[0] * n
		var pp: float = PAREDE[1] + PAREDE_EXTRA[1] * n
		var volta := -20.0 * log(maxf(m[3], 3.0) / maxf(reto, 3.0)) / log(10.0)
		if -(float(m[1]) + volta) + float(m[2]) * 2.0 < -pdb + pp * 2.0:
			db = float(m[1]) + volta
			peso = m[2]
			anda = m[3]
		else:
			db = pdb
			peso = pp
	peso += clampf((anda - 3.0) / 15.0, 0.0, 1.0) * 1.7   # o ar come o agudo
	return [minf(db, 0.0), clampf(LIMPO * exp(-peso), 220.0, LIMPO)]


## Procura, porta a porta, o caminho que chega mais alto e mais claro.
func _caminho(p: Vector3, sala: String, fim: Vector3, alvo: String, db: float, peso: float, metros: float, vindo: Vector3, por: Array, m: Array) -> void:
	if por.size() > 5:
		return
	for i in Casa.PORTAS.size():
		var d: Array = Casa.PORTAS[i]
		if d[0] != sala and d[1] != sala:
			continue
		var outra: String = d[1] if d[0] == sala else d[0]
		if por.has(outra):
			continue
		var c := Vector3(d[2].x, 1.3, d[2].y)
		var o := aberta(i)
		var dir := (c - p).normalized()
		var q := (1.0 - vindo.dot(dir)) * 0.5 if vindo != Vector3.ZERO else 0.0   # fazer curva custa
		var db2 := db + lerpf(PORTA_FECHADA[0], PORTA_ABERTA[0], o) - q * 3.5
		var pe2 := peso + lerpf(PORTA_FECHADA[1], PORTA_ABERTA[1], o) + q * 0.7
		var me2 := metros + p.distance_to(c)
		if outra == alvo:
			var q2 := (1.0 - dir.dot((fim - c).normalized())) * 0.5
			var db3 := db2 - q2 * 3.5
			var pe3 := pe2 + q2 * 0.7
			var custo := -db3 + pe3 * 2.0
			m[4] = mini(m[4], por.size())
			if custo < float(m[0]):
				m[0] = custo
				m[1] = db3
				m[2] = pe3
				m[3] = me2 + c.distance_to(fim)
		else:
			_caminho(c, outra, fim, alvo, db2, pe2, me2, dir, por + [outra], m)


## 0 = fechada, 1 = escancarada. A portinhola do faroeste tem vão em cima e embaixo: nunca fecha de todo.
func aberta(i: int) -> float:
	for p in casa._portas:
		if p.i == i:
			var a := clampf(absf(p.a) / 1.4, 0.0, 1.0)
			return maxf(a, 0.6) if p.tipo == "saloon" else a
	return 1.0
