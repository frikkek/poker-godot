## A fitinha da filmadora na mão: sai da câmera (G), vai para o videocassete da sala de música (tv_clipes.gd) ou fica na mochila.
extends Node

const Instr := preload("res://scripts/instrumentos.gd")
const POSE := [0.35, 0.55, 0.35, 0.55, 0.4, 0.6, 1.1, 0.7, 0.5]

var lobby: Node3D
var arquivo := ""            # o vídeo que está gravado nela
var vista: Node3D            # na 1ª pessoa
var _p := Vector3.ZERO
var _r := Vector3.ZERO
var _na_mao := {}            # dono → {no, toon}


func setup(l: Node3D) -> void:
	lobby = l


## "27/12  14:03", escrito na etiqueta.
static func rotulo(a: String) -> String:
	var n := a.get_file()
	return "%s/%s  %s:%s" % [n.substr(14, 2), n.substr(11, 2), n.substr(17, 2), n.substr(20, 2)] if n.length() > 22 else ""


static func modelo(a := "") -> Node3D:
	var n := Instr.modelo("fita")
	Instr._contorno(n, 0.0011)
	if a != "":
		var l := Label3D.new()
		l.text = rotulo(a)
		l.font = preload("res://scripts/ui/ui_theme.gd").title_font()
		l.font_size = 64
		l.pixel_size = 0.00022
		l.outline_size = 0
		l.modulate = Color(0.12, 0.14, 0.4)
		l.position = Vector3(0, 0.0165, 0.0122)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		n.add_child(l)
	return n


## Passa a ser minha, vindo de algum lugar (da câmera ou do videocassete).
func da(a: String, de: Transform3D) -> void:
	arquivo = a
	lobby.inv_panel.poe("fita")
	if lobby.item == "fita":
		lobby._equip("")
	lobby._equip("fita")
	if vista != null:
		var x: Transform3D = lobby.camera.global_transform.affine_inverse() * de
		_p = x.origin
		_r = x.basis.get_euler()


func some() -> void:   # entrou no videocassete
	arquivo = ""
	if lobby.item == "fita":
		lobby._equip("")
	lobby.inv_panel.tira("fita")


func mostra(on: bool) -> void:
	if on == (vista != null):
		return
	if not on:
		vista.queue_free()
		vista = null
		guarda(0)
		return
	vista = modelo(arquivo)
	lobby.camera.add_child(vista)
	_p = Vector3(0.14, -0.5, -0.35)
	_r = Vector3(0.6, 0, 0)
	pega(0)


func recebe_item(dono: int, it: String) -> void:
	if it == "fita":
		pega(dono)
	else:
		guarda(dono)


func pega(dono: int) -> void:
	var t: Node3D = lobby.instr._boneco(dono)
	if t == null or _na_mao.has(dono) and is_instance_valid(_na_mao[dono].no):
		return
	var n := modelo()
	n.scale = Vector3.ONE * 1.35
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
	if vista != null:
		var k := clampf(delta * 9.0, 0.0, 1.0)
		_p = _p.lerp(Vector3(0.1, -0.105, -0.34), k)
		_r = _r.lerp(Vector3(-0.32, -0.18, 0.05), k)
		vista.position = _p + lobby.balanco() * 0.6
		vista.rotation = _r
		vista.visible = not lobby.third and not lobby.stunned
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
		n.transform = Transform3D(Basis.from_euler(Vector3(-0.35, PI, 0)).scaled(Vector3.ONE * 1.35), Vector3(0.14, 0.2, -0.3 * t._fundo(Vector3(0.05, 0.2, -0.2)) - 0.1))
		var x := n.global_transform
		var lado := -1.0
		if dono == 0 and vista != null and vista.visible:
			x = vista.global_transform
			lado = 1.0
		var o := x.basis.orthonormalized()
		t.agarra(1, x * Vector3(0.04 * lado, -0.034, -0.014 * lado), o * Vector3(-0.55 * lado, 0.85, -0.1 * lado), o * Vector3(0, 0, lado), POSE)
