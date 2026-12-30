## Deitar no Alt na arena: câmera, precisão, rastejar, teto baixo, pular levanta e o que os amigos veem.
## Uso: res://tests/deita_teste.tscn --teste -- [<png>]  (com janela para a foto)
extends Node
const Outro := preload("res://scripts/arena/arena_outro.gd")
var falhas := 0
var j: Node3D


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	falhas += 0 if c else 1


func espera(s: float) -> void:
	for k in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func alt() -> void:
	j.teste.deita = true
	await espera(0.1)
	j.teste.deita = false


func _ready() -> void:
	Settings.player_name = "Teste"
	Settings.bot_voice = 0
	load("res://scripts/arena/arena_main.gd").mapa_de_teste = load("res://tests/arena_partida.gd").provisorio
	var m: Node3D = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	m._regra("mapa", "caixas")
	m._regra("bichos", 2)
	m.comeca()
	j = m.jogador
	for k in 900:
		await get_tree().physics_frame
		if j.vivo and m.R.fase == "jogo":
			break
	j.teste = {"anda": Vector2.ZERO, "corre": false, "agacha": false, "pula": false, "deita": false, "inclina": 0.0}
	j.vivo = true
	await espera(1.0)
	var alto: float = j.camera.global_position.y - j.global_position.y
	var abre: float = j.abertura()
	await alt()
	await espera(0.7)
	var baixo: float = j.camera.global_position.y - j.global_position.y
	ok(j.deitado > 0.99 and baixo < 0.6 and baixo > 0.25, "deita: olhos de %.2f para %.2f m" % [alto, baixo])
	ok(j.abertura() < abre * 0.5, "mais certeiro: %.2f para %.2f graus" % [abre, j.abertura()])
	var e: Array = j.estado(0)
	ok(int(e[6]) & 16 == 16, "os amigos recebem que deitou")
	var caps: Array = load("res://scripts/arena/arena_alvo.gd").capsulas(j.toon)
	var topo := 0.0
	for c in caps:
		topo = maxf(topo, maxf(c[0].y, c[1].y) + float(c[2]) - j.global_position.y)
	ok(topo < 0.95, "o alvo do tiro deitou junto: topo em %.2f m" % topo)
	var de: Vector3 = j.global_position
	j.teste.anda = Vector2(0, -1)
	await espera(1.0)
	var andou := Vector2(j.global_position.x - de.x, j.global_position.z - de.z).length()
	ok(andou > 0.2 and andou < 1.3, "rasteja: %.2f m em 1 s" % andou)
	j.teste.anda = Vector2.ZERO
	var args := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--teste")
	if not args.is_empty():   # a minha visão deitado: reto, para cima, para baixo e mirando
		j.global_position = Vector3(0, 0.05, 0)
		var fotos: Array[Image] = []
		for q in [[0.0, 0.0], [0.4, 0.0], [-0.5, 0.0], [0.0, 1.0]]:
			j.pitch = q[0]
			j.teste.mira = q[1] > 0.5
			await espera(0.7)
			j.pitch = q[0]
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.resize(960, 540)
			fotos.append(im)
		var tudo := Image.create(1920, 1080, false, fotos[0].get_format())
		for k in 4:
			tudo.blit_rect(fotos[k], Rect2i(0, 0, 960, 540), Vector2i(k % 2 * 960, k / 2 * 540))
		tudo.save_png(args[0])
		j.pitch = 0.0
		j.teste.mira = false
	var teto := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(3, 0.1, 3)
	teto.add_child(cs)
	m.add_child(teto)
	teto.global_position = j.global_position + Vector3(0, 0.85, 0)
	await espera(0.2)
	await alt()
	await espera(0.7)
	ok(j.deitado > 0.99, "não levanta debaixo de teto baixo")
	teto.queue_free()
	await espera(0.7)
	ok(j.deitado < 0.01, "saiu o teto: levanta")
	await alt()
	await espera(0.6)
	j.teste.pula = true
	await espera(0.1)
	j.teste.pula = false
	await espera(0.6)
	ok(j.deitado < 0.01 and not j.quer_deitar, "espaço levanta")
	print("DEITA: ", falhas, " falhas")
	get_tree().quit(1 if falhas > 0 else 0)
