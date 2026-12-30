## Piano e instrumentos de verdade no salão. Cada nota usa a gravação real mais próxima, com o tom ajustado.
## Teclado igual ao do FL Studio: fileira de baixo (Z S X D C V G B H N J M , L . ; /) e de cima (Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P).
## Espaço = pedal de sustain, rodinha = oitava, Tab = reverb e delay, F = levantar ou guardar.
## As notas viajam pela rede uma a uma; as músicas dos bichos são partituras em domínio público que cada PC toca sozinho.
extends Node3D

const Musica := preload("res://scripts/musica.gd")
const Toon := preload("res://scripts/toon.gd")
const DO := {KEY_Z: 0, KEY_S: 1, KEY_X: 2, KEY_D: 3, KEY_C: 4, KEY_V: 5, KEY_G: 6, KEY_B: 7, KEY_H: 8, KEY_N: 9, KEY_J: 10, KEY_M: 11, KEY_COMMA: 12, KEY_L: 13, KEY_PERIOD: 14, KEY_SEMICOLON: 15, KEY_SLASH: 16,
	KEY_Q: 12, KEY_2: 13, KEY_W: 14, KEY_3: 15, KEY_E: 16, KEY_R: 17, KEY_5: 18, KEY_T: 19, KEY_6: 20, KEY_Y: 21, KEY_7: 22, KEY_U: 23, KEY_I: 24, KEY_9: 25, KEY_O: 26, KEY_0: 27, KEY_P: 28}
## min/max = notas que existem; z = nota da tecla Z; tec = primeira tecla do modelo (só os de teclado); solta = dB por segundo ao soltar.
const LISTA := {
	"piano": {"nome": "Piano", "min": 21, "max": 108, "z": 48, "db": -3.0, "solta": 60.0},
	"sax": {"nome": "Saxofone", "min": 44, "max": 88, "z": 48, "db": -5.0, "solta": 130.0},
	"flauta": {"nome": "Flauta", "min": 60, "max": 96, "z": 60, "db": -6.0, "solta": 120.0},
	"ocarina": {"nome": "Ocarina", "min": 65, "max": 93, "z": 60, "db": -7.0, "solta": 120.0},
	"escaleta": {"nome": "Escaleta", "min": 53, "max": 96, "z": 60, "db": -8.0, "solta": 140.0, "tec": 60},
	"keytar": {"nome": "Keytar", "min": 24, "max": 96, "z": 48, "db": -4.0, "solta": 150.0, "tec": 48},
	"violao": {"nome": "Violão", "min": 28, "max": 86, "z": 40, "db": -3.0, "solta": 38.0},
	"bateria": {"nome": "Bateria eletrônica", "min": 36, "max": 83, "z": 36, "db": -2.0, "solta": 0.0}}
## Bateria: cada tecla é uma almofada, na mesma posição em que ela está no aparelho (e o bumbo no pé). Números trocam os timbres.
## As notas vão de 16 em 16: 36 eletrônica (e percussão), 52 normal, 68 jazz.
const _KIT := {KEY_Q: 46, KEY_W: 41, KEY_E: 42, KEY_R: 47, KEY_A: 37, KEY_S: 38, KEY_D: 43, KEY_X: 39, KEY_SPACE: 36}
static var KITS := [_KIT, _sobe(_KIT, 16), _sobe(_KIT, 32), {KEY_Q: 51, KEY_W: 49, KEY_E: 50, KEY_R: 45, KEY_A: 40, KEY_S: 44, KEY_D: 48, KEY_X: 39, KEY_SPACE: 36}]
const KIT_NOME := ["Eletrônica", "Normal", "Jazz", "Percussão"]


## Sons da keytar (F1 a F5): [nome, pasta, mono com deslize, quanto demora para calar]. O número do som viaja junto com a nota (nota + 128 × som).
const SONS_KEYTAR := [["Lead mono", "keytar_mono", true, 190.0], ["Lead aberto", "keytar", false, 150.0], ["Baixo", "keytar_baixo", true, 260.0], ["Pad macio", "keytar_pad", false, 42.0], ["Piano elétrico", "keytar_eletrico", false, 80.0]]
const DESLIZE := 0.045   # segundos: de uma nota para a outra
var som_keytar := 0
var _som_de := {}                # dono → som da keytar


static func _sobe(k: Dictionary, quanto: int) -> Dictionary:
	var d := {}
	for t in k:
		d[t] = int(k[t]) + quanto
	return d


static func _peca(nota: int) -> int:   # a mesma peça em qualquer timbre (36 = bumbo)
	return 36 + (nota - 36) % 16


const PAD_NOME := ["Bumbo", "Caixa", "Chimbal", "Aberto", "Palma", "Tom 1", "Tom 2", "Surdo", "Aro", "Sino", "Prato", "Condução", "Grave", "Tamborim", "Cuíca", "Ei!"]
const NOTA_PAD := {46: 0, 51: 0, 47: 1, 45: 1, 41: 2, 49: 2, 42: 3, 50: 3, 37: 4, 40: 4, 43: 5, 48: 5, 38: 6, 39: 6, 44: 6}   # nota → almofada (a 36 é o pedal)
const PAD_ONDE := [Vector3(-0.128, 0.042, -0.086), Vector3(0.128, 0.042, -0.086), Vector3(-0.057, 0.031, -0.026), Vector3(0.057, 0.031, -0.026),
	Vector3(-0.122, 0.031, 0.066), Vector3(0.122, 0.031, 0.066), Vector3(0, 0.031, 0.078)]   # igual a PADS de tools/blender_itens.py
var kit := 0
const VOZES := 64
const PIANO_AT := Vector3(13.6, 0, 6.8)
const LARG_BRANCA := 1.262 / 52.0

var lobby: Node3D
var piano: Node3D
var teclas := {}                 # nota → pivô da tecla do piano (gira na parte de trás)
var _afunda := {}                # nota → 0..1 agora
var _vozes: Array = []           # {p, dono, nota, db, solta (0 = segurando)}
var _apertadas := {}             # dono → {nota: true} (o dedo está na tecla)
var _pedais := {}                # dono → pedal pisado
var _inst := {}                  # dono → instrumento que está soando
var _onde := {}                  # dono → Node3D de onde sai o som
var _na_mao := {}                # dono → {id, no, tela, teclas}
var _maos := {}                  # dono → [esquerda, direita] (onde as mãos estão, no mundo)
var _efeitos := {}               # dono → [reverb, delay]
var _bus := {}
var _ultimo := -9.0
var _ult_pos := Vector3.ZERO
var oitava := 0
var musica := {}                 # {npc, nome, t (ms), i, ev, soltar: [[ms, nota]]}
var _fila: Array = []
var painel: Control
var _teclado: Control
var _efs: Control
var _minhas := {}                # tecla física → nota
var _amostras := {}
static var _streams := {}


func setup(l: Node3D) -> void:
	lobby = l
	_monta_piano()
	for k in VOZES:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 5.0
		p.max_distance = 34.0
		p.panning_strength = 0.6
		p.attenuation_filter_cutoff_hz = 20500.0
		add_child(p)
		_vozes.append({"p": p, "dono": -999, "nota": -1, "db": 0.0, "solta": 0.0, "t": 0.0, "alvo": 1.0, "raiz": 0})
	_efeitos[0] = [Settings.instr_reverb, Settings.instr_delay]


# ---------------------------------------------------------------- som

static func _acha(inst: String, nota: int) -> Array:   # [gravação, tom]
	if not _streams.has(inst):
		var d := {}
		for f in ResourceLoader.list_directory("res://assets/instrumentos/" + inst):
			if f.ends_with(".ogg"):
				d[int(f.get_basename())] = load("res://assets/instrumentos/%s/%s" % [inst, f])
		if inst.begins_with("keytar") and inst != "keytar_eletrico":   # o lead segura enquanto a tecla estiver apertada: de 1 s a 3 s ele se repete sem emenda
			for n in d:
				(d[n] as AudioStreamOggVorbis).loop = true
				(d[n] as AudioStreamOggVorbis).loop_offset = 1.0
		_streams[inst] = d
	var melhor := -1
	for n: int in _streams[inst]:
		if melhor == -1 or absi(n - nota) < absi(melhor - nota):
			melhor = n
	return [_streams[inst].get(melhor), pow(2.0, (nota - melhor) / 12.0)]


