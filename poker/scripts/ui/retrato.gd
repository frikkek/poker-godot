## Retrato do boneco para as listas: uma foto 3D do visual de verdade (chapéu, roupa, rosto desenhado), tirada uma vez e guardada.
## Bicho sem personalização usa a foto pronta de assets/icons/bicho_<id>.png (tests/retratos_bichos.tscn).
extends RefCounted

const Chars := preload("res://scripts/characters.gd")
const LADO := 384
static var _fotos := {}      # visual + rosto → ImageTexture
static var _tirando := {}    # visual + rosto → quem está esperando a foto


## Quadradinho com o retrato. rosto = PNG de quem é boneco palito desenhado (vazio = nenhum; null = o meu).
static func novo(visual: String, tam: int, rosto: Variant = PackedByteArray()) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(tam, tam)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var id := visual.get_slice("#", 0)
	var pronta := "res://assets/icons/bicho_%s.png" % id
	if ResourceLoader.exists(pronta):
		t.texture = load(pronta)
		if visual == id:
			return t
	var chave := visual + ("eu" if rosto == null else str(hash(rosto)))
	if id == "human" and rosto == null:
		chave += str(hash(Settings.load_face().get_data()))
	if _fotos.has(chave):
		t.texture = _fotos[chave]
	elif DisplayServer.get_name() != "headless":
		if _tirando.has(chave):
			_tirando[chave].append(weakref(t))
		else:
			_tirando[chave] = [weakref(t)]
			_tira(chave, visual, rosto)
	return t


static func _tira(chave: String, visual: String, rosto: Variant) -> void:
	var img := await foto(Chars.by_id(visual), rosto)
	if img != null:
		img.generate_mipmaps()
		if _fotos.size() > 60:
			_fotos.clear()
		_fotos[chave] = ImageTexture.create_from_image(img)
		for r: WeakRef in _tirando[chave]:
			var t: TextureRect = r.get_ref()
			if t != null:
				t.texture = _fotos[chave]
	_tirando.erase(chave)


## Fotografa a cabeça e os ombros num mundinho à parte, com fundo transparente (128 x 128).
static func foto(boneco: Dictionary, rosto: Variant = PackedByteArray(), so_cabeca := false) -> Image:
	var arv := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = Vector2i(LADO, LADO)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.62, 0.62, 0.68)
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.15
	cam.position = Vector3(0, 1.0, 5)
	vp.add_child(cam)
	var t: Node3D = preload("res://scripts/toon.gd").new()
	t.standing = true
	t.setup(boneco, 1)
	vp.add_child(t)
	t.smoke_from = Vector3.ZERO  # A fumaça não entra no recorte da cabeça.
	t.rotation.y = PI - (0.0 if so_cabeca else 0.3)
	await arv.process_frame   # a tela ainda pode estar se montando
	arv.root.add_child(vp)
	if t.face_quad != null:
		t.face_quad.material_override = Settings.rosto_mat(rosto)
	for _f in 25:   # deixa o corpo assentar na pose
		await arv.process_frame
	if so_cabeca:   # só o que está pendurado na cabeça (com chapéu e tudo)
		for g in t.find_children("*", "GeometryInstance3D", true, false):
			if not t.head.is_ancestor_of(g):
				g.layers = 0
		await arv.process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	if so_cabeca:
		var r := img.get_used_rect()
		var lado := maxi(maxi(r.size.x, r.size.y), 8)
		var so := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
		so.blit_rect(img, r, (Vector2i(lado, lado) - r.size) / 2)
		so.resize(96, 96, Image.INTERPOLATE_LANCZOS)
		return so
	var u := img.get_used_rect()   # corta a partir do alto da cabeça (ou do chapéu)
	var topo := maxi(u.position.y - 5, 0)
	var l := mini(int(LADO * 0.56), LADO - topo)
	var q := Image.create(l, l, false, Image.FORMAT_RGBA8)
	q.blit_rect(img, Rect2i((LADO - l) / 2, topo, l, l), Vector2i.ZERO)
	q.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	return q


## Só a mão direita e o antebraço, dedos para a esquerda pinçando (a ponta dos dedos fica a 9% da esquerda, no meio da altura).
static func mao(boneco: Dictionary) -> Image:
	var arv := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 256)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.62, 0.62, 0.68)
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 160, 0)
	vp.add_child(sun)
	var t: Node3D = preload("res://scripts/toon.gd").new()
	t.standing = true
	t.setup(boneco, 1)
	vp.add_child(t)
	var cam := Camera3D.new()   # de frente para o boneco: a direita dele aponta para a esquerda da foto
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.17
	vp.add_child(cam)
	await arv.process_frame
	arv.root.add_child(vp)
	await arv.process_frame
	var o: Vector3 = (t.arm_pivots[1] as Node3D).global_position
	var alvo := o + Vector3(0.24, 0.0, -0.06)
	cam.position = alvo + Vector3(-0.045, 0, -3)
	cam.rotation = Vector3(0, PI, 0)
	for _f in 30:
		t.agarra(1, alvo, Vector3.RIGHT, Vector3(0, -0.35, 1), [0.55, 0.6, 0.6, 0.65, 0.7, 0.75, 0.6, 0.45, 0.0])
		await arv.process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	for x in range(img.get_width() * 3 / 4, img.get_width()):   # a manga some aos poucos, sem corte seco
		var f := float(img.get_width() - x) / (img.get_width() / 4.0)
		for y in img.get_height():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				c.a *= f
				img.set_pixel(x, y, c)
	return img
