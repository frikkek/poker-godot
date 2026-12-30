## Celular flip: liga e manda mensagem para amigos e bichos, tem câmera, galeria, Blocos, Cobrinha e capa de várias cores.
## Setas (ou rodinha) escolhem, Enter (ou clique) confirma, Backspace (ou botão direito) volta. WASD continua andando.
## Entre amigos, o recado vai só para quem é (o host entrega); a voz da ligação é o próprio chat de voz, sem distância.
extends Node

const Instr := preload("res://scripts/instrumentos.gd")
const Chars := preload("res://scripts/characters.gd")
const Conversa := preload("res://scripts/conversa.gd")
const Falas := preload("res://scripts/falas.gd")
const Fala := preload("res://scripts/fala.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Tema := preload("res://scripts/ui/ui_theme.gd")
const L := 240.0
const A := 290.0
const TOPO := 24.0
const CORES := ["d93542", "f07a2a", "f2c230", "4cae4f", "18a5a0", "2f6fe0", "7a4fd0", "e85aa8", "f3f0e8", "8d949e", "26262c", "8a5a34"]
const MENU := [["Ligar", "ligar"], ["Mensagens", "sms"], ["Câmera", "camera"], ["Fotos", "fotos"], ["Blocos", "blocos"], ["Cobrinha", "cobrinha"], ["Cor", "cor"], ["Pasta", "pasta"], ["Guardar", "guardar"]]

static var mensagens := {}      # contato → [[é meu?, texto]...]
static var nao_lidas := {}      # contato → quantas

var lobby: Node3D
var vp: SubViewport
var vizinho: Node               # cel_fora.gd: o celular dos outros visto de perto
var de_fora := {}               # desenhando a tela de outra pessoa: {cor, recorde}
var foto: Node                  # cel_camera.gd
var tela: Control
var vista: Node3D
var pagina := "inicio"
var sel := 0
var com := ""                   # contato aberto (conversa)
var digitando := false
var texto := ""
var chamada := {}               # {com, nome, fase: chamando / tocando / ligado / fim, t}
var voz: Node3D                 # voz do amigo na ligação
var _abre := 0.0
var _bate_t := 0.0
var _bate_i := 0
var _linha := {}                # quem mais está numa ligação: id → [com quem, validade em s] (para ouvir de perto)
var _fora := {}                 # id → alto-falantezinho no aparelho dele
var _avisa := 0.0
var _na_mao := {}               # dono → {no, ligando}
var _bichos_no_tel := {}        # índice do bicho → true
var _toque: AudioStreamPlayer
var _bip: AudioStreamPlayer
var _calado := 0.0
var foto_ir := ""                # foto escolhida na galeria para mandar
var _indo := {}                  # chave do correio → [contato, linha da conversa]
var _escreve := {}              # contato → até quando mostra "digitando..."
var _fonte: Font
var _titulo: Font
static var _lados := {}


func setup(l: Node3D) -> void:
	lobby = l
	Net.hook(self, Net.correio.enviado, _foto_foi)
	Net.hook(self, Net.correio.chegou, _foto_chegou)
	set_meta("canal", "Telefone")
	if AudioServer.get_bus_index("Telefone") == -1:   # voz fininha de telefone
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "Telefone")
		AudioServer.set_bus_send(b, "Voice")
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 380.0
		AudioServer.add_bus_effect(b, hp)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 3600.0
		AudioServer.add_bus_effect(b, lp)
	foto = preload("res://scripts/cel_camera.gd").new()
	add_child(foto)
	foto.setup(l, self)
	vizinho = preload("res://scripts/cel_fora.gd").new()
	vizinho.cel = self
	add_child(vizinho)
	_fonte = Tema.body_font()
	_titulo = Tema.title_font()
	_toque = AudioStreamPlayer.new()
	_toque.bus = "SFX"
	add_child(_toque)
	_bip = AudioStreamPlayer.new()
	_bip.bus = "SFX"
	_bip.volume_db = -10.0
	add_child(_bip)
	voz = preload("res://scripts/voice_out.gd").new()
	voz.plano = true
	add_child(voz)
	voz.player.bus = "Telefone"
	Net.hook(self, Settings.ouvido.ouvi, func(t: String):
		if em_ligacao() and not chamada.com.begins_with("p") and not Conversa.eco(t, Fala.ditas):
			_bicho_ouve(t))


func _exit_tree() -> void:
	desliga()
	Conversa.pausa = false


# ---------------------------------------------------------------- contatos

func contatos() -> Array:   # [contato, nome, está aqui?]
	var l: Array = []
	for id in lobby.remotes:
		l.append(["p%d" % id, str(lobby.remotes[id].name), true])
	for c in Chars.LIST:
		if c.id != "human":
			l.append([c.id, c.name, true])
	return l


func _nome(c: String) -> String:
	for q in contatos():
		if q[0] == c:
			return q[1]
	return "?"


func _peer(c: String) -> int:
	return int(c.substr(1)) if c.begins_with("p") and c.substr(1).is_valid_int() else 0


func _bicho(c: String) -> Node3D:
	for n in lobby.npcs:
		if str(n.look).split("#")[0] == c:
			return n
	return null


# ---------------------------------------------------------------- ligação

func em_ligacao() -> bool:
	return not chamada.is_empty() and chamada.fase == "ligado"


func liga(c: String) -> void:
	if not chamada.is_empty():
		return
	chamada = {"com": c, "nome": _nome(c), "fase": "chamando", "t": 0.0}
	_vai("chamada")
	_som(_toque, "cel_chamando", -9.0)
	if _peer(c) != 0:
		Net.lobby_event_send("cel", [_peer(c), "liga", ""])
		return
	Net.after(self, randf_range(2.2, 5.0), func():
		if chamada.is_empty() or chamada.com != c or chamada.fase != "chamando":
			return
		var n := _bicho(c)
		if n != null and n.down:
			_fim("Não atende (está no chão)")
			return
		_comeca()
		_no_telefone(c, true)
		Net.after(self, 0.5, func(): _bicho_fala(c, Chars._nova(c, Falas.parte(c, Falas.ALO)))))


func _comeca() -> void:
	chamada.fase = "ligado"
	chamada.t = 0.0
	_avisa = 0.0
	_toque.stop()
	_calado = 0.0
	Conversa.pausa = _peer(chamada.com) == 0


func atende() -> void:
	if chamada.is_empty() or chamada.fase != "tocando":
		return
	lobby._equip("celular")
	Net.lobby_event_send("cel", [_peer(chamada.com), "atende", ""])
	_comeca()
	_vai("chamada")


func desliga() -> void:
	if chamada.is_empty() or chamada.fase == "fim":
		return
	if _peer(chamada.com) != 0:
		Net.lobby_event_send("cel", [_peer(chamada.com), "desliga", ""])
	else:
		_no_telefone(chamada.com, false)
	_fim("Ligação encerrada")


func _fim(motivo: String) -> void:
	if em_ligacao():
		Net.lobby_event_send("cel_linha", [""])
	_toque.stop()
	Conversa.pausa = false
	digitando = false
	texto = ""
	_som(_bip, "cel_fim", -8.0)
	chamada.fase = "fim"
	chamada["motivo"] = motivo
	var essa := chamada
	Net.after(self, 1.8, func():
		if chamada == essa:
			chamada = {}
			if pagina == "chamada":
				_vai("inicio"))


## O bicho do salão também põe um celular na orelha.
func _no_telefone(c: String, on: bool) -> void:
	var n := _bicho(c)
	if n == null:
		return
	var i: int = lobby.npcs.find(n)
	_bicho_segura(i, on)
	Net.lobby_event_send("cel_bicho", [i, on])


func _bicho_segura(i: int, on: bool) -> void:
	if i < 0 or i >= lobby.npcs.size():
		return
	if on:
		pega(-1 - i, CORES[absi(hash(lobby.npcs[i].look)) % CORES.size()], true)
	else:
		guarda(-1 - i)


