extends "res://scripts/lobby.gd"
## Filmadora, televisão e fotos por mensagem. Precisa de janela (a imagem vem da placa de vídeo):
## --position -4000,-4000 --audio-driver Dummy --path poker res://tests/filma_teste.tscn -- grava <png> | host | Ana
## "host" e "Ana" juntas: a Ana grava, manda para a televisão e os dois assistem; o host manda uma foto para ela.
var falhas := 0
var modo := ""


func ok(c: bool, t: String) -> void:
	printerr("[%s] %s%s" % [modo, "OK  " if c else "FALHOU ", t])
	falhas += 0 if c else 1


func ate(c: Callable, secs: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		if c.call():
			return true
		await get_tree().process_frame
	return false


func _ready() -> void:
	modo = OS.get_cmdline_user_args()[0]
	Settings.player_name = modo
	if modo == "host" and Net.mode == Net.Mode.SOLO:
		Net.host()
	elif modo == "Ana" and Net.mode == Net.Mode.SOLO:
		await get_tree().create_timer(3.0).timeout
		Net.join("127.0.0.1")
		await Net.joined
	await super()
	_roda.call_deferred()


func _foto(n: String) -> void:
	if OS.get_cmdline_user_args().size() > 1:
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].replace(".png", n + ".png"))


func _grava(secs: float) -> String:
	player.position = Vector3(0, 0.05, 2.8)
	yaw = 0.0
	pitch = -0.05
	_equip("filmadora")
	await get_tree().create_timer(0.8).timeout
	filma.grava()
	await get_tree().create_timer(0.3).timeout
	_play_at(Sfx.get_sound("gongo"), player.global_position, 0.0, 0.0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		yaw += 0.006
		await get_tree().process_frame
	if modo == "grava" and OS.get_cmdline_user_args().size() > 1:
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1])
	printerr("para ", Time.get_ticks_msec(), " tempo ", filma.tempo)
	filma.para()
	await ate(func(): return filma.ultimo != "", 10.0)
	return filma.ultimo


func _confere(a: String, secs: float) -> void:
	var l = preload("res://scripts/clipe.gd").Leitor.new()
	ok(l.abre(a), "o clipe abre: %s" % a)
	printerr("   %.1f s, %d quadros, %d amostras a %d Hz, %.1f MB" % [l.dura(), l.imagens.size(), l.amostras, l.taxa, FileAccess.get_size(a) / 1048576.0])
	ok(absf(l.dura() - secs) < 0.8, "duração certa (pedi %.1f s)" % secs)
	ok(absf(l.dura() - float(l.amostras) / l.taxa) < 0.15, "som e imagem do mesmo tamanho")
	var cheios: int = l.imagens.filter(func(q): return q[1] > 0).size()
	ok(cheios > l.imagens.size() * 0.75, "quadros de verdade: %d de %d" % [cheios, l.imagens.size()])
	var img: Image = l.quadro(l.imagens.size() / 2)
	ok(img != null and img.get_size() == Vector2i(854, 480), "854x480")
	var soma := 0.0
	for k in 60:
		soma += img.get_pixel(randi() % 854, randi() % 480).get_luminance()
	ok(soma / 60 > 0.02, "a imagem não é preta (%.2f)" % (soma / 60))


