## Caderno de conversas: anota no salão, não anota no Pavio nem desligado. res://tests/caderno_teste.tscn --teste
extends Node
const Papo := preload("res://scripts/conversa.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	Settings.bichos_ouvem = true
	Settings.bot_voice = 0
	if FileAccess.file_exists(Papo.caderno()):
		DirAccess.remove_absolute(Papo.caderno())
	var n := [0, 0, 0]
	for k in 3:
		Settings.anota_papo = k != 0
		get_tree().change_scene_to_file("res://scenes/%s.tscn" % ["lobby", "lobby", "pavio"][k])
		await get_tree().scene_changed
		await get_tree().create_timer(2.5).timeout
		for f in ["Jubisco, tudo bem?", "Jubisco, me conta da sua bicicleta quântica"]:
			Settings.ouvido.ouvi.emit(f)
			await get_tree().create_timer(3.4).timeout
		n[k] = FileAccess.get_file_as_string(Papo.caderno()).split("\n", false).size() if FileAccess.file_exists(Papo.caderno()) else 0
	# fala solta e fala de amigo (com o nome dele, sem quebrar a linha)
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	await get_tree().create_timer(2.0).timeout
	var cena := get_tree().current_scene
	Papo.anota(cena, "a cadeira azul quebrou", ["", "", false, "", true])
	Net.nomes[77] = "Ana"
	Papo.anota_amigo(cena, ["oi loba\n| tudo bem", "tudobem", "loba", ""], 77)
	Papo.anota_amigo(cena, ["torto", 3], 77)
	await get_tree().create_timer(3.0).timeout
	var tudo := FileAccess.get_file_as_string(Papo.caderno())
	print("OK" if "Você: a cadeira azul quebrou | conversa solta" in tudo and "Ana: oi loba" in tudo and tudo.split("\n", false).size() == 4 else "FALHOU", " conversa solta e fala de amigo")
	print(FileAccess.get_file_as_string(Papo.caderno()))
	print("OK" if n[0] == 0 and n[1] == 2 and n[2] == 2 else "FALHOU", " linhas: desligado %d, salão %d, depois do Pavio %d" % n)
	get_tree().quit()