func _bicho_fala(c: String, t: String) -> void:
	if not em_ligacao() or chamada.com != c or t == "":
		return
	var secs := clampf(t.length() * 0.065, 1.4, 5.0)
	chamada["fala"] = t
	_calado = -secs
	Net.lobby_event_send("cel_fala", [c, t])
	Fala.speak(self, t, float(Chars.by_id(c).get("pitch", 1.0)), secs, c)
	var n := _bicho(c)
	if n != null:
		n.toon.talk(secs)


## Falaram (ou digitaram) para o bicho no telefone.
func _bicho_ouve(t: String) -> void:
	if _calado < -0.4:   # ele ainda está falando
		return
	var c: String = chamada.com
	var e := Conversa.entende(t)
	var assunto: String = e[0] if e[0] != "" else ("chamou" if c in str(e[1]).split(",") else "hein")
	chamada["eu"] = t
	_calado = -1.0
	Net.after(self, randf_range(0.5, 1.0), func():
		_bicho_fala(c, Conversa.resposta(c, assunto))
		if assunto == "tchau":
			Net.after(self, 3.4, func():
				if em_ligacao() and chamada.com == c:
					desliga()))


# ---------------------------------------------------------------- fotos por mensagem

func manda_foto(c: String, arq: String) -> void:
	var linha := [true, "", arq, 0.0]   # [minha, texto, foto, quanto já foi]
	mensagens.get_or_add(c, []).append(linha)
	_som(_bip, "cel_tecla")
	if _peer(c) != 0:
		var k: String = Net.correio.manda(arq, [_peer(c)], "foto", [])
		if k == "":
			linha[3] = -1.0
		else:
			_indo[k] = linha
		return
	linha[3] = 1.0
	var r := Conversa.resposta(c, "foto")
	var espera := randf_range(1.8, 3.0) + r.length() * 0.035
	_escreve[c] = Time.get_ticks_msec() + int(espera * 1000.0)
	Net.after(self, espera, func(): chega(c, r))


func _foto_foi(k: String, _para: int, q: float) -> void:
	if _indo.has(k):
		_indo[k][3] = q


func _foto_chegou(_k: String, arq: String, autor: int, tipo: String, _d: Array) -> void:
	if tipo != "foto" or not lobby.remotes.has(autor):
		return
	var img := Image.load_from_file(arq)
	if img == null or img.is_empty():
		DirAccess.remove_absolute(arq)
		return
	chega("p%d" % autor, "", arq)


# ---------------------------------------------------------------- mensagens

func escreve(c: String, t: String) -> void:
	t = t.strip_edges().left(120)
	if t == "":
		return
	mensagens.get_or_add(c, []).append([true, t])
	_som(_bip, "cel_tecla")
	if _peer(c) != 0:
		Net.lobby_event_send("cel", [_peer(c), "sms", t])
		return
	var e := Conversa.entende(t)
	var assunto: String = e[0] if e[0] != "" else ("chamou" if c in str(e[1]).split(",") else "hein")
	var r := Conversa.resposta(c, assunto)
	var espera := randf_range(1.2, 2.0) + r.length() * 0.035
	_escreve[c] = Time.get_ticks_msec() + int(espera * 1000.0)
	Net.after(self, espera, func(): chega(c, r))


func chega(c: String, t: String, arq := "") -> void:
	var l: Array = mensagens.get_or_add(c, [])
	l.append([false, t] if arq == "" else [false, "", arq, 1.0])
	while l.size() > 60:
		l.pop_front()
	_som(_bip, "cel_sms", -6.0)
	if pagina != "conversa" or com != c or vista == null:
		nao_lidas[c] = int(nao_lidas.get(c, 0)) + 1
		Net.toast("%s: %s" % [_nome(c), t if arq == "" else Idioma.t("mandou uma foto (salva em Recebidos)")])


func evento(d: Array, de: int) -> void:
	if d.size() != 3 or int(d[0]) != multiplayer.get_unique_id() or not lobby.remotes.has(de):
		return
	var c := "p%d" % de
	match str(d[1]):
		"liga":
			if not chamada.is_empty():
				Net.lobby_event_send("cel", [de, "ocupado", ""])
				return
			chamada = {"com": c, "nome": _nome(c), "fase": "tocando", "t": 0.0}
			_som(_toque, "cel_toque", -4.0)
			_vai("chamada")
		"atende":
			if not chamada.is_empty() and chamada.com == c and chamada.fase == "chamando":
				_comeca()
		"desliga":
			if not chamada.is_empty() and chamada.com == c and chamada.fase != "fim":
				_fim("Ligação encerrada")
		"ocupado":
			if not chamada.is_empty() and chamada.com == c and chamada.fase == "chamando":
				_fim("Ocupado")
		"sms":
			chega(c, str(d[2]).strip_edges().left(120))


## Voz do amigo com quem estou falando sai no telefone. true = já toquei.
func recebe_voz(id: int, data: PackedByteArray, volume: float) -> bool:
	if not em_ligacao() or chamada.com != "p%d" % id:
		return false
	voz.push(data, volume)
	return true


## Aviso para todos: com quem estou na linha ("" = ninguém). Vai de novo de tempos em tempos, para quem chegar depois.
func _conta_linha() -> void:
	Net.lobby_event_send("cel_linha", [chamada.com if em_ligacao() else ""])


func linha(d: Array, de: int) -> void:
	if d.size() != 1 or not lobby.remotes.has(de) or str(d[0]).length() > 24:
		return
	if str(d[0]) == "":
		_linha.erase(de)
	else:
		_linha[de] = [str(d[0]), 9.0]


## Alto-falantezinho do aparelho de alguém: baixo e fininho, só quem está bem do lado escuta.
func _aparelho(dono: int) -> Node3D:
	if _fora.has(dono) and is_instance_valid(_fora[dono]):
		return _fora[dono]
	if AudioServer.get_bus_index("TelefoneFora") == -1:
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "TelefoneFora")
		AudioServer.set_bus_send(b, "Voice")
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 700.0
		AudioServer.add_bus_effect(b, hp)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 3000.0
		AudioServer.add_bus_effect(b, lp)
	var v: Node3D = preload("res://scripts/voice_out.gd").new()
	lobby.add_child(v)
	_longe(v.player)
	_fora[dono] = v
	return v


func _longe(p: AudioStreamPlayer3D) -> void:
	p.bus = "TelefoneFora"
	p.unit_size = 0.75
	p.max_distance = 6.0
	p.max_db = 0.0


## Alguém falou: se essa voz está saindo do telefone de quem está perto de mim, escuto também.
func ouve_de_fora(id: int, data: PackedByteArray, volume: float) -> void:
	for dono in _linha:
		if dono != id and _linha[dono][0] == "p%d" % id and _perto(dono):
			_aparelho(dono).push(data, volume)


func _perto(dono: int) -> bool:
	return lobby.remotes.has(dono) and lobby.remotes[dono].node.global_position.distance_to(lobby.player.global_position) < 6.5


## O bicho do outro lado da linha falou no telefone de um amigo.
func fala_de_fora(d: Array, dono: int) -> void:
	if d.size() != 2 or not _perto(dono) or str(d[1]).length() > 300:
		return
	var c := str(d[0])
	var som := Fala.recorded(c, str(d[1]))
	if som == null or Settings.bot_voice == 0:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = som
	p.pitch_scale = Fala.VOICE_PITCH.get(c, 1.0)
	p.add_to_group("abafa")
	_longe(p)
	_aparelho(dono).add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _move_aparelhos(delta: float) -> void:
	_avisa -= delta
	if em_ligacao() and _avisa <= 0.0:
		_avisa = 3.5
		_conta_linha()
	for dono in _linha.keys():
		_linha[dono][1] -= delta
		if _linha[dono][1] <= 0.0 or not lobby.remotes.has(dono):
			_linha.erase(dono)
	for dono in _fora.keys():
		if not lobby.remotes.has(dono):
			if is_instance_valid(_fora[dono]):
				_fora[dono].queue_free()
			_fora.erase(dono)
		elif is_instance_valid(_fora[dono]):
			_fora[dono].global_position = lobby.remotes[dono].toon.head.global_position + Vector3(0, 0.1, 0)


