## Figurinhas das peças do Personalizar: fotos prontas, uma folha por bicho (assets/miniaturas/<bicho>.webp + mapa.json).
## Refazer depois de mudar corpo, roupa ou chapéu: tests/miniaturas.tscn. Peça sem foto pronta é fotografada uma vez, uma de cada vez, e guardada.
extends RefCounted

const Chars := preload("res://scripts/characters.gd")
const Roupas := preload("res://scripts/roupas.gd")
const LADO := 112
const COLUNAS := 12
const PASTA := "res://assets/miniaturas/"
const CAMPOS := ["hat", "rosto", "boca", "pescoco", "costas", "roupa", "casaco", "estampa", "calcado", "barra"]
static var _mapa := {}
static var _leu := false
static var _folhas := {}
static var _fotos := {}
static var _fila: Array = []
static var _rodando := false


static func vista(campo: String) -> String:
	if campo == "manguito":
		return "manguito"
	return "cabeca" if campo in ["hat", "rosto", "boca", "cabelo"] else ("costas" if campo == "costas" else ("pes" if campo in ["calcado", "barra"] else "corpo"))


## O boneco que aparece na figura: o bicho só com aquela peça.
static func visual(id: String, campo: String, v: String) -> String:
	var d := {"id": id, "hat": "nada" if campo in ["rosto", "boca"] else ""}
	d[campo] = v
	return Chars.key_of(d)


## Põe a figura no botão (na hora, se já existe).
static func poe(b: Button, id: String, campo: String, v: String) -> void:
	if not _leu:
		_leu = true
		if FileAccess.file_exists(PASTA + "mapa.json"):
			_mapa = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "mapa.json"))
	var k := campo + ":" + v
	if id != "human" and _mapa.has(k) and ResourceLoader.exists(PASTA + id + ".webp"):
		if not _folhas.has(id):
			_folhas.clear()   # só a do bicho atual fica na memória
			_folhas[id] = load(PASTA + id + ".webp")
		var a := AtlasTexture.new()
		a.atlas = _folhas[id]
		var i := int(_mapa[k])
		a.region = Rect2(i % COLUNAS * LADO, i / COLUNAS * LADO, LADO, LADO)
		b.icon = a
		return
	var chave := id + "|" + k + (str(hash(Settings.load_face().get_data())) if id == "human" else "")
	if _fotos.has(chave):
		b.icon = _fotos[chave]
	elif DisplayServer.get_name() != "headless":
		b.icon = _vazia()
		_fila.append([chave, visual(id, campo, v), vista(campo), weakref(b)])
		if not _rodando:
			_roda()


static func _vazia() -> Texture2D:
	if not _fotos.has(""):
		var im := Image.create(LADO, LADO, false, Image.FORMAT_RGB8)
		im.fill(Color(0.8, 0.74, 0.63))
		_fotos[""] = ImageTexture.create_from_image(im)
	return _fotos[""]


static func _roda() -> void:
	_rodando = true
	var arv := Engine.get_main_loop() as SceneTree
	while not _fila.is_empty():
		var q: Array = _fila.pop_front()
		if q[3].get_ref() == null:   # a aba já fechou
			continue
		if not _fotos.has(q[0]):
			var vp := cabine(q[1], q[2])
			await arv.process_frame   # na abertura da tela a raiz está ocupada: a cabine não entrava e a foto saía preta
			arv.root.add_child(vp)
			for _f in 8:
				await arv.process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			for _k in 60:   # com o jogo ainda carregando, a foto saía preta (o quadrinho "Você")
				if im != null and im.get_pixel(2, 2).get_luminance() > 0.2:
					break
				await arv.process_frame
				await RenderingServer.frame_post_draw
				im = vp.get_texture().get_image()
			_fotos[q[0]] = ImageTexture.create_from_image(im)
			vp.queue_free()
		var b: Button = q[3].get_ref()
		if b != null:
			b.icon = _fotos[q[0]]
	_rodando = false


## O mundinho da foto: fundo, luz, boneco e câmera.
static func cabine(chave: String, view: String) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(LADO, LADO)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.8, 0.74, 0.63)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 160, 0)
	vp.add_child(sun)
	var t: Node3D = preload("res://scripts/toon.gd").new()
	t.standing = true
	t.setup(Chars.by_id(chave), 1)
	vp.add_child(t)
	t.smoke_from = Vector3.ZERO  # A fumaça não faz parte do recorte do retrato.
	t.rotation.y = PI + 0.4 if view == "costas" else -0.3
	if t.face_quad != null:
		t.face_quad.material_override = Settings.rosto_mat(null)
	var cam := Camera3D.new()
	vp.add_child(cam)
	if view == "manguito":
		t.rotation.y = 0.0
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 0.41
		cam.look_at_from_position(Vector3(0.22, 0.56, -2.0), Vector3(0.22, 0.56, 0))
		return vp
	var y: float = {"cabeca": 1.01, "corpo": 0.52, "costas": 0.62, "pes": 0.17}[view]
	cam.fov = 30
	cam.look_at_from_position(Vector3(0, y + 0.03, {"cabeca": -1.68, "corpo": -1.55, "costas": -1.7, "pes": -0.95}[view]), Vector3(0, y, 0))
	return vp
