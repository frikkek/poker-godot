## Sombra leve dos bonecos: cada malha de várias cores (corpo, cabeça, rabo, pano) ganha uma gêmea de uma peça só, sem cor e sem
## contorno, que só existe para a sombra. A placa desenha a sombra do bicho em 4 ou 5 pedaços em vez de 60. Miudeza não faz sombra.
extends RefCounted

const MIUDO := 0.14          # metros: menor que isso a sombra nem aparece
static var _prontas := {}    # malha do modelo → malha da sombra
static var _espera := {}     # malha sendo montada → quem está esperando
static var _mat: StandardMaterial3D


static func junta(raiz: Node3D) -> void:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(Engine.get_main_loop() as SceneTree).root.tree_exiting.connect(func() -> void:   # fechando o jogo: solta tudo antes da placa
			_prontas.clear()
			_mat = null)
	for m: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		if (m.global_basis.get_scale() * m.mesh.get_aabb().size).length() < MIUDO and m.skin == null:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		if not m.mesh is ArrayMesh:
			continue
		var ch := m.mesh.resource_path
		if ch == "":   # pano feito na hora: pequeno, monta já
			_poe(m, _gemea(m.mesh))
		elif _prontas.has(ch):
			_poe(m, _prontas[ch])
		elif _espera.has(ch):
			_espera[ch].append(m)
		else:   # em outro núcleo, para a entrada não engasgar; até chegar, vale a sombra de sempre
			_espera[ch] = [m]
			WorkerThreadPool.add_task(_monta.bind(m.mesh, ch), false, "sombra")


static func _monta(malha: ArrayMesh, ch: String) -> void:
	var g := _gemea(malha)
	(func() -> void:
		_prontas[ch] = g
		for m in _espera[ch]:
			if is_instance_valid(m):
				_poe(m, g)
		_espera.erase(ch)).call_deferred()


static func _poe(m: MeshInstance3D, g: ArrayMesh) -> void:
	if g == null or not m.is_inside_tree() or m.has_node("SombraLeve"):
		return
	var s := MeshInstance3D.new()
	s.name = "SombraLeve"
	s.mesh = g
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	s.layers = m.layers
	s.custom_aabb = m.custom_aabb
	s.skin = m.skin
	m.add_child(s)
	if m.skin != null:
		var sk := m.get_node_or_null(m.skeleton)
		if sk != null:
			s.skeleton = s.get_path_to(sk)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _gemea(malha: ArrayMesh) -> ArrayMesh:
	var ch := malha.resource_path
	var t0 := Time.get_ticks_usec()
	var v := PackedVector3Array()
	var o := PackedInt32Array()
	var p := PackedFloat32Array()
	var ix := PackedInt32Array()
	var oito := false
	var pele := 0
	for k in malha.get_surface_count():
		if malha.surface_get_primitive_type(k) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		var a := malha.surface_get_arrays(k)
		var vk: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var base := v.size()
		v.append_array(vk)
		if a[Mesh.ARRAY_BONES] != null:
			pele += 1
			o.append_array(a[Mesh.ARRAY_BONES])
			p.append_array(PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS]))
			oito = oito or malha.surface_get_format(k) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS != 0
		if a[Mesh.ARRAY_INDEX] == null:
			for q in vk.size():
				ix.append(base + q)
		else:
			for q: int in a[Mesh.ARRAY_INDEX]:
				ix.append(base + q)
	if pele != 0 and (pele != malha.get_surface_count() or o.size() != v.size() * (8 if oito else 4)):
		return null
	var s: Array = []
	s.resize(Mesh.ARRAY_MAX)
	s[Mesh.ARRAY_VERTEX] = v
	s[Mesh.ARRAY_INDEX] = ix
	if pele != 0:
		s[Mesh.ARRAY_BONES] = o
		s[Mesh.ARRAY_WEIGHTS] = p
	if ch != "" and ix.size() > 6000:   # sombra não precisa de detalhe: junta os pontos repetidos e fica com um quarto dos triângulos
		var st := SurfaceTool.new()
		st.create_from_arrays(s)
		if oito:
			st.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS)
		st.index()
		s = st.commit_to_arrays()
		var menos := st.generate_lod(0.004, ix.size() / 4)
		if menos.size() > 0:
			s[Mesh.ARRAY_INDEX] = menos
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if oito else 0)
	r.surface_set_material(0, _mat)
	if ch != "":
		if "--ver-sombra" in OS.get_cmdline_user_args():
			print("sombra ", ch.get_file(), " ", ix.size() / 3, " > ", (s[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, " tri  ", (Time.get_ticks_usec() - t0) / 1000, " ms")
	return r