func opcao() -> Dictionary:
	if not chamada.is_empty() and chamada.fase == "tocando":
		return {"hint": "%s está ligando   [F] Atender" % chamada.nome, "act": atende}
	return {}


# ---------------------------------------------------------------- na mão

static func cor_ok(c: String) -> String:
	return c if c in CORES else CORES[0]


## O que os outros precisam saber: cor da capa e se está na orelha.
func estado() -> String:
	return "celular#%s%d" % [cor_ok(Settings.cor_celular), 1 if em_ligacao() or (not chamada.is_empty() and chamada.fase == "chamando") else 0]


func recebe_item(dono: int, it: String) -> void:
	if it.begins_with("celular#") and it.length() == 15:
		pega(dono, cor_ok(it.substr(8, 6)), it.ends_with("1"))
	else:
		guarda(dono)


static func _pinta(n: Node3D, cor: String) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null and m.resource_name == "cor_capa":
				var q := (mi.get_surface_override_material(i) if mi.get_surface_override_material(i) != null else m).duplicate() as BaseMaterial3D
				q.albedo_color = Color(cor)
				q.roughness = 0.25
				mi.set_surface_override_material(i, q)


func pega(dono: int, cor: String, orelha: bool) -> void:
	var t: Node3D = lobby.instr._boneco(dono)
	if t == null:
		return
	if _na_mao.has(dono) and is_instance_valid(_na_mao[dono].no):
		_na_mao[dono].orelha = orelha
		_na_mao[dono].cor = cor
		_pinta(_na_mao[dono].no, cor)
		return
	var n := Instr.modelo("celular")
	Instr._contorno(n)
	_pinta(n, cor)
	n.scale = Vector3.ONE * 1.25
	t.body.add_child(n)
	if dono == 0:
		lobby._set_layer(n, 2)
	_na_mao[dono] = {"no": n, "orelha": orelha, "toon": t, "cor": cor}


func guarda(dono: int) -> void:
	if not _na_mao.has(dono):
		return
	var d: Dictionary = _na_mao[dono]
	_na_mao.erase(dono)
	if is_instance_valid(d.no):
		Instr.apaga(d.no)
	if is_instance_valid(d.toon):
		d.toon.hold = [null, null]


## Meia largura da cabeça na altura da orelha (cada bicho tem a sua).
static func _lado(t: Node3D) -> float:
	var k := str(t.look.get("id", ""))
	if not _lados.has(k):
		var x := 0.2
		for mi: MeshInstance3D in t.head.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not mi.visible or mi.is_in_group("rotulo"):
				continue
			var tr: Transform3D = t.head.global_transform.affine_inverse() * mi.global_transform
			for s in mi.mesh.get_surface_count():
				var vs: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for q in range(0, vs.size(), 3):
					var v := tr * vs[q]
					if absf(v.z + 0.05) < 0.09 and v.y > -0.06 and v.y < 0.13:
						x = maxf(x, v.x)
		_lados[k] = minf(x, 0.36)
	return _lados[k]


func ocupa(dono: int) -> bool:
	return _na_mao.has(dono) or lobby.russa.ocupa(dono)


func mostra(on: bool) -> void:
	if on == (vista != null):
		return
	if not on:
		foto.liga(false)
		desliga()
		guarda(0)
		Instr.apaga(vista)
		vista = null
		vp.queue_free()
		vp = null
		digitando = false
		return
	vp = SubViewport.new()
	vp.size = Vector2i(480, 580)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	tela = Control.new()
	tela.size = Vector2(L, A)
	tela.scale = Vector2(2, 2)
	tela.draw.connect(_desenha)
	vp.add_child(tela)
	vista = Instr.modelo("celular")
	Instr._contorno(vista, 0.0011)   # colado no rosto: linha fina
	_pinta(vista, cor_ok(Settings.cor_celular))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	Instr.por_cima(vista.find_child("Tela", true, false), m)
	lobby.camera.add_child(vista)
	lobby._set_layer(vista, foto.FORA)
	_vista_p = Vector3(0, -0.6, -0.4)
	vista.position = _vista_p
	vista.scale = Vector3.ONE * 1.35
	_abre = 0.0
	pega(0, cor_ok(Settings.cor_celular), false)
	if chamada.is_empty():
		_vai("inicio")


func _jogando() -> bool:
	return pagina in ["blocos", "cobrinha"]


func _process(delta: float) -> void:
	if lobby == null or lobby.player == null:
		return
	if not chamada.is_empty():
		chamada.t += delta
		var c: String = chamada.com
		if _peer(c) != 0 and not lobby.remotes.has(_peer(c)) and chamada.fase != "fim":
			_fim("Caiu a ligação")
		elif chamada.fase in ["chamando", "tocando"]:
			if not _toque.playing:
				_som(_toque, "cel_chamando" if chamada.fase == "chamando" else "cel_toque", -9.0 if chamada.fase == "chamando" else -4.0)
			if chamada.t > 20.0:
				if chamada.fase == "tocando":
					_fim("Chamada perdida")
				else:
					Net.lobby_event_send("cel", [_peer(c), "desliga", ""])
					_fim("Não atende")
		elif chamada.fase == "ligado" and _peer(c) == 0:   # silêncio na linha: o bicho puxa assunto
			_calado += delta
			if _calado > 11.0:
				_bicho_fala(c, Chars._nova(c, Falas.parte(c, Falas.LINHA)))
	_move_aparelhos(delta)
	if vista != null:
		_poe_vista(delta)
	for dono in _na_mao.keys():   # as mãos depois do aparelho: assim não ficam um quadro para trás
		_segura(dono, _na_mao[dono])


func _poe_vista(delta: float) -> void:
	if tela != null:
		tela.queue_redraw()
	_abre = minf(1.0, _abre + delta / 0.38)
	var k := 1.0 - pow(1.0 - _abre, 3.0)
	var perto := _jogando() or digitando or pagina == "conversa"
	_bate_t -= delta
	var alvo := Vector3(0, -0.128, -0.34) if perto else Vector3(0, -0.142, -0.4)   # no meio da tela, com as duas mãos
	_vista_p = _vista_p.lerp(alvo, clampf(delta * 11.0, 0.0, 1.0))
	if foto.selfie:   # braço esticado, com uma mão só
		alvo = Vector3(0.23, -0.1, -0.56)
	elif foto.ligada:
		alvo = Vector3(0, -0.105, -0.34)
	vista.position = _vista_p + lobby.balanco() * 0.7
	vista.rotation = Vector3(-0.18, 0, 0)
	(vista.find_child("Tampa", true, false) as Node3D).rotation.x = lerpf(-PI * 0.97, 0.16, k)   # abre com um estalo
	vista.visible = not lobby.third and not lobby.stunned
	_joga(delta)