## Cada pessoa tem o próprio eco e a própria sala.
func _canal(dono: int) -> String:
	if not _bus.has(dono):
		var nome := "Inst%d" % dono
		if AudioServer.get_bus_index(nome) == -1:
			AudioServer.add_bus()
			var b := AudioServer.bus_count - 1
			AudioServer.set_bus_name(b, nome)
			AudioServer.set_bus_send(b, "SFX")
			var d := AudioEffectDelay.new()
			d.tap1_delay_ms = 340.0
			d.tap1_pan = -0.35
			d.tap2_delay_ms = 510.0
			d.tap2_pan = 0.35
			d.feedback_active = true
			d.feedback_delay_ms = 340.0
			AudioServer.add_bus_effect(b, d)
			var r := AudioEffectReverb.new()
			r.predelay_msec = 22.0
			r.hipass = 0.12
			AudioServer.add_bus_effect(b, r)
		_bus[dono] = nome
		_poe_efeito(dono)
	return _bus[dono]


func _poe_efeito(dono: int) -> void:
	if not _bus.has(dono):
		return
	var b := AudioServer.get_bus_index(_bus[dono])
	var e: Array = _efeitos.get(dono, [0.25, 0.0])
	var rv := clampf(float(e[0]), 0.0, 1.0)
	var dl := clampf(float(e[1]), 0.0, 1.0)
	AudioServer.set_bus_effect_enabled(b, 0, dl > 0.01)
	AudioServer.set_bus_effect_enabled(b, 1, rv > 0.01)
	var d := AudioServer.get_bus_effect(b, 0) as AudioEffectDelay
	d.tap1_level_db = lerpf(-24.0, -5.0, dl)
	d.tap2_level_db = lerpf(-28.0, -9.0, dl)
	d.feedback_level_db = lerpf(-30.0, -5.0, dl)
	var r := AudioServer.get_bus_effect(b, 1) as AudioEffectReverb
	r.wet = rv * 0.55
	r.dry = 1.0 - rv * 0.25
	r.room_size = 0.35 + rv * 0.6
	r.damping = 0.55 - rv * 0.3


func _exit_tree() -> void:
	Musica.pega().abafa = 0.0
	for d in _bus:
		var b := AudioServer.get_bus_index(_bus[d])
		if b != -1:
			AudioServer.remove_bus(b)


func toca(dono: int, inst: String, nota: int, forca: float) -> void:
	if not LISTA.has(inst):
		return
	var l: Dictionary = LISTA[inst]
	while nota < int(l.min): nota += 12
	while nota > int(l.max): nota -= 12
	if _inst.get(dono, "") != inst:
		para(dono)
		_inst[dono] = inst
	if not inst in ["piano", "keytar", "escaleta", "violao", "bateria"]:   # sopro: uma nota de cada vez
		for n in _apertadas.get(dono, {}).keys():
			solta(dono, n)
	if not _apertadas.has(dono):
		_apertadas[dono] = {}
	_apertadas[dono][nota] = true
	var som: Array = SONS_KEYTAR[_som_de.get(dono, 0)]
	var desde := 0.0
	if inst == "keytar" and som[2]:   # mono: ligou uma nota na outra, desliza
		var viva := _voz_mono(dono)
		var ligada: bool = (_apertadas[dono] as Dictionary).size() > 1
		if not viva.is_empty():
			if ligada and _desliza(viva, nota, som[1]):
				_ultimo = Time.get_ticks_msec() / 1000.0
				return
			desde = viva.p.pitch_scale * pow(2.0, (int(viva.raiz) - _raiz(som[1], nota)) / 12.0) if ligada else 0.0
			viva.solta = 700.0
	var a := _acha(som[1] if inst == "keytar" else inst, nota)
	if a[0] == null:
		return
	if inst == "bateria" and _peca(nota) == 38:   # o chimbal fechado cala o aberto
		for w in _vozes:
			if w.dono == dono and _peca(w.nota) == 39:
				w.solta = 400.0
	if _na_mao.has(dono):
		var dn: Dictionary = _na_mao[dono]
		dn["bateu"] = [_ultimo_ms(), nota]
		if inst == "bateria" and NOTA_PAD.has(_peca(nota)):   # cada baqueta cuida do seu lado; no meio, a que não bateu por último
			var pd: int = NOTA_PAD[_peca(nota)]
			var qual := 1 - int(dn.get("qual", 0)) if pd == 6 else (0 if (PAD_ONDE[pd] as Vector3).x < 0.0 else 1)
			dn["qual"] = qual
			dn["mao%d" % qual] = [_ultimo_ms(), pd]
	var v := _voz_livre(dono, nota)
	var p: AudioStreamPlayer3D = v.p
	v.dono = dono
	v.nota = nota
	v.solta = 0.0
	v.t = 0.0
	v.db = float(l.db) + linear_to_db(clampf(forca, 0.15, 1.0)) * 1.3
	p.stop()
	p.stream = a[0]
	v.alvo = a[1]
	v.raiz = _raiz(som[1], nota) if inst == "keytar" else 0
	p.pitch_scale = clampf(desde, 0.05, 20.0) if desde > 0.0 else a[1]
	p.volume_db = v.db
	p.bus = _canal(dono)
	var onde := _fonte(dono, inst)
	p.global_position = onde
	p.play()
	_ultimo = Time.get_ticks_msec() / 1000.0
	_ult_pos = onde


static func _raiz(pasta: String, nota: int) -> int:   # em que nota foi gravado o som que serve para esta
	return nota - roundi(12.0 * log(float(_acha(pasta, nota)[1])) / log(2.0))


func _voz_mono(dono: int) -> Dictionary:
	for v in _vozes:
		if v.dono == dono and v.solta <= 0.0 and v.p.playing:
			return v
	return {}


## Leva a voz que já soa até outra nota. Longe demais da gravação (mais de 10 semitons) o timbre estraga: aí troca de gravação.
func _desliza(v: Dictionary, nota: int, _pasta: String) -> bool:
	if absi(nota - int(v.raiz)) > 10:
		return false
	v.nota = nota
	v.alvo = pow(2.0, (nota - int(v.raiz)) / 12.0)
	return true


func _ultimo_ms() -> int:
	return Time.get_ticks_msec()


func _fonte(dono: int, inst: String) -> Vector3:
	if inst == "piano":
		return piano.global_position + Vector3(0, 0.9, 0)
	var t := _boneco(dono)
	return t.global_position + Vector3(0, 1.1, 0) if t != null else Vector3.ZERO


func _voz_livre(dono: int, nota: int) -> Dictionary:
	var velha: Dictionary = _vozes[0]
	var nivel := INF
	for v in _vozes:
		if v.dono == dono and v.nota == nota and v.p.playing:
			return v
	for v in _vozes:
		if not v.p.playing:
			return v
		var q: float = v.db - v.t * 6.0 - (40.0 if v.solta > 0.0 else 0.0)
		if q < nivel:
			nivel = q
			velha = v
	return velha


func solta(dono: int, nota: int) -> void:
	var l: Dictionary = LISTA.get(_inst.get(dono, ""), {})
	if l.is_empty():
		return
	while nota < int(l.min): nota += 12
	while nota > int(l.max): nota -= 12
	if _apertadas.has(dono):
		_apertadas[dono].erase(nota)
		var som: Array = SONS_KEYTAR[_som_de.get(dono, 0)]
		if _inst[dono] == "keytar" and som[2] and not (_apertadas[dono] as Dictionary).is_empty():   # mono: volta para a tecla que ficou apertada
			var viva := _voz_mono(dono)
			if not viva.is_empty() and viva.nota == nota:
				_desliza(viva, (_apertadas[dono] as Dictionary).keys()[-1], som[1])
			return
	if not _pedais.get(dono, false):
		_abafa(dono, nota)


func _abafa(dono: int, nota: int) -> void:
	if _inst.get(dono, "") == "bateria":   # batida não se segura
		return
	if _inst.get(dono, "") == "piano" and nota >= 90:   # as cordas agudas do piano não têm abafador
		return
	for v in _vozes:
		if v.dono == dono and v.nota == nota and v.solta <= 0.0:
			v.solta = float(SONS_KEYTAR[_som_de.get(dono, 0)][3] if _inst[dono] == "keytar" else LISTA[_inst[dono]].solta) * (0.5 if dono < 0 else 1.0)


func pedal(dono: int, on: bool) -> void:
	_pedais[dono] = on
	if on:
		return
	var segura: Dictionary = _apertadas.get(dono, {})
	for v in _vozes:
		if v.dono == dono and v.solta <= 0.0 and not segura.has(v.nota):
			_abafa(dono, v.nota)


func para(dono: int) -> void:
	for n in _apertadas.get(dono, {}).keys():
		solta(dono, n)
	pedal(dono, false)


# ---------------------------------------------------------------- piano de cauda

