extends Node
## Roleta-russa e tiro ao alvo rodando de verdade: res://tests/minijogos_teste.tscn -- russa|alvo [foto.png]
var falhas := 0
var l: Node3D


func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


func foto(p: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(p)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Settings.salvar_fichas = false
	Settings.set_fichas(1000)
	l = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	for _i in 30:
		await get_tree().process_frame
	if a[0] == "russa":
		await _russa(a[1] if a.size() > 1 else "")
	else:
		await _alvo(a[1] if a.size() > 1 else "")
	print("RESULTADO %s: %d falhas" % [a[0], falhas])
	get_tree().quit(falhas)


func _russa(png: String) -> void:
	var r: Node3D = l.russa
	l.player.global_position = r.cadeiras[0].out
	l._toggle_sit(r.cadeiras[0])
	ok(r.meu() == 0, "sentei na mesa da roleta")
	r.pede("comeca")
	ok(r.fase == "chama", "chamou a mesa")
	Engine.time_scale = 4.0 if png == "" else 1.6
	for n in l.npcs:   # os convidados aparecem perto (o teste não espera a caminhada inteira)
		if not n.seat.is_empty() and n.seat.has("russa"):
			n.global_position = n.seat.out
	var vezes := 0
	var antes := -1
	var estouros := 0
	var fotos := 0
	for q in 5000:
		await get_tree().process_frame
		if r.fase == "vez" and r.vez != antes:
			antes = r.vez
			vezes += 1
		if r.fase == "vez" and r.minha_vez():
			if png != "" and fotos & 1 == 0 and r._t > 0.5:
				fotos |= 1
				await foto(png)
			if r._t > 1.2:
				r.pede("puxa")
		if png != "" and r.fase == "puxa" and r._t > 0.9 and r.quem[r.vez] < 0 and fotos & 2 == 0:
			fotos |= 2
			var c: Camera3D = l.camera
			var antes_c := c.transform
			c.top_level = true
			c.look_at_from_position(r.MESA + Vector3(2.0, 1.75, -1.7), r.MESA + Vector3(0, 0.75, 0))
			await foto(png.replace(".png", "_2.png"))
			c.top_level = false
			c.transform = antes_c
		if r.fase == "fim":
			break
	ok(vezes >= 2, "rodou a vez entre as cadeiras (%d)" % vezes)
	ok(r.fase == "fim", "acabou com um vencedor")
	ok(r.pote >= 100, "pote %d" % r.pote)
	ok(Settings.fichas == 950 or Settings.fichas == 950 + r.pote, "fichas certas (%d)" % Settings.fichas)
	for _i in 300:
		await get_tree().process_frame
		if r.fase == "espera":
			break
	ok(r.fase == "espera", "mesa livre de novo")


func _alvo(png: String) -> void:
	var t: Node3D = l.estande
	l.player.global_position = Vector3(-6, 0.05, 11.4)
	l.yaw = PI
	ok(t.opcao().has("act"), "a tecla F oferece o tiro ao alvo no balcão")
	t.comeca()
	ok(t.alvos.size() > 25, "%d alvos na rodada" % t.alvos.size())
	for i in t._bichos:
		l.npcs[i].global_position = l.npcs[i].target
	Engine.time_scale = 3.0
	var meus := 0
	var foto_ok := false
	while t.fase != "parado":
		await get_tree().process_frame
		if t.fase != "vai":
			continue
		if t.balas == 0:
			t.recarrega()
		if png != "" and not foto_ok and t.tempo > 12.0:
			foto_ok = true
			await foto(png)
		for k in t.alvos.size():
			var a: Dictionary = t.alvos[k]
			if k % 3 > 0 and l._gun_cd <= 0.0 and not a.morto and a.no != null and t.tempo > a.t + 0.5 and t.balas > 0 and t._recarga <= 0.0:
				var em: Vector3 = t._onde(a) + Vector3(0, t.MEIO[a.tipo][0], 0)
				var d: Vector3 = (em - l.camera.global_position).normalized()
				l.yaw = atan2(-d.x, -d.z)
				l.pitch = asin(d.y)
				l.cam_pivot.rotation = Vector3(l.pitch, l.yaw, 0)
				await get_tree().physics_frame
				var antes: int = t.pontos.get(1, 0)
				l._fire()
				if int(t.pontos.get(1, 0)) > antes:
					meus += 1
				break
	ok(meus >= 10, "acertei %d alvos mirando neles" % meus)
	ok(Settings.fichas > 1000, "pontos viraram fichas (%d)" % Settings.fichas)
	ok(t.pontos.keys().any(func(d): return d < 0), "os bichos também pontuaram")
