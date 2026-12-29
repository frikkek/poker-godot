## Câmera do celular: visor ao vivo na telinha, zoom, selfie e galeria. Quem abre é o celular.gd (página "camera").
extends Node

const FORA := 1 << 10      # camada só do meu aparelho: a lente não enxerga o próprio celular
const TAM := Vector2i(480, 532)
const FOTO := Vector2i(1440, 1596)

var lobby: Node3D
var cel: Node
var ligada := false
var selfie := false
const Filma := preload("res://scripts/filmadora.gd")
var zoom := 1.0
var vp: SubViewport
var cam: Camera3D
var arquivos: Array = []      # galeria: caminhos, da mais nova para a mais velha
var _lidas := {}              # caminho → textura pequena
var _abre := 0.0


func setup(l: Node3D, c: Node) -> void:
	lobby = l
	cel = c


func liga(on: bool) -> void:
	if on == ligada:
		return
	ligada = on
	selfie = false
	zoom = 1.0
	if on:
		vp = SubViewport.new()
		vp.size = TAM
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = lobby.get_viewport().msaa_3d
		add_child(vp)
		vp.world_3d = lobby.get_world_3d()
		cam = Camera3D.new()
		cam.near = 0.05
		cam.cull_mask = 0xFFFFF & ~FORA
		vp.add_child(cam)
		_poe()
		cam.current = true
	else:
		vp.queue_free()
		vp = null
		lobby.toon.reto = false


## Botões do celular. true = usei.
func tecla(k: String) -> bool:
	match k:
		"cima": zoom = minf(zoom * 1.18, 5.0)
		"baixo": zoom = maxf(zoom / 1.18, 0.8)
		"esq", "dir": selfie = not selfie
		"ok": clica()
		_: return false
	return true


func _process(_d: float) -> void:
	if ligada:
		_poe()
		Filma.recorta(vp, maxf(1.0, zoom / 2.0))   # a lente do celular chega a 2x; depois é zoom digital


func _poe() -> void:
	var t: Node3D = lobby.toon
	t.reto = selfie
	var olho: Transform3D = lobby.camera.global_transform
	if selfie:   # a lente está no aparelho, virada para a cara
		var rosto: Vector3 = t.head.global_position + Vector3(0, 0.1, 0) if t.emote == "" else lobby.player.global_position + Vector3(0, lobby.EYE - 0.12, 0)   # dançando, a câmera não balança junto
		var b := Basis.from_euler(Vector3(lobby.pitch * 0.35, lobby.yaw, 0))
		cam.global_position = rosto + b * Vector3(-0.34, 0.24, -0.86)   # de cima e do outro lado do braço, para a mão não tapar a cara
		cam.look_at(rosto + b * Vector3(0.02, -0.02, 0))
		cam.fov = Filma.angulo(74.0, zoom)
		t.olhar_para(cam.global_position, 0.3)
	else:
		var frente := Basis.from_euler(Vector3(lobby.pitch, lobby.yaw, 0))
		var de: Vector3 = lobby.player.global_position + Vector3(0, lobby.EYE, 0) if lobby.third else olho.origin
		cam.global_transform = Transform3D(frente, de - frente.z * 0.52)
		cam.fov = Filma.angulo(68.0, zoom)


func clica() -> void:
	if Settings.fotos.ocupada or not ligada:
		return
	Net.lobby_event_send("foto", [])
	pose()
	await get_tree().create_timer(0.35).timeout   # dá tempo de a turma fazer pose
	if not ligada:
		return
	var some: Array = get_tree().get_nodes_in_group("rotulo").filter(func(n): return n.visible)
	for n in some:
		n.visible = false
	var v2 := SubViewport.new()   # outra tela, grande, só para esta foto: o visor não pisca
	v2.size = FOTO
	v2.msaa_3d = vp.msaa_3d
	Filma.recorta(v2, maxf(1.0, zoom / 2.0))
	v2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v2)
	v2.world_3d = lobby.get_world_3d()
	var c2 := cam.duplicate() as Camera3D
	v2.add_child(c2)
	c2.global_transform = cam.global_transform
	c2.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := v2.get_texture().get_image()
	v2.queue_free()
	for n in some:
		if is_instance_valid(n):
			n.visible = true
	await Settings.fotos.guarda(img)


## Quem está na frente e perto olha para a câmera e faz pose.
func pose() -> void:
	for n in lobby.npcs:
		var d: Vector3 = n.global_position + Vector3(0, 1.1, 0) - cam.global_position
		if n.down or n.toon.emote == "dormir" or d.length() > 6.0 or (-cam.global_basis.z).angle_to(d) > 0.75:
			continue
		n.toon.olhar_para(cam.global_position, 2.5)
		if not n.toon.sitting and n.toon.emote == "" and n.toon.carry == null:
			n.toon.play_emote(["joinha", "acenar", "comemorar", "palmas"].pick_random())


# ---------------------------------------------------------------- galeria

func le_galeria() -> void:
	arquivos.clear()
	var dirs := [Settings.fotos.pasta(), Settings.fotos.pasta_de("Fotos"), Settings.fotos.pasta_de("Recebidos"), OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("POR-CARIA")]
	for k in dirs.size():
		if dirs.find(dirs[k]) != k or not DirAccess.dir_exists_absolute(dirs[k]) or (k == 3 and Settings.teste()):
			continue
		for a in DirAccess.get_files_at(dirs[k]):
			if a.ends_with(".png") and (a.begins_with("por-caria_") or a.begins_with("foto_")):
				arquivos.append(dirs[k].path_join(a))
	arquivos.sort_custom(func(a, b): return a.get_file().substr(a.get_file().find("_")) > b.get_file().substr(b.get_file().find("_")))


func figura(k: int) -> Texture2D:
	return figura_de(arquivos[k]) if k >= 0 and k < arquivos.size() else null


func figura_de(a: String) -> Texture2D:
	if not _lidas.has(a):
		var img := Image.load_from_file(a)
		if img == null or img.is_empty():
			return null
		img.resize(480, maxi(1, 480 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
		_lidas[a] = ImageTexture.create_from_image(img)
		if _lidas.size() > 12:
			_lidas.erase(_lidas.keys()[0])
	return _lidas[a]
