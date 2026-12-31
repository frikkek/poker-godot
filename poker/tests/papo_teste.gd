## Conversa por voz no salão: chama uma vez e continua sem repetir o nome; o bicho para, vira e olha; xinga de volta;
## toca e para o piano; nomes em inglês. Uso: --headless --path poker res://tests/papo_teste.tscn
extends Node
var falhas := 0
var sc: Node
var ditas: Array = []


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	falhas += 0 if c else 1


func fala(t: String, s := 1.4) -> void:
	Settings.ouvido.ouvi.emit(t)
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	Settings.bot_voice = 0
	Settings.talk_level = 2
	Settings.idioma = "pt"
	sc = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(sc)
	while sc.casa._grade == null:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	var pl: Node3D = sc.player
	pl.position = Vector3(0, 0.05, 2.8)
	var a: Node3D = sc.npcs[0]
	var b: Node3D = sc.npcs[1]
	var Banco := preload("res://scripts/banco_falas.gd")
	for n in sc.npcs:   # os outros longe
		n._larga_tudo("parado", 90.0)
		n.global_position = Vector3(14, 0.05, 3)
		n.target = n.global_position
	for n in [a, b]:
		n.global_position = sc.casa.solto(pl.position + Vector3(1.6 if n == a else -1.2, 0, 0.8))
		n.intent = "passear"   # andando para longe
		n._arrived = false
		n.target = Vector3(6, 0, 6)
		n._stay = 60.0
	var nome: String = Banco.NOMES[a.look][0]
	await fala(nome, 0.3)
	var onde: Vector3 = a.global_position
	await get_tree().create_timer(1.5).timeout
	ok(a.intent == "papo" and a.global_position.distance_to(onde) < 0.15, "chamei %s: parou para ouvir" % nome)
	var olha: Vector3 = -a.toon.global_basis.z
	ok(olha.dot((pl.global_position - a.global_position).normalized()) > 0.85, "virou para mim")
	ok(b.intent != "papo", "o outro seguiu a vida dele")
	await fala("tudo bem com você", 1.6)
	ok(a._say.text != "" and a.intent == "papo", "continua sem repetir o nome: “%s”" % a._say.text)
	await fala("conta uma piada", 1.6)
	var primeira: String = a._say.text
	await fala("manda outra", 1.6)
	var piadas: Array = Banco.RESPOSTAS.piada + Banco.PROPRIAS.get(a.look, {}).get("piada", [])
	ok(primeira in piadas and a._say.text in piadas and primeira != a._say.text, "o mesmo bicho contou duas piadas diferentes")
	await fala("vai tomar no cu", 1.6)
	ok(a._say.text in Banco.REVIDES[a.look] + Banco.PROPRIAS.get(a.look, {}).get("xinga", []) + Banco.RESPOSTAS.xinga, "xinguei, xingou de volta: “%s”" % a._say.text)
	await fala("me segue", 0.4)
	ok(a.intent == "seguir" and b.intent != "seguir", "me segue, sem o nome: é com ele")
	await fala("para", 0.4)
	ok(a.intent == "parado" and a.lider == null, "para: parou")
	await fala("dança comigo", 0.4)
	ok(a.toon.emote in a.Toon.DANCES, "dança")
	await fala("para de dançar", 0.4)
	ok(a.toon.emote == "", "para de dançar: parou")
	b._larga_tudo("parado", 60.0)
	b.global_position = sc.casa.solto(pl.position + Vector3(-3, 0, 0.8))
	b.target = b.global_position
	await fala(str(Banco.NOMES[b.look][0]) + " vem cá", 0.4)
	ok(b._mandado, "chamei o outro: a conversa passou para ele")
	var g: Dictionary = sc.casa.programas.filter(func(x): return x.tipo == "piano")[0]
	if is_instance_valid(g.get("quem")):
		g.quem._larga_tudo("parado", 60.0)
	await fala(nome + ", toca piano", 0.4)
	ok(a.prog.get("tipo", "") == "piano", "toca piano")
	a.global_position = Vector3(g.alvo.x, 0.05, g.alvo.z)
	for k in 40:
		if not a.toon.sitting:
			await get_tree().create_timer(0.1).timeout
	ok(a.toon.sitting, "sentou no piano")
	pl.position = a.global_position + Vector3(0.9, 0.05, 0.9)
	await fala(nome + ", para de tocar", 0.6)
	ok(a.prog.is_empty() and not a.toon.sitting, "para de tocar: largou o piano")
	Settings.idioma = "en"
	await fala(str(preload("res://scripts/banco_en.gd").NOMES[a.look][0]) + ", follow me", 0.4)
	ok(a.intent == "seguir", "em inglês: follow me")
	Settings.idioma = "pt"
	pl.position = Vector3(-16, 0.05, -9.8)
	print("PAPO: %d falhas" % falhas)
	get_tree().quit(1 if falhas else 0)