func _roda() -> void:
	printerr("começou ", Time.get_ticks_msec())
	match modo:
		"zoom":   # -- zoom <png>: amplia de verdade (um ponto a x do meio vai para z*x), sem pulo, e fica digital depois de 5x
			player.position = Vector3(0, 0.05, 2.8)
			_equip("filmadora")
			await get_tree().create_timer(0.6).timeout
			var meio: Vector2 = Vector2(filma.vp.size) / 2.0
			for z in [1.0, 2.0, 5.0, 10.0, 15.0]:
				filma._zoom_quer = z
				var maior := 0.0
				var antes: float = filma.zoom
				while filma.zoom != z:
					await get_tree().process_frame
					maior = maxf(maior, filma.zoom / antes)
					antes = filma.zoom
				await get_tree().create_timer(0.2).timeout
				var c: Camera3D = filma.cam
				var p: Vector3 = c.global_transform * Vector3(0.05, 0, -4)
				var d: float = (c.unproject_position(p) - meio).length() / (meio.y * 0.05 / (4.0 * tan(deg_to_rad(29.0))))
				ok(absf(d - z) < 0.02 * z, "%.0fx amplia %.2f vezes; passo maior %.3f; pontos do sensor %.1f" % [z, d, maior, filma.vp.scaling_3d_scale])
				filma.visor.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].replace(".png", "_%d.png" % int(z)))
			get_tree().quit()
		"grava":
			var a := await _grava(4.0)
			await _confere(a, 4.0)
			_equip("")
			player.position = Vector3(15.2, 0.05, 3.0)
			yaw = 0.0
			pitch = 0.0
			casa.tv_clipes.abre()
			ok(casa.tv_clipes.clipes().has(a), "aparece na lista da televisão")
			await get_tree().create_timer(0.3).timeout
			if OS.get_cmdline_user_args().size() > 1:
				get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].replace(".png", "_lista.png"))
			casa.tv_clipes.fecha()
			# tira a fita da filmadora, guarda na mochila, pega de novo e põe no videocassete
			_equip("filmadora")
			filma.ultimo = a
			await get_tree().create_timer(0.3).timeout
			filma.tira_fita()
			await get_tree().create_timer(1.6).timeout
			ok(item == "fita" and fita.arquivo == a and "fita" in Settings.bolsa, "a fita saiu da câmera e está na mão")
			_foto("_mao")
			_toggle_view()
			await get_tree().create_timer(0.5).timeout
			_foto("_mao3")
			_poe_vista(0)
			_equip("")
			_equip("fita")
			player.position = Vector3(17.25, 0.05, 1.7)
			yaw = 0.0
			pitch = -0.45
			await get_tree().create_timer(0.7).timeout
			ok(_option().get("hint", "") == "[F] Colocar a fita", "o videocassete pede a fita: %s" % _option().get("hint", ""))
			_option().act.call()
			for k in 5:
				await get_tree().create_timer(0.24).timeout
				_foto("_poe%d" % k)
			ok(item == "" and not "fita" in Settings.bolsa, "a fita entrou")
			player.position = Vector3(15.2, 0.05, 3.0)
			pitch = 0.0
			await get_tree().create_timer(1.8).timeout
			ok(casa.tv_clipes.fase == "passa" and casa.tv_clipes._tex != null, "passando na televisão")
			if OS.get_cmdline_user_args().size() > 1:
				get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].replace(".png", "_tv.png"))
			ok(await ate(func(): return casa.tv_clipes.fase == "", 6.0), "acabou e desligou sozinha")
			player.position = Vector3(17.25, 0.05, 1.7)
			pitch = -0.45
			await get_tree().create_timer(1.0).timeout
			_foto("_saiu")
			ok(_option().get("hint", "") == "[F] Pegar a fita", "a fita ficou para fora: %s" % _option().get("hint", ""))
			_option().act.call()
			ok(item == "fita" and fita.arquivo == a, "peguei a fita de volta")
			_equip("celular")
			cel._vai("fotos")
		"host":
			ok(await ate(func(): return remotes.size() == 1, 25.0), "a Ana entrou")
			ok(await ate(func(): return remotes.values()[0].get("item", "") == "filmadora#1", 15.0), "vejo a Ana gravando (luz acesa)")
			ok(await ate(func(): return casa.tv_clipes.fase == "recebe", 15.0), "a televisão avisou que vem vídeo")
			var t0 := Time.get_ticks_msec()
			ok(await ate(func(): return casa.tv_clipes.fase == "passa", 60.0), "chegou e começou em %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
			ok(await ate(func(): return Array(DirAccess.get_files_at(Settings.fotos.pasta_de("Recebidos"))).any(func(f: String) -> bool: return f.ends_with(".avi") and Time.get_unix_time_from_system() - FileAccess.get_modified_time(Settings.fotos.pasta_de("Recebidos").path_join(f)) < 20), 15.0), "ficou salvo em Recebidos")
			var img := Image.create(400, 440, false, Image.FORMAT_RGB8)
			img.fill(Color.CORAL)
			var f := ProjectSettings.globalize_path("user://teste_arquivos/Fotos/por-caria_teste.png")
			img.save_png(f)
			var c := "p%d" % remotes.keys()[0]
			cel.manda_foto(c, f)
			ok(await ate(func(): return cel.mensagens[c].back()[3] >= 1.0, 10.0), "foto entregue")
			await get_tree().create_timer(3.0).timeout
		"Ana":
			ok(await ate(func(): return remotes.size() == 1, 15.0), "vejo o host")
			await get_tree().create_timer(1.0).timeout
			var a := await _grava(4.0)
			casa.tv_clipes.passa(a)
			ok(casa.tv_clipes.fase in ["aperta", "manda"], "mandando para todos")
			var t1 := Time.get_ticks_msec()
			ok(await ate(func(): return casa.tv_clipes.fase == "manda", 20.0), "cópia leve feita em %.1f s" % ((Time.get_ticks_msec() - t1) / 1000.0))
			ok(await ate(func(): return casa.tv_clipes.fase == "passa", 60.0), "todos têm: começou")
			ok(await ate(func(): return cel.mensagens.get("p1", []).size() == 1 and cel.mensagens.p1[0].size() == 4, 12.0), "recebi a foto do host")
			ok(FileAccess.file_exists(cel.mensagens.p1[0][2]) if cel.mensagens.has("p1") else false, "a foto está no disco")
			await get_tree().create_timer(2.0).timeout   # (o "recebi" ainda está a caminho do host)
	printerr("FILMA: %d falhas" % falhas)
	Net.leave()
	get_tree().quit()