func _monta_piano() -> void:
	piano = lobby.casa.movel("musica", "casa_piano", PIANO_AT, PI / 2, 1.0, false)
	lobby.casa.parede_fis(lobby.casa.salas.musica, Vector3(1.0, 0.76, 1.42), PIANO_AT + Vector3(-0.2, 0.38, 0))
	lobby.casa.movel("musica", "casa_banco_piano", PIANO_AT + Vector3(0.93, 0, 0), PI / 2, 1.0, false)
	lobby.casa.assento(PIANO_AT + Vector3(0.93, 0, 0), -PI / 2, lobby.casa.Medidas.ASSENTO, {"piano": true, "out": PIANO_AT + Vector3(1.4, 0.05, 0.55)}, "casa_banco_piano")
	lobby.casa.programa("musica", PIANO_AT + Vector3(1.4, 0, 0.55), PIANO_AT, "piano")
	lobby.casa.ponto("musica", PIANO_AT + Vector3(0.95, 0, 0), 1.25, _dica, _pede)
	var branca := StandardMaterial3D.new()
	branca.albedo_color = Color(0.97, 0.96, 0.92)
	branca.roughness = 0.22
	var preta := StandardMaterial3D.new()
	preta.albedo_color = Color(0.03, 0.03, 0.035)
	preta.roughness = 0.25
	var mb := BoxMesh.new()
	mb.size = Vector3(LARG_BRANCA * 0.94, 0.022, 0.27)
	var mp := BoxMesh.new()
	mp.size = Vector3(LARG_BRANCA * 0.56, 0.026, 0.17)
	var b := 0
	for n in range(21, 109):
		var escura := n % 12 in [1, 3, 6, 8, 10]
		var g := Node3D.new()
		var x := (b - 26.0) * LARG_BRANCA + (0.0 if escura else LARG_BRANCA / 2)
		g.position = Vector3(x, 0.6 if escura else 0.587, 0.33)
		var mi := MeshInstance3D.new()
		mi.mesh = mp if escura else mb
		mi.material_override = preta if escura else branca
		mi.position = Vector3(0, 0.012 if escura else 0.0, mi.mesh.size.z / 2)
		g.add_child(mi)
		piano.add_child(g)
		teclas[n] = g
		_afunda[n] = 0.0
		if not escura:
			b += 1


func _bicho_no_piano() -> Node3D:
	for n in lobby.npcs:
		if n.toon.sitting and Vector2(n.global_position.x - PIANO_AT.x - 0.93, n.global_position.z - PIANO_AT.z).length() < 0.35:
			return n
	return null


func _dica() -> String:
	if not lobby.my_seat.is_empty():
		return ""
	var n := _bicho_no_piano()
	if n == null:
		return "[F] Tocar piano"
	return "[F] Pedir para tocar" + ("   ♪ %s, de %s" % [musica.titulo, musica.autor] if not musica.is_empty() else "")


## F no piano: senta; se tem bicho tocando, ele levanta e dá o lugar.
func _pede() -> void:
	var n := _bicho_no_piano()
	if n == null:
		for s in lobby.seats:
			if s.has("piano") and s.who == null and not lobby._seat_taken(s):
				lobby._toggle_sit(s)
	elif Net.is_client():
		Net.lobby_event_send("licenca", [])
	else:
		licenca()


func licenca() -> void:
	var n := _bicho_no_piano()
	if n == null:
		return
	n.say(n._papo(preload("res://scripts/falas.gd").PIANO_LICENCA), 2.2)
	n._stay = 0.6


# ---------------------------------------------------------------- músicas dos bichos

static func musicas() -> Array:
	var l: Array = []
	for f in ResourceLoader.list_directory("res://assets/instrumentos/musicas"):
		if f.ends_with(".json"):
			l.append(f.get_basename())
	if l.is_empty():
		var d := DirAccess.open("res://assets/instrumentos/musicas")
		if d != null:
			for f in d.get_files():
				if f.ends_with(".json"):
					l.append(f.get_basename())
	l.sort()
	return l


## Host: o bicho sentou no piano. Devolve quanto tempo ele vai tocar.
func bicho_toca(n: Node3D) -> float:
	if _fila.is_empty():
		_fila = musicas()
		_fila.shuffle()
	if _fila.is_empty():
		return 5.0
	var nome: String = _fila.pop_back()
	var i: int = lobby.npcs.find(n)
	comeca(i, nome, 0)
	Net.lobby_event_send("musica", [i, nome, 0])
	return minf(float(musica.get("dur", 5000)) / 1000.0 + 1.5, 190.0)


func _acalma() -> void:
	var t := _boneco(-1 - int(musica.npc)) if musica.has("louco") else null
	if t != null:
		t.bebado = 0.0


func bicho_para() -> void:
	_acalma()
	if musica.is_empty():
		return
	var i: int = musica.npc
	comeca(-1, "", 0)
	Net.lobby_event_send("musica", [i, "", 0])


func comeca(npc: int, nome: String, ms: int) -> void:
	_acalma()
	if not musica.is_empty():
		para(-1 - int(musica.npc))
	musica = {}
	if nome == "" or npc < 0 or not nome in musicas():
		return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/instrumentos/musicas/%s.json" % nome))
	if not j is Dictionary:
		return
	musica = {"npc": npc, "nome": nome, "titulo": j.nome, "autor": j.autor, "dur": j.dur, "t": float(ms), "i": 0, "ev": PackedInt32Array(j.n), "soltar": []}
	while musica.i * 4 < musica.ev.size() and musica.ev[musica.i * 4] < ms:
		musica.i += 1


## Tiro no pianista: 11 segundos de loucura. O segundo tiro derruba. Devolve se enlouqueceu agora.
func enlouquece(npc: int) -> bool:
	if musica.is_empty() or int(musica.npc) != npc or musica.has("louco"):
		return false
	musica["louco"] = 11.0
	return true


func _toca_musica(delta: float) -> void:
	if musica.is_empty():
		return
	var dono := -1 - int(musica.npc)
	var doido: float = musica.get("louco", 0.0)
	musica.t += minf(delta, 0.25) * 1000.0 * (1.0 if doido <= 0.0 else 1.7 + sin(doido * 5.0) * 0.8)
	if doido > 0.0:   # levou tiro: dispara, erra tudo e soca o teclado
		musica.louco = maxf(0.0, doido - delta)
		var t := _boneco(dono)
		if t != null:
			t.olhos_loucos = 0.3
			t.bebado = 1.0 if musica.louco > 0.0 else 0.0
		if randf() < delta * 2.2:
			var c := randi_range(36, 84)
			for q in 5:
				toca(dono, "piano", c + q * 2, 1.0)
				musica.soltar.push_front([musica.t + 180.0, c + q * 2])
	var sol: Array = musica.soltar
	while not sol.is_empty() and sol[0][0] <= musica.t:
		solta(dono, sol.pop_front()[1])
	var ev: PackedInt32Array = musica.ev
	while musica.i * 4 < ev.size() and ev[musica.i * 4] <= musica.t:
		var k: int = musica.i * 4
		var topo := true   # a nota de cima canta mais que o acompanhamento
		for q in range(maxi(0, k - 16), mini(ev.size(), k + 20), 4):
			if absi(ev[q] - ev[k]) < 30 and ev[q + 2] > ev[k + 2]:
				topo = false
		var erro := randi_range(-4, 4) if doido > 0.0 and randf() < 0.55 else 0
		toca(dono, "piano", ev[k + 2] + erro, (0.78 if topo else 0.52) + randf_range(-0.05, 0.05) + (0.2 if doido > 0.0 else 0.0))
		var fim := [ev[k] + ev[k + 1] - 8, ev[k + 2] + erro]
		sol.insert(sol.bsearch_custom(fim, func(a, b): return a[0] < b[0]), fim)
		musica.i += 1
	if musica.i * 4 >= ev.size() and sol.is_empty():
		_acalma()
		musica = {}


# ---------------------------------------------------------------- na mão

func _boneco(dono: int) -> Node3D:
	if dono == 0:
		return lobby.toon
	if dono < 0:
		var i := -1 - dono
		return lobby.npcs[i].toon if i < lobby.npcs.size() else null
	return lobby.remotes[dono].toon if lobby.remotes.has(dono) else null


## Os modelos ficam guardados: descarregar um item com a cópia da mão e a da visão sumindo juntas deixava a placa com material apagado (o jogo fechava).
static var _cenas := {}


