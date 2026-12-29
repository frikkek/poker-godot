extends Node3D
## Mede até onde o queixo de cada bicho desce sem o peito ou o pescoço aparecer dentro da boca e grava scripts/bocas.gd.
## Rodar depois de mexer em cabeça, boca ou corpo: --headless --path poker res://tests/mede_bocas.tscn
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Silhueta := preload("res://scripts/silhueta.gd")

func _ready() -> void:
	var linhas: Array[String] = []
	for c: Dictionary in Chars.LIST:
		var t: Node3D = Toon.new()
		t.standing = true
		add_child(t)
		t.setup(Chars.by_id(c.id), 1)
		await get_tree().process_frame
		t.set_process(false)
		if t.queixo == null:
			t.queue_free()
			continue
		var me: Mesh = t.queixo.mesh
		var dentro: Array = [[], []]   # chão da boca e língua
		var pele: Array = [[], []]
		for s in me.get_surface_count():
			var nome := (me.surface_get_material(s) as BaseMaterial3D).resource_name
			var alvo: Array = dentro if nome in ["boca", "lingua"] else pele
			var v: PackedVector3Array = me.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var f: PackedVector3Array = me.surface_get_blend_shape_arrays(s)[t._forma_boca][Mesh.ARRAY_VERTEX]
			for k in range(0, v.size(), 1 if alvo == dentro else 3):
				var d := f[k] - v[k]
				if d.length() > 0.012:
					alvo[0].append(v[k])
					alvo[1].append(d)
		var melhor := 0.3
		var fundo := 0.0
		for passo in 15:
			var lim := 1.28 - passo * 0.07
			t._abre = 1.0
			t._grito = 1.0
			t._t = 0.0
			t._aplica_boca()
			var sobe: float = minf(t._quanto_sobe() + maxf(0.0, 1.28 - lim) * 0.5, 0.8)
			t._cabeca.rotation.x = sobe
			t._cabeca.position = t._cabeca_pos + t.DOBRA - Basis(Vector3.RIGHT, sobe) * t.DOBRA
			var x: Transform3D = (t.chest as Node3D).global_transform.affine_inverse() * t.queixo.global_transform
			x = t.chest.transform * x
			var a := _entra(t, dentro, lim, x)
			var b := _entra(t, pele, lim, x)
			if passo == 0:
				fundo = a
			melhor = lim
			if a < -0.004 and b < 0.02:
				break
		linhas.append('"%s": %.2f' % [c.id, melhor])
		print("%-11s limite %.2f  (aberta toda, o peito entrava %.0f mm)" % [c.id, melhor, fundo * 1000.0])
		t.queue_free()
	var f := FileAccess.open("res://scripts/bocas.gd", FileAccess.WRITE)
	f.store_string("## Até onde o queixo de cada bicho desce (1 = boca toda aberta) sem entrar no pescoço nem na roupa. Gerado por tests/mede_bocas.tscn.\nconst LIMITE := {%s}\n" % ", ".join(linhas))
	f.close()
	get_tree().quit()


## Quanto (m) o ponto mais fundo entrou no tronco/pescoço. Negativo = folga.
func _entra(t: Node3D, p: Array, q: float, x: Transform3D) -> float:
	var pior := -1.0
	for k in (p[0] as Array).size():
		var w: Vector3 = x * ((p[0][k] as Vector3) + (p[1][k] as Vector3) * q)
		if w.y > 0.36:
			continue
		var m := Silhueta.em(t.species(), clampf(w.y, 0.0, 0.36))
		var e := Vector2(m.x * t._grosso.x, (m.y if w.z < 0.0 else m.z) * t._grosso.z)
		var d := Vector2(w.x, w.z)
		pior = maxf(pior, (1.0 - (d / e).length()) * minf(e.x, e.y))
	return pior
