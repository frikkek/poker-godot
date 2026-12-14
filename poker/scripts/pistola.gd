## Pistola de pólvora: revólver cartoon próprio (modelo do Blender). O cano aponta para -Z;
## o nó "Boca" fica na saída do tiro.
extends RefCounted


static func make() -> Node3D:
	var g := Node3D.new()
	g.name = "Pistola"
	# revólver cartoon modelado no Blender (tools/blender_revolver.py): peças "Tambor" e "Cao" animam no tiro
	var model := (load("res://assets/models/revolver.glb") as PackedScene).instantiate() as Node3D
	model.name = "Revolver"
	g.add_child(model)
	var mouth := Node3D.new()
	mouth.name = "Boca"
	mouth.position = Vector3(0, 0.03, -0.23)
	g.add_child(mouth)
	return g


## Animação do tiro: o tambor gira uma câmara (1/6 de volta) e o cão bate.
static func fire_anim(g: Node3D) -> void:
	var drum := g.find_child("Tambor", true, false) as Node3D
	if drum != null:
		var tw := drum.create_tween()
		tw.tween_property(drum, "rotation:z", drum.rotation.z + TAU / 6.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var hammer := g.find_child("Cao", true, false) as Node3D
	if hammer != null:
		var base := hammer.rotation.x
		var t2 := hammer.create_tween()
		t2.tween_property(hammer, "rotation:x", base - 0.6, 0.04)
		t2.tween_property(hammer, "rotation:x", base, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var body := g.get_node_or_null("Revolver") as Node3D
	if body != null:   # o revólver todo dá uma esticadinha de desenho
		var t3 := body.create_tween()
		t3.tween_property(body, "scale", Vector3(0.9, 1.1, 1.18), 0.05)
		t3.tween_property(body, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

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
