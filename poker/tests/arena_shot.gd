## Fotos da arena, várias numa folha só. Precisa de janela:
## --position -4000,-4000 --audio-driver Dummy --resolution 1280x800 res://tests/arena_shot.tscn -- --shot <png> maos [arma,arma] [olhos|fora|rec|tudo]
##   ... -- --shot <png> jogo [mapa]   (a partida andando: tela, bichos, efeitos)
##   ... -- --shot <png> espera [mapa]
##   ... -- --shot x acha <arma> <direita|esquerda|pente>   (--headless serve: procura a pegada em que nenhum dedo entra na malha)
## --headless --fixed-fps 60 ... -- --shot x maos pistola,escopeta giro   (movimento relativo, limite de 1 mm)
## "maos" também mede: diz quantos milímetros cada osso de dedo entra na malha da arma.
extends Node

const Main := preload("res://scripts/arena/arena_main.gd")
const Partida := preload("res://tests/arena_partida.gd")
var m: Node3D
var fotos: Array[Image] = []
var falha_giro := false


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var png: String = a[a.find("--shot") + 1]
	var modo: String = a[a.find("--shot") + 2]
	var resto := a.slice(a.find("--shot") + 3)
	if modo in ["maos", "acha", "raras"] or not ResourceLoader.exists(Main.MAPA) or "caixas" in resto:
		Main.mapa_de_teste = Partida.provisorio
	m = load("res://scenes/arena.tscn").instantiate()
	var original := Settings.character
	if modo == "maos" and resto.size() >= 3 and resto[1] == "giro":
		Settings.character = resto[2]
	add_child(m)
	Settings.character = original
	await _q(5)
	if modo == "dupla":
		await _dupla()
		if not fotos.is_empty():
			_folha(2).save_png(png)
	elif modo == "espera":
		if not resto.is_empty():
			m._regra("mapa", resto[0])
		await _q(40)
		_guarda().save_png(png)
	elif modo == "raras":
		await _raras(resto)
		_folha(8).save_png(png)
	elif modo == "acha":
		await _acha(resto)
	elif modo == "jogo":
		await _jogo(resto)
		_folha(2).save_png(png)
	else:
		await _maos(resto)
		if not fotos.is_empty():
			_folha(4 if fotos.size() > 6 else mini(3, fotos.size())).save_png(png)
	get_tree().quit(1 if falha_giro else 0)


func _verifica(ok: bool, texto: String) -> void:
	print("DUPLA ", "OK " if ok else "FALHA ", texto)
	if not ok:
		falha_giro = true


func _dupla() -> void:
	m._regra("modo", "ondas")
	m._regra("bichos", 0)
	m._regra("mapa", "ossos")
	m._pedido(1, "classe", ["pistoleiro"])
	var f: Dictionary = m.R.gente[1]
	_verifica(f.classe == "pistoleiro", "seleção na espera")
	m.comeca()
	await _q(75)
	m.O._pausa = 60.0
	var j: Node3D = m.jogador
	_verifica(j.vivo and j.arma._par != null and j.pente.get("pistola") == 12, "nasceu com 2 revólveres e 12 tiros")
	if not j.vivo or j.arma._par == null:
		return
	m._pedido(1, "classe", ["sobrevivente"])
	_verifica(f.classe == "pistoleiro", "classe bloqueada durante a partida")
	m.tela.visible = false
	for tipo in ["pistola", "grampeador"]:
		if tipo == "grampeador":
			m.O._arma_nova(1, f, tipo)
			await _q(36)
			_verifica(j.arma._par == null and j.toon.hold[0] == null, "grampeador em uma mão")
			var posto: int = m.O.postos.size()
			m.O.postos.append({"tipo": "forja", "p": m._olho_de(1)})
			f.dentes = 9000
			m.O.pedido(1, "z_compra", [posto, tipo])
			var saldo: int = f.dentes
			m.O.pedido(1, "z_compra", [posto, tipo])
			_verifica(saldo < 9000 and f.dentes == saldo and j.arma._par != null, "Forja sem compra repetida")
			m.O.postos.pop_back()
		await _q(30)
		var inicio: int = j.pente[tipo]
		_verifica(j.toon.hold[0] != null and j.toon.hold[1] != null, tipo + " nas duas mãos")
		if DisplayServer.get_name() != "headless":
			await _foto(Rect2(0, 0, 1, 1), Vector2i(640, 400))
		j._atira()
		var primeira: bool = j.arma._esquerda
		await _q(20)
		j._atira()
		_verifica(primeira != j.arma._esquerda and j.pente[tipo] == inicio - 2 and f.pente[tipo] == inicio - 2, tipo + " alterna e desconta")
		j.recarrega()
		await _q(200)
		_verifica(j.pente[tipo] == inicio and f.pente[tipo] == inicio, tipo + " recarga sincronizada")


