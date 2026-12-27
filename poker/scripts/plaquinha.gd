## Plaquinha de madeira com texto pequeno: pendurada, na parede ou apoiada. Troca os letreiros que flutuavam no ar.
extends RefCounted


## Tamanho em metros. A frente é +Z; dois_lados repete o texto atrás; corrente > 0 pendura por duas correntinhas.
static func nova(texto: String, letra := 0.075, dois_lados := false, corrente := 0.0, tinta := Color(1, 0.86, 0.5), largura := 0.0) -> Node3D:
	var n := Node3D.new()
	var fonte: Font = preload("res://scripts/ui/ui_theme.gd").title_font()
	var px := letra / 64.0
	texto = preload("res://scripts/idioma.gd").t(texto)
	var tam := fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, -1, 64) * px
	var l := maxf(largura, tam.x + letra * 1.3)
	var a := maxf(letra * 1.75, tam.y * 0.92 + letra * 0.55)
	_caixa(n, Vector3(l + letra * 0.28, a + letra * 0.28, 0.022), Vector3.ZERO, Color(0.17, 0.09, 0.045), 0.55)
	_caixa(n, Vector3(l, a, 0.03), Vector3.ZERO, Color(0.33, 0.185, 0.09), 0.7)
	for z in ([1.0, -1.0] if dois_lados else [1.0]):
		var t := Label3D.new()
		t.name = "Texto" if z > 0.0 else "Verso"
		t.text = texto
		t.font = fonte
		t.font_size = 64
		t.pixel_size = px
		t.outline_size = 10
		t.outline_modulate = Color(0.1, 0.05, 0.02)
		t.modulate = tinta
		t.shaded = true
		t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		t.position.z = 0.0165 * z
		t.rotation.y = 0.0 if z > 0.0 else PI
		n.add_child(t)
		for x in [-1.0, 1.0]:   # parafusinhos
			_caixa(n, Vector3(0.012, 0.012, 0.006), Vector3(x * (l / 2 - 0.02), a / 2 - 0.02, 0.016 * z), Color(0.8, 0.65, 0.3), 0.3, 0.8)
	if corrente > 0.0:
		for x in [-1.0, 1.0]:
			_caixa(n, Vector3(0.007, corrente, 0.007), Vector3(x * l * 0.4, a / 2 + corrente / 2, 0), Color(0.75, 0.6, 0.3), 0.35, 0.8)
	return n


static func _caixa(pai: Node3D, tam: Vector3, em: Vector3, cor: Color, rugoso: float, metal := 0.0) -> void:
	var b := BoxMesh.new()
	b.size = tam
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugoso
	m.metallic = metal
	b.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.position = em
	pai.add_child(mi)
