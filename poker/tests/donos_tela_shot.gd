## Fotos da tela do Donos da Praça com estados inventados, todas numa folha só, e uma conferência dos cliques.
## res://tests/donos_tela_shot.tscn -- --teste <png> [nomes separados por vírgula] [colunas]
## "partida" no lugar do png: joga partidas inteiras de verdade com os bichos, vendo a tela de cada um (pode ser --headless).
## Com um nome só, a foto sai do tamanho da janela (usar --resolution 2560x1440 para ver grande).
extends Control

const Dados := preload("res://scripts/donos/donos_dados.gd")
const Tela := preload("res://scripts/donos/donos_tela.gd")
const VISUAIS := ["capivara", "coaxo", "jacare", "gata", "tucano", "macaco"]
const TODAS := ["rolar", "preso", "comprar", "leilao", "acoes", "ficha", "troca", "proposta", "divida", "fofoca", "outro", "fim"]

var tela: Control
var pedidos: Array = []


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return not String(x).begins_with("--"))
	var png := String(a[0])
	var nomes: Array = String(a[1]).split(",") if a.size() > 1 else TODAS
	var colunas := int(a[2]) if a.size() > 2 else 2
	_fundo()
	tela = Tela.new()
	tela.monta(self)
	tela.acao.connect(func(n, arg): pedidos.append([n, arg]))
	if png == "partida":
		await _partidas()
		get_tree().quit()
		return
	var fotos: Array = []
	for n in nomes:
		await _cena(n)
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		if DisplayServer.get_name() != "headless":
			fotos.append(get_viewport().get_texture().get_image())
		_transborda(n)
	print("pedidos: ", pedidos)
	if not fotos.is_empty():
		var t: Vector2i = fotos[0].get_size()
		var folha := Image.create(t.x * mini(colunas, fotos.size()), t.y * ceili(float(fotos.size()) / colunas), false, fotos[0].get_format())
		for i in fotos.size():
			folha.blit_rect(fotos[i], Rect2i(Vector2i.ZERO, t), Vector2i(i % colunas, i / colunas) * t)
		folha.save_png(png)
	get_tree().quit()


## Um tabuleiro de mentira no meio, para ver quanto sobra dele.
func _fundo() -> void:
	var f := ColorRect.new()
	f.color = Color(0.13, 0.1, 0.09)
	f.set_anchors_preset(PRESET_FULL_RECT)
	add_child(f)
	f.draw.connect(func():
		var c := f.size / 2.0 + Vector2(0, 5)
		f.draw_colored_polygon([c + Vector2(-270, -240), c + Vector2(270, -240), c + Vector2(350, 250), c + Vector2(-350, 250)], Color(0.86, 0.8, 0.66))
		f.draw_colored_polygon([c + Vector2(-205, -185), c + Vector2(205, -185), c + Vector2(262, 180), c + Vector2(-262, 180)], Color(0.45, 0.62, 0.42)))


func _estado(fase: String, cheio := false) -> Dictionary:
	var s := {"players": [], "dono": [], "nivel": [], "penhor": [], "turn": 0, "rodada": 7, "dados": [3, 5], "phase": fase, "leilao": {}, "proposta": {},
		"divida": {}, "carta": -1, "pote": 240, "winner": -1, "patrimonio": [2340, 1980, 1710, 2905, 640, 0],
		"log_lines": ["Coaxo pagou 36 de aluguel a frikke", "Dona Gata da Silva comprou Cinema Pipoca por 240"], "propostas": [0, 0, 0, 0, 0, 0],
		"regras": {"notas": 1500, "rodadas": 20, "leilao": true, "vez": 60, "salario": 200, "descanso": true}, "evento": {"n": 0, "lista": []}}
	var nomes := ["frikke", "Coaxo", "Jacaré", "Dona Gata da Silva", "Tucano", "Macaco"]
	for i in 6:
		s.players.append({"name": nomes[i], "notas": [870, 412, 1240, 95, 300, 0][i], "casa": 5, "preso": 1 if i == 2 else 0, "livres": 1 if i in [0, 3] else 0, "fora": i == 5, "metade": false})
	for i in 32:
		s.dono.append(-1)
		s.nivel.append(0)
		s.penhor.append(false)
	for par in [[0, [1, 3, 5, 6, 4, 13, 10, 25]], [1, [7, 9, 11, 21]], [2, [12, 14, 29]], [3, [17, 19, 20, 27, 26]], [4, [22, 15]]]:
		for c in par[1]:
			s.dono[c] = par[0]
	s.nivel[1] = 3
	s.nivel[3] = 2
	if cheio:
		s.nivel[3] = 3
	s.nivel[17] = 5
	s.nivel[19] = 4
	s.nivel[20] = 4
	s.penhor[4] = true
	if cheio:   # o pior caso: um jogador com quase tudo
		for c in 32:
			if Dados.TABULEIRO[c].has("preco") and not c in [7, 12, 29]:
				s.dono[c] = 0
	return s


