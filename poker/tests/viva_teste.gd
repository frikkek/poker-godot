## Mesa viva: bichos entrando e saindo no meio, "assistir" e rodadas seguidas sem travar, nos 5 jogos de rodada.
## Uso: --headless --path poker res://tests/viva_teste.tscn -- domino|blackjack|roulette|cartada|sinuca|pavio|main
extends Node
const Viva := preload("res://scripts/mesa_viva.gd")
var falhas := 0


func _ready() -> void:
	_run.call_deferred()


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	falhas += 0 if c else 1


func _run() -> void:
	var j: String = OS.get_cmdline_user_args()[0]
	Settings.bot_voice = 0
	Engine.time_scale = 6.0
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % j)
	await get_tree().scene_changed
	var m := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	if j == "main":
		Viva.troca(m, m.my_seat)
		var h0: int = m.table.hand_number
		await espera(func(): return m.table.hand_number > h0 + 1, 260.0)
		ok(m.table.hand_number > h0 + 1, "o bicho joga por mim: mãos andaram (%d)" % (m.table.hand_number - h0))
		Viva.troca(m, m.my_seat)
		ok(m.kinds[m.my_seat] == "you", "voltei para a minha cadeira")
		return fim(m)
	if m._free_seat() == -1:   # mesa cheia: abre uma vaga para o teste
		m._remove_bot()
	m._start_match()
	ok(m.game != null, "partida começou com %d" % m.order.size())
	Viva.troca(m, m.my_seat)
	ok(m.kinds[m.my_seat] == "bot", "bicho no meu lugar")
	var n: int = m.order.size()
	var vaga: int = m._free_seat()
	ok(Viva.senta_bicho(m, vaga), "bicho senta na cadeira %d com a rodada rolando" % vaga)
	m._after_change()
	ok(m.order.size() == n, "ele espera a próxima rodada")
	var rodada := func() -> int: return m.game.shot_id if j == "sinuca" else m.game.round_number
	if j == "sinuca":   # partida longa: pula para o fim
		await espera(func(): return m.game.shot_id >= 2, 200.0)
		ok(m.game.shot_id >= 2, "os bichos tacam com alguém esperando")
		await espera(func(): return m.game.phase != "moving", 60.0)
		m.game.phase = "over"
		m._after_change()
		await espera(func(): return m.order.size() > n, 60.0)
	else:
		var r0: int = rodada.call()
		await espera(func(): return rodada.call() > r0, 400.0)
	ok(m.order.has(vaga) and m.game_size() == m.order.size() if m.has_method("game_size") else m.order.has(vaga), "entrou na rodada seguinte (%d na mesa)" % m.order.size())
	var qtd: int = m.game.names.size() if j == "sinuca" else m.game.players.size()
	ok(qtd == m.order.size(), "regras e cadeiras batem (%d = %d)" % [qtd, m.order.size()])
	if j != "sinuca":
		var antes: int = m.order.size()
		var r1: int = rodada.call()
		await espera(func(): return rodada.call() > r1, 500.0)
		ok(rodada.call() > r1, "mais uma rodada inteira com o novo jogador")
		print("   de %d para %d na mesa" % [antes, m.order.size()])
	Viva.troca(m, m.my_seat)
	ok(m.kinds[m.my_seat] == "you", "voltei para a minha cadeira")
	fim(m)


func espera(c: Callable, secs: float) -> void:
	var t := 0.0
	while not c.call() and t < secs:
		await get_tree().create_timer(0.25).timeout
		t += 0.25


func fim(_m: Node) -> void:
	print("RESULTADO: %d falhas" % falhas)
	get_tree().quit()
