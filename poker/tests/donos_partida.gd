## Partida inteira do Donos da Praça na cena de verdade: uma só de bichos e outra com um "humano" que joga sozinho.
## Confere: todo evento é mostrado uma vez e em ordem, a mesa 3D termina igual ao estado, os dados param na face certa, nada trava.
## Uso: Godot --headless --path poker res://tests/donos_partida.tscn [-- bots|humano]
extends Node
const Bot := preload("res://scripts/donos/donos_bot.gd")
const Tab := preload("res://scripts/donos/donos_tabuleiro.gd")
var falhas := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, s: String) -> void:
	print(("OK      " if c else "FALHOU  ") + s)
	falhas += 0 if c else 1


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	reparent(get_tree().root)
	get_tree().current_scene = null
	_geometria()
	for quem in ["bots", "humano"]:
		if args.is_empty() or args.has(quem):
			await _partida(quem == "humano")
	print("FIM: %d falha(s)" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func _geometria() -> void:
	var certo := true
	for c in 32:
		certo = certo and Tab.casa_em(Tab.casa_eixos(c)[0]) == c
	check(certo and Tab.casa_em(Vector3.ZERO) == -1 and (Tab.casa_eixos(0)[0] as Vector3).is_equal_approx(Vector3(0.55, 0, 0.55)) and (Tab.casa_eixos(8)[0] as Vector3).is_equal_approx(Vector3(-0.55, 0, 0.55)), "o clique acha as 32 casas")
	certo = true
	for n in range(1, 7):
		certo = certo and Tab._cima(Basis(Vector3.UP, 1.3) * Tab.face(n)) == n
	check(certo, "cada número do dado tem o seu giro")


func _partida(humano: bool) -> void:
	seed(7)
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/donos.tscn")
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	if humano:
		sc._add_bot()
	else:
		sc.kinds[0] = "bot"
	sc.regras = sc.Jogo.limpa({"rodadas": 10, "vez": 30})
	sc._after_change()
	sc._start_match()
	Engine.time_scale = 40.0
	var inicio := Time.get_ticks_msec()
	var ultimo := 0
	var minhas := 0
	var fila := 0
	while Time.get_ticks_msec() - inicio < 28000:
		await get_tree().process_frame
		var n: int = sc._ultimo_ev
		ultimo = maxi(ultimo, n)
		fila = maxi(fila, sc._chegando.size())
		if sc.game.phase == "fim" and not sc._mostrando:
			break
		if humano and not sc._mostrando and sc.game.phase != "fim":
			var m: Array = Bot.decide(sc.game, 0)
			if not m.is_empty():
				sc._mine(m[0], m[1] if m.size() > 1 else null)
				minhas += 1
	Engine.time_scale = 1.0
	var nome := "com humano" if humano else "só de bichos"
	var g: RefCounted = sc.game
	check(g.phase == "fim", "partida %s acabou em %.1f s (rodada %d, %d eventos, %d jogadas minhas, fila até %d)" % [nome, (Time.get_ticks_msec() - inicio) / 1000.0, g.rodada, ultimo, minhas, fila])
	check(sc._pulos == 0 and ultimo == int(g.evento.n), "nenhum evento perdido (%d pulos)" % sc._pulos)
	var t: Node3D = sc.tab
	var igual := true
	for c in 32:
		igual = igual and t._dono[c] == g.dono[c] and t._nivel[c] == g.nivel[c] and t._penhor[c] == g.penhor[c]
	for gi in g.players.size():
		igual = igual and (g.players[gi].fora or t.peoes[gi].position.is_equal_approx(t.lugar_peao(gi, g.players[gi].casa, g.players[gi].preso > 0)))
	check(igual, "a mesa 3D terminou igual ao estado")
	check([t.valor_dado(0), t.valor_dado(1)] == [int(g.dados[0]), int(g.dados[1])], "os dados mostram o que saiu")
	if humano:
		inicio = Time.get_ticks_msec()
		await t.toca([{"t": "solto", "quem": 0}, {"t": "dados", "quem": 0, "a": 6, "b": 6}, {"t": "anda", "quem": 0, "de": 8, "para": 20, "frente": true, "direto": false},
			{"t": "paga", "de": 0, "para": 1, "valor": 300, "porque": "aluguel"}, {"t": "carta", "quem": 0, "qual": 3}, {"t": "preso", "quem": 0}])
		var secs := (Time.get_ticks_msec() - inicio) / 1000.0
		check(secs < 3.6, "a jogada mais comprida passa em %.1f s" % secs)
	sc._nova_partida()
	await get_tree().create_timer(0.3).timeout
	check(sc.state.lobby and t.peoes.is_empty() and sc.lobby_panel.visible, "volta para a sala de espera")
