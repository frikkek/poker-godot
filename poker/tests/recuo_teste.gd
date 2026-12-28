## Recuo das armas: a bala sai onde a mira está, a mira segue o caminho da arma, dá para segurar com o mouse e ela volta sozinha.
## res://tests/recuo_teste.tscn -- [<desenho.png>]   (o desenho mostra o caminho de cada arma)
extends Node

const Main := preload("res://scripts/arena/arena_main.gd")
const Dados := preload("res://scripts/arena/arena_armas.gd")
const Partida := preload("res://tests/arena_partida.gd")
var ruim := 0
var tiros: Array = []


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x.ends_with(".png"))
	Main.mapa_de_teste = Partida.provisorio
	var m: Node3D = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(0.1).timeout
	m._regra("bichos", 0)
	m.R.fase = "jogo"
	m.R.tempo = 900.0
	var j: Node3D = m.jogador
	m._nasceu(1, j.global_position, 0.0, "fuzil", 1)
	await get_tree().create_timer(0.3).timeout
	j.set_process(false)
	j.set_physics_process(false)
	j.atirou.connect(func(_t, _de, d, _r): tiros.append(d))
	var im := Image.create(1500, 420, false, Image.FORMAT_RGB8)
	im.fill(Color(0.1, 0.1, 0.13))
	var col := 0
	for q in ["pistola", "costureira", "escopeta", "fuzil", "olheiro"]:
		var dado: Dictionary = Dados.ARMAS[q]
		var alto := 0.0
		for segura: bool in [false, true]:
			j.nasce(j.global_position, 0.0, q)
			j.atual = q
			j.pente[q] = dado.pente
			j.arma.troca(q)
			j.teste = {"mira": true}
			for f in 60:
				j._process(1.0 / 60.0)
			tiros.clear()
			var maior := 0.0
			for f in int(float(dado.cad) * int(dado.pente) * 60.0) + 2:
				j._segurando = false
				j.teste["atira"] = int(j.pente[q]) > 0
				j._process(1.0 / 60.0)
				if segura:   # mão perfeita: puxa o mouse o tanto que a mira subiu
					var g: Vector2 = j._segura_recuo(-Vector2(deg_to_rad(j._coice.x), deg_to_rad(j._coice.y)))
					j.yaw += g.x
					j.pitch += g.y
				var d: Vector3 = -j.camera.global_basis.z
				maior = maxf(maior, rad_to_deg(asin(d.y)))
			if not segura:
				alto = maior
				for k in tiros.size():
					var g := Vector2(rad_to_deg(atan2(-tiros[k].x, -tiros[k].z)), rad_to_deg(asin(tiros[k].y)))
					var c := Vector2i(150 + col * 300 - int(g.x * 34.0), 380 - int(g.y * 34.0))
					im.fill_rect(Rect2i(c - Vector2i(4, 4), Vector2i(9, 9)), Color.from_hsv(0.33 - 0.33 * k / maxf(1, tiros.size()), 0.8, 1.0))
			else:
				_ve(maior < alto * 0.45 + 0.3, "%s: segurando a mira fica baixa (%.1f contra %.1f graus)" % [q, maior, alto])
			j.teste = {"mira": true}
			for f in 90:
				j._process(1.0 / 60.0)
			_ve(absf(j.pitch) < 0.01 and j._coice.length() < 0.15, "%s: a mira volta (olhar %.3f, recuo %.2f)" % [q, j.pitch, j._coice.length()])
		_ve(alto > 1.0 and tiros.size() == int(dado.pente), "%s: %d tiros, sobe %.1f graus" % [q, tiros.size(), alto])
		_ve(float(dado.abre[1]) <= 0.5 or int(dado.bagos) > 1, "%s: mirando, o tiro vai onde a mira está (%.2f graus de folga)" % [q, dado.abre[1]])
		col += 1
	if not a.is_empty():
		im.save_png(a[0])
	print("RECUO: ", "OK" if ruim == 0 else "FALHOU %d" % ruim)
	get_tree().quit(ruim)


func _ve(c: bool, t: String) -> void:
	print("ok      " if c else "FALHOU  ", t)
	ruim += 0 if c else 1