func _segura(dono: int, d: Dictionary) -> void:
	var t: Node3D = lobby.instr._boneco(dono)
	if t == null or not is_instance_valid(d.no) or t != d.toon:
		_na_mao.erase(dono)
		return
	if t.mole != null:
		t.hold = [null, null]
		d.no.visible = false
		return
	d.no.visible = dono != 0 or lobby.third   # na 1ª pessoa quem aparece é o "vista", colado na câmera
	var orelha: bool = d.orelha if dono != 0 else (not chamada.is_empty() and chamada.fase in ["chamando", "ligado"])
	var n: Node3D = d.no
	var tampa := n.find_child("Tampa", true, false) as Node3D
	tampa.rotation.x = 0.16
	if orelha:
		var x := _lado(t) + 0.03
		var b := Basis(Vector3.RIGHT, 0.32) * Basis(Vector3.UP, -PI / 2 - 0.12)
		n.global_transform = t.head.global_transform * Transform3D(b.scaled(Vector3.ONE * 1.25), Vector3(x, -0.13, -0.09))
	else:
		n.transform = Transform3D((Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -0.7)).scaled(Vector3.ONE * 1.02), Vector3(0.125, 0.235, -0.27 * t._fundo(Vector3(0.12, 0.2, -0.2)) - 0.12))
	var x := n.global_transform
	if dono == 0 and vista != null and vista.visible:
		x = vista.global_transform
	if dono == 0 and foto.selfie:
		var os := x.basis.orthonormalized()
		t.hold[0] = null
		t.agarra(1, x * Vector3(0.043, 0.02, -0.013), os * Vector3(-0.55, 1, -0.05), os * Vector3(-0.2, 0, 1), _polegares(1))
		return
	elif orelha:   # uma mão só, por fora do aparelho
		var o := x.basis.orthonormalized()
		t.agarra(1, x * Vector3(0.004, 0.03, -0.013), o * Vector3(-0.15, 1, 0), o * Vector3(0, 0, 1), [0.25, 0.45, 0.25, 0.45, 0.25, 0.5, 0.9, 0.5, 0.0])
		return
	# uma mão só: o aparelho deitado na palma, dedos por trás e dobrados na beirada de lá, polegar por cima do teclado
	var b2 := x.basis.orthonormalized()
	if dono == 0 and vista != null and vista.visible:   # nos meus olhos: dedos mais deitados e palma mais atrás, para nenhum furar a tampa
		t.agarra(1, x * Vector3(0.016, 0.018, -0.021), b2 * Vector3(-0.95, 0.42, -0.1), b2 * NA_PALMA, _polegares(1))
	else:   # o pulso tem limite: quem vai até a mão é o aparelho, senão sobra um vão
		t.agarra(1, x * PALMA, b2 * DEDOS, b2 * NA_PALMA, _polegares(1))
		n.transform = t.na_mao(1, PALMA, DEDOS, NA_PALMA, 1.02)


static var PALMA := Vector3(0.012, 0.03, -0.0125)      # onde a palma encosta (medidas do modelo)
static var DEDOS := Vector3(-0.68, 0.74, 0.0)
static var NA_PALMA := Vector3(-0.12, 0, 1)


## Os polegares apertam as teclas (alternando enquanto digita ou joga).
var _vista_p := Vector3.ZERO


func _polegares(i: int) -> Array:
	var bate := 0.0
	if _bate_t > 0.0:
		bate = sin(minf(_bate_t / 0.12, 1.0) * PI) * 0.22
	return [0.08, 0.12, 0.1, 0.14, 0.12, 0.16, 1.25 + bate, 0.55 + bate, 0.1]


# ---------------------------------------------------------------- teclas

func _livre() -> bool:
	return vista != null and lobby.armario == null and not lobby.stunned and not lobby.pause_panel.visible and not lobby.options.visible and not lobby.inv_panel.visible and not lobby.wheel.visible


func _input(e: InputEvent) -> void:
	if lobby == null or not _livre():
		return
	var foi := true
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: _tecla("esq" if pagina in ["inicio", "cor"] else "cima")   # nas grades a rodinha passa por tudo, um por um
			MOUSE_BUTTON_WHEEL_DOWN: _tecla("dir" if pagina in ["inicio", "cor"] else "baixo")
			MOUSE_BUTTON_LEFT: _tecla("ok")
			MOUSE_BUTTON_RIGHT: _tecla("volta")
			_: foi = false
	elif e is InputEventKey and e.pressed:
		if digitando:
			match e.keycode:
				KEY_ENTER, KEY_KP_ENTER: _manda()
				KEY_ESCAPE: digitando = false
				KEY_BACKSPACE:
					if texto == "":
						digitando = false
					texto = texto.left(-1)
				_:
					if e.unicode >= 32 and texto.length() < 120:
						texto += char(e.unicode)
						_bate_t = 0.12
						_bate_i = 1 - _bate_i
						_bip.pitch_scale = randf_range(0.95, 1.05)
						_som(_bip, "cel_tecla", -16.0)
		else:
			match e.keycode:
				KEY_UP: _tecla("cima")
				KEY_DOWN: _tecla("baixo")
				KEY_LEFT: _tecla("esq")
				KEY_RIGHT: _tecla("dir")
				KEY_ENTER, KEY_KP_ENTER:
					if not e.echo: _tecla("ok")
				KEY_BACKSPACE:
					if not e.echo: _tecla("volta")
				KEY_SPACE:
					if _jogando() and not e.echo: _tecla("espaco")
					else: foi = _jogando()
				KEY_T:
					if em_ligacao() and _peer(chamada.com) == 0: digitando = true
					else: foi = false
				_: foi = false
	elif e is InputEventKey and digitando:
		pass
	else:
		foi = false
	if foi:
		get_viewport().set_input_as_handled()


func _manda() -> void:
	var t := texto
	texto = ""
	digitando = false
	if pagina == "chamada":
		if em_ligacao() and t.strip_edges() != "":
			_bicho_ouve(t)
	else:
		escreve(com, t)
		digitando = t.strip_edges() != ""


func _vai(p: String) -> void:
	pagina = p
	foto.liga(p == "camera")
	if p == "fotos":
		foto.le_galeria()
	sel = 0
	digitando = false
	texto = ""


func _tecla(k: String) -> void:
	_bate_t = 0.12
	_bate_i = 1 if k in ["dir", "ok"] else 0 if k in ["esq", "volta"] else 1 - _bate_i
	if _abre < 0.9:
		return
	if not _jogando():
		_som(_bip, "cel_tecla", -14.0)
	match pagina:
		"inicio":
			match k:
				"cima": sel = posmod(sel - 3, 9)
				"baixo": sel = posmod(sel + 3, 9)
				"esq": sel = posmod(sel - 1, 9)
				"dir": sel = posmod(sel + 1, 9)
				"volta": lobby._equip("")
				"ok":
					var m: String = MENU[sel][1]
					match m:
						"guardar": lobby._equip("")
						"pasta": Settings.fotos.abre_pasta()
						"blocos": _novo_blocos()
						"cobrinha": _nova_cobra()
						_: _vai(m)
					if m == "cor":
						sel = maxi(0, CORES.find(Settings.cor_celular))
		"camera":
			if k == "volta": _vai("inicio")
			else: foto.tecla(k)
		"fotos":
			if k == "volta": _vai("inicio")
			elif k == "ok" and not foto.arquivos.is_empty():   # manda esta foto para alguém
				foto_ir = foto.arquivos[sel]
				_vai("mandar")
			elif not foto.arquivos.is_empty():
				sel = clampi(sel + (1 if k in ["dir", "baixo"] else -1 if k in ["esq", "cima"] else 0), 0, foto.arquivos.size() - 1)
		"ligar", "sms", "mandar":
			var l := contatos()
			if k == "cima": sel = posmod(sel - 1, l.size())
			elif k == "baixo": sel = posmod(sel + 1, l.size())
			elif k == "volta" or k == "esq": _vai("fotos" if pagina == "mandar" else "inicio")
			elif k == "ok" and sel < l.size() and pagina == "mandar":
				com = l[sel][0]
				manda_foto(com, foto_ir)
				_vai("conversa")
			elif k == "ok" and sel < l.size():
				if pagina == "ligar":
					liga(l[sel][0])
				else:
					com = l[sel][0]
					nao_lidas.erase(com)
					_vai("conversa")
					digitando = true
		"conversa":
			if k == "ok": digitando = true
			elif k == "volta": _vai("sms")
			elif k == "cima": sel = mini(sel + 1, maxi(0, mensagens.get(com, []).size() - 1))
			elif k == "baixo": sel = maxi(0, sel - 1)
		"chamada":
			if chamada.is_empty(): _vai("inicio")
			elif chamada.fase == "tocando" and k == "ok": atende()
			elif k == "volta": desliga()
			elif k == "ok" and em_ligacao() and _peer(chamada.com) == 0: digitando = true
		"cor":
			if k == "volta":
				_vai("inicio")
				return
			sel = posmod(sel + {"cima": -4, "baixo": 4, "esq": -1, "dir": 1}.get(k, 0), CORES.size())
			Settings.cor_celular = CORES[sel]
			_pinta(vista, CORES[sel])
			_pinta(_na_mao[0].no, CORES[sel])
			if k == "ok":
				Settings.save_settings()
				_vai("inicio")
		"blocos": _tecla_blocos(k)
		"cobrinha": _tecla_cobra(k)