static func modelo(id: String) -> Node3D:
	if not _cenas.has(id):
		_cenas[id] = load("res://assets/models/item_%s.glb" % id)
	var n := (_cenas[id] as PackedScene).instantiate() as Node3D
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		for i in m.get_surface_count():
			var sm := m.surface_get_material(i) as BaseMaterial3D
			if sm == null:
				continue
			match sm.resource_name:
				"ouro", "ouro_escuro", "prata", "prata_escura":
					sm.metallic = 0.35
					sm.roughness = 0.3
				"visor", "tecla_luz":
					sm.emission_enabled = true
					sm.emission = sm.albedo_color
					sm.emission_energy_multiplier = 0.8
				"visor_l":
					sm.emission_enabled = true
					sm.emission = Color(1, 0.1, 0.08)
					sm.emission_energy_multiplier = 1.6
				"borracha":
					sm.roughness = 0.85
				"tecla_branca", "tecla_preta", "cor_ocarina", "cor_keytar", "cor_capa", "ebonite":
					sm.roughness = 0.2
				_:
					sm.roughness = 0.45
	if id == "bateria":   # guardadas: as baquetas descansam cruzadas em cima
		for i in 2:
			var b := n.get_node_or_null("BAQ%d" % i) as Node3D
			if b != null:
				b.transform = Transform3D(Basis.from_euler(Vector3(-0.12, 0.5 if i == 1 else -0.35, 0)), Vector3(0.03 if i == 1 else -0.04, 0.046, -0.03))
	return n


## Onde o instrumento fica: [nó do boneco, transform]. Nos de sopro o bocal encosta na boca do bicho.
func _encaixe(t: Node3D, id: String) -> Array:
	var boca: Vector3 = t.head.to_local(t.mouth.global_position) if t.mouth != null else Vector3(0, 0.1, -0.2)
	match id:
		"sax":
			return [t.head, Transform3D(Basis.from_euler(Vector3(-0.42, 0.1, 0.16)), boca + Vector3(0, -0.006, -0.012))]
		"flauta":
			return [t.head, Transform3D(Basis.from_euler(Vector3(0.15, -0.12, -0.2)), boca + Vector3(0, -0.026, -0.016))]
		"ocarina":
			return [t.head, Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0)), boca + Vector3(0, -0.004, -0.008))]
		"escaleta":
			var x := Vector3(0.74, -0.42, -0.52).normalized()
			var y := Vector3(0.1, 1, -0.05)   # teclas para cima, como num piano saindo da boca
			y = (y - x * x.dot(y)).normalized()
			return [t.head, Transform3D(Basis(x, y, x.cross(y)), boca + Vector3(0, -0.004, -0.008))]
	var frente: float = 0.17 * t._fundo(Vector3(0.05, 0.4, -0.2)) + 0.05 + maxf(0.0, t._fundo(Vector3(0.05, 0.4, -0.2)) - 1.0) * 0.12   # keytar: pendurada na frente da barriga
	if t.species() == "hippo":
		frente += 0.045
	if id == "violao":
		return [t.body, Transform3D(Basis(Vector3(0, 0, 1), -0.3) * Basis(Vector3.RIGHT, -1.38) * Basis(Vector3.UP, 0.16), Vector3(0.0, 0.08, -frente - 0.035))]
	if id == "bateria":
		return [t.body, Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0.0, 0.055, -frente - 0.115))]
	return [t.body, Transform3D(Basis(Vector3(0, 0, 1), -0.42) * Basis(Vector3.RIGHT, -1.2) * Basis(Vector3.UP, 0.12), Vector3(0.0, 0.1, -frente))]


## Cada bicho tem uma cara: o instrumento gira e avança só o que precisa para não entrar na bochecha ou no focinho.
var _livres := {}   # bicho|instrumento → encaixe já calculado
func _livra(t: Node3D, n: Node3D, id: String) -> Transform3D:
	var chave := "%s|%s|%s" % [t.look.get("id", ""), t.look.get("species", ""), id]
	if _livres.has(chave):
		return _livres[chave]
	var pts: PackedVector3Array = []
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var x := Transform3D()
		var q: Node = mi
		while q != n:
			x = (q as Node3D).transform * x
			q = q.get_parent()
		var me := (mi as MeshInstance3D).mesh
		for s in me.get_surface_count():
			var v: PackedVector3Array = me.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for k in range(0, v.size(), maxi(1, v.size() / 420)):
				var p := x * v[k]
				if p.length() > 0.045:   # o bico encosta na boca mesmo
					pts.append(p)
	var caras: Array = []
	for mi in t.head.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh != null and m.is_visible_in_tree():
			var x: Transform3D = t.head.global_transform.affine_inverse() * m.global_transform
			var a := x * m.mesh.get_aabb()
			if a.position.z < 0.0:
				caras.append([m.mesh.generate_triangle_mesh(), x.affine_inverse(), a.grow(0.01)])
	var melhor: Transform3D = n.transform
	var nota := INF
	for g in ([0.0, -0.12, -0.25, -0.4] if id == "flauta" else [0.0]):
		for d in ([0.0, -0.12, -0.25] if id in ["flauta", "escaleta"] else [0.0]):
			var tr := Transform3D(Basis(Vector3.UP, g) * Basis(Vector3.BACK, d) * n.transform.basis, n.transform.origin)
			var anda := 0.0
			for p in pts:
				var w := tr * p
				for c in caras:
					var cx: AABB = c[2]
					if w.x < cx.position.x or w.x > cx.end.x or w.y < cx.position.y or w.y > cx.end.y or w.z < cx.position.z or w.z > cx.end.z:
						continue
					var de := (c[1] as Transform3D) * Vector3(w.x, w.y, -0.9)
					var ru := ((c[1] as Transform3D).basis * Vector3(0, 0, 1)).normalized()
					var h: Dictionary = (c[0] as TriangleMesh).intersect_ray(de, ru)
					if not h.is_empty():
						var z := ((c[1] as Transform3D).affine_inverse() * (h.position as Vector3)).z
						if w.z > z - 0.006 and w.z < z + 0.14:
							anda = maxf(anda, w.z - z + 0.006)
			var custo := anda + absf(g) * 0.05 + absf(d) * 0.04
			if custo < nota:
				nota = custo
				melhor = tr.translated(Vector3(0, 0, -minf(anda, 0.09)))
	_livres[chave] = melhor
	return melhor


## Como ele aparece na 1ª pessoa, preso na câmera.
const TAMANHO := {"sax": Vector3.ONE * 1.12, "flauta": Vector3(1, 1.5, 1.5), "ocarina": Vector3.ONE * 1.6, "escaleta": Vector3.ONE, "keytar": Vector3.ONE, "violao": Vector3.ONE * 0.95, "bateria": Vector3.ONE * 0.95}
const TELA := {
	"sax": [Vector3(0.02, -0.12, -0.16), Vector3(0.62, 0.1, 0.16)],
	"flauta": [Vector3(-0.07, -0.14, -0.3), Vector3(0.5, 0.25, -0.1)],
	"ocarina": [Vector3(0.0, -0.17, -0.2), Vector3(0.35, 0, 0)],
	"escaleta": [Vector3(-0.2, -0.17, -0.33), Vector3(0.75, 0.06, -0.06)],
	"keytar": [Vector3(0.0, -0.21, -0.4), Vector3(0.8, 0.05, -0.12)],
	"violao": [Vector3(0.02, -0.2, -0.42), Vector3(0.55, 0.08, -0.14)],
	"bateria": [Vector3(0.0, -0.165, -0.46), Vector3(0.85, 0, 0)]}


## O mesmo traço preto dos bonecos em volta do instrumento.
## Tira a imagem ao vivo da telinha (celular, filmadora) ANTES de apagar o aparelho: a placa ainda usava o material já apagado e o jogo fechava.
## Material por cima da peça inteira (tela, luz). Nunca junto com o da superfície: ao apagar a peça, a placa volta a olhar o de baixo, que
## já foi embora, e o jogo fechava (tests/guarda_teste.tscn procura isso).
static func por_cima(mi: MeshInstance3D, m: Material) -> void:
	for i in mi.get_surface_override_material_count():
		mi.set_surface_override_material(i, null)
	mi.material_override = m


## Sai da cena já e só é apagado alguns quadros depois, quando a placa não usa mais.
static func apaga(n: Node3D) -> void:
	var t := n.find_child("Tela", true, false) as MeshInstance3D
	if t != null and t.material_override is BaseMaterial3D:
		(t.material_override as BaseMaterial3D).albedo_texture = null
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	(Engine.get_main_loop() as SceneTree).create_timer(0.2, true, false, true).timeout.connect(n.queue_free)


