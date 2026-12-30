## O celular dos outros visto de perto: a tela que está aberta e os sons dele (bem baixinho).
## Pela rede vai só O QUE está aberto (página, seleção, peças do jogo), nunca a imagem: cada um desenha aqui, com as mesmas
## funções do próprio celular. Mensagens, contatos e fotos não vão: aparece "tela particular".
extends Node

const PERTO := 6.0
const ABERTAS := ["inicio", "cor", "blocos", "cobrinha", "camera", "chamada"]
const SONS := ["cel_tecla", "cel_linha", "cel_perdeu", "cel_come", "cel_toque", "cel_chamando"]
const Sfx := preload("res://scripts/sfx.gd")
const Instr := preload("res://scripts/instrumentos.gd")
var cel: Node
var _t := 0.0
var _rep := 0.0
var _antes := PackedByteArray()
var _som_em := 0
var fora := {}        # dono → {vp, tela, st, som, mat}


func _alguem_perto() -> bool:
	for r in cel.lobby.remotes.values():
		if r.node.global_position.distance_to(cel.lobby.player.global_position) < PERTO + 1.0:
			return true
	return false


# ---------------------------------------------------------------- o meu, para os outros

func _estado() -> Dictionary:
	var d := {"p": cel.pagina if cel.pagina in ABERTAS else "privada", "s": cel.sel}
	var j: Dictionary = cel.jogo
	match str(d.p):
		"blocos":
			var g := PackedByteArray()
			for x in j.g:
				g.append(int(x) + 1)
			d.merge({"g": g, "k": j.k, "q": j.p, "em": j.em, "x": j.prox, "n": j.pontos, "l": j.linhas, "f": j.fim, "r": int(Settings.recordes.get("blocos", 0))})
		"cobrinha":
			d.merge({"c": j.c, "d": j.d, "a": j.fruta, "n": j.pontos, "f": j.fim, "r": int(Settings.recordes.get("cobrinha", 0))})
		"chamada":
			if cel.chamada.is_empty():
				d.p = "inicio"
			else:
				d.merge({"fase": cel.chamada.fase, "seg": int(cel.chamada.t)})   # com quem é não aparece
	return d


func _process(delta: float) -> void:
	if cel == null or cel.lobby == null or cel.lobby.player == null:
		return
	_t -= delta
	_rep -= delta
	if cel.vista != null and _t <= 0.0 and Net.mode != Net.Mode.SOLO:
		_t = 0.12
		if _alguem_perto():
			var b := var_to_bytes(_estado())
			if b != _antes or _rep <= 0.0:   # repete de vez em quando, para quem acabou de chegar perto
				_antes = b
				_rep = 2.5
				Net.lobby_event_send("cel_tela", [b])
	for dono in fora.keys():
		var no := _aparelho(dono)
		if no == null or cel.lobby.remotes[dono].node.global_position.distance_to(cel.lobby.player.global_position) > PERTO + 2.0:
			_fecha(dono)
			continue
		var f: Dictionary = fora[dono]
		(f.som as AudioStreamPlayer3D).global_position = no.global_position
		if f.no != no:   # trocou de roupa ou pegou de novo: tela no aparelho novo
			f.no = no
			Instr.por_cima(no.find_child("Tela", true, false), f.mat)


func toca(nome: String) -> void:
	var agora := Time.get_ticks_msec()
	if Net.mode == Net.Mode.SOLO or not nome in SONS or agora - _som_em < 70 or not _alguem_perto():
		return
	_som_em = agora
	Net.lobby_event_send("cel_som", [nome])


# ---------------------------------------------------------------- o dos outros, aqui

func _aparelho(dono: int) -> Node3D:
	if not cel.lobby.remotes.has(dono) or not cel._na_mao.has(dono) or not is_instance_valid(cel._na_mao[dono].no):
		return null
	return cel._na_mao[dono].no


static func _inteiro(x: Variant, de: int, ate: int) -> bool:
	return x is int and x >= de and x <= ate


static func _pontos(l: Variant, maximo: int, area: Rect2i) -> bool:
	return l is Array and l.size() >= 1 and l.size() <= maximo and l.all(func(v): return v is Vector2i and area.has_point(v))