func _som(p: AudioStreamPlayer, nome: String, db := -10.0) -> void:
	if not p.is_inside_tree():   # saindo do salão
		return
	p.stream = Sfx.get_sound(nome, 1.0)
	p.volume_db = db
	p.play()
	vizinho.toca(nome)


# ---------------------------------------------------------------- Blocos (peças que caem)

const BX := 10
const BY := 18
const PECAS := [[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
	[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1)], [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(-1, 1)]]
const PCOR := [Color("ff8a5c"), Color("ffd35c"), Color("8ee06a"), Color("5cd0e8"), Color("7f8cff"), Color("e07ae0"), Color("ff6b8a")]
var jogo := {}


func _novo_blocos() -> void:
	_vai("blocos")
	var g: Array = []
	g.resize(BX * BY)
	g.fill(-1)
	jogo = {"g": g, "saco": [], "prox": -1, "pontos": 0, "linhas": 0, "t": 0.0, "fim": false}
	jogo.prox = _sorteia()
	_nova_peca()


func _sorteia() -> int:   # as sete peças saem antes de repetir
	if jogo.saco.is_empty():
		jogo.saco = range(7)
		jogo.saco.shuffle()
	return jogo.saco.pop_back()


func _nova_peca() -> void:
	jogo["k"] = jogo.prox
	jogo["p"] = PECAS[jogo.k].duplicate()
	jogo["em"] = Vector2i(4, 0)
	jogo.prox = _sorteia()
	if not _cabe(jogo.p, jogo.em):
		_acaba("blocos", jogo.pontos)


func _cabe(p: Array, em: Vector2i) -> bool:
	for c: Vector2i in p:
		var q := c + em
		if q.x < 0 or q.x >= BX or q.y >= BY or (q.y >= 0 and jogo.g[q.y * BX + q.x] != -1):
			return false
	return true


func _gira() -> void:
	if jogo.k == 1:
		return
	var p: Array = []
	for c: Vector2i in jogo.p:
		p.append(Vector2i(-c.y, c.x))
	for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0)]:
		if _cabe(p, jogo.em + d):
			jogo.p = p
			jogo.em += d
			_som(_bip, "cel_tecla", -14.0)
			return


func _tecla_blocos(k: String) -> void:
	if k == "volta":
		_vai("inicio")
		return
	if jogo.fim:
		if k == "ok": _novo_blocos()
		return
	match k:
		"esq": if _cabe(jogo.p, jogo.em + Vector2i(-1, 0)): jogo.em.x -= 1
		"dir": if _cabe(jogo.p, jogo.em + Vector2i(1, 0)): jogo.em.x += 1
		"cima", "ok": _gira()
		"baixo": _cai()
		"espaco":
			while _cabe(jogo.p, jogo.em + Vector2i(0, 1)):
				jogo.em.y += 1
				jogo.pontos += 2
			_cai()


func _cai() -> void:
	jogo.t = 0.0
	if _cabe(jogo.p, jogo.em + Vector2i(0, 1)):
		jogo.em.y += 1
		return
	for c: Vector2i in jogo.p:
		var q: Vector2i = c + jogo.em
		if q.y >= 0:
			jogo.g[q.y * BX + q.x] = jogo.k
	var n := 0
	for y in BY:
		if range(BX).all(func(x): return jogo.g[y * BX + x] != -1):
			n += 1
			for x in BX:
				jogo.g.remove_at(y * BX)
			for x in BX:
				jogo.g.push_front(-1)
	if n > 0:
		jogo.linhas += n
		jogo.pontos += [0, 100, 300, 500, 800][n] * (1 + jogo.linhas / 10)
		_som(_bip, "cel_linha", -6.0)
	else:
		_som(_bip, "cel_tecla", -12.0)
	_nova_peca()


func _acaba(nome: String, pontos: int) -> void:
	jogo.fim = true
	jogo["novo"] = pontos > int(Settings.recordes.get(nome, 0))
	if jogo.novo:
		Settings.recordes[nome] = pontos
		Settings.save_settings()
	_som(_bip, "cel_perdeu", -5.0)


# ---------------------------------------------------------------- Cobrinha

const CX := 16
const CY := 17


func _nova_cobra() -> void:
	_vai("cobrinha")
	jogo = {"c": [Vector2i(5, 8), Vector2i(4, 8), Vector2i(3, 8)], "d": Vector2i(1, 0), "fila": [], "t": 0.0, "pontos": 0, "fim": false, "fruta": Vector2i(11, 8)}


func _tecla_cobra(k: String) -> void:
	if k == "volta":
		_vai("inicio")
	elif jogo.fim:
		if k == "ok": _nova_cobra()
	elif k in ["cima", "baixo", "esq", "dir"] and jogo.fila.size() < 3:
		var d: Vector2i = {"cima": Vector2i(0, -1), "baixo": Vector2i(0, 1), "esq": Vector2i(-1, 0), "dir": Vector2i(1, 0)}[k]
		var antes: Vector2i = jogo.fila.back() if not jogo.fila.is_empty() else jogo.d
		if d != antes and d != -antes:
			jogo.fila.append(d)


func _anda_cobra() -> void:
	if not jogo.fila.is_empty():
		jogo.d = jogo.fila.pop_front()
	var q: Vector2i = jogo.c[0] + jogo.d
	var come: bool = q == jogo.fruta
	var corpo: Array = jogo.c if come else jogo.c.slice(0, -1)
	if q.x < 0 or q.y < 0 or q.x >= CX or q.y >= CY or q in corpo:
		_acaba("cobrinha", jogo.pontos)
		return
	jogo.c.push_front(q)
	if not come:
		jogo.c.pop_back()
		return
	jogo.pontos += 10
	_som(_bip, "cel_come", -8.0)
	var livres: Array = []
	for x in CX:
		for y in CY:
			if not Vector2i(x, y) in jogo.c:
				livres.append(Vector2i(x, y))
	if livres.is_empty():
		_acaba("cobrinha", jogo.pontos)
	else:
		jogo.fruta = livres.pick_random()


func _joga(delta: float) -> void:
	if not _jogando() or jogo.is_empty() or jogo.fim or not _livre():
		return
	jogo.t += delta
	if pagina == "blocos":
		if jogo.t > maxf(0.09, 0.75 * pow(0.86, jogo.linhas / 10.0 * 1.5)):
			_cai()
	elif jogo.t > maxf(0.075, 0.17 - jogo.pontos * 0.0006):
		jogo.t = 0.0
		_anda_cobra()


# ---------------------------------------------------------------- tela

const Idioma := preload("res://scripts/idioma.gd")


func _t(x: float, y: float, s: String, tam := 15, c := Color.WHITE, larg := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT, f: Font = null) -> void:
	s = Idioma.t(s)
	tela.draw_string(f if f != null else _fonte, Vector2(x, y), s, al, larg, tam, c)


func _caixa(r: Rect2, c: Color, raio := 6, borda := Color.TRANSPARENT) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(raio)
	if borda.a > 0.0:
		s.border_color = borda
		s.set_border_width_all(2)
	tela.draw_style_box(s, r)


