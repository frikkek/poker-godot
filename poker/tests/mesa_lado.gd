## Encaixe na mesa: joga um pouco e fotografa quem está sentado, de lado e de frente. Mede ombro, cotovelo e tampo.
## Uso (com janela): res://tests/mesa_lado.tscn -- <main|blackjack|domino|roulette|cartada|donos|pavio> <png base> --teste
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[0])
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	for k in 5:
		sc._add_bot()
	if sc.has_method("_start_match"):
		sc._start_match()
	elif sc.has_method("_deal"):
		sc._deal()
	await get_tree().create_timer(7.0).timeout
	var vivos: Array = []
	for t in sc.toons:
		if t != null and is_instance_valid(t) and t.is_visible_in_tree() and not t.mesa.is_empty() and not t.nos_olhos:
			vivos.append(t)
	var cam := Camera3D.new()
	cam.fov = 38
	vivos[0].get_parent().add_child(cam)
	var n := 0
	for t in vivos.slice(0, 2):
		var f: Vector3 = -t.global_basis.orthonormalized().z
		var l: Vector3 = f.cross(Vector3.UP)
		var o: Vector3 = t.global_position
		var ta: float = float(t.mesa.y)
		print("LADO %s %s ombro %.2f tampo %.2f braco %.2f/%.2f dobra %.2f" % [a[0], t.look.id, t.ombro_mundo(1).y, ta, t._arms[0].f, t._arms[1].f, t._debruca])
		for v in 2:
			cam.global_position = o + Vector3(0, 1.0, 0) + (l * 2.3 + f * 0.5 if v == 0 else f * 1.9 + l * 0.9 + Vector3(0, 0.45, 0))
			cam.look_at(o + f * 0.25 + Vector3(0, 0.72, 0))
			for k in 4:
				cam.current = true
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s%d.png" % [a[1], n])
			n += 1
	get_tree().quit()
