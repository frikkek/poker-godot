## Mede todos os bichos em pé na escala padrão: olhos, ombro, quadril, largura do tronco, alcance do braço, cabeça. Uso: --headless res://tests/corpo_medidas.tscn
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
func _ready() -> void:
	var ids: Array = []
	for c in Chars.LIST:
		if not c.get("classico", false): ids.append(c.id)
	print("bicho       olhos ombro quadr pe    larg  braco cab_y cab_r")
	for id in ids:
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(id), 1)
		t.scale = Vector3.ONE * 1.25
		add_child(t)
		await get_tree().create_timer(0.25).timeout
		var pe: float = (t.knee_pivots[0] as Node3D).to_global(Vector3(0, -t.PERNA, 0)).y
		var bra: float = ((t._arms[0].elbow as Vector3).length() + (t._arms[0].hand as Vector3).length()) * 1.25
		var cx := AABB()
		var pri := true
		for m in t.head_fx.find_children("*", "MeshInstance3D", true, false):
			if m.visible and str(m.name).begins_with("Cabeca"):
				var a: AABB = m.global_transform * m.get_aabb()
				cx = a if pri else cx.merge(a)
				pri = false
		print("%-11s %.2f  %.2f  %.2f  %.2f  %.2f  %.2f  %.2f  %.2f" % [id, t.olhos_mundo().y, t.ombro_mundo(1).y, (t.leg_pivots[0] as Node3D).global_position.y, pe, absf(t._shoulder[0].x) * 2.5, bra, cx.get_center().y, minf(cx.size.x, cx.size.z) / 2])
		t.queue_free()
	get_tree().quit()