static func _contorno(n: Node3D, grosso := 0.004) -> void:
	var c := StandardMaterial3D.new()
	c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	c.albedo_color = Color(0.05, 0.03, 0.04)
	c.cull_mode = BaseMaterial3D.CULL_FRONT
	c.grow = true
	c.grow_amount = grosso
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var m := (mi as MeshInstance3D).mesh.surface_get_material(i).duplicate() as BaseMaterial3D
			m.next_pass = c
			(mi as MeshInstance3D).set_surface_override_material(i, m)


func pega(dono: int, id: String) -> void:
	guarda(dono)
	var t := _boneco(dono)
	if t == null or not LISTA.has(id) or id == "piano":
		return
	var e := _encaixe(t, id)
	var n := modelo(id)
	n.transform = (e[1] as Transform3D).scaled_local(TAMANHO[id])
	if e[0] == t.head:
		n.transform = _livra(t, n, id)
	_contorno(n)
	(e[0] as Node3D).add_child(n)
	var d := {"id": id, "no": n, "tela": null}
	if dono == 0:
		_camada(n, 2)
		var v := modelo(id)
		v.position = TELA[id][0]
		v.rotation = TELA[id][1]
		v.scale = TAMANHO[id] * 0.92
		_contorno(v)
		lobby.camera.add_child(v)
		v.visible = not lobby.third
		d.tela = v
	if id in ["sax", "keytar", "violao", "bateria"]:
		d["correia"] = _correia(t, n, id, dono == 0)
	_na_mao[dono] = d


func _camada(n: Node, c: int) -> void:
	lobby._set_layer(n, c)


## Correia de pescoço (sax) ou de ombro (keytar): fitas do corpo até as argolas do instrumento.
func _correia(t: Node3D, n: Node3D, id: String, meu: bool) -> Array:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.07, 0.07, 0.08)
	m.roughness = 0.9
	var l: Array = []
	for k in 2:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.018 if id == "sax" else 0.032, 0.005, 1.0)
		mi.mesh = b
		mi.material_override = m
		mi.layers = 2 if meu else 1
		t.body.add_child(mi)
		l.append(mi)
	return l


func _estica(d: Dictionary, t: Node3D) -> void:
	if not d.has("correia"):
		return
	for k in 2:
		var mi: MeshInstance3D = d.correia[k]
		var s := -1.0 if k == 0 else 1.0
		var ombro: Vector3 = t.arm_pivots[k].position * Vector3(0.62, 1, 1) + Vector3(0, 0.035, -0.03)
		var pino := Vector3(0, -0.15, -0.13) if d.id == "sax" else Vector3(-0.53 if k == 0 else 0.37, 0, 0)
		if d.id == "violao":
			pino = Vector3(-0.38, -0.02, 0) if k == 0 else Vector3(0.24, -0.04, 0)
		elif d.id == "bateria":
			pino = Vector3(0.188 * s, 0, -0.06)
		var ate: Vector3 = t.body.global_transform.affine_inverse() * (d.no.global_transform * pino)
		if d.id in ["keytar", "violao"] and k == 1:   # passa por trás: do ombro esquerdo até a ponta de baixo
			ombro = t.arm_pivots[1].position * Vector3(0.9, 0.86, 1) + Vector3(0, 0, -0.02)
		var v := ate - ombro
		if v.length() > 0.01:
			mi.transform = Transform3D(Basis.looking_at(v, Vector3(s, 0.3, 0)) * Basis.from_scale(Vector3(1, 1, v.length())), ombro + v / 2)


func guarda(dono: int) -> void:
	if not _na_mao.has(dono):
		return
	para(dono)
	var d: Dictionary = _na_mao[dono]
	for n in [d.no, d.tela] + d.get("correia", []):
		if n != null and is_instance_valid(n):
			n.queue_free()
	_na_mao.erase(dono)
	_maos.erase(dono)
	var t := _boneco(dono)
	if t != null and is_instance_valid(t):
		t.hold = [null, null]


## Baquetas agora, no espaço do instrumento: a origem é a ponta e o cabo vai para +Z. Batem na almofada e voltam para o ar.
func _baquetas(d: Dictionary) -> Array:
	var l: Array = []
	for i in 2:
		var b: Array = d.get("mao%d" % i, [-9999, 2 + i])
		var q := clampf((Time.get_ticks_msec() - int(b[0])) / 170.0, 0.0, 1.0)
		var onde: Vector3 = PAD_ONDE[int(b[1])]
		var ant: Vector3 = d.get("bx%d" % i, onde)
		onde = ant.lerp(onde, 1.0 - exp(-45.0 * get_process_delta_time())) if int(d.get("bq", -1)) != Engine.get_process_frames() else ant
		d["bx%d" % i] = onde
		var ponta := onde + Vector3(0, 0.003 + 0.05 * sin(minf(q * 1.25, 1.0) * PI * 0.5) * (1.0 - 0.45 * smoothstep(0.7, 1.0, q)), 0)
		var lado := -1.0 if i == 0 else 1.0
		var cabo := Vector3(lado * 0.105 + onde.x * 0.45, onde.y + 0.055, onde.z * 0.6 + 0.2)
		var z := (cabo - ponta).normalized()
		var x := Vector3.UP.cross(z).normalized()
		l.append(Transform3D(Basis(x, z.cross(x), z), ponta))
	d["bq"] = Engine.get_process_frames()
	return l


## As mãos no espaço do instrumento: [esquerda, direita], cada uma [onde encosta o meio da palma, para onde vão os dedos,
## para onde olha a palma, ângulos dos dedos]. Nos teclados a direita anda até a nota.
func _dedos(d: Dictionary, dono: int) -> Array:
	var notas: Array = _apertadas.get(dono, {}).keys()
	notas.sort()
	var chaves: int = 0 if notas.is_empty() else [0b101, 0b110, 0b011, 0b111, 0b001, 0b100, 0b010][int(notas[-1]) % 7]
	match str(d.id):
		"sax": return [[Vector3(-0.032, -0.125, -0.125), Vector3(0.3, 0.05, -1), Vector3(1, 0, 0.25), _sopra("tubo", chaves)],
			[Vector3(0.034, -0.262, -0.13), Vector3(-0.3, 0.05, -1), Vector3(-1, 0, 0.25), _sopra("tubo", chaves >> 1)]]
		"flauta": return [[Vector3(0.165, -0.026, -0.021), Vector3(0.15, 1, 0.1), Vector3(0, 0, 1), _sopra("fino", chaves)],
			[Vector3(0.345, -0.026, 0.021), Vector3(-0.15, 1, -0.1), Vector3(0, 0, -1), _sopra("fino", chaves >> 1)]]
		"ocarina": return [[Vector3(-0.058, -0.04, -0.066), Vector3(0.35, 0.25, -1), Vector3(0.3, 1, 0), _sopra("concha", chaves)],
			[Vector3(0.068, -0.034, -0.08), Vector3(-0.35, 0.25, -1), Vector3(-0.3, 1, 0), _sopra("concha", chaves >> 1)]]
		"violao":   # a esquerda corre no braço até a nota, a direita passa nas cordas
			var u := 0.0 if notas.is_empty() else clampf((float(notas[-1]) - 34.0) / 44.0, 0.0, 1.0)
			d["casa"] = lerpf(d.get("casa", 0.2), u, 0.25) if not notas.is_empty() else float(d.get("casa", 0.2))
			var q := clampf((Time.get_ticks_msec() - int(d.get("bateu", [-9999])[0])) / 190.0, 0.0, 1.0)
			var rasga := sin(q * PI) * 0.05
			return [[Vector3(-0.345 + 0.2 * float(d.casa), -0.018, 0.008), Vector3(0.1, 0.75, -0.65), Vector3(0, 0.65, 0.75), "segura" if not notas.is_empty() else "tubo"],
				[Vector3(0.075, 0.036, 0.085 - rasga), Vector3(-0.42, -0.25, -1), Vector3(0, -1, 0.15), "fino"]]
		"bateria":   # as mãos seguram as baquetas; quem anda até a almofada é a ponta (ver _baquetas)
			var ps: Array = []
			for i in 2:
				var x: Transform3D = _baquetas(d)[i]
				var eixo := x.basis.z.normalized()
				var dentro := Vector3(1.0 if i == 0 else -1.0, 0, 0)
				# como baterista: palma para dentro e para baixo, polegar do lado da ponta, dedos fechando por baixo do cabo
				var dedos := (-eixo * 0.62 + Vector3.DOWN * 0.78 - dentro * 0.18).normalized()
				ps.append([x * Vector3(0, 0, 0.185), dedos, (dentro * 0.8 + Vector3.DOWN * 0.45).normalized(), "fino"])
			return ps
	var base: int = LISTA[d.id].tec
	var k := 12.0
	if not notas.is_empty():
		k = 0.0
		for n in notas:
			k += _dobra(n - base)
		k /= notas.size()
	var toque := _no_teclado(notas, false)
	if d.id == "escaleta":
		return [[Vector3(0.25, -0.036, 0.008), Vector3(0.1, 0.15, -1), Vector3(0, 1, 0), "tubo"],
			[Vector3(0.105 + 0.37 * k / 24.0, 0.052, 0.082), Vector3(-0.1, -0.2, -1), Vector3(0, -1, 0.1), toque]]
	return [[Vector3(-0.32, -0.004, -0.032), Vector3(0.1, 1, 0.1), Vector3(0, 0, 1), "segura"],
		[Vector3(-0.14 + 0.43 * k / 24.0, 0.066, 0.092), Vector3(-0.25, -0.2, -1), Vector3(0, -1, 0.1), toque]]