func _desenha() -> void:
	var cor := Color(cor_ok(str(de_fora.get("cor", Settings.cor_celular))))
	var esc := cor.lerp(Color(0.03, 0.04, 0.08), 0.86)
	tela.draw_rect(Rect2(0, 0, L, A), esc)
	for k in 8:
		tela.draw_rect(Rect2(0, A - 90 + k * 12, L, 12), cor.lerp(esc, 0.96 - k * 0.05))
	match pagina:
		"inicio": _d_inicio(cor)
		"ligar", "sms", "mandar": _d_contatos(cor)
		"conversa": _d_conversa(cor)
		"chamada": _d_chamada(cor)
		"cor": _d_cor()
		"privada": _d_fechada("Tela particular")
		"camera":
			if de_fora.is_empty(): _d_camera()
			else: _d_fechada("Câmera")
		"fotos": _d_fotos()
		"blocos": _d_blocos()
		"cobrinha": _d_cobra()
	tela.draw_rect(Rect2(0, 0, L, TOPO - 4), Color(0, 0, 0, 0.45))
	for k in 4:
		tela.draw_rect(Rect2(6 + k * 5, 14 - k * 3, 3, 3 + k * 3), Color.WHITE)
	var h := Time.get_time_dict_from_system()
	_t(0, 15, "%02d:%02d" % [h.hour, h.minute], 13, Color.WHITE, L, HORIZONTAL_ALIGNMENT_CENTER)
	tela.draw_rect(Rect2(L - 30, 5, 22, 10), Color.WHITE, false, 1.0)
	tela.draw_rect(Rect2(L - 28, 7, 15, 6), Color(0.5, 1, 0.5))
	tela.draw_rect(Rect2(L - 8, 8, 2, 4), Color.WHITE)


## O que os outros veem no lugar de mensagens, contatos, fotos e da imagem da câmera.
func _d_fechada(nome: String) -> void:
	var c := Vector2(L / 2, A / 2 - 14)
	if nome == "Câmera":
		tela.draw_set_transform(c, 0.0, Vector2(2, 2))
		_icone("camera", Vector2.ZERO)
		tela.draw_set_transform(Vector2.ZERO)
	else:   # cadeado
		tela.draw_arc(c - Vector2(0, 10), 15, PI, TAU, 20, Color.WHITE, 6.0)
		_caixa(Rect2(c.x - 24, c.y - 10, 48, 38), Color.WHITE, 8)
		tela.draw_circle(c + Vector2(0, 7), 5, Color(0.2, 0.2, 0.3))
	_t(0, c.y + 60, nome, 17, Color.WHITE, L, HORIZONTAL_ALIGNMENT_CENTER)


func _recorde(nome: String) -> int:
	return int(Settings.recordes.get(nome, 0)) if de_fora.is_empty() else int(de_fora.recorde)


func _d_inicio(cor: Color) -> void:
	for k in 9:
		var r := Rect2(8 + (k % 3) * 76, TOPO + 6 + (k / 3) * 86, 72, 80)
		var on := k == sel
		_caixa(r, cor.lerp(Color.BLACK, 0.25) if on else Color(1, 1, 1, 0.09), 10, Color.WHITE if on else Color.TRANSPARENT)
		_icone(MENU[k][1], r.position + Vector2(36, 32))
		_t(r.position.x, r.position.y + 71, MENU[k][0], 13, Color.WHITE, 72, HORIZONTAL_ALIGNMENT_CENTER)
	var n := 0
	if de_fora.is_empty():
		for c in nao_lidas:
			n += nao_lidas[c]
	if n > 0:
		tela.draw_circle(Vector2(148, TOPO + 14), 10, Color(0.95, 0.2, 0.2))
		_t(138, TOPO + 19, str(n), 13, Color.WHITE, 20, HORIZONTAL_ALIGNMENT_CENTER)


func _icone(k: String, c: Vector2) -> void:
	var b := Color.WHITE
	match k:
		"ligar":
			tela.draw_arc(c + Vector2(6, -6), 17, PI * 0.62, PI * 1.02, 12, b, 7.0)
			tela.draw_circle(c + Vector2(-12, -10), 6, b)
			tela.draw_circle(c + Vector2(2, 11), 6, b)
		"sms":
			tela.draw_rect(Rect2(c - Vector2(18, 12), Vector2(36, 24)), b)
			tela.draw_polyline([c + Vector2(-17, -11), c + Vector2(0, 3), c + Vector2(17, -11)], Color(0.2, 0.2, 0.3), 2.5)
		"camera":
			_caixa(Rect2(c - Vector2(18, 10), Vector2(36, 24)), b, 5)
			tela.draw_rect(Rect2(c + Vector2(-7, -15), Vector2(14, 6)), b)
			tela.draw_circle(c + Vector2(0, 2), 8.5, Color(0.2, 0.2, 0.3))
			tela.draw_circle(c + Vector2(0, 2), 4.5, Color(0.45, 0.75, 1))
		"fotos":
			_caixa(Rect2(c - Vector2(18, 14), Vector2(36, 28)), b, 4)
			tela.draw_rect(Rect2(c - Vector2(15, 11), Vector2(30, 22)), Color(0.4, 0.7, 0.95))
			tela.draw_circle(c + Vector2(8, -5), 3.5, Color(1, 0.9, 0.4))
			tela.draw_colored_polygon([c + Vector2(-15, 11), c + Vector2(-4, -4), c + Vector2(4, 6), c + Vector2(8, 1), c + Vector2(15, 11)], Color(0.3, 0.65, 0.3))
		"pasta":
			_caixa(Rect2(c - Vector2(17, 13), Vector2(16, 10)), Color(0.9, 0.65, 0.2), 3)
			_caixa(Rect2(c - Vector2(17, 9), Vector2(34, 23)), Color(1, 0.8, 0.35), 4)
		"blocos":
			for q in [[Vector2(-18, 2), 0], [Vector2(-6, 2), 3], [Vector2(6, 2), 3], [Vector2(-6, -10), 3], [Vector2(-18, -10), 0], [Vector2(6, -10), 5]]:
				tela.draw_rect(Rect2(c + q[0], Vector2(11, 11)), PCOR[q[1]])
		"cobrinha":
			tela.draw_polyline([c + Vector2(-18, 9), c + Vector2(-6, 9), c + Vector2(-6, -7), c + Vector2(7, -7), c + Vector2(7, 9), c + Vector2(17, 9)], Color(0.45, 0.9, 0.4), 7.0)
			tela.draw_circle(c + Vector2(18, 9), 5.5, Color(0.45, 0.9, 0.4))
			tela.draw_circle(c + Vector2(19, 7), 1.6, Color.BLACK)
		"cor":
			for q in 6:
				tela.draw_circle(c + Vector2.from_angle(q * TAU / 6) * 11, 6.5, Color(CORES[[0, 2, 3, 5, 6, 7][q]]))
		"guardar":
			tela.draw_arc(c, 13, -PI * 0.3, PI * 1.3, 20, Color(1, 0.45, 0.4), 4.5)
			tela.draw_line(c + Vector2(0, -17), c + Vector2(0, -3), Color(1, 0.45, 0.4), 4.5)


func _cara(c: String, em: Vector2, r: float) -> void:   # bolinha com a cor e a inicial
	var cor := Color(0.35, 0.75, 0.5)
	if not c.begins_with("p"):
		cor = Chars.by_id(c).get("shirt", cor)
	tela.draw_circle(em, r, cor)
	_t(em.x - r, em.y + r * 0.42, _nome(c).replace("Dona ", "").replace("Prof. ", "").replace("Vó ", "").left(1), int(r * 1.25), Color.WHITE, r * 2, HORIZONTAL_ALIGNMENT_CENTER, _titulo)


