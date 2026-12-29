## O controle remoto da televisão da sala de música, na mão: [F] pega do criado-mudo e devolve.
## Apontando para a TV: clique = próximo canal, direito = liga e desliga, rodinha = volume (de todos, pelo estado da casa).
extends Node

const Instr := preload("res://scripts/instrumentos.gd")
const Canais := preload("res://scripts/tv_canais.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Fonte := preload("res://scripts/ui/ui_theme.gd")
const ALCANCE := 9.0
const POSE := [0.5, 0.8, 0.5, 0.8, 0.55, 0.85, 0.95, 0.5, 0.1]   # como no celular: deitado na palma, dedos dobrados na beirada, polegar nos botões
const PALMA := Vector3(0.008, 0.001, 0.03)
const DEDOS := Vector3(-0.8, 0.0, -0.6)
const NA_PALMA := Vector3(-0.12, 1, 0)
const GRANDE := 1.3
const TV := Vector3(15.4, 1.0, 0.75)

var lobby: Node3D
var casa: Node3D
var vista: Node3D
var na_mesa: Node3D                  # o do criado-mudo: some quando está com alguém
var _luz: Dictionary = {}            # modelo → luzinha da ponta
var _p := Vector3.ZERO
var _r := Vector3.ZERO
var _aperto := 0.0
var _na_mao := {}                    # dono → {no, toon}
var _aviso: Label3D
var _aviso_t := 0.0
var _ultimo := 5                     # canal que volta ao ligar


func setup(l: Node3D, c: Node3D, mesa: Node3D) -> void:
	lobby = l
	casa = c
	na_mesa = mesa
	_aviso = Label3D.new()
	_aviso.font = Fonte.title_font()
	_aviso.font_size = 72
	_aviso.pixel_size = 0.0012
	_aviso.outline_size = 14
	_aviso.outline_modulate = Color(0, 0.12, 0.02, 0.8)
	_aviso.modulate = Color(0.35, 1.0, 0.45)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_aviso.visible = false
	casa.salas["musica"].add_child(_aviso)
	volume(int(casa.estado.get("tv_v", 7)), true)


static func modelo() -> Node3D:
	var n: Node3D = (load("res://assets/models/controle_tv.glb") as PackedScene).instantiate()
	preload("res://scripts/materiais.gd").apply_to(n)
	Instr._contorno(n, 0.0011)
	return n


## Quem está com ele: 0 = eu, -1 = ninguém, senão o amigo.
func com_quem() -> int:
	if lobby.item == "controle":
		return 0
	for id in lobby.remotes:
		if str(lobby.remotes[id].get("item", "")) == "controle":
			return id
	return -1


func dica_mesa() -> String:
	var q := com_quem()
	return "[F] Devolver o controle" if q == 0 else "[F] Pegar o controle" if q == -1 else ""


func usa_mesa() -> void:
	var q := com_quem()
	if q == 0:
		lobby._equip("")
		lobby.inv_panel.tira("controle")
	elif q == -1:
		var de := na_mesa.global_transform
		lobby.inv_panel.poe("controle")
		lobby._equip("controle")
		if vista != null:
			var x: Transform3D = lobby.camera.global_transform.affine_inverse() * de
			_p = x.origin
			_r = x.basis.get_euler()
	lobby._play_at(Sfx.get_sound("controle_tv"), na_mesa.global_position, 0.0, -14.0)


## Canais da TV que existem, na ordem do controle.
func proximo(c: int) -> int:
	var n := Canais.seguinte(c)
	return n if n > 0 else Canais.seguinte(0)


func apontando() -> bool:
	var c: Camera3D = lobby.camera
	var v: Vector3 = TV - c.global_position
	return v.length() < ALCANCE and v.normalized().dot(-c.global_basis.z) > 0.8 and casa.sala_de(lobby.player.global_position) == "musica"


func dica() -> String:
	if not apontando():
		return "Aponte para a televisão"
	return "Clique: canal   Direito: %s   Rodinha: volume" % ("desligar" if ligada() else "ligar")


func ligada() -> bool:
	return int(casa.estado.get("tv", 0)) > 0 or casa.tv_clipes.fase != ""


## Clique, botão direito e rodinha com o controle na mão. true = usei.
func entrada(e: InputEvent) -> bool:
	if lobby.item != "controle" or lobby.stunned or not e is InputEventMouseButton or not e.pressed or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return false
	if not e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return false
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not apontando():
		return false   # a rodinha continua servindo para o resto
	aperta(e.button_index)
	return true


func aperta(botao: int) -> void:
	_aperto = 1.0
	lobby._play_at(Sfx.get_sound("controle_tv", 1.03), lobby.camera.global_position - lobby.camera.global_basis.z * 0.4, 0.0, -12.0)
	if not apontando():
		return
	var c := int(casa.estado.get("tv", 0))
	match botao:
		MOUSE_BUTTON_LEFT:
			if casa.tv_clipes.fase != "":   # com a fita passando, o botão de canal tira a fita
				casa.tv_clipes.para()
			elif c == 0:
				_canal(_ultimo)
			else:
				_canal(proximo(c))
		MOUSE_BUTTON_RIGHT:
			if casa.tv_clipes.fase != "":
				casa.tv_clipes.para()
				_canal(0)
			else:
				_canal(_ultimo if c == 0 else 0)
		_:
			var v := clampi(int(casa.estado.get("tv_v", 7)) + (1 if botao == MOUSE_BUTTON_WHEEL_UP else -1), 0, 10)
			casa.muda("tv_v", v)


func _canal(c: int) -> void:
	if c > 0:
		_ultimo = c
	elif int(casa.estado.get("tv", 0)) > 0:
		_ultimo = int(casa.estado.tv)
	casa.muda("tv", c)


## Volume (0 a 10) dos dois sons da TV. Chega aqui também quando um amigo mexe.
func volume(v: int, calado := false) -> void:
	v = clampi(v, 0, 10)
	var db := -80.0 if v == 0 else (v - 7) * 2.6
	casa.tv_canais.som.volume_db = -7.0 + db
	casa.tv_clipes.som.volume_db = db
	if not calado:
		avisa("VOLUME  " + "|".repeat(v) + ("  0" if v == 0 else ""))


## Letreiro verde na tela, como nas TVs de tubo.
func avisa(t: String) -> void:
	_aviso.text = t
	_aviso.visible = true
	_aviso_t = 1.6


func mostra(on: bool) -> void:
	if on == (vista != null):
		return
	if not on:
		_luz.erase(vista)
		vista.queue_free()
		vista = null
		guarda(0)
		return
	vista = modelo()
	_poe_luz(vista)
	vista.scale = Vector3.ONE * GRANDE
	lobby.camera.add_child(vista)
	_p = Vector3(0.16, -0.5, -0.3)
	_r = Vector3(0.5, 0, 0)
	pega(0)


func _poe_luz(n: Node3D) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.0035
	s.height = 0.007
	s.radial_segments = 8
	s.rings = 4
	m.mesh = s
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(1, 0.12, 0.08)
	m.material_override = mt
	m.position = Vector3(0, 0.0125, -0.0835)
	m.visible = false
	n.add_child(m)
	_luz[n] = m


func recebe_item(dono: int, it: String) -> void:
	if it == "controle":
		pega(dono)
	else:
		guarda(dono)


func pega(dono: int) -> void:
	var t: Node3D = lobby.instr._boneco(dono)
	if t == null or _na_mao.has(dono) and is_instance_valid(_na_mao[dono].no):
		return
	var n := modelo()
	n.scale = Vector3.ONE * GRANDE
	t.body.add_child(n)
	if dono == 0:
		lobby._set_layer(n, 2)
	_na_mao[dono] = {"no": n, "toon": t}


func guarda(dono: int) -> void:
	if not _na_mao.has(dono):
		return
	var d: Dictionary = _na_mao[dono]
	_na_mao.erase(dono)
	if is_instance_valid(d.no):
		d.no.queue_free()
	if is_instance_valid(d.toon):
		d.toon.hold = [null, null]


func _process(delta: float) -> void:
	na_mesa.visible = com_quem() == -1
	_aperto = move_toward(_aperto, 0.0, delta * 5.0)
	if _aviso_t > 0.0:
		_aviso_t -= delta
		_aviso.global_position = TV + Vector3(-0.42, 0.24, 0.12)
		_aviso.visible = _aviso_t > 0.0
	if vista != null:
		var k := clampf(delta * 9.0, 0.0, 1.0)
		_p = _p.lerp(Vector3(0.12, -0.105, -0.36), k)
		_r = _r.lerp(Vector3(0.5, 0.2, 0.0), k)
		vista.position = _p + lobby.balanco() * 0.6 + Vector3(0, -0.004, -0.008) * _aperto
		vista.rotation = _r + Vector3(-0.05 * _aperto, 0, 0)
		vista.visible = not lobby.third and not lobby.stunned
		_luz[vista].visible = _aperto > 0.3
	for dono in _na_mao.keys():
		var d: Dictionary = _na_mao[dono]
		var t: Node3D = lobby.instr._boneco(dono)
		if t == null or not is_instance_valid(d.no) or t != d.toon:
			_na_mao.erase(dono)
			continue
		var n: Node3D = d.no
		if t.mole != null:
			t.hold = [null, null]
			n.visible = false
			continue
		n.visible = dono != 0 or lobby.third
		n.transform = Transform3D(Basis.from_euler(Vector3(0.15, 0, 0)).scaled(Vector3.ONE * GRANDE), Vector3(0.15, 0.24, -0.3 * t._fundo(Vector3(0.05, 0.2, -0.2)) - 0.1))
		var x := n.global_transform
		if dono == 0 and vista != null and vista.visible:
			x = vista.global_transform
		var o := x.basis.orthonormalized()
		var pose := POSE.duplicate()
		pose[6] = POSE[6] + 0.25 * _aperto if dono == 0 else POSE[6]
		if dono == 0 and vista != null and vista.visible:   # nos meus olhos: dedos mais abertos e por baixo, os botões ficam à vista
			for i in 6:
				pose[i] = [0.12, 0.3][i % 2]
			t.agarra(1, x * Vector3(0.004, -0.004, 0.036), o * Vector3(-0.5, -0.12, -0.85), o * Vector3(-0.3, 1, 0), pose)
		else:   # quem vai até a mão é o controle
			t.agarra(1, x * PALMA, o * DEDOS, o * NA_PALMA, pose)
			n.transform = t.na_mao(1, PALMA, DEDOS, NA_PALMA, GRANDE)
