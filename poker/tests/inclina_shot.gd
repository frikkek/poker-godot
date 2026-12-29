## Espiar de lado (Q/E) em foto GRANDE: cada bicho em pé, esquerda, direita, agachado esquerda e direita; de frente e de costas.
## res://tests/inclina_shot.tscn -- <base.png> bicho,bicho [arma]     (com janela; uma foto por bicho)
extends Node3D

const Outro := preload("res://scripts/arena/arena_outro.gd")
const Chars := preload("res://scripts/characters.gd")
const Arma := preload("res://scripts/arena/arena_arma.gd")


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--teste")
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.56, 0.64)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 160, 0)
	add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(20, 20)
	add_child(chao)
	var cam := Camera3D.new()
	cam.fov = 28
	add_child(cam)
	for b: String in a[1].split(","):
		var folha := Image.create(5 * 480, 2 * 560, false, Image.FORMAT_RGB8)
		var t := Outro.Boneco.new()
		t.standing = true
		t.setup(Chars.by_id(b), 1)
		t.scale = Vector3.ONE * 1.25
		t.pose_idle = false
		add_child(t)
		var arma: Node3D = Arma.nova(t, a[2] if a.size() > 2 else "costureira")
		arma.set_process(false)
		t.set_process(false)
		var k := 0
		for p in [[0, 0], [-1, 0], [1, 0], [-1, 1], [1, 1]]:
			for f in 90:
				t.inclina = p[0]
				t.agacha = p[1]
				arma.mira = Vector3(0, 0, -1)
				arma.passo(1.0 / 60.0)
				t._process(1.0 / 60.0)
			for lado in 2:
				cam.position = Vector3(0.0, 0.8, -3.6 if lado == 0 else 3.6)
				cam.look_at(Vector3(0, 0.72, 0))
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				var h := im.get_height()
				var w := h * 480 / 560
				im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, h))
				im.resize(480, 560, Image.INTERPOLATE_LANCZOS)
				folha.blit_rect(im, Rect2i(0, 0, 480, 560), Vector2i(k * 480, lado * 560))
			k += 1
		folha.save_png(a[0].replace(".png", "_%s.png" % b))
		t.queue_free()
		await get_tree().process_frame
	get_tree().quit()