## Sopro: cada nota tem o seu desenho de dedos (os que não apertam levantam um pouco).
static func _sopra(pose: String, chaves: int) -> Array:
	var p: Array = Toon.MAO[pose].duplicate()
	for q in 3:
		if chaves != 0 and (chaves >> q) & 1 == 0:
			p[q * 2] -= 0.35
	return p


## Teclado: um dedo desce para cada nota (polegar na mais grave da direita, na mais aguda da esquerda).
static func _no_teclado(notas: Array, esquerda: bool) -> Array:
	var p: Array = Toon.MAO.tecla.duplicate()
	var l := notas.duplicate()
	if esquerda:
		l.reverse()
	for q in mini(l.size(), 4):
		var dedo: int = [3, 0, 1, 2][q] if l.size() > 1 else 1
		if dedo == 3:
			p[7] += 0.35
		else:
			p[dedo * 2] += 0.32
	return p


static func _dobra(k: int) -> int:   # os modelos têm 25 teclas: as outras oitavas usam as mesmas
	while k < 0: k += 12
	while k > 24: k -= 12
	return k


func _process(delta: float) -> void:
	if lobby == null or lobby.player == null:
		return
	_toca_musica(delta)
	var agora := Time.get_ticks_msec() / 1000.0
	for v in _vozes:
		if not v.p.playing:
			continue
		v.t += delta
		if v.p.pitch_scale != v.alvo:
			v.p.pitch_scale = exp(lerpf(log(v.p.pitch_scale), log(v.alvo), 1.0 - exp(-delta / DESLIZE)))
			if absf(v.p.pitch_scale / float(v.alvo) - 1.0) < 0.0005:
				v.p.pitch_scale = v.alvo
		if v.solta > 0.0:
			v.db -= v.solta * delta
			v.p.volume_db = v.db
			if v.db < -55.0:
				v.p.stop()
	for dono in _bus:   # quem toca em outro cômodo soa abafado
		var bo := _boneco(dono) if dono != 0 else null
		if bo != null:
			lobby.som.canal(_bus[dono], bo.global_position + Vector3(0, 1, 0), delta)
	# jukebox abaixa quando tem alguém tocando por perto
	var alvo := 0.0
	if agora - _ultimo < 2.5:
		alvo = clampf(1.25 - lobby.camera.global_position.distance_to(_ult_pos) / 11.0, 0.0, 1.0)
	var m := Musica.pega()
	m.abafa = move_toward(m.abafa, alvo, delta * (2.0 if alvo > m.abafa else 0.5))
	# teclas do piano descem na hora e voltam com peso
	var no_piano := {}
	for d in _inst:
		if _inst[d] == "piano":
			for n in _apertadas.get(d, {}):
				no_piano[n] = true
	if piano != null and piano.is_visible_in_tree():
		for n in teclas:
			var a := move_toward(_afunda[n], 1.0 if no_piano.has(n) else 0.0, delta * (28.0 if no_piano.has(n) else 13.0))
			if a != _afunda[n]:
				_afunda[n] = a
				teclas[n].rotation.x = 0.052 * a
	for dono in _na_mao.keys():
		var d: Dictionary = _na_mao[dono]
		var t := _boneco(dono)
		if t == null or not is_instance_valid(d.no):
			_na_mao.erase(dono)
			continue
		_estica(d, t)
		if d.tela != null:
			d.tela.visible = not lobby.third and not lobby.stunned
			d.tela.position = (TELA[d.id][0] as Vector3) + lobby.balanco()
			d.tela.rotation = (TELA[d.id][1] as Vector3) + Vector3(0, 0, lobby.balanco().x * 0.9)
		_teclinhas(d, dono, delta)
		if dono == 0 and lobby.stunned:
			t.hold = [null, null]
			continue
		if t.emote != "" or t.get("mole") != null and t.mole != null:
			continue
		var de: Node3D = d.tela if d.tela != null and d.tela.visible else d.no
		_leva(t, dono, de.global_transform, _dedos(d, dono), delta, d.id in ["keytar", "escaleta", "violao"])
	_maos_no_piano(delta)
	_interface()


func _teclinhas(d: Dictionary, dono: int, delta: float) -> void:
	if d.id == "bateria":
		var bq := _baquetas(d)
		for no in [d.no, d.tela]:
			if no == null:
				continue
			for k in 9:
				var p := no.get_node_or_null("BAQ%d" % (k - 7) if k > 6 else "R%d" % k) as Node3D
				if p == null:
					continue
				if k > 6:
					p.transform = bq[k - 7]
					continue
				var f := 0.0
				for i in 2:
					var m: Array = d.get("mao%d" % i, [-9999, -1])
					if int(m[1]) == k:
						f = maxf(f, 1.0 - clampf((Time.get_ticks_msec() - int(m[0])) / 120.0, 0.0, 1.0))
				p.position.y = -0.003 * f
				if no == d.tela and dono == 0:   # 1ª pessoa: a letra de cada tecla fica na própria almofada
					var l := p.get_node_or_null("letra") as Label3D
					if l == null:
						l = Label3D.new()
						l.name = "letra"
						l.pixel_size = 0.00033
						l.font_size = 56
						l.outline_size = 0
						l.position = PAD_ONDE[k] + Vector3(0, 0.0015, -0.027 if k > 1 else -0.017)
						l.rotation.x = -PI / 2
						l.layers = (p as VisualInstance3D).layers if p is VisualInstance3D else 1
						p.add_child(l)
					for t in KITS[kit]:
						if NOTA_PAD.get(_peca(KITS[kit][t]), -1) == k and t != KEY_X:
							l.text = OS.get_keycode_string(t)
					l.modulate = Color(1, 0.35, 0.3).lerp(Color(1, 1, 1, 0.55), 1.0 - f)
		return
	if not LISTA[d.id].has("tec"):
		return
	var baixo := {}
	for n in _apertadas.get(dono, {}):
		baixo[_dobra(n - int(LISTA[d.id].tec))] = true
	for no in [d.no, d.tela]:
		if no == null:
			continue
		for k in 25:
			var q := no.get_node_or_null("T%02d" % k) as Node3D
			if q != null:
				q.position.y = move_toward(q.position.y, -0.0045 if baixo.has(k) else 0.0, delta * 0.12)


func _leva(t: Node3D, dono: int, x: Transform3D, maos: Array, delta: float, macio: bool) -> void:
	var m: Array = _maos.get(dono, [Vector3.INF, Vector3.INF])
	var b := x.basis.orthonormalized()
	for i in 2:
		var alvo: Vector3 = maos[i][0]
		m[i] = alvo if not macio or not (m[i] as Vector3).is_finite() else (m[i] as Vector3).lerp(alvo, clampf(delta * 18.0, 0.0, 1.0))
		t.agarra(i, x * (m[i] as Vector3), b * (maos[i][1] as Vector3), b * (maos[i][2] as Vector3), maos[i][3])
	_maos[dono] = m


