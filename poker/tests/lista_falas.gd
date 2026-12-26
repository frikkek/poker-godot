## Escreve num .json tudo o que cada bicho pode dizer (para ferramentas/gravar_falas.py).
## Uso: Godot --headless --path poker res://tests/lista_falas.tscn -- <saida.json>
extends Node


func _ready() -> void:
	var out := {}
	var todas: Dictionary = load("res://scripts/characters.gd").todas()
	for id in todas:
		var l := {}
		for t in todas[id]:
			var c := str(t).strip_edges()
			for ch in ["*", "_", "~", "\""]:
				c = c.replace(ch, "")
			if c != "":
				l[c.md5_text().substr(0, 12)] = c
		out[id] = l
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out, " "))
	get_tree().quit()
