## A mesa oval da roleta, sem a roda que gira: usada no jogo (roulette_main.gd) e no salão (lobby.gd, já com uma roda parada).
## A madeira, o couro e o latão vêm do Blender (tools/blender_salao.py); o pano fica aqui para ter a cor escolhida nas Opções.
extends RefCounted

const Moveis := preload("res://scripts/moveis.gd")
const Y := 0.64
const RX := 1.5
const RZ := 1.05
const RODA := Vector3(0, Y, -0.42)
const CELL := 0.094
const PANO := Vector2(-7.0 * CELL, 0.135)


static func monta(pai: Node3D, feltro: Color, com_roda := false) -> void:
	pai.add_child(Moveis.model("roleta_mesa"))
	var disco := CylinderMesh.new()
	disco.top_radius = 1.0
	disco.bottom_radius = 1.0
	disco.height = 0.04
	disco.radial_segments = 96
	var f := MeshInstance3D.new()
	f.mesh = disco
	f.material_override = Moveis.Mat.felt(feltro)
	f.scale = Vector3(RX * 0.965, 1, RZ * 0.965)
	f.position = Vector3(0, Y - 0.02, 0)
	pai.add_child(f)
	# pano de apostas pintado no feltro (as fichas ficam em cima das casas)
	var tex: Texture2D = preload("res://assets/sala/pano_roleta.png")
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width(), tex.get_height()) / 128.0 * CELL
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var p := MeshInstance3D.new()
	p.mesh = q
	p.material_override = m
	p.rotation.x = -PI / 2
	p.position = Vector3(PANO.x + 7.0 * CELL, Y + 0.0015, PANO.y + 2.3 * CELL)
	pai.add_child(p)
	for s in [-1, 1]:   # bandejas de fichas da crupiê
		var b := Moveis.model("roleta_fichas")
		b.position = Vector3(s * 0.78, Y, -0.42)
		b.rotation.y = s * 0.35
		pai.add_child(b)
	if com_roda:
		for n in ["roleta_cuba", "roleta_disco"]:
			var r := Moveis.model(n)
			r.position = RODA
			pai.add_child(r)
