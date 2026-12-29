## Acertos de tiro: as cápsulas estão em cima do boneco? Compara com a malha e mede o tempo. res://tests/alvo_teste.tscn -- [<png>] --teste
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Alvo := preload("res://scripts/arena/arena_alvo.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ruins := 0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.4
	add_child(cam)
	cam.look_at_from_position(Vector3(6.0, 2.2, -6), Vector3(6.0, 2.2, 0))
	cam.add_child(DirectionalLight3D.new())
	var k := 0
	for c in Chars.LIST:
		var t := Toon.new()
		t.standing = true
		t.pose_idle = false
		t.setup(c, 1)
		t.scale = Vector3.ONE * 1.25
		t.position = Vector3((k % 9) * 1.5, (k / 9) * 1.7 - 0.2, 0)
		k += 1
		add_child(t)
		for f in 12:
			await get_tree().process_frame
		var caps := Alvo.capsulas(t)
		var p := t.global_position
		var de := p + Vector3(0, 0, -5)
		var cab := Alvo.bate(caps, de + Vector3(0, 1.17, 0), p + Vector3(0, 1.17, 5))
		var tr := Alvo.bate(caps, de + Vector3(0, 0.62, 0), p + Vector3(0, 0.62, 5))
		var longe := Alvo.bate(caps, de + Vector3(0.6, 0.8, 0), p + Vector3(0.6, 0.8, 5))
		var ok: bool = not cab.is_empty() and cab[2] and not tr.is_empty() and not tr[2] and longe.is_empty()
		print("%-14s cabeça y %.2f  %s" % [c.id, (caps[0][0] as Vector3).y - p.y, "ok" if ok else "RUIM cab %s tronco %s longe %s" % [cab, tr, longe]])
		ruins += 0 if ok else 1
		if a.size() > 0 and a[0].ends_with(".png"):
			for q in caps:
				var m := MeshInstance3D.new()
				var cm := CapsuleMesh.new()
				cm.radius = q[2]
				cm.height = (q[0] as Vector3).distance_to(q[1]) + 2.0 * q[2]
				m.mesh = cm
				var mt := StandardMaterial3D.new()
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.albedo_color = Color(1, 0, 0, 0.4) if q[3] else Color(0, 0.4, 1, 0.4)
				mt.no_depth_test = true
				m.material_override = mt
				add_child(m)
				var y: Vector3 = ((q[1] as Vector3) - q[0]).normalized()
				var x: Vector3 = y.cross(Vector3(0.3, 0.2, 1)).normalized()
				m.global_transform = Transform3D(Basis(x, y, x.cross(y)), ((q[0] as Vector3) + q[1]) * 0.5)
		if k == 1:
			var ms := Time.get_ticks_usec()
			for n in 200:
				Alvo.capsulas(t)
			var m2 := Time.get_ticks_usec()
			for n in 2000:
				Alvo.bate(caps, de + Vector3(0, 0.62, 0), p + Vector3(0, 0.62, 5))
			print("montar %.0f us, cada raio %.1f us" % [(m2 - ms) / 200.0, (Time.get_ticks_usec() - m2) / 2000.0])
	print("alvo_teste: %d ruins" % ruins)
	if a.size() > 0 and a[0].ends_with(".png"):
		get_window().size = Vector2i(1800, 720)
		for f in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