func _d_camera() -> void:
	if foto.vp == null:
		return
	var r := Rect2(0, TOPO - 4, L, A - TOPO + 4)
	tela.draw_texture_rect(foto.vp.get_texture(), r, false)
	for k in [1, 2]:   # terços
		tela.draw_line(Vector2(L * k / 3.0, r.position.y), Vector2(L * k / 3.0, A), Color(1, 1, 1, 0.16), 1.0)
		tela.draw_line(Vector2(0, r.position.y + r.size.y * k / 3.0), Vector2(L, r.position.y + r.size.y * k / 3.0), Color(1, 1, 1, 0.16), 1.0)
	tela.draw_circle(Vector2(L / 2, A - 20), 13, Color(1, 1, 1, 0.9), false, 2.5)
	tela.draw_circle(Vector2(L / 2, A - 20), 9.5, Color.WHITE)
	_caixa(Rect2(6, A - 30, 44, 20), Color(0, 0, 0, 0.5), 9)
	_t(6, A - 15, "%.1fx" % foto.zoom, 13, Color.WHITE, 44, HORIZONTAL_ALIGNMENT_CENTER)
	_caixa(Rect2(L - 66, A - 30, 60, 20), Color(0, 0, 0, 0.5), 9)
	_t(L - 66, A - 15, "Selfie" if foto.selfie else "Trás", 13, Color(1, 0.85, 0.4) if foto.selfie else Color.WHITE, 60, HORIZONTAL_ALIGNMENT_CENTER)


