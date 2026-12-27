## Carrega todos os scripts e cenas do jogo: erro de digitação aparece aqui, não na mão do jogador.
## Uso: --headless --path poker res://tests/carrega_tudo.tscn
extends Node


func _ready() -> void:
	var ruins: Array = []
	var n := 0
	var pastas := ["res://scripts", "res://scenes"]
	while not pastas.is_empty():
		var p: String = pastas.pop_back()
		for d in DirAccess.get_directories_at(p):
			pastas.append(p + "/" + d)
		for f in DirAccess.get_files_at(p):
			if f.get_extension() in ["gd", "tscn"]:
				n += 1
				var r: Resource = load(p + "/" + f)
				if r == null or (r is GDScript and not (r as GDScript).can_instantiate()):
					ruins.append(p + "/" + f)
	print("CARREGA: %d arquivos, %d com erro %s" % [n, ruins.size(), str(ruins)])
	get_tree().quit(0 if ruins.is_empty() else 1)