## Só passa o que tem a forma certa: veio de outro computador.
static func confere(d: Variant) -> bool:
	if not d is Dictionary or not d.get("p") is String or not _inteiro(d.get("s"), 0, 9999):
		return false
	match d.p:
		"privada", "camera":
			return true
		"inicio":
			return d.s < 9
		"cor":
			return d.s < 12
		"chamada":
			return d.get("fase") in ["chamando", "tocando", "ligado", "fim"] and _inteiro(d.get("seg"), 0, 999999)
	if not _inteiro(d.get("n"), 0, 99999999) or not _inteiro(d.get("r"), 0, 99999999) or not d.get("f") is bool:
		return false
	if d.p == "blocos":
		return d.get("g") is PackedByteArray and d.g.size() == 180 and Array(d.g).all(func(v): return v <= 7) and _inteiro(d.get("k"), 0, 6) and _inteiro(d.get("x"), 0, 6) \
			and _inteiro(d.get("l"), 0, 999999) and _pontos(d.get("q"), 4, Rect2i(-4, -4, 9, 9)) and _pontos([d.get("em")], 1, Rect2i(-4, -4, 20, 30))
	if d.p == "cobrinha":
		var area := Rect2i(0, 0, 16, 17)
		return _pontos(d.get("c"), 272, area) and _pontos([d.get("a")], 1, area) and _pontos([d.get("d")], 1, Rect2i(-1, -1, 3, 3))
	return false


func chega(data: Array, dono: int) -> void:
	if data.size() != 1 or not data[0] is PackedByteArray or data[0].size() > 4000 or _aparelho(dono) == null or not cel._perto(dono):
		return
	var d: Variant = bytes_to_var(data[0])
	if not confere(d):
		return
	var f := _abre(dono)
	f.st = d
	if d.p != "chamada" and f.som.playing and f.toque:
		f.som.stop()
	f.tela.queue_redraw()
	f.vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func chega_som(data: Array, dono: int) -> void:
	if data.size() != 1 or not data[0] in SONS or _aparelho(dono) == null or not cel._perto(dono):
		return
	var f := _abre(dono)
	f.toque = data[0] in ["cel_toque", "cel_chamando"]
	f.som.stream = Sfx.get_sound(data[0], 1.0)
	f.som.volume_db = -4.0 if data[0] == "cel_toque" else -13.0
	f.som.play()


func _abre(dono: int) -> Dictionary:
	if fora.has(dono):
		return fora[dono]
	var vp := SubViewport.new()
	vp.size = Vector2i(240, 290)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var tela := Control.new()
	tela.size = Vector2(240, 290)
	vp.add_child(tela)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.unit_size = 0.8
	p.max_distance = PERTO + 1.0
	p.max_db = 0.0
	add_child(p)
	fora[dono] = {"vp": vp, "tela": tela, "st": {"p": "inicio", "s": 0}, "som": p, "mat": m, "toque": false, "no": null}
	tela.draw.connect(_desenha.bind(dono))
	return fora[dono]


func _fecha(dono: int) -> void:
	var f: Dictionary = fora[dono]
	fora.erase(dono)
	if is_instance_valid(f.no):
		var t := (f.no as Node3D).find_child("Tela", true, false) as MeshInstance3D
		if t != null:
			t.material_override = null
	f.som.queue_free()
	f.mat.albedo_texture = null
	f.vp.queue_free()


## Empresta o desenho do meu celular: troca o que ele olha, desenha na tela do outro e devolve.
func _desenha(dono: int) -> void:
	if not fora.has(dono):
		return
	var f: Dictionary = fora[dono]
	var d: Dictionary = f.st
	var guarda := [cel.tela, cel.pagina, cel.sel, cel.jogo, cel.chamada, cel.de_fora]
	cel.tela = f.tela
	cel.pagina = d.p
	cel.sel = d.s
	cel.de_fora = {"cor": str(cel._na_mao[dono].get("cor", "")) if cel._na_mao.has(dono) else "", "recorde": d.get("r", 0)}
	match str(d.p):
		"blocos":
			cel.jogo = {"g": Array(d.g).map(func(x): return int(x) - 1), "k": d.k, "p": d.q, "em": d.em, "prox": d.x, "pontos": d.n, "linhas": d.l, "fim": d.f, "novo": false}
		"cobrinha":
			cel.jogo = {"c": d.c, "d": d.d, "fruta": d.a, "pontos": d.n, "fim": d.f, "novo": false}
		"chamada":
			cel.chamada = {"com": "", "nome": "", "fase": d.fase, "t": float(d.seg)}
	cel._desenha()
	cel.tela = guarda[0]
	cel.pagina = guarda[1]
	cel.sel = guarda[2]
	cel.jogo = guarda[3]
	cel.chamada = guarda[4]
	cel.de_fora = guarda[5]
