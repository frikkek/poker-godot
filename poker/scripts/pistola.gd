## Pistola de pólvora (desenho próprio, estilo cartoon): cano curto com boca de sino,
## cabo vermelho de madeira, anéis de latão. O cano aponta para -Z; o nó "Boca" fica na saída do tiro.
extends RefCounted


static func make() -> Node3D:
	var g := Node3D.new()
	g.name = "Pistola"
	var steel := _m(Color(0.16, 0.18, 0.24), 0.35, 0.8)
	var brass := _m(Color(0.95, 0.7, 0.25), 0.3, 1.0)
	var grip := _m(Color(0.75, 0.15, 0.1), 0.5)
	# cano
	_cyl(g, 0.019, 0.019, 0.2, Vector3(0, 0.025, -0.09), steel)
	# boca de sino (bem exagerada)
	_cyl(g, 0.048, 0.02, 0.07, Vector3(0, 0.025, -0.22), brass).name = "Sino"
	# anéis de latão
	for z in [-0.02, -0.1, -0.16]:
		_cyl(g, 0.024, 0.024, 0.012, Vector3(0, 0.025, z), brass)
	# corpo, cão (martelo) e gatilho
	_box(g, Vector3(0.04, 0.05, 0.07), Vector3(0, 0.02, 0.03), steel)
	_box(g, Vector3(0.012, 0.035, 0.02), Vector3(0, 0.055, 0.06), brass, Vector3(-0.5, 0, 0))
	_box(g, Vector3(0.008, 0.03, 0.008), Vector3(0, -0.015, 0.02), brass)
	# cabo curvado
	_box(g, Vector3(0.036, 0.1, 0.05), Vector3(0, -0.045, 0.075), grip, Vector3(0.45, 0, 0))
	var knob := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.028
	sm.height = 0.05
	knob.mesh = sm
	knob.material_override = brass
	knob.position = Vector3(0, -0.095, 0.1)
	g.add_child(knob)
	var mouth := Node3D.new()
	mouth.name = "Boca"
	mouth.position = Vector3(0, 0.025, -0.26)
	g.add_child(mouth)
	return g


static func _m(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _cyl(p: Node3D, top: float, bottom: float, h: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top      # rodado: "top" fica para a frente (-Z)
	cm.bottom_radius = bottom
	cm.height = h
	mi.mesh = cm
	mi.material_override = m
	mi.rotation.x = -PI / 2
	mi.position = pos
	p.add_child(mi)
	return mi


static func _box(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
