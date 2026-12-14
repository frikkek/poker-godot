## Móveis do Blender usados dentro dos jogos de mesa (tools/blender_modelos.py e tools/blender_jogos.py):
## cadeira estofada, pé torneado, perna torneada e taco. Os materiais ganham textura (materiais.gd).
extends RefCounted

const Mat := preload("res://scripts/materiais.gd")


static func model(name: String) -> Node3D:
	var path := "res://assets/models/%s.glb" % name
	if not ResourceLoader.exists(path):
		return null
	var n := (load(path) as PackedScene).instantiate() as Node3D
	Mat.apply_to(n)
	return n


## Cadeira estofada do salão no lugar (o encosto fica atrás, em +Z do lugar).
static func chair(seat: Node3D) -> bool:
	var c := model("cadeira")
	if c == null:
		return false
	c.rotation.y = PI
	c.scale = Vector3.ONE * 0.96   # assento a ~0,45 m, como as cadeiras antigas
	seat.add_child(c)
	return true


## Pé torneado no centro da mesa (altura até o tampo; largura = diâmetro da base).
static func pedestal(parent: Node3D, height: float, width: float, pos := Vector3.ZERO) -> bool:
	var p := model("pe_mesa")
	if p == null:
		return false
	p.scale = Vector3(width, height, width)
	p.position = pos
	parent.add_child(p)
	return true


## Perna torneada (mesa quadrada, sinuca).
static func leg(parent: Node3D, height: float, width: float, pos: Vector3) -> bool:
	var p := model("perna")
	if p == null:
		return false
	p.scale = Vector3(width, height, width)
	p.position = pos
	parent.add_child(p)
	return true


## Couro acolchoado na borda da mesa.
static func leather(mi: MeshInstance3D, c := Color(0.2, 0.08, 0.04)) -> void:
	mi.material_override = Mat.leather(c)