## Quem está no piano leva a mão até as notas: graves na esquerda, agudas na direita.
func _maos_no_piano(delta: float) -> void:
	for dono in _donos_no_piano():
		var t := _boneco(dono)
		if t == null:
			continue
		var notas: Array = _apertadas.get(dono, {}).keys()
		notas.sort()
		var g: Array = _maos.get("n%d" % dono, [50.0, 69.0])   # centro de cada mão, em notas
		var esq: Array = []
		var dir: Array = []
		for n in notas:
			if absf(n - float(g[0])) < absf(n - float(g[1])) - 0.5:
				esq.append(n)
			else:
				dir.append(n)
		var ps: Array = []
		for i in 2:
			var l: Array = esq if i == 0 else dir
			var c := float(g[i])
			if not l.is_empty():
				c = 0.0
				for n in l:
					c += n
				c /= l.size()
			g[i] = c
		if g[1] - g[0] < 7.0:   # as mãos não se atravessam
			if esq.is_empty(): g[0] = g[1] - 7.0
			else: g[1] = g[0] + 7.0
		_maos["n%d" % dono] = g
		for i in 2:
			var l: Array = esq if i == 0 else dir
			var x := ((float(g[i]) - 21.0) * 52.0 / 88.0 - 26.0) * LARG_BRANCA
			ps.append([Vector3(clampf(x, -0.6, 0.6), 0.655 if not l.is_empty() else 0.675, 0.635), Vector3(0.12 if i == 0 else -0.12, -0.22, -1), Vector3(0, -1, 0.1), _no_teclado(l, i == 0)])
		_leva(t, dono, piano.global_transform, ps, delta, true)


## O amigo está com as mãos em algum instrumento?
func ocupado(r: Dictionary) -> bool:
	var id: Variant = lobby.remotes.find_key(r)
	return _na_mao.has(id) or id in _donos_no_piano()


func _donos_no_piano() -> Array:
	var l: Array = []
	if lobby.my_seat.has("piano"):
		l.append(0)
	var banco := PIANO_AT + Vector3(0.93, 0, 0)
	for id in lobby.remotes:
		var r: Dictionary = lobby.remotes[id]
		if r.toon.sitting and Vector2(r.node.global_position.x - banco.x, r.node.global_position.z - banco.z).length() < 0.3:
			l.append(id)
	if not musica.is_empty() and int(musica.npc) < lobby.npcs.size():
		l.append(-1 - int(musica.npc))
	return l


# ---------------------------------------------------------------- eu tocando

## O que eu posso tocar agora ("" = nada).
func meu() -> String:
	if lobby.stunned:
		return ""
	if lobby.my_seat.has("piano"):
		return "piano"
	return lobby.item if LISTA.has(lobby.item) else ""


func _livre() -> bool:
	return meu() != "" and lobby.armario == null and not lobby.pause_panel.visible and not lobby.options.visible and not lobby.inv_panel.visible


## Teclas do piano passam na frente de todas as outras.
func _input(e: InputEvent) -> void:
	if lobby == null or lobby.pause_panel == null:
		return
	if not _livre():
		_larga_tudo()
		return
	var id := meu()
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_larga_tudo()
		oitava = clampi(oitava + (1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1), -3, 3)
		get_viewport().set_input_as_handled()
		return
	if not e is InputEventKey:
		return
	var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
	var pads := id == "bateria"
	if (KITS[kit] if pads else DO).has(k) and not (e.ctrl_pressed or e.alt_pressed):
		if e.pressed and not e.echo:
			var nota: int = int(KITS[kit][k]) if pads else int(LISTA[id].z) + (-4 if id == "violao" else 0) + int(DO[k]) + oitava * 12
			if _minhas.has(k):
				_eu(id, _minhas[k], 0.0)
			_minhas[k] = nota
			_eu(id, nota, 0.95 if e.shift_pressed else 0.74)
			if lobby.toon.emote != "":
				lobby.toon.stop_emote()
		elif not e.pressed and _minhas.has(k):
			var n: int = _minhas[k]
			_minhas.erase(k)
			if not n in _minhas.values():
				_eu(id, n, 0.0)
		get_viewport().set_input_as_handled()
	elif k == KEY_SPACE and not pads:
		if not e.echo:
			pedal(0, e.pressed)
			Net.lobby_event_send("pedal", [e.pressed])
		get_viewport().set_input_as_handled()
	elif e.pressed and not e.echo:
		if pads:   # o A é a caixa: a câmera fica no T; 1 e 2 trocam os sons
			if k >= KEY_1 and k < KEY_1 + KITS.size():
				_larga_tudo()
				kit = k - KEY_1
			k = {KEY_T: KEY_A}.get(k, 0 if k in [KEY_PAGEUP, KEY_PAGEDOWN] else k)
		if id == "keytar" and k >= KEY_F1 and k < KEY_F1 + SONS_KEYTAR.size():
			_larga_tudo()
			som_keytar = k - KEY_F1
			get_viewport().set_input_as_handled()
			return
		match k:
			KEY_TAB:
				_efs.visible = not _efs.visible
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _efs.visible else Input.MOUSE_MODE_CAPTURED
			KEY_F:
				_larga_tudo()
				if id == "piano":
					lobby._stand_up()
				else:
					lobby._equip("")
			KEY_A:
				lobby._toggle_view()
			KEY_PAGEUP, KEY_PAGEDOWN:
				_larga_tudo()
				oitava = clampi(oitava + (1 if k == KEY_PAGEUP else -1), -3, 3)
			KEY_K:
				_teclado.visible = not _teclado.visible
			_:   # tocando, número e letra que sobram não trocam o que está na mão
				if not (k >= KEY_0 and k <= KEY_9 or k >= KEY_A and k <= KEY_Z):
					return
		get_viewport().set_input_as_handled()


func _eu(id: String, nota: int, forca: float) -> void:
	if id == "keytar":
		_som_de[0] = som_keytar
	if forca > 0.0:
		toca(0, id, nota, forca)
	else:
		solta(0, nota)
	Net.lobby_event_send("nota", [id, nota + 128 * (som_keytar if id == "keytar" else 0), forca])


func _larga_tudo() -> void:
	if _minhas.is_empty() and not _pedais.get(0, false):
		return
	var id: String = _inst.get(0, "")
	for k in _minhas:
		_eu(id, _minhas[k], 0.0)
	_minhas.clear()
	pedal(0, false)
	Net.lobby_event_send("pedal", [false])


func evento(tipo: String, d: Array, de: int) -> void:
	match tipo:
		"nota":
			if d.size() == 3 and LISTA.has(str(d[0])) and lobby.remotes.has(de):
				var n := clampi(int(d[1]), 0, 128 * SONS_KEYTAR.size() - 1)
				if str(d[0]) == "keytar" and float(d[2]) > 0.0 and int(_som_de.get(de, 0)) != n >> 7:
					para(de)
					_som_de[de] = n >> 7
				n &= 127
				if float(d[2]) > 0.0: toca(de, str(d[0]), n, float(d[2]))
				else: solta(de, n)
		"pedal":
			if d.size() == 1:
				pedal(de, bool(d[0]))
		"efeito":
			if d.size() == 2:
				_efeitos[de] = [clampf(float(d[0]), 0, 1), clampf(float(d[1]), 0, 1)]
				_poe_efeito(de)
		"musica":
			if Net.is_client() and d.size() == 3:
				comeca(int(d[0]), str(d[1]), int(d[2]))
		"licenca":
			if Net.is_host():
				licenca()


## Quem chega no meio da música entra no ponto certo.
func pacote() -> Array:
	return [musica.npc, musica.nome, int(musica.t)] if not musica.is_empty() else []


func avisa_efeito() -> void:
	Net.lobby_event_send("efeito", _efeitos[0])


# ---------------------------------------------------------------- tecladinho na tela

const UITema := preload("res://scripts/ui/ui_theme.gd")


func monta_tela(camada: CanvasLayer) -> void:
	painel = VBoxContainer.new()
	painel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	painel.position.y = -10
	painel.add_theme_constant_override("separation", 6)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.visible = false
	camada.add_child(painel)
	_efs = PanelContainer.new()
	_efs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_efs.visible = false
	painel.add_child(_efs)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	_efs.add_child(linha)
	for k in 2:
		var l := Label.new()
		l.text = ["Reverb", "Delay"][k]
		linha.add_child(l)
		var s := HSlider.new()
		s.custom_minimum_size = Vector2(170, 24)
		s.max_value = 1.0
		s.step = 0.01
		s.value = _efeitos[0][k]
		s.focus_mode = Control.FOCUS_NONE
		s.value_changed.connect(func(v: float):
			_efeitos[0][k] = v
			_poe_efeito(0))
		s.drag_ended.connect(func(_m: bool):
			Settings.instr_reverb = _efeitos[0][0]
			Settings.instr_delay = _efeitos[0][1]
			Settings.save_settings()
			avisa_efeito())
		linha.add_child(s)
	var moldura := PanelContainer.new()
	moldura.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_theme_stylebox_override("panel", _caixinha(Color(0.09, 0.07, 0.09, 0.9), 17, 12, 5, Color(1, 0.8, 0.4, 0.35)))
	painel.add_child(moldura)
	_barra = HBoxContainer.new()
	_barra.add_theme_constant_override("separation", 7)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(_barra)
	_teclado = Control.new()
	_teclado.custom_minimum_size = Vector2(17 * 34, 84)
	_teclado.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_teclado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_teclado.draw.connect(_desenha)
	painel.add_child(_teclado)


