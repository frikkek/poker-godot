## Uma noite inteira só com bichos (e eu parado comprando), acelerada: as ondas passam, ninguém fica preso e a noite acaba.
## Uso: Godot --headless --path poker res://tests/ondas_partida.tscn -- [oeste|vegas|sombrio|ossos] [bichos]
## Com janela: -- <mapa> --shot <base.png> fotografa os tipos de esqueleto, as barracas e a luta.
extends Node3D

const Main := preload("res://scripts/arena/arena_main.gd")
const OR := preload("res://scripts/arena/ondas_regras.gd")
var falhas := 0
var _frente := Vector3.FORWARD


func ok(c: bool, t: String) -> void:
	print("OK    " if c else "FALHA ", t)
	falhas += 0 if c else 1


func _ready() -> void:
	Settings.recordes = {}   # o recorde de quem joga não entra na conta (com --teste nada é gravado)
	Settings.player_name = "Teste"
	Settings.bot_voice = 0
	var args := OS.get_cmdline_user_args()
	var qual: String = args[0] if not args.is_empty() else "sombrio"
	var m: Node3D = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	m._regra("modo", "ondas")
	m._regra("mapa", qual)
	m._regra("nivel", 2)
	m._regra("bichos", int(args[1]) if args.size() > 1 and args[1].is_valid_int() else 4)
	if "--shot" in args:
		await _fotos(m, args[args.find("--shot") + 1])
		get_tree().quit()
		return
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 32
	m.comeca()
	await espera(1.0)
	ok(m.O.ativa and m.jogador.vivo and m.jogador.principal == "pistola", "começou, de revólver na mão")
	ok(m.O.postos.size() == 12, "as %d barracas couberam" % m.O.postos.size())
	var f: Dictionary = m.R.gente[1]
	f.dentes = 20000
	await _portas(m, f)
	for k in m.O.postos.size():   # compra de tudo, uma vez em cada barraca
		var p: Dictionary = m.O.postos[k]
		var r: PackedVector3Array = m.mapa.caminho(m.jogador.global_position, p.p)
		ok(not r.is_empty() and r[-1].distance_to(p.p) < 1.6, "dá para chegar em %s (%.1f m)" % [p.tipo, r[-1].distance_to(p.p) if not r.is_empty() else -1.0])
		m.jogador.global_position = p.p + Basis(Vector3.UP, p.giro) * Vector3(0, 0.1, 1.0)
		var antes: int = f.dentes
		m.pede("z_compra", [k])
		ok(int(f.dentes) == antes - int(OR.VENDE[p.tipo][1]) or f.arma == p.tipo, "%s custou %d" % [p.tipo, antes - int(f.dentes)])
	ok(f.pocoes.size() == 4 and m.jogador.turbo > 1.0 and m.jogador.rec_k < 1.0 and f.vida_max == 200.0, "as quatro poções valem")
	ok(m.jogador.principal == f.arma and int(m.jogador.pente[f.arma]) == int(f.pente[f.arma]), "a arma da minha mão é a do host: %s" % f.arma)
	if m.jogador.principal != "fuzil":
		m.O._arma_nova(1, f, "fuzil")
	m.O.onda = 3   # começa já com os tipos aparecendo
	var preso := 0
	var presos := {}
	var fora := 0
	var amostras := 0
	var tipos := {}
	var antes := {}
	var maior := 0
	var t0 := Time.get_ticks_msec()
	var socorros := 0
	var caidos := {}
	while m.R.fase == "jogo" and Time.get_ticks_msec() - t0 < 40000:
		await espera(0.5)
		m.O._pausa = minf(m.O._pausa, 1.5)
		if m.jogador.vivo:
			_eu_atiro(m)
		for id in m.R.gente:
			var c: bool = float(m.R.gente[id].get("caido", 0.0)) > 0.0
			if caidos.get(id, false) and m.R.gente[id].vivo:
				socorros += 1
			caidos[id] = c
		for o in m.O.ossos.values():
			tipos[o.tipo] = int(tipos.get(o.tipo, 0)) + 1
			var p: Vector3 = o.global_position
			if o.janela >= 0:   # ainda do lado de fora, na janela
				antes.erase(o.id)
				continue
			if p.y < -1.0 or not m._tam().grow(1.0).has_point(Vector2(p.x, p.z)):
				fora += 1
			if o.sai <= 0.0 and o.alvo != null and o.global_position.distance_to(o.alvo.global_position) > 3.0:
				amostras += 1
				if antes.has(o.id) and p.distance_to(antes[o.id]) < 0.05:
					preso += 1
					var onde := "%s %.1f %.1f %.1f" % [o.tipo, snappedf(p.x, 1.0), snappedf(p.y, 0.5), snappedf(p.z, 1.0)]
					presos[onde] = int(presos.get(onde, 0)) + 1
			antes[o.id] = p
		maior = maxi(maior, m.O.ossos.size())
	print("onda %d, %d de pé no máximo, tipos %s, %d socorros, presos %d de %d" % [m.O.onda, maior, tipos, socorros, preso, amostras])
	for q in presos:
		if presos[q] > 8:
			print("   preso %s: %d vezes" % [q, presos[q]])
	for g in m.R.gente.values():
		print("   %-14s %s %d abates, %d quedas" % [g.nome, g.arma, g.abates, g.quedas])
	ok(m.O.onda >= 5, "passou da quinta onda")
	ok(fora == 0, "nenhum saiu do mapa (%d)" % fora)
	ok(preso < amostras * 0.06, "quase nenhum preso (%.1f%%)" % (100.0 * preso / maxi(1, amostras)))
	for g in m.R.gente.values():
		g.protegido = 0.0
	for id in m.R.gente.keys():
		if m.R.gente[id].vivo:
			m.R.gente[id]["apanhou"] = -9999
			m.O._machuca(id, 9999.0, Vector3.ZERO, Vector3.ZERO)
	ok(m.R.fase == "fim", "caiu todo mundo: a noite acabou")
	var rec: Dictionary = Settings.recordes.get("ossos_" + qual, {})
	ok(int(rec.get("onda", 0)) == m.O.onda and rec.turma == ["Teste"], "recorde guardado: %s" % rec)
	m._fim_t = 0.05
	await espera(1.0)
	ok(m.R.fase == "espera" and not m.O.ativa and m.O.ossos.is_empty(), "voltou limpo para a espera")
	m._regra("modo", "mata")
	m.comeca()
	await espera(1.5)
	ok(m.R.fase == "jogo" and not m.O.ativa and m.jogador.vivo and int(m.jogador.pente[m.jogador.principal]) > 0, "e o mata-mata continua funcionando")
	print("ONDAS PARTIDA: %d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


## Portas trancadas: ninguém passa nem nasce do outro lado; abrir custa dentes e libera o caminho.
func _portas(m: Node3D, f: Dictionary) -> void:
	var ps: Array = m.mapa.portas
	if ps.is_empty():
		return
	ok(ps.size() - m.mapa.portas_abertas().size() == ps.size(), "as %d portas começam trancadas" % ps.size())
	var longe: Vector3 = m.O.postos[10].p
	ok(not m.mapa.alcanca(longe) and m.mapa.caminho(m.jogador.global_position, longe).is_empty(), "a forja fica fechada no começo")
	var viva: Array = m.O._gente_viva()
	var certo := true
	for _i in 200:
		certo = certo and m.mapa.alcanca(m.O._buraco(viva))
	ok(certo, "esqueleto só nasce onde dá para chegar")
	ok(m.bichos.values().all(func(b): return b.ronda.size() < m.mapa.ronda.size() and not b.ronda.is_empty()), "e os bichos só passeiam por ali")
	for k in ps.size():
		var no: Node3D = m.mapa._trancas[k].no
		var de := no.global_position + Vector3(0, 1, 0) + no.global_basis.z * 1.5
		ok(not m.livre(de, de - no.global_basis.z * 3.0), "porta %d segura bala" % k)
		m.pede("z_porta", [k])
		ok(m.mapa.porta_fechada(k), "de longe não abre")
		m.jogador.global_position = no.global_position + no.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
		var antes: int = f.dentes
		var pobre: int = f.dentes
		f.dentes = 100
		m.pede("z_porta", [k])
		ok(m.mapa.porta_fechada(k), "sem dentes não abre")
		f.dentes = pobre
		m.pede("z_porta", [k])
		await get_tree().physics_frame
		await get_tree().physics_frame
		ok(not m.mapa.porta_fechada(k) and int(f.dentes) == antes - int(ps[k][3]) and m.livre(de, de - Vector3(0, 0, 0) - (Basis(Vector3.UP, deg_to_rad(ps[k][2])) * Vector3(0, 0, 3.0))), "abriu por %d" % int(ps[k][3]))
	for q in m.mapa.ronda + m.mapa.nascer.map(func(l): return l.p):
		if not m.mapa.alcanca(q):
			ok(false, "ainda não se chega em %s" % q)
	m.jogador.global_position = m.mapa.partida + Vector3(0, 0.1, 0)
	f.dentes = 20000


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _eu_atiro(m: Node3D) -> void:
	var melhor: Node3D = null
	var l := 25.0
	for o in m.O.ossos.values():
		var d: float = o.global_position.distance_to(m.jogador.global_position)
		if o.sai <= 0.0 and d < l and m.livre(m.jogador.olho(), o.global_position + Vector3(0, 0.6, 0)):
			l = d
			melhor = o
	m.jogador.teste = {"atira": false}
	if melhor != null:
		var d: Vector3 = melhor.global_position + Vector3(0, 0.6, 0) - m.jogador.olho()
		m.jogador.yaw = atan2(-d.x, -d.z)
		m.jogador.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		m.jogador.teste = {"atira": true}


func _foto(nome: String) -> void:
	for _k in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(nome)


func _fotos(m: Node3D, base: String) -> void:
	await espera(1.0)
	await _foto(base.replace(".png", "_espera.png"))
	m.comeca()
	await espera(1.0)
	m.O._pausa = 9999.0
	m.O.onda = 3
	m.tela.visible = false
	m.O.tela.visible = false
	var eu: Node3D = m.jogador
	var meio: Vector3 = m.O._partida()
	for b in m.bichos.values():
		b.parado = true
	# os sete tipos em fila
	var folga := 0.0
	for q: Vector3 in m.mapa.pontos_de_ronda():   # o lugar mais aberto
		for k in 16:
			var d := Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0))
			var n := 99.0
			for g in [-0.62, -0.4, -0.2, 0.0, 0.2, 0.4, 0.62]:
				var r := d.rotated(Vector3.UP, g)
				var h: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.5, 0), q + Vector3(0, 0.5, 0) + r * 9.0, 1))
				n = minf(n, 9.0 if h.is_empty() else q.distance_to(h.position))
			if n > folga and q.y < 0.5:
				folga = n
				meio = q
				_frente = d
	var lado := Vector3.RIGHT
	var frente := _frente
	lado = frente.cross(Vector3.UP)
	eu.global_position = meio
	eu.yaw = atan2(-frente.x, -frente.z)
	eu.pitch = -0.12
	for k in OR.NOMES.size():
		m.O._n -= 1
		var p: Vector3 = meio + frente * (3.6 + (1.0 if k == 6 else 0.0)) + lado * (k - 3) * 1.02
		m._conta("ar_z_nasce", [m.O._n, k, p, atan2(frente.x, frente.z)])
		var o = m.O.ossos[m.O._n]
		o.veloc = 0.0
		o.joga_cd = 99.0
		o.sai = 0.3
	eu.arma.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 60.0
	cam.global_position = meio + Vector3(0, 1.3, 0) - frente * 1.2
	cam.look_at(meio + frente * 4.0 + Vector3(0, 0.85, 0))
	cam.make_current()
	for g in m.corpos.values():
		g.visible = false
	for o in m.O.ossos.values():
		o.set_physics_process(false)
	m.set_physics_process(false)
	await espera(0.8)
	await _foto(base.replace(".png", "_tipos.png"))
	cam.global_position = meio + frente * 2.6 + Vector3(0, 1.2, 0) - lado * 3.0
	cam.look_at(meio + frente * 3.6 + Vector3(0, 0.95, 0) - lado * 3.0)
	await _foto(base.replace(".png", "_perto.png"))
	for o in m.O.ossos.values():
		m.O._quebra(o, 0, "", false, frente * 2.0)
	await espera(0.45)
	cam.global_position = meio + Vector3(0, 1.3, 0) - frente * 1.2
	cam.look_at(meio + frente * 4.0 + Vector3(0, 0.5, 0))
	await _foto(base.replace(".png", "_cai.png"))
	for k in mini(2, m.mapa.portas.size()):   # porta trancada e porta caindo
		var no: Node3D = m.mapa._trancas[k].no
		var z := signf((m.O._partida() - no.global_position).dot(no.global_basis.z))
		cam.global_position = no.global_position + no.global_basis * Vector3(0.9, 1.4, 3.1 * z)
		cam.look_at(no.global_position + Vector3(0, 1.15, 0))
		eu.global_position = cam.global_position - Vector3(0, 1.3, 0)
		await espera(0.2)
		await _foto(base.replace(".png", "_porta%d.png" % k))
		m._conta("ar_z_porta", [k, 1])
		await espera(0.6)
		await _foto(base.replace(".png", "_abre%d.png" % k))
	for k in m.O.postos.size():
		var q: Dictionary = m.O.postos[k]
		if q.tipo in ["caixao", "forja", "costureira", "ferro"]:
			if q.tipo == "caixao":
				m.O._abre_caixao(k, "fuzil")
				await espera(1.0)
			cam.global_position = q.p + Basis(Vector3.UP, q.giro) * Vector3(0.7, 1.5, 2.3)
			cam.look_at(q.p + Vector3(0, 0.75, 0))
			await _foto(base.replace(".png", "_%s.png" % q.tipo))
	# a luta, pelos olhos de quem joga
	cam.queue_free()
	eu.camera.make_current()
	m.tela.visible = true
	m.O.tela.visible = true
	m.set_physics_process(true)
	for g in m.corpos.values():
		g.visible = true
	for b in m.bichos.values():
		b.parado = false
	m.R.gente[1].dentes = 9000
	m.R.gente[1].arma = "fuzil"
	m.O._arma_nova(1, m.R.gente[1], "fuzil")
	m.O._entrega(1, m.R.gente[1], "ferro", 0)
	m.O._entrega(1, m.R.gente[1], "cafe", 0)
	m.O._entrega(1, m.R.gente[1], "forja", 0)
	m.O.onda = 7
	m.O._pausa = 0.01
	await espera(0.1)
	m.O.onda = 8
	for k in 9:
		await espera(1.0)
		_eu_atiro(m)
		m.R.gente[1].vida = 160.0
		if k == 4:   # um grupo vindo para cima
			eu.global_position = meio
			eu.yaw = atan2(-frente.x, -frente.z)
			eu.pitch = -0.05
			eu.teste = {"atira": false}
			for i in 7:
				m.O._n -= 1
				m._conta("ar_z_nasce", [m.O._n, [0, 2, 3, 0, 5, 1, 4][i], meio + frente * (6.5 + i % 3) + lado * (i - 3) * 1.1, 0.0])
				m.O.ossos[m.O._n].sai = 0.2
		if k in [5, 8]:
			await espera(0.1)
			await _foto(base.replace(".png", "_luta%d.png" % k))
	var soma := 0.0
	for _k in 90:
		await get_tree().process_frame
		soma += get_process_delta_time()
	print("na luta: %.0f quadros por segundo, %d esqueletos, %.1f ms de conta" % [90.0 / soma, m.O.ossos.size(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	# o aviso de compra e o de socorro
	for o in m.O.ossos.values():
		m.O._quebra(o, 0, "", false, Vector3.UP)
	m.O._faltam = 0
	m.O._pausa = 9999.0
	eu.teste = {"atira": false}
	for k in m.O.postos.size():
		if m.O.postos[k].tipo in ["fermento"]:
			var q: Dictionary = m.O.postos[k]
			eu.global_position = q.p + Basis(Vector3.UP, q.giro) * Vector3(0.1, 0.1, 1.5)
			eu.yaw = q.giro
			eu.pitch = -0.12
	await espera(3.0)
	await _foto(base.replace(".png", "_compra.png"))
	var amigo: int = m.bichos.keys()[0]
	m.bichos[amigo].parado = true
	m.corpos[amigo].global_position = eu.global_position - Basis(Vector3.UP, eu.yaw) * Vector3(0.9, 0, 0.6)
	await espera(0.3)
	m.R.gente[amigo].protegido = 0.0
	m.O._machuca(amigo, 9999.0, eu.global_position, eu.global_position)
	await espera(1.5)
	eu.pitch = -0.5
	eu.yaw += 0.7
	await espera(0.5)
	await _foto(base.replace(".png", "_socorro.png"))
