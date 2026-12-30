## Móveis do Blender usados dentro dos jogos de mesa (tools/blender_mobilia.py, blender_estofados.py e blender_jogos.py):
## cadeira estofada, pé torneado, perna torneada e taco. Os materiais ganham textura (materiais.gd).
extends RefCounted

const Mat := preload("res://scripts/materiais.gd")


static func model(name: String) -> Node3D:
	var path := "res://assets/models/%s.glb" % name
	if not ResourceLoader.exists(path):
		return null
	var n := (load(path) as PackedScene).instantiate() as Node3D
	Mat.apply_to(n)
	if name == "sinuca_mesa":   # dentro da caçapa é escuro de verdade: nenhuma luz bate no fundo
		var escuro := StandardMaterial3D.new()
		escuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		escuro.albedo_color = Color(0.012, 0.008, 0.007)
		escuro.cull_mode = BaseMaterial3D.CULL_DISABLED
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).mesh.surface_get_material(i)
				if m != null and m.resource_name == "cacapa":
					(mi as MeshInstance3D).set_surface_override_material(i, escuro)
	return n


## Cadeira estofada do salão no lugar (o encosto fica atrás, em +Z do lugar).
static func chair(seat: Node3D, modelo := "cadeira") -> bool:
	var c := model(modelo)
	if c == null:
		return false
	c.rotation.y = PI
	c.position.z = 0.055   # o quadril fica um pouco à frente do meio (tools/blender_cadeiras.py)
	seat.add_child(c)
	return true


## Mesa modelada com o pano a "era" metros: abaixa (ou sobe) para a altura do jogo, com os pés no chão.
static func na_altura(m: Node3D, y: float, era := 0.76) -> Node3D:
	if m != null:
		m.scale.y *= y / era
	return m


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
