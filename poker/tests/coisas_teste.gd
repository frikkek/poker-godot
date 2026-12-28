extends "res://scripts/lobby.gd"
## Coisas pequenas: pegar, comer, beber, arremessar, quebrar, escorregar na casca e voltar ao lugar.
## Uso: --headless --path poker res://tests/coisas_teste.tscn   (com janela e "-- <base.png>": fotos)
var falhas := 0


func ok(c: bool, t: String) -> void:
	print("  OK  " if c else "FALHOU ", t)
	falhas += 0 if c else 1


func _ready() -> void:
	await super()
	_roda.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func olha(p: Vector3) -> void:
	var d := p - (player.global_position + Vector3(0, EYE + 0.1, 0))
	yaw = atan2(-d.x, -d.z)
	pitch = asin(d.normalized().y)


func vai_ate(id: String, dist: Vector3) -> void:
	var c: Vector3 = coisas.lista[id].corpo.global_position
	player.global_position = Vector3(c.x, 0.05, c.z) + dist
	player.velocity = Vector3.ZERO
	olha(c)
	await espera(0.4)


func acha(tipo: String) -> String:
	for id in coisas.lista:
		if coisas.lista[id].tipo == tipo and coisas.lista[id].estado == "casa":
			return id
	return ""


func foto(nome: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0].ends_with(".png"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_%s.png" % nome))


func _roda() -> void:
	await espera(1.5)
	for n in npcs:
		n.global_position = Vector3(-9, 0.05, 7)
	var m := acha("maca")
	await vai_ate(m, Vector3(0, 0, 1.25))
	var op: Dictionary = coisas.opcao()
	ok(not op.is_empty(), "a mira acha uma fruta: %s" % op.get("hint", ""))
	await foto("fruteira")
	coisas.pega(m)
	await espera(0.6)
	ok(held != null and coisas.minha == m, "peguei a maçã")
	await foto("mao")
	for k in 3:
		_drink()
		await espera(0.5)
		if k == 0:
			await foto("mordida")
		await espera(1.0)
	ok(held == null and coisas.lista[m].estado == "some", "comi inteira em três mordidas")
	var b := acha("banana")
	await vai_ate(b, Vector3(0, 0, 1.25))
	coisas.pega(b)
	for k in 3:
		await espera(1.4)
		_drink()
	await espera(1.0)
	ok(held != null and str(held.get_meta("coisa")) == "casca_banana", "a banana deixou a casca na mão")
	player.global_position = Vector3(0, 0.05, -4)
	yaw = 0.0
	pitch = -0.5
	await espera(0.3)
	coisas._solta(false)
	await espera(1.8)
	var c := ""
	for id in coisas.lista:
		if coisas.lista[id].tipo == "casca_banana":
			c = id
	ok(c != "" and coisas.lista[c].corpo.freeze and absf(coisas.lista[c].corpo.global_position.y) < 0.06, "a casca ficou no chão")
	olha(coisas.lista[c].corpo.global_position)
	await espera(0.3)
	await foto("casca")
	player.global_position = coisas.lista[c].corpo.global_position + Vector3(0, 0.03, 0.12)
	player.velocity = Vector3(0, 0, -2)
	coisas._escorrega()
	ok(stunned and not coisas.lista.has(c), "pisei e escorreguei")
	await espera(0.45)
	await foto("tombo")
	await espera(5.0)
	var u := acha("copo_uisque")
	await vai_ate(u, Vector3(0, 0, 1.3))
	await foto("mesinha")
	coisas.pega(u)
	await espera(0.4)
	player.global_position = Vector3(0, 0.05, 6.5)
	yaw = PI
	pitch = 0.0
	await espera(0.3)
	coisas.joga()
	for _q in 12:
		await espera(0.1)
		if OS.get_cmdline_user_args().has("ver"):
			print("   ", coisas.lista[u].estado, " ", coisas.lista[u].corpo.global_position, " v ", coisas.lista[u].corpo.linear_velocity.length())
	ok(coisas.lista[u].estado == "some", "o copo quebrou na parede")
	coisas.lista[u].volta = 0.1
	await espera(0.7)
	ok(coisas.lista[u].estado == "casa" and coisas.lista[u].corpo.visible, "e voltou para a mesa")
	coisas.na_mao("pelucia_urso")
	await espera(0.6)
	await foto("urso")
	coisas.joga()
	await espera(2.5)
	coisas.evento(["joga", 3], 5)
	coisas.evento(["para", "x", "maca"], 5)
	coisas.evento(["joga", "zz", "inventado", 0, 0, 0, 0, 0, 0, 0], 5)
	ok(not coisas.lista.has("zz"), "recado estragado não entra")
	print("RESULTADO: %d falhas" % falhas)
	get_tree().quit(falhas)