func _cena(n: String) -> void:
	tela.troca.para = -1
	tela._olhando = -1
	tela.ficha.fecha()
	tela._carta.visible = false
	var s := _estado("rolar", n == "cheio" or n == "troca_cheia")
	tela.tempo(42)
	match n:
		"preso":
			s.players[0].preso = 2
		"comprar":
			s.phase = "comprar"
			s.players[0].casa = 23
		"leilao":
			s.phase = "leilao"
			s.leilao = {"casa": 23, "lance": 130, "quem": 1, "fora": [2]}
			tela.tempo(4)
		"acoes", "ficha", "troca", "cheio", "troca_cheia", "outro":
			s.phase = "acoes"
		"proposta":
			s.phase = "proposta"
			s.turn = 1
			s.proposta = {"de": 1, "para": 0, "da": {"casas": [7], "notas": 60, "livres": 0}, "quer": {"casas": [13], "notas": 0, "livres": 1}}
			tela.tempo(17)
		"divida":
			s.phase = "divida"
			s.players[0].notas = 45
			s.divida = {"quem": 0, "valor": 190, "credor": 3}
			s.log_lines.push_front("frikke penhorou Ponto do Bonde")
		"fim":
			s.phase = "fim"
			s.winner = 3
			tela.pode_de_novo = true
	if not ResourceLoader.exists(Tela.JOGO):
		s.pode = {"rolar": s.phase == "rolar", "comprar": s.phase == "comprar", "lance_min": 140, "construir": [3] if s.phase in ["rolar", "acoes"] else [],
			"vender": [1] if s.phase in ["acoes", "divida"] else [], "penhorar": [5, 6, 10, 13, 25] if s.phase in ["acoes", "divida"] else [],
			"resgatar": [4] if s.phase == "acoes" else [], "pagar_saida": n == "preso"}
	tela.mostra(s, 0, VISUAIS)
	match n:
		"ficha": tela.casa_clicada(3)
		"outro": tela._clica_jogador(3)
		"fofoca": tela.carta(3)
		"troca", "troca_cheia":
			tela.troca.abre(1, 7)
			tela.casa_clicada(13)     # pelo tabuleiro
			tela.troca._iguala()


## Aponta painel fora da tela ou por cima de outro, e aperta o botão principal.
func _transborda(n: String) -> void:
	var tam := get_viewport_rect().size
	var l: Array = [tela._faixa, tela._esq, tela._dir, tela.ficha, tela._baixo, tela._fim, tela._carta].filter(func(c): return c.visible)
	for c: Control in l:
		var r := c.get_global_rect()
		if r.position.x < 0 or r.position.y < 0 or r.end.x > tam.x + 0.5 or r.end.y > tam.y + 0.5:
			print("FORA DA TELA em ", n, ": ", r)
		for d: Control in l:
			if d != c and c.get_index() < d.get_index() and r.intersects(d.get_global_rect()):
				print("POR CIMA em ", n, ": ", r, " ", d.get_global_rect())
	var bs: Array = tela._acoes.find_children("*", "Button", true, false).filter(func(b): return not b.disabled)
	if not bs.is_empty():
		bs[-1].pressed.emit()


func _partidas() -> void:
	var Jogo: GDScript = load(Tela.JOGO)
	var Bot: GDScript = load("res://scripts/donos/donos_bot.gd")
	var fases := {}
	for semente in [1, 2, 3]:
		var g: RefCounted = Jogo.new(["Ana", "Beto", "Caio", "Duda"], semente, {"rodadas": 30, "descanso": true})
		for passo in 1500:
			fases[g.phase] = int(fases.get(g.phase, 0)) + 1
			var eu: int = passo % 5 - 1        # de -1 (só olhando) a 3
			tela.mostra(g.snapshot(), eu, VISUAIS)
			tela.casa_clicada(passo % 32)
			if passo % 7 == 0:
				tela._clica_jogador(passo % 4)
				if tela.pode_trocar():
					tela.troca.abre()
					tela.casa_clicada(passo * 5 % 32)
					tela.troca._iguala()
					tela.troca.fecha()
			if passo % 20 == 0:
				await get_tree().process_frame
			if g.phase == "fim":
				break
			var fez := false
			for i in 4:
				var q: Array = Bot.decide(g, i)
				if not q.is_empty() and g.acao(i, q[0], q[1] if q.size() > 1 else null) == "":
					fez = true
					break
			if not fez:
				if g.phase != "leilao":
					print("parou em ", g.phase)
					break
				g.fecha_leilao()
	print("fases vistas: ", fases)