func _interface() -> void:
	if painel == null:
		return
	var on := _livre()
	if on != painel.visible:
		painel.visible = on
		lobby.hotbar.visible = not on
		if not on and _efs.visible:
			_efs.visible = false
			if lobby.armario == null and not lobby.pause_panel.visible and not lobby.options.visible and not lobby.inv_panel.visible:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if on:
			avisa_efeito()
	if on:
		var id := meu()
		var oit := ["Rodinha", "%s %+d" % [tr("oitava"), oitava]]
		if id == "bateria":
			_monta_barra(id, [["1 a 4", tr(KIT_NOME[kit])], ["Tab", "efeitos"], ["T", "câmera"], ["F", "guardar"]])
		elif id == "keytar":
			_monta_barra(id, [["F1 a F5", tr(SONS_KEYTAR[som_keytar][0])], oit, ["Tab", "efeitos"], ["A", "câmera"], ["F", "guardar"]])
		else:
			_monta_barra(id, [oit, ["Espaço", "pedal" + (" ●" if _pedais.get(0, false) else "")], ["Tab", "efeitos"], ["A", "câmera"], ["F", "levantar" if id == "piano" else "guardar"]])
		_teclado.custom_minimum_size = Vector2(380, 218 if lobby.third else 30) if id == "bateria" else Vector2(17 * 34, 84)
		_teclado.queue_redraw()


static func _caixinha(cor: Color, raio: int, mx: int, my: int, borda := Color.TRANSPARENT, baixo := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(2 if borda.a > 0.0 else 0)
	s.border_width_bottom += baixo
	s.set_corner_radius_all(raio)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s


var _barra: HBoxContainer
var _barra_tem := ""


## Figura e nome do instrumento e, ao lado, cada tecla com o que ela faz. Só refaz quando muda.
func _monta_barra(id: String, teclas: Array) -> void:
	var cara := id + str(teclas) + TranslationServer.get_locale()
	if cara == _barra_tem:
		return
	_barra_tem = cara
	for f in _barra.get_children():
		f.queue_free()
	var arq := "res://assets/icons/item_%s.png" % id
	if ResourceLoader.exists(arq):
		var t := TextureRect.new()
		t.texture = load(arq)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(34, 26)
		_barra.add_child(t)
	var n := Label.new()
	n.text = "Bateria" if id == "bateria" else ("Keytar" if id == "keytar" else str(LISTA[id].nome))
	n.add_theme_font_override("font", preload("res://scripts/ui/ui_theme.gd").title_font())
	n.add_theme_font_size_override("font_size", 18)
	n.add_theme_color_override("font_color", Color(1, 0.84, 0.45))
	_barra.add_child(n)
	for q in teclas:
		var vao := Control.new()
		vao.custom_minimum_size.x = 3
		_barra.add_child(vao)
		var k := Label.new()
		k.text = q[0]
		k.add_theme_font_size_override("font_size", 12)
		k.add_theme_color_override("font_color", Color(0.14, 0.12, 0.15))
		k.add_theme_constant_override("outline_size", 0)
		k.add_theme_stylebox_override("normal", _caixinha(Color(0.95, 0.93, 0.88), 6, 7, 1, Color(0.62, 0.58, 0.55), 2))
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_barra.add_child(k)
		var l := Label.new()
		l.text = q[1]
		l.add_theme_font_size_override("font_size", 14)
		_barra.add_child(l)


## Duas oitavas e pouco, com a letra de cada tecla.
func _desenha() -> void:
	var f := ThemeDB.fallback_font
	if meu() == "bateria":
		for k in KITS[kit]:   # o desenho do aparelho, com a tecla em cada almofada
			var n: int = _peca(KITS[kit][k])
			var aceso: bool = _minhas.has(k)
			var baixo := 194.0 if lobby.third else 4.0
			if k == KEY_SPACE or k == KEY_X:
				var cx := Rect2(178, baixo, 140, 22) if k == KEY_SPACE else Rect2(62, baixo, 108, 22)
				var sb := StyleBoxFlat.new()
				sb.bg_color = Color(0.86, 0.22, 0.2) if aceso else Color(0.12, 0.12, 0.14, 0.92)
				sb.set_corner_radius_all(8)
				_teclado.draw_style_box(sb, cx)
				_teclado.draw_string(f, cx.position + Vector2(0, 16), ("%s  %s" % [tr("Espaço") if k == KEY_SPACE else "X", tr(PAD_NOME[n - 36])]), HORIZONTAL_ALIGNMENT_CENTER, cx.size.x, 12)
				continue
			if not lobby.third:   # as letras já estão no aparelho
				continue
			var o: Vector3 = PAD_ONDE[NOTA_PAD[n]]
			var c := Vector2(190 + o.x * 1030, 92 + o.z * 800)
			var raio := 39.0 if NOTA_PAD[n] in [0, 1, 6] else 46.0
			_teclado.draw_circle(c, raio, Color(0.17, 0.17, 0.2, 0.95), true, -1, true)
			_teclado.draw_circle(c, raio - 4.0, Color(0.86, 0.22, 0.2) if aceso else Color(0.045, 0.045, 0.055), true, -1, true)
			_teclado.draw_string(f, c + Vector2(-raio, 3), OS.get_keycode_string(k), HORIZONTAL_ALIGNMENT_CENTER, raio * 2, 20)
			_teclado.draw_string(f, c + Vector2(-raio, 19), tr(PAD_NOME[n - 36]), HORIZONTAL_ALIGNMENT_CENTER, raio * 2, 11, Color(1, 1, 1, 0.75))
		return
	var w := 34.0
	var letras := {}
	for k in DO:
		var s := OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k)) if DisplayServer.get_name() != "headless" else ""
		s = {"Comma": ",", "Period": ".", "Semicolon": ";", "Slash": "/", "Ccedilla": "Ç"}.get(s, s)
		if s.length() > 2:
			s = s.left(1)
		letras[DO[k]] = letras.get(DO[k], []) + [s]
	var baixo := {}
	for k in _minhas:
		baixo[DO[k]] = true
	_teclado.draw_style_box(_caixinha(Color(0.09, 0.07, 0.09, 0.95), 12, 0, 0, Color(1, 0.8, 0.4, 0.35)), Rect2(-10, -9, 17 * w + 20, 101))
	_teclado.draw_rect(Rect2(0, -5, 17 * w, 4), Color(0.75, 0.13, 0.13))   # o feltro vermelho dos pianos
	var branca := _caixinha(Color(0.97, 0.95, 0.91), 5, 0, 0, Color(0.7, 0.67, 0.63), 3)
	var branca2 := _caixinha(Color(1, 0.8, 0.35), 5, 0, 0, Color(0.85, 0.55, 0.15))
	var preta := _caixinha(Color(0.13, 0.12, 0.15), 4, 0, 0, Color(0.03, 0.03, 0.04), 4)
	var preta2 := _caixinha(Color(0.95, 0.55, 0.12), 4, 0, 0, Color(0.55, 0.25, 0.03))
	for q in [branca, branca2, preta, preta2]:
		q.corner_radius_top_left = 0
		q.corner_radius_top_right = 0
	var b := 0
	var pretas: Array = []
	for n in 29:
		if n % 12 in [1, 3, 6, 8, 10]:
			pretas.append([n, b * w - w * 0.3])
			continue
		_teclado.draw_style_box(branca2 if baixo.has(n) else branca, Rect2(b * w + 1, 0, w - 2, 84.0 if baixo.has(n) else 82.0))
		var t: Array = letras.get(n, [])
		for q in t.size():
			_teclado.draw_string(f, Vector2(b * w, 76 - (t.size() - 1 - q) * 14), t[q], HORIZONTAL_ALIGNMENT_CENTER, w, 14, Color(0.15, 0.12, 0.15))
		b += 1
	for p in pretas:
		_teclado.draw_style_box(preta2 if baixo.has(p[0]) else preta, Rect2(p[1], 0, w * 0.6, 50))
		var t: Array = letras.get(p[0], [])
		for q in t.size():
			_teclado.draw_string(f, Vector2(p[1], 44 - (t.size() - 1 - q) * 13), t[q], HORIZONTAL_ALIGNMENT_CENTER, w * 0.6, 12, Color(1, 1, 1, 0.85))