func _q(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _guarda() -> Image:
	return get_viewport().get_texture().get_image()


func _folha(cols: int) -> Image:
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var lin := ceili(float(fotos.size()) / cols)
	var im := Image.create(w * cols, h * lin, false, Image.FORMAT_RGB8)
	for k in fotos.size():
		var f := fotos[k]
		f.convert(Image.FORMAT_RGB8)
		im.blit_rect(f, Rect2i(0, 0, w, h), Vector2i(k % cols * w, k / cols * h))
	return im


func _foto(corte: Rect2, lado: Vector2i) -> void:
	await RenderingServer.frame_post_draw
	var im := _guarda()
	var s := Vector2(im.get_size())
	im = im.get_region(Rect2i(corte.position * s, corte.size * s))
	im.resize(lado.x, lado.y, Image.INTERPOLATE_LANCZOS)
	fotos.append(im)


## Recargas raras, uma linha por truque: em cima pelos olhos, embaixo vista de fora. "raras [arma:truque,]"
func _raras(a: Array) -> void:
	m.tela.visible = false
	m._regra("bichos", 1)
	var bid: int = m.bichos.keys()[0]
	var o: Node3D = m.corpos[bid]
	m.bichos[bid].set_physics_process(false)
	var j: Node3D = m.jogador
	var cam := Camera3D.new()
	cam.fov = 42
	add_child(cam)
	for q: String in (Array(a[0].split(",")) if not a.is_empty() else ["pistola:1", "pistola:2", "escopeta:1", "fuzil:1", "costureira:1", "olheiro:1"]):
		var arma: String = q.get_slice(":", 0)
		var truque := int(q.get_slice(":", 1)) if ":" in q else 0
		var princ: String = arma if arma in Main.Dados.PRINCIPAIS + Main.Dados.DA_SORTE else "fuzil"
		m.R.fase = "jogo"
		m.R.tempo = 900.0
		m.R.gente[1].protegido = 999.0
		m._nasceu(1, Vector3(0, 0.02, 0), 0.0, princ, 1)
		m._nasceu(bid, Vector3(0, 0.02, -6), 0.0, princ, 1)
		j.pega(arma if arma != "bebe" else "pistola")
		o.arma.troca(arma if arma != "bebe" else "pistola")
		m.R.gente[bid].vivo = true
		await _q(60)
		var fora: Array = []
		cam.global_position = o.global_position + Vector3(-1.15, 1.1, -1.35)
		cam.look_at(o.global_position + Vector3(0, 0.78, -0.1))
		j.arma.sem = 2
		o.arma.sem = 1
		if arma == "bebe":   # "bebe:2" = a poção 2
			await _bebendo(j, o, cam, truque, fora)
			fotos.append_array(fora)
			continue
		j.arma.recarrega(2.4, truque)
		o.arma.recarrega(2.4, truque)
		for u in [0.1, 0.24, 0.34, 0.44, 0.52, 0.64, 0.74, 0.88]:
			for c: Node3D in [j, o]:
				c.arma.rec_dura = 2.4
			while j.arma.rec >= 0.0 and j.arma.rec < u:
				await _q(1)
			for c: Node3D in [j, o]:
				c.arma.rec_dura = 100000.0
			j.camera.make_current()
			await _q(8)
			await _foto(Rect2(0.2, 0.2, 0.7, 0.8), Vector2i(480, 343))
			cam.make_current()
			m.mapa.visible = false
			await _q(2)
			await _foto(Rect2(0.15, 0.1, 0.7, 0.8), Vector2i(480, 343))
			fora.append(fotos.pop_back())
			m.mapa.visible = true
			j.camera.make_current()
		fotos.append_array(fora)
		j.arma.cancela()
		o.arma.cancela()


func _bebendo(j: Node3D, o: Node3D, cam: Camera3D, qual: int, fora: Array) -> void:
	var cor: Color = preload("res://scripts/arena/arena_ondas.gd").CORES.values()[qual % 4]
	j.arma.bebe(cor)
	o.arma.bebe(cor)
	for u in [0.1, 0.2, 0.26, 0.31, 0.46, 0.64, 0.8, 0.87]:
		while j.arma._bebe >= 0.0 and j.arma._bebe < u:
			await _q(1)
		for _k in 8:
			for c: Node3D in [j, o]:
				if c.arma._bebe >= 0.0:
					c.arma._bebe = u
			await _q(1)
		j.camera.make_current()
		await _q(1)
		await _foto(Rect2(0.2, 0.2, 0.7, 0.8), Vector2i(480, 343))
		cam.make_current()
		m.mapa.visible = false
		await _q(1)
		await _foto(Rect2(0.15, 0.1, 0.7, 0.8), Vector2i(480, 343))
		fora.append(fotos.pop_back())
		m.mapa.visible = true
		j.camera.make_current()


func _maos(a: Array) -> void:
	m.tela.visible = false
	m._regra("bichos", 1)
	var bid: int = m.bichos.keys()[0]
	var o: Node3D = m.corpos[bid]
	m.bichos[bid].set_physics_process(false)
	var quais: Array = Array(a[0].split(",")) if not a.is_empty() else ["pistola", "costureira", "escopeta", "fuzil", "olheiro", "frigideira"]
	var ver: String = a[1] if a.size() > 1 else "tudo"
	m.R.fase = "jogo"
	var j: Node3D = m.jogador
	for q in quais:
		var arma: String = "fuzil" if q == "abacaxi" else q
		var princ: String = arma if arma in Main.Dados.PRINCIPAIS + Main.Dados.DA_SORTE else "fuzil"
		m.R.fase = "jogo"
		m.R.tempo = 900.0
		m.R.gente[1].protegido = 999.0
		print(q, " ", Time.get_ticks_msec(), " ms, ", Engine.get_frames_per_second(), " fps")
		m._nasceu(1, Vector3(0, 0.02, 0), 0.0, princ, 1)
		m._nasceu(bid, Vector3(0, 0.02, -2.4 if ver == "sequencia" else -6.0), 0.0, princ, 1)
		j.pega(arma)
		o.arma.troca(arma)
		m.R.gente[bid].vivo = true
		await _q(90)
		if ver in ["polegar", "encaixes", "cabos"]:
			var perto := Camera3D.new()
			perto.cull_mask = j.camera.cull_mask
			perto.near = 0.008
			perto.fov = 45
			add_child(perto)
			await _q(24)
			if "--medidas" in a:
				for ponto in _pontos(j, 1, true):
					if ponto[0] in ["d1b", "d2b", "d3b", "polb", "polc"]:
						print(arma, " ", ponto[0], " ", j.arma.modelo.global_transform.affine_inverse() * ponto[1])
			var vistas := [Vector3(-0.34, 0.045, 0.12), Vector3(-0.14, 0.09, 0.35), Vector3(0.34, 0.04, 0.10)]
			if ver == "cabos":
				vistas = [vistas[0], Vector3(-0.29, -0.09, -0.16)]
			if ver == "encaixes":
				vistas = [Vector3(-0.27, -0.09, -0.035), vistas[2]]
			if ver == "cabos":
				j.toon.esq.visible = false
			for vista in vistas:
				perto.global_position = j.arma.global_transform * vista
				perto.look_at(j.arma.global_transform * Vector3(0, -0.032, 0.065))
				perto.make_current()
				await _foto(Rect2(0.10, 0.0, 0.8, 1.0), Vector2i(480, 375) if ver == "polegar" else Vector2i(240, 188))
			if ver == "cabos":
				j.toon.esq.visible = true
			if ver == "encaixes":
				var alvo: Vector3 = j.arma.global_position
				if j.toon.hold[0] != null:
					alvo = j.toon.hold[0]
				for lado in [-1, 1]:
					perto.global_position = alvo + j.arma.global_basis.orthonormalized() * Vector3(0.42 * lado, -0.11, -0.12)
					perto.look_at(alvo)
					await _foto(Rect2(0.1, 0, 0.8, 1), Vector2i(240, 188))
			j.camera.make_current()
			perto.queue_free()
			continue
		if ver == "sequencia":
			j.arma.recarrega(2.1, 0, 0, 6)
			o.arma.recarrega(2.1, 0, 0, 6)
			var lateral := Camera3D.new()
			add_child(lateral)
			lateral.fov = 50
			for passo in [0.12, 0.22, 0.3, 0.42, 0.51, 0.59, 0.65, 0.72, 0.78, 0.83, 0.88, 0.96]:
				for arma_atual in [j.arma, o.arma]:
					arma_atual.rec_dura = 100000.0
					arma_atual.rec = passo
				await _q(7)
				j.camera.make_current()
				await _foto(Rect2(0.1, 0.1, 0.8, 0.8), Vector2i(480, 300))
				lateral.global_position = o.global_position + Vector3(-0.88, 1.04, -0.76)
				lateral.look_at(o.global_position + Vector3(0, 0.79, -0.28))
				lateral.make_current()
				await _foto(Rect2(0, 0, 1, 1), Vector2i(480, 300))
			j.camera.make_current()
			lateral.queue_free()
			continue
		if ver == "giro":
			await _giro(j, arma)
			continue
		if ver in ["olhos", "tudo"]:
			if q == "abacaxi":
				j.arma.joga()
				for _k in 30:
					if j.arma._na_mao == null:
						j.arma.joga()
					j.arma._joga = 0.24
					await _q(1)
			await _foto(Rect2(0.3, 0.35, 0.65, 0.65), Vector2i(640, 400))
			_mede(j, q + " olhos")
			if q == "abacaxi":
				j.arma._larga_da_mao()
				j.arma._joga = -1.0
			else:
				j.teste = {"mira": true}
				await _q(30)
				await _foto(Rect2(0.2, 0.2, 0.6, 0.6), Vector2i(640, 400))
				j.teste = {}
				await _q(30)
		if ver in ["rec", "tudo"] and arma != "frigideira" and q != "abacaxi":
			for u in [0.27, 0.6, 0.72]:
				j.arma.cancela()
				j.arma.rec = 0.0
				j.arma.rec_dura = 1.0
				while j.arma.rec < u:
					await _q(1)
				j.arma.rec_dura = 100000.0
				await _q(12)
				await _foto(Rect2(0.3, 0.35, 0.65, 0.65), Vector2i(640, 400))
				_mede(j, "%s recarga %.2f" % [q, u])
				j.arma.cancela()
		if ver in ["fora", "tudo"]:
			var cam := Camera3D.new()
			cam.fov = 30
			add_child(cam)
			cam.make_current()
			if q == "abacaxi":
				o.arma.joga()
			for p in [Vector3(-1.1, 1.0, -1.3), Vector3(1.4, 1.0, -0.8)]:
				if q == "abacaxi":
					o.arma._joga = 0.24
				cam.global_position = o.global_position + p
				cam.look_at(o.global_position + Vector3(0, 0.72, -0.15))
				for _k in 25:
					if q == "abacaxi":
						if o.arma._na_mao == null:
							o.arma.joga()
						o.arma._joga = 0.24
					await _q(1)
				await _foto(Rect2(0.2, 0.2, 0.6, 0.6), Vector2i(640, 400))
			_mede(o, q + " fora")
			j.camera.make_current()
			cam.queue_free()
			await _q(2)


## Ossos dos dedos contra os triângulos da arma: distância com sinal ao plano mais perto (negativo = dentro).
func _mede(c: Node3D, rotulo: String) -> void:
	var t: Node3D = c.toon
	var esq: Skeleton3D = t.esq
	if esq == null:
		return
	var malhas: Array = []
	for no in c.arma.find_children("*", "MeshInstance3D", true, false):
		if no.is_visible_in_tree():
			var x: Transform3D = no.global_transform
			var f: PackedVector3Array = no.mesh.get_faces()
			for i in f.size():
				f[i] = x * f[i]
			malhas.append([no.name, f])
	var linha := ""
	for i in 2:
		if t.hold[i] == null:
			continue
		var n: String = ["E", "D"][i]
		linha += "  mão %s:" % n
		for osso in ["mao_", "d0a_", "d0b_", "d1a_", "d1b_", "d2a_", "d2b_", "pola_", "polb_"]:
			var b := esq.find_bone(osso + n)
			if b < 0:
				continue
			var g: Transform3D = esq.global_transform * esq.get_bone_global_pose(b)
			var p := g.origin
			var perto := INF
			var dentro := false
			for mm in malhas:
				var f: PackedVector3Array = mm[1]
				var bate := 0
				for k in range(0, f.size(), 3):
					var r: Variant = Geometry3D.ray_intersects_triangle(p, Vector3(0.123, 0.98, 0.157), f[k], f[k + 1], f[k + 2])
					if r != null:
						bate += 1
					perto = minf(perto, _dist(p, f[k], f[k + 1], f[k + 2]))
				dentro = dentro or bate % 2 == 1
			linha += " %s%d%s" % [osso.trim_suffix("_"), roundi(perto * 1000.0), "!!" if dentro else ""]
	print(rotulo, ":", linha)


static func _dist(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-14:
		n = n.normalized()
		var q := p - n * (p - a).dot(n)
		if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
			return absf((p - a).dot(n))
	var d := INF
	for e in [[a, b], [b, c], [c, a]]:
		d = minf(d, Geometry3D.get_closest_point_to_segment(p, e[0], e[1]).distance_to(p))
	return d


func _jogo(a: Array) -> void:
	for q in a:
		if q in Main.Regras.MAPAS:
			m._regra("mapa", q)
	m._regra("bichos", 9)
	m.pede("time", [0])
	m.comeca()
	await _q(60)
	var j: Node3D = m.jogador
	m.R.gente[1].protegido = 60.0
	var perto: Node3D = null
	for id in m.bichos:
		if m.R.inimigos(1, id) and m.corpos[id].vivo:
			perto = m.corpos[id]
	perto.global_position = j.global_position + Basis(Vector3.UP, j.yaw) * Vector3(0.6, 0, -3.5)
	j.teste = {"atira": true}
	await _q(4)
	await _foto(Rect2(0, 0, 1, 1), Vector2i(960, 600))
	j.teste = {}
	await _q(120)
	await _foto(Rect2(0, 0, 1, 1), Vector2i(960, 600))
	j.principal = "olheiro"
	m.R.gente[1].arma = "olheiro"
	j.pente["olheiro"] = 5
	j.reserva["olheiro"] = 20
	j.pega("olheiro")
	j.teste = {"mira": true}
	await _q(80)
	await _foto(Rect2(0, 0, 1, 1), Vector2i(960, 600))
	j.teste = {}
	m.R.gente[1].protegido = 0.0
	m._fere(1, m.bichos.keys()[0], 500.0, "fuzil", true, Vector3(3, 2, 0), j.global_position + Vector3(0, 1, 0))
	await _q(100)
	await _foto(Rect2(0, 0, 1, 1), Vector2i(960, 600))


# ---------------------------------------------------------------- procurar a pegada

const FOLGA := {"mao_": 24.0, "d0": 12.5, "d1": 12.5, "d2": 11.5, "po": 12.5}


## Pontos da mão: ossos, meio de cada falange e ponta. [mm até a malha (negativo = dentro), quanto deveria ter]
func _pontos(c: Node3D, i: int, completo := false) -> Array:
	var esq: Skeleton3D = c.toon.esq
	var n: String = ["E", "D"][i]
	var g := func(o: String) -> Transform3D: return esq.global_transform * esq.get_bone_global_pose(esq.find_bone(o + n))
	var out: Array = [["mao_", (g.call("mao_") as Transform3D).origin]]
	for d in (["d0", "d1", "d2", "d3", "pol"] if completo else ["d0", "d1", "d2", "pol"]):
		if esq.find_bone(d + "a_" + n) < 0:
			continue
		var a: Transform3D = g.call(d + "a_")
		var b: Transform3D = g.call(d + "b_")
		var l := a.origin.distance_to(b.origin)
		var ponta := b.origin + b.basis * (a.basis.inverse() * (b.origin - a.origin)) * 0.75
		out += [[d + "a", a.origin], [d + "m", (a.origin + b.origin) / 2.0], [d + "b", b.origin], [d + "p", ponta]]
		if completo and esq.find_bone(d + "c_" + n) >= 0:
			var distal: Transform3D = g.call(d + "c_")
			out.append([d + "c", distal.origin])
			out.append([d + "fim", distal.origin + distal.basis * (b.basis.inverse() * (distal.origin - b.origin))])
		if l < 0.0001:
			out.pop_back()
	return out


func _perto(c: Node3D, i: int, extra := Transform3D()) -> Dictionary:
	var pts := _pontos(c, i)
	var meio: Vector3 = c.toon.centro_mao(i)
	var malhas: Array = []
	var nos: Array = c.arma.find_children("*", "MeshInstance3D", true, false)
	if is_instance_valid(c.arma._na_mao):
		nos = c.arma._na_mao.find_children("*", "MeshInstance3D", true, false)
		if c.arma._na_mao is MeshInstance3D:
			nos.append(c.arma._na_mao)
	for no in nos:
		if not no.is_visible_in_tree() or no.name == "Gatilho":
			continue
		var x: Transform3D = no.global_transform
		var f: PackedVector3Array = no.mesh.get_faces()
		var q := PackedVector3Array()
		var todos := PackedVector3Array()
		for k in range(0, f.size(), 3):
			var a := x * f[k]
			if a.distance_to(meio) < 0.17:
				q.append_array([a, x * f[k + 1], x * f[k + 2]])
		malhas.append(q)
	var out := {}
	for p in pts:
		var perto := 1.0
		var dentro := false
		var fora := Vector3.ZERO
		for f in malhas:
			for k in range(0, f.size(), 3):
				var d := _dist(p[1], f[k], f[k + 1], f[k + 2])
				if d < perto:
					perto = d
					var nn: Vector3 = (f[k + 1] - f[k]).cross(f[k + 2] - f[k])
					dentro = ((p[1] as Vector3) - (f[k] + f[k + 1] + f[k + 2]) / 3.0).dot(nn) > 0.0   # frente no Godot = horário
		out[p[0]] = perto * 1000.0 * (-1.0 if dentro and perto < 0.03 else 1.0)
	return out


func _nota(d: Dictionary) -> float:
	var n := 0.0
	for k in d:
		var quer: float = FOLGA.get(k, FOLGA.get((k as String).substr(0, 2), 12.5))
		var falta: float = quer - float(d[k])
		if (k as String).begins_with("d0") and d.has("_gatilho"):
			falta *= 0.4
		n += falta * falta * 3.0 if falta > 0.0 else minf(falta * falta * 0.5, 500.0)
	return n


func _acha(a: Array) -> void:
	var tipo: String = a[0]
	var lado: String = a[1]
	m._regra("bichos", 0)
	m.R.fase = "jogo"
	m.R.tempo = 9999.0
	var j: Node3D = m.jogador
	m._nasceu(1, Vector3(0, 0.02, 0), 0.0, tipo if tipo in Main.Dados.PRINCIPAIS + Main.Dados.DA_SORTE else "fuzil", 1)
	m.R.gente[1].protegido = 9999.0
	j.pega(tipo)
	var ar: Node3D = j.arma
	if lado == "pente":
		ar.rec = 0.27
		ar.rec_dura = 1e9
		ar._marcos = 1
	for _k in 90:
		if lado == "abacaxi":
			if ar._na_mao == null:
				ar.joga()
			ar._joga = 0.24
		await _q(1)
	var po: Dictionary = ar.POSE[tipo]
	var i := 1 if lado == "direita" else 0
	var campo := ""
	var base := {}
	match lado:
		"direita":
			base = {"cabo": po.cabo, "dedos": po.dedos} if tipo == "frigideira" else {"gat": po.gat, "lado": po.lado, "cai": po.get("cai", -0.65), "dedos": po.get("dedos", ar.CABO)}
		"esquerda":
			base = {"dmao": po.get("dmao", Vector3.ZERO), "telha": j.toon.MAO.telha if po.get("telha", "telha") is String else po.telha}
		"abacaxi":
			base = ar.ABACAXI.duplicate(true)
		"pente":
			base = {"dpente": po.get("dpente", Vector3.ZERO), "pega": j.toon.MAO.segura if po.get("pega", "segura") is String else po.pega}
	var melhor: Dictionary = base.duplicate(true)
	ar.ajuste = base
	await _q(4)
	var d := _perto(j, i)
	var nota := _nota(d)
	print("antes %.0f " % nota, d)
	if lado == "abacaxi":   # a conta é lenta: sem isto o quadro seguinte já teria jogado
		Engine.time_scale = 0.01
	var t0 := Time.get_ticks_msec()
	var passo := 1.0
	while Time.get_ticks_msec() - t0 < float(OS.get_environment("ACHA_MS") if OS.has_environment("ACHA_MS") else "75000"):
		var c: Dictionary = melhor.duplicate(true)
		for k in c:
			if randf() < 0.45:
				continue
			if c[k] is Vector3:
				var v := Vector3(randfn(0, 0.006), randfn(0, 0.006), randfn(0, 0.006)) * passo
				if k == "gat":
					v = Vector3(0, v.y * 0.3, v.z)
				c[k] += v
				if k == "gat":
					c[k].z = clampf(c[k].z, base[k].z - 0.012, base[k].z + 0.006)
					c[k].y = clampf(c[k].y, base[k].y - 0.008, base[k].y + 0.008)
			elif c[k] is Array:
				for z in 9:
					if randf() < 0.4 and not (k == "dedos" and tipo != "frigideira" and z < 2):
						c[k][z] = clampf(float(c[k][z]) + randfn(0, 0.13) * passo, -0.3 if z >= 6 else 0.05, 0.9 if z == 8 else 1.55)
			elif k == "cai":
				c[k] = clampf(float(c[k]) + randfn(0, 0.1) * passo, -1.1, -0.2)
			else:
				c[k] = clampf(float(c[k]) + randfn(0, 0.004) * passo, 0.02, 0.05)
		ar.ajuste = c
		for _k in 2:
			if lado == "abacaxi":
				ar._joga = 0.24
			await _q(1)
		d = _perto(j, i)
		var n := _nota(d)
		if n < nota:
			nota = n
			melhor = c
		passo = maxf(0.25, passo * 0.997)
	ar.ajuste = melhor
	await _q(4)
	d = _perto(j, i)
	for k in d:
		d[k] = roundi(d[k])
	print("depois %.0f " % nota, d)
	for k in melhor:
		if melhor[k] is Array:
			melhor[k] = melhor[k].map(func(v): return snappedf(v, 0.01))
	print(tipo, " ", lado, " ", melhor)


## Mede deslocamento no espaço da arma, inclusive quando a câmera inverte o sentido.
func _giro(j: Node3D, arma: String) -> void:
	var base := {}
	var inicial: float = j.yaw
	for lado in ["E", "D"]:
		if j.toon.esq.find_bone("polb_" + lado) >= 0 and j.toon.esq.find_bone("polc_" + lado) < 0:
			push_error("Falta a falange distal do polegar " + lado)
			falha_giro = true
	j.teste = {}
	j.pitch = 0.0
	await _q(45)
	for estado in ["parado", "mira", "agachado", "corrida"]:
		if estado == "mira" and arma == "frigideira":
			continue
		j.teste = {"mira": estado == "mira", "agacha": estado == "agachado", "corre": estado == "corrida", "anda": Vector2.UP if estado == "corrida" else Vector2.ZERO}
		var atingiu := false
		var pior := [0.0, 0.0]
		var dedo := [0.0, 0.0]
		var dobra := 0.0
		var cotovelo := 0.0
		for f in 61:
			j.pitch = sin(f * TAU / 30.0) * 1.3
			j.yaw = inicial + (1.45 if (f / 6) % 2 else -1.45)
			# Após os _process, antes de a física avançar o personagem de novo.
			await get_tree().create_timer(0.0).timeout
			atingiu = atingiu or estado == "parado" or (estado == "mira" and j.mirando > 0.95) or (estado == "agachado" and j.agachado > 0.95) or (estado == "corrida" and j.arma.correndo > 0.95)
			var inv: Transform3D = j.arma.global_transform.affine_inverse()
			for i in 2:
				if i == 0 and arma in ["pistola", "grampeador", "frigideira"]:
					if j.toon.hold[0] != null:
						falha_giro = true
					continue
				var pts: Array = j.toon.braco_pontos(i)
				var ante := (pts[2] as Vector3) - (pts[1] as Vector3)
				var sup := (pts[1] as Vector3) - (pts[0] as Vector3)
				cotovelo = maxf(cotovelo, rad_to_deg(sup.angle_to(ante)))
				var mao: Transform3D = j.toon._mao_x[i]
				dobra = maxf(dobra, rad_to_deg(ante.angle_to(-mao.basis.y)))
				for ponto in _pontos(j, i, true):
					var chave := str(i) + str(ponto[0])
					var local: Vector3 = inv * ponto[1]
					if not base.has(chave):
						base[chave] = local
					var mm := local.distance_to(base[chave]) * 1000.0
					if ponto[0] == "mao_":
						if mm > 1.0 and pior[i] <= 1.0:
							print("FALHA ", j.toon.look.id, " ", f, " ", j.toon._firme[i], " ", j.toon.hold[i], " ", ponto[1])
						pior[i] = maxf(pior[i], mm)
					else:
						dedo[i] = maxf(dedo[i], mm)
		if cotovelo > 85.0 or dobra > 20.0 or pior.max() > 1.0 or dedo.max() > 1.0 or base.is_empty() or not atingiu:
			falha_giro = true
		print("GIRO %s %s ativo=%s dobra=%.1f cotovelo=%.1f pulso E/D %.1f %.1f dedos %.1f %.1f mm" % [arma, estado, atingiu, dobra, cotovelo, pior[0], pior[1], dedo[0], dedo[1]])
	j.teste = {}
	j.yaw = inicial
	j.pitch = 0.0
