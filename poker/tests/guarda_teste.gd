## Pega e guarda cada aparelho sem trocar de roupa: procura material apagado em uso. res://tests/guarda_teste.tscn --teste
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	for c in ["cel dorme", "cel ja", "cel so vista", "cel so mao", "cel troca", "film dorme", "film ja", "film troca"]:
		print("CASO ", c)
		var o: Node = L.cel if c.begins_with("cel") else L.filma
		for k in 3:
			if c.ends_with("so mao"):
				o.pega(0, "26262c", false) if o == L.cel else o.pega(0)
				await get_tree().create_timer(0.2).timeout
				o.guarda(0)
			elif c.ends_with("so vista"):
				o.mostra(true)
				o.guarda(0)
				await get_tree().create_timer(0.2).timeout
				o.mostra(false)
			elif c.ends_with("troca"):
				L._equip("celular" if o == L.cel else "filmadora")
				await get_tree().create_timer(0.3).timeout
				L._veste()
			else:
				o.mostra(true)
				if c.ends_with("dorme"):
					await get_tree().create_timer(0.3).timeout
				o.mostra(false)
			_dois(L)
			await get_tree().create_timer(0.15).timeout
		L._equip("")
		await get_tree().create_timer(0.2).timeout
	for it in ["pistola", "escopeta", "violao", "keytar", "bateria", "sax", "flauta", "ocarina", "escaleta", "livro", "fita", "taco", "celular", "filmadora"]:
		L._equip(it)
		await get_tree().create_timer(0.25).timeout
		_dois(L)
		L._veste()
		await get_tree().create_timer(0.1).timeout
	for g in ["main", "domino", "blackjack", "roulette", "cartada", "sinuca", "pavio", "donos", "arena"]:
		var f := "res://scenes/%s.tscn" % g
		if ResourceLoader.exists(f):
			var n: Node = load(f).instantiate()
			add_child(n)
			await get_tree().create_timer(1.0).timeout
			_dois(n)
			n.queue_free()
			await get_tree().create_timer(0.2).timeout
	print("GUARDA: fim")
	get_tree().quit(0)


var _ditos := {}

## Peças com os dois materiais ao mesmo tempo (o que derruba a placa quando a peça some).
func _dois(raiz: Node) -> void:
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override == null:
			continue
		for i in mi.get_surface_override_material_count():
			if mi.get_surface_override_material(i) != null:
				var q := str(raiz.get_path_to(mi)).get_slice("/", 0) + " … " + str(mi.get_parent().name) + "/" + str(mi.name) + " " + mi.mesh.resource_path.get_file()
				if not _ditos.has(q):
					_ditos[q] = true
					print("DOIS MATERIAIS ", q)
				break