func _d_fotos() -> void:
	if foto.arquivos.is_empty():
		_t(0, 150, "Nenhuma foto ainda", 16, Color.WHITE, L, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var f: Texture2D = foto.figura(sel)
	if f != null:
		var area := Vector2(L - 12, A - TOPO - 34)
		var e := minf(area.x / f.get_width(), area.y / f.get_height())
		var tam := f.get_size() * e
		tela.draw_texture_rect(f, Rect2(Vector2(L / 2 - tam.x / 2, TOPO + 4 + (area.y - tam.y) / 2), tam), false)
	_t(8, A - 10, "%d / %d" % [sel + 1, foto.arquivos.size()], 14, Color(1, 1, 1, 0.8), 70)
	_t(80, A - 10, "Clique: mandar", 14, Color(1, 0.85, 0.4), L - 88, HORIZONTAL_ALIGNMENT_RIGHT)


func _d_contatos(cor: Color) -> void:
	var l := contatos()
	sel = clampi(sel, 0, l.size() - 1)
	_t(10, TOPO + 14, {"ligar": "Ligar para", "mandar": "Mandar a foto para"}.get(pagina, "Mensagens"), 15, Color(1, 1, 1, 0.7))
	var de := clampi(sel - 2, 0, maxi(0, l.size() - 6))
	for k in range(de, mini(l.size(), de + 6)):
		var y := TOPO + 22 + (k - de) * 40.0
		if k == sel:
			_caixa(Rect2(6, y, L - 12, 38), cor.lerp(Color.BLACK, 0.3), 8, Color.WHITE)
		_cara(l[k][0], Vector2(27, y + 19), 13)
		_t(48, y + 25, l[k][1], 17, Color.WHITE, 140)
		if str(l[k][0]).begins_with("p"):
			_t(180, y + 24, "amigo", 12, Color(0.6, 1, 0.7), 46, HORIZONTAL_ALIGNMENT_RIGHT)
		if pagina == "sms" and nao_lidas.has(l[k][0]):
			tela.draw_circle(Vector2(218, y + 19), 8, Color(0.95, 0.2, 0.2))
			_t(208, y + 24, str(nao_lidas[l[k][0]]), 12, Color.WHITE, 20, HORIZONTAL_ALIGNMENT_CENTER)


func _linhas(s: String, tam: int, larg: float) -> PackedStringArray:
	var out := PackedStringArray()
	var a := ""
	for w in s.split(" "):
		var n := (a + " " + w).strip_edges()
		if a != "" and _fonte.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
			out.append(a)
			a = w
		else:
			a = n
		while _fonte.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
			var c := a.length() - 1
			while c > 1 and _fonte.get_string_size(a.left(c), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
				c -= 1
			out.append(a.left(c))
			a = a.substr(c)
	out.append(a)
	return out


func _d_conversa(cor: Color) -> void:
	nao_lidas.erase(com)
	var y := A - 38.0
	var escreve_ele: bool = int(_escreve.get(com, 0)) > Time.get_ticks_msec()
	if escreve_ele and sel == 0:
		_caixa(Rect2(8, y - 22, 46, 20), Color(1, 1, 1, 0.16), 9)
		for k in 3:
			tela.draw_circle(Vector2(20 + k * 11, y - 12 + sin(Time.get_ticks_msec() / 130.0 + k) * 2.5), 3, Color.WHITE)
		y -= 26
	var l: Array = mensagens.get(com, [])
	for k in range(l.size() - 1 - sel, -1, -1):
		if l[k].size() > 2:
			var f: Texture2D = foto.figura_de(l[k][2])
			var tam := Vector2(118, 131) if f == null else f.get_size() * minf(130.0 / f.get_width(), 140.0 / f.get_height())
			y -= tam.y + 13
			if y < -160:
				break
			var fx := L - tam.x - 16 if l[k][0] else 8.0
			_caixa(Rect2(fx, y, tam.x + 8, tam.y + 8), cor.lerp(Color.BLACK, 0.25) if l[k][0] else Color(1, 1, 1, 0.2), 9)
			if f != null:
				tela.draw_texture_rect(f, Rect2(Vector2(fx + 4, y + 4), tam), false, Color(1, 1, 1, 1.0 if l[k][3] >= 1.0 else 0.45))
			if l[k][3] < 0.0:
				_t(fx, y + tam.y / 2 + 8, "Não foi", 15, Color(1, 0.6, 0.5), tam.x + 8, HORIZONTAL_ALIGNMENT_CENTER)
			elif l[k][3] < 1.0:
				_t(fx, y + tam.y / 2 + 8, "%d%%" % int(l[k][3] * 100), 17, Color.WHITE, tam.x + 8, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var ls := _linhas(l[k][1] if l[k][0] else Idioma.t(l[k][1]), 15, 160)
		var w := 0.0
		for s in ls:
			w = maxf(w, _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
		var h := ls.size() * 18.0 + 8
		y -= h + 5
		if y < -60:
			break
		var x := L - w - 22 if l[k][0] else 8.0
		_caixa(Rect2(x, y, w + 14, h), cor.lerp(Color.BLACK, 0.25) if l[k][0] else Color(1, 1, 1, 0.2), 9)
		for i in ls.size():
			_t(x + 7, y + 17 + i * 18, ls[i], 15)
	tela.draw_rect(Rect2(0, 0, L, TOPO + 24), Color(0.06, 0.07, 0.11))
	_cara(com, Vector2(20, TOPO + 9), 10)
	_t(38, TOPO + 15, _nome(com), 16)
	_campo("Enter para escrever")


func _campo(vazio: String) -> void:
	_caixa(Rect2(6, A - 32, L - 12, 27), Color(1, 1, 1, 0.95) if digitando else Color(1, 1, 1, 0.25), 8)
	if not digitando:
		_t(14, A - 13, vazio, 14, Color(1, 1, 1, 0.85))
		return
	var s := texto
	while _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > L - 34:
		s = s.substr(1)
	_t(13, A - 13, s + ("|" if Time.get_ticks_msec() % 900 < 500 else ""), 15, Color(0.1, 0.1, 0.14))


func _d_chamada(_cor: Color) -> void:
	if chamada.is_empty():
		return
	var y := TOPO + 54
	if chamada.fase in ["chamando", "tocando"]:
		var o := fmod(chamada.t, 1.2) / 1.2
		tela.draw_arc(Vector2(L / 2, y), 32 + o * 24, 0, TAU, 32, Color(1, 1, 1, 0.6 * (1.0 - o)), 3.0)
	elif em_ligacao() and voz.level > 0.02:
		tela.draw_arc(Vector2(L / 2, y), 35 + voz.level * 12, 0, TAU, 32, Color(0.5, 1, 0.6, 0.8), 3.0)
	if de_fora.is_empty():
		_cara(chamada.com, Vector2(L / 2, y), 31)
	else:
		_icone("ligar", Vector2(L / 2, y))
	_t(0, y + 54, chamada.nome, 20, Color.WHITE, L, HORIZONTAL_ALIGNMENT_CENTER, _titulo)
	var s: String = {"chamando": "Chamando...", "tocando": "Ligando para você" if de_fora.is_empty() else "Tocando", "ligado": "%d:%02d" % [int(chamada.t) / 60, int(chamada.t) % 60]}.get(chamada.fase, chamada.get("motivo", ""))
	_t(0, y + 74, s, 15, Color(1, 1, 1, 0.75), L, HORIZONTAL_ALIGNMENT_CENTER)
	if chamada.fase == "ligado" and de_fora.is_empty():
		if _peer(chamada.com) == 0:
			var ls := _linhas(Idioma.t(str(chamada.get("fala", ""))), 15, L - 24)
			for i in mini(ls.size(), 4):
				_t(12, y + 98 + i * 18, ls[i], 15, Color(1, 0.95, 0.75), L - 24, HORIZONTAL_ALIGNMENT_CENTER)
			_campo("Fale, ou Enter para escrever" if Settings.voice_chat else "Enter para escrever")
		else:
			_t(0, y + 104, "Pode falar" if Settings.voice_chat else "Ligue a voz em Opções", 15, Color(1, 1, 1, 0.8), L, HORIZONTAL_ALIGNMENT_CENTER)
	if chamada.fase == "tocando":
		_caixa(Rect2(14, A - 44, 100, 32), Color(0.2, 0.7, 0.3), 14)
		_t(14, A - 22, "Atender", 16, Color.WHITE, 100, HORIZONTAL_ALIGNMENT_CENTER)
	if chamada.fase != "fim" and (chamada.fase != "ligado" or _peer(chamada.com) != 0):
		var x := 126 if chamada.fase == "tocando" else 60
		_caixa(Rect2(x, A - 44, 100 if chamada.fase == "tocando" else 120, 32), Color(0.85, 0.2, 0.2), 14)
		_t(x, A - 22, "Desligar", 16, Color.WHITE, 100 if chamada.fase == "tocando" else 120, HORIZONTAL_ALIGNMENT_CENTER)


func _d_cor() -> void:
	_t(0, TOPO + 18, "Cor da capa", 17, Color.WHITE, L, HORIZONTAL_ALIGNMENT_CENTER)
	for k in CORES.size():
		var c := Vector2(40 + (k % 4) * 53, TOPO + 62 + (k / 4) * 62)
		if k == sel:
			tela.draw_circle(c, 25, Color.WHITE)
		tela.draw_circle(c, 21, Color(CORES[k]))


func _placar(nome: String, em: Vector2, linhas := -1) -> void:
	_t(em.x, em.y, "Pontos", 12, Color(1, 1, 1, 0.6))
	_t(em.x, em.y + 18, str(jogo.pontos), 17, Color.WHITE, -1, HORIZONTAL_ALIGNMENT_LEFT, _titulo)
	_t(em.x, em.y + 44, "Recorde", 12, Color(1, 1, 1, 0.6))
	_t(em.x, em.y + 62, str(_recorde(nome)), 17, Color(1, 0.85, 0.4), -1, HORIZONTAL_ALIGNMENT_LEFT, _titulo)
	if linhas >= 0:
		_t(em.x, em.y + 88, "Linhas", 12, Color(1, 1, 1, 0.6))
		_t(em.x, em.y + 106, str(linhas), 17, Color.WHITE, -1, HORIZONTAL_ALIGNMENT_LEFT, _titulo)


func _acabou() -> void:
	if not jogo.fim:
		return
	_caixa(Rect2(22, 104, L - 44, 88), Color(0.05, 0.05, 0.1, 0.94), 12, Color.WHITE)
	_t(22, 132, "Novo recorde!" if jogo.novo else "Fim de jogo", 21, Color(1, 0.85, 0.4), L - 44, HORIZONTAL_ALIGNMENT_CENTER, _titulo)
	_t(22, 156, "%d pontos" % jogo.pontos, 16, Color.WHITE, L - 44, HORIZONTAL_ALIGNMENT_CENTER)
	_t(22, 180, "Enter: de novo", 13, Color(1, 1, 1, 0.7), L - 44, HORIZONTAL_ALIGNMENT_CENTER)


func _bloco(em: Vector2, t: float, c: Color, fant := false) -> void:
	if fant:
		tela.draw_rect(Rect2(em + Vector2(1, 1), Vector2(t - 2, t - 2)), Color(c, 0.4), false, 1.0)
		return
	tela.draw_rect(Rect2(em, Vector2(t, t)), c.darkened(0.35))
	tela.draw_rect(Rect2(em, Vector2(t - 1.5, t - 1.5)), c)
	tela.draw_rect(Rect2(em + Vector2(2, 2), Vector2(t * 0.45, 2)), Color(1, 1, 1, 0.55))


func _d_blocos() -> void:
	var t := 14.4
	var o := Vector2(6, TOPO + 2)
	tela.draw_rect(Rect2(o - Vector2(2, 2), Vector2(BX * t + 4, BY * t + 4)), Color(0, 0, 0, 0.6))
	for i in jogo.g.size():
		if jogo.g[i] != -1:
			_bloco(o + Vector2(i % BX, i / BX) * t, t, PCOR[jogo.g[i]])
	if not jogo.fim:
		var f: Vector2i = jogo.em
		while _cabe(jogo.p, f + Vector2i(0, 1)):
			f.y += 1
		for c: Vector2i in jogo.p:
			_bloco(o + Vector2(c + f) * t, t, PCOR[jogo.k], true)
			if c.y + jogo.em.y >= 0:
				_bloco(o + Vector2(c + jogo.em) * t, t, PCOR[jogo.k])
	_t(162, TOPO + 14, "Próxima", 12, Color(1, 1, 1, 0.6))
	for c: Vector2i in PECAS[jogo.prox]:
		_bloco(Vector2(184, TOPO + 26) + Vector2(c) * 12, 12, PCOR[jogo.prox])
	_placar("blocos", Vector2(162, TOPO + 84), jogo.linhas)
	_acabou()


func _d_cobra() -> void:
	var t := 15.0
	var o := Vector2(0, A - CY * t)
	for x in CX:
		for y in CY:
			tela.draw_rect(Rect2(o + Vector2(x, y) * t, Vector2(t, t)), Color(0.16, 0.3, 0.14) if (x + y) % 2 == 0 else Color(0.19, 0.34, 0.16))
	var fr: Vector2 = o + (Vector2(jogo.fruta) + Vector2(0.5, 0.55)) * t
	tela.draw_circle(fr, 5.8, Color(0.95, 0.25, 0.2))
	tela.draw_line(fr - Vector2(0, 5), fr - Vector2(-3, 9), Color(0.5, 0.9, 0.3), 2.0)
	var c: Array = jogo.c
	for k in range(c.size() - 1, -1, -1):
		var p: Vector2 = o + (Vector2(c[k]) + Vector2(0.5, 0.5)) * t
		var cor := Color(0.98, 0.8, 0.25).lerp(Color(0.95, 0.5, 0.2), float(k) / maxf(8.0, c.size()))
		if k > 0:
			tela.draw_line(p, o + (Vector2(c[k - 1]) + Vector2(0.5, 0.5)) * t, cor, 11.0)
		tela.draw_circle(p, 7.0 if k == 0 else 5.5, cor)
	var h: Vector2 = o + (Vector2(c[0]) + Vector2(0.5, 0.5)) * t
	var d := Vector2(jogo.d)
	for s in [-1.0, 1.0]:
		tela.draw_circle(h + d * 2.0 + d.orthogonal() * 3.4 * s, 2.3, Color.WHITE)
		tela.draw_circle(h + d * 3.0 + d.orthogonal() * 3.4 * s, 1.2, Color.BLACK)
	_t(6, TOPO + 8, "%d" % jogo.pontos, 14, Color.WHITE, -1, HORIZONTAL_ALIGNMENT_LEFT, _titulo)
	_t(110, TOPO + 8, "Recorde %d" % _recorde("cobrinha"), 12, Color(1, 0.85, 0.4), 124, HORIZONTAL_ALIGNMENT_RIGHT)
	_acabou()
