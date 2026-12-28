## Regras do DONOS DA PRAÇA: comprar, trocar, construir e cobrar. Só o host roda isto; os outros recebem o snapshot().
## Tudo que muda o jogo passa por acao(), que devolve "" (deu certo) ou o motivo. O que chega ali vem da rede: nada é de confiança.
## Todo dinheiro anda por _paga(), que também conta o que saiu e entrou no banco.
extends RefCounted

const D := preload("res://scripts/donos/donos_dados.gd")
const PADRAO := {"notas": 1500, "rodadas": 20, "leilao": true, "vez": 60, "salario": 200, "descanso": false}
const OPCOES := {"notas": [1000, 1500, 2500], "rodadas": [0, 10, 20, 30], "vez": [0, 30, 60, 90], "salario": [100, 200, 300]}
const XILINDRO := 8
const FIANCA := 50
const PASSO := 10                # quanto o lance sobe, no mínimo
const MAX_PROPOSTAS := 2         # por vez
const NAO_VEZ := "não é a sua vez"

var players: Array = []          # {name, notas, casa, preso (0 = livre, 1 a 3 = tentativa), livres, fora, metade}
var dono: Array = []             # por casa: quem é o dono (-1 = ninguém)
var nivel: Array = []            # por casa: 0 vazio, 1 a 4 andares, 5 prédio
var penhor: Array = []           # por casa: penhorada ou não
var turn := 0
var rodada := 1
var dados := [1, 1]
var phase := "rolar"             # rolar, comprar, leilao, proposta, divida, acoes, fim
var leilao := {}                 # {casa, lance, quem, fora}
var proposta := {}               # {de, para, da: {casas, notas, livres}, quer: {casas, notas, livres}}
var divida := {}                 # {quem, valor, credor}: a que está travando o jogo agora
var carta := -1                  # a última fofoca
var pote := 0
var log_lines: Array = []
var winner := -1
var evento := {"n": 0, "lista": []}
var regras: Dictionary = PADRAO.duplicate()
var propostas: Array = []        # quantas cada um já fez nesta vez
var banco_saiu := 0              # o que o banco pagou e recebeu (para conferir que o dinheiro fecha)
var banco_entrou := 0
var recusadas := {}              # "de>para>casas": rodada em que foi proposta (para o bicho não insistir)
var rng := RandomNumberGenerator.new()
var _primeiro := 0               # quem começou: a rodada vira quando a vez passa por ele
var _duplas := 0
var _de_novo := false            # tirou dupla: joga outra vez
var _passos := 0                 # saindo do xilindró na marra: anda isto depois de pagar
var _volta := "acoes"            # para que fase voltar depois da proposta
var _fila: Array = []            # dívidas esperando: {quem, valor, credor, porque}
var _monte: Array = []           # fofocas embaralhadas
static var _grupos := {}


## Regras que vieram de fora (disco, tela, rede): só valores que existem.
static func limpa(rs: Dictionary) -> Dictionary:
	var o := PADRAO.duplicate()
	for k in OPCOES:
		var v = _int(rs.get(k))
		if v != null and v in OPCOES[k]:
			o[k] = v
	for k in ["leilao", "descanso"]:
		if rs.get(k) is bool:
			o[k] = rs[k]
	return o


## Número inteiro que veio de fora (aceita 5.0); null se não for.
static func _int(v: Variant) -> Variant:
	if v is int:
		return v if absi(v) < 1000000000 else null
	if v is float and is_finite(v) and absf(v) < 1e9 and v == floorf(v):
		return int(v)
	return null


func _init(nomes: Array = [], semente := 0, rs := {}) -> void:
	regras = limpa(rs)
	if semente != 0:
		rng.seed = semente
	else:
		rng.randomize()
	for n in nomes:
		players.append({"name": str(n), "notas": int(regras.notas), "casa": 0, "preso": 0, "livres": 0, "fora": false, "metade": false})
		propostas.append(0)
	for c in D.CASAS:
		dono.append(-1)
		nivel.append(0)
		penhor.append(false)
	if not players.is_empty():
		turn = rng.randi() % players.size()
		_primeiro = turn
		_diz("%s começa" % players[turn].name)


# ---------------------------------------------------------------- contas

## As casas do grupo (guardadas: são pedidas o tempo todo).
static func do_grupo(gr: int) -> Array:
	if not _grupos.has(gr):
		_grupos[gr] = D.do_grupo(gr)
	return _grupos[gr]


func vivos() -> Array:
	return range(players.size()).filter(func(i): return not players[i].fora)


func completo(casa: int) -> bool:
	var g: int = D.TABULEIRO[casa].get("grupo", -1)
	return g >= 0 and dono[casa] >= 0 and do_grupo(g).all(func(c): return dono[c] == dono[casa])


func grupo_com_obra(casa: int) -> bool:
	var g: int = D.TABULEIRO[casa].get("grupo", -1)
	return g >= 0 and do_grupo(g).any(func(c): return nivel[c] > 0)


var _dobra := false


func quantos(gi: int, tipo: String) -> int:
	return range(D.CASAS).filter(func(c): return dono[c] == gi and D.TABULEIRO[c].tipo == tipo).size()


## O aluguel de hoje nesta casa (0 = não cobra). O serviço usa os últimos dados.
func aluguel(casa: int) -> int:
	if dono[casa] < 0 or penhor[casa]:
		return 0
	match D.TABULEIRO[casa].tipo:
		"transporte": return D.ALUGUEL_TRANSPORTE[quantos(dono[casa], "transporte") - 1]
		"servico": return D.MULT_SERVICO[quantos(dono[casa], "servico") - 1] * (int(dados[0]) + int(dados[1]))
		"lote": return D.aluguel_lote(casa, nivel[casa], completo(casa))
	return 0


func valor_penhor(casa: int) -> int:
	return int(D.TABULEIRO[casa].preco) / 2


func custo_resgate(casa: int) -> int:
	return roundi(valor_penhor(casa) * 1.1)


## Quem recebe casas penhoradas (troca ou falência) paga 10% na hora; os 10% do resgate continuam valendo depois.
func juros(casas: Array) -> int:
	var v := 0
	for c in casas:
		if penhor[c]:
			v += custo_resgate(c) - valor_penhor(c)
	return v


func custo_obra(casa: int) -> int:
	return D.OBRA[D.TABULEIRO[casa].grupo]


func patrimonio(gi: int) -> int:
	if gi < 0 or gi >= players.size():
		return 0
	var v: int = players[gi].notas
	for c in D.CASAS:
		if dono[c] == gi:
			v += valor_penhor(c) if penhor[c] else int(D.TABULEIRO[c].preco)
			if nivel[c] > 0:
				v += int(nivel[c]) * custo_obra(c)
	return v


## Quanto dá para juntar vendendo as obras e penhorando tudo.
func alcance(gi: int) -> int:
	var v: int = players[gi].notas
	for c in D.CASAS:
		if dono[c] == gi:
			v += 0 if penhor[c] else valor_penhor(c)
			if nivel[c] > 0:
				v += int(nivel[c]) * (custo_obra(c) / 2)
	return v


# ---------------------------------------------------------------- o que dá para fazer

## Quem pode mexer nas próprias casas agora: o da vez, ou quem deve.
func _mexe(gi: int, na_divida: bool) -> bool:
	if phase == "divida":
		return na_divida and divida.get("quem", -1) == gi
	return gi == turn and (phase in ["rolar", "acoes"] or phase == "comprar" and na_divida)


## Por que não dá para fazer isto com esta casa agora ("" = dá). A casa já vem conferida (0 a 31).
func impede(gi: int, nome: String, casa: int) -> String:
	if not _mexe(gi, nome in ["vender", "penhorar"]):
		return NAO_VEZ
	if dono[casa] != gi:
		return "essa casa não é sua"
	var lote: bool = D.TABULEIRO[casa].tipo == "lote"
	var grupo: Array = do_grupo(D.TABULEIRO[casa].grupo) if lote else []
	match nome:
		"construir":
			if not lote:
				return "aqui não se constrói"
			if not completo(casa):
				return "falta o grupo completo"
			if grupo.any(func(c): return penhor[c]):
				return "tem casa penhorada no grupo"
			if nivel[casa] >= D.ANDARES:
				return "já tem um prédio aqui"
			if grupo.any(func(c): return nivel[c] < nivel[casa]):
				return "construa por igual no grupo"
			if players[gi].notas < custo_obra(casa):
				return "faltam notas"
		"vender":
			if nivel[casa] <= 0:
				return "não tem obra aqui"
			if grupo.any(func(c): return nivel[c] > nivel[casa]):
				return "venda por igual no grupo"
		"penhorar":
			if penhor[casa]:
				return "já está penhorada"
			if grupo_com_obra(casa):
				return "venda as obras do grupo antes"
		"resgatar":
			if not penhor[casa]:
				return "não está penhorada"
			if players[gi].notas < custo_resgate(casa):
				return "faltam notas"
	return ""


func lance_min() -> int:
	return int(leilao.get("lance", 0)) + PASSO


func pode(gi: int) -> Dictionary:
	var o := {"rolar": false, "comprar": false, "recusar": false, "lance_min": 0, "passar_leilao": false,
		"construir": [], "vender": [], "penhorar": [], "resgatar": [], "propor": false, "propostas": 0, "trocar": [],
		"aceitar": false, "negar": false, "cancelar": false, "pagar_saida": false, "usar_carta": false, "desistir": false, "encerrar": false}
	if gi < 0 or gi >= players.size() or players[gi].fora or phase == "fim":
		return o
	var p: Dictionary = players[gi]
	var vez := gi == turn
	o.rolar = vez and phase == "rolar"
	o.encerrar = vez and phase == "acoes"
	o.recusar = vez and phase == "comprar"
	o.comprar = o.recusar and p.notas >= int(D.TABULEIRO[p.casa].preco)
	o.pagar_saida = o.rolar and p.preso > 0 and p.notas >= FIANCA
	o.usar_carta = o.rolar and p.preso > 0 and p.livres > 0
	o.desistir = phase == "divida" and divida.quem == gi   # a ação vale a qualquer hora, mas o botão só interessa aqui
	if phase == "leilao" and not gi in leilao.fora and leilao.quem != gi:
		o.passar_leilao = true
		o.lance_min = lance_min() if p.notas >= lance_min() else 0
	if phase == "proposta":
		o.aceitar = proposta.para == gi and _troca_ruim(proposta) == ""
		o.negar = proposta.para == gi
		o.cancelar = proposta.de == gi
	for nome in ["construir", "vender", "penhorar", "resgatar"]:
		if _mexe(gi, nome in ["vender", "penhorar"]):
			o[nome] = range(D.CASAS).filter(func(c): return dono[c] == gi and impede(gi, nome, c) == "")
	if _mexe(gi, true):
		o.propostas = maxi(0, MAX_PROPOSTAS - int(propostas[gi]))
		o.propor = o.propostas > 0
	o.trocar = range(D.CASAS).filter(func(c): return dono[c] == gi and not grupo_com_obra(c))
	return o


# ---------------------------------------------------------------- ações

func acao(gi: int, nome: String, arg: Variant = null) -> String:
	if phase == "fim":
		return "a partida acabou"
	if gi < 0 or gi >= players.size() or players[gi].fora:
		return "você não está no jogo"
	var antes := evento
	evento = {"n": int(antes.n) + 1, "lista": []}
	var erro := _faz(gi, nome, arg)
	if erro != "":
		evento = antes
	return erro


func _faz(gi: int, nome: String, arg: Variant) -> String:
	var p: Dictionary = players[gi]
	match nome:
		"rolar", "pagar_saida", "usar_carta":
			if gi != turn or phase != "rolar":
				return NAO_VEZ
			if nome == "rolar":
				_rola(rng.randi_range(1, 6), rng.randi_range(1, 6))
				return ""
			if p.preso == 0:
				return "você não está no xilindró"
			if nome == "usar_carta":
				if p.livres <= 0:
					return "você não tem essa carta"
				p.livres -= 1
			else:
				if p.notas < FIANCA:
					return "faltam notas"
				_paga(gi, -1, FIANCA, "saida")
			_solta(gi)
		"comprar", "recusar":
			if gi != turn or phase != "comprar":
				return NAO_VEZ
			var casa: int = p.casa
			if nome == "comprar":
				if p.notas < int(D.TABULEIRO[casa].preco):
					return "faltam notas"
				_compra(gi, casa, D.TABULEIRO[casa].preco)
				_segue()
			else:
				_diz("%s não quis: %s" % [p.name, D.TABULEIRO[casa].nome])
				phase = "acoes"
				if regras.leilao:
					_abre_leilao(casa)
				else:
					_segue()
		"lance", "passar_leilao":
			if phase != "leilao":
				return "não tem leilão agora"
			if gi in leilao.fora:
				return "você já saiu deste leilão"
			if leilao.quem == gi:
				return "o maior lance já é seu"
			if nome == "lance":
				var v = _int(arg)
				if v == null or v < lance_min():
					return "o lance é baixo"
				if v > p.notas:
					return "faltam notas"
				leilao.lance = v
				leilao.quem = gi
				_conta({"t": "lance", "quem": gi, "valor": v})
			else:
				leilao.fora.append(gi)
			_ve_leilao()
		"construir", "vender", "penhorar", "resgatar":
			var c = _int(arg)
			if c == null or c < 0 or c >= D.CASAS:
				return "escolha uma casa"
			var nao := impede(gi, nome, c)
			if nao != "":
				return nao
			_mexe_casa(gi, nome, c)
		"propor":
			return _propoe(gi, arg)
		"aceitar", "negar", "cancelar":
			if phase != "proposta" or gi != int(proposta.de if nome == "cancelar" else proposta.para):
				return "não tem proposta para você"
			_responde(nome == "aceitar")
		"desistir":
			var credor := -1
			for d in _fila:
				if d.quem == gi:
					credor = d.credor
					break
			_fale(gi, credor)
		"encerrar":
			if gi != turn or phase != "acoes":
				return NAO_VEZ
			_passa()
		_:
			return "ação desconhecida"
	return ""


## O host chama quando os segundos depois do último lance acabam.
func fecha_leilao() -> void:
	if phase != "leilao":
		return
	evento = {"n": int(evento.n) + 1, "lista": []}
	_fecha_leilao()


## O host chama se quiser acabar por tempo: vence o maior patrimônio.
func acaba() -> void:
	if phase == "fim" or players.is_empty():
		return
	evento = {"n": int(evento.n) + 1, "lista": []}
	for d in _fila:   # quem estava devendo paga o que tem antes da contagem
		_paga(d.quem, d.credor, mini(d.valor, players[d.quem].notas), d.porque)
	_fim()


# ---------------------------------------------------------------- dados e casas

func _rola(a: int, b: int) -> void:
	var p: Dictionary = players[turn]
	dados = [a, b]
	_conta({"t": "dados", "quem": turn, "a": a, "b": b})
	var dupla := a == b
	_de_novo = false
	if p.preso > 0:
		if dupla:   # saiu na sorte: anda, mas não joga de novo
			_solta(turn)
			_anda(a + b)
		elif p.preso >= 3:   # última tentativa: paga (ou fica devendo) e só depois anda
			_passos = a + b
			_deve(turn, FIANCA, -1, "saida")
			_segue()
		else:
			p.preso += 1
			_diz("%s continua no xilindró" % p.name)
			_segue()
		return
	if dupla:
		_duplas += 1
		if _duplas >= 3:
			_prende(turn)
			_segue()
			return
		_de_novo = true
	_anda(a + b)


func _anda(n: int) -> void:
	var p: Dictionary = players[turn]
	_vai(posmod(p.casa + n, D.CASAS), n > 0, false)


## Leva o da vez até a casa e resolve onde ele parou. direto = escorrega até lá em vez de contar as casas.
func _vai(para: int, frente: bool, direto: bool) -> void:
	var p: Dictionary = players[turn]
	var de: int = p.casa
	p.casa = para
	_conta({"t": "anda", "quem": turn, "de": de, "para": para, "frente": frente, "direto": direto})
	if frente and para <= de:
		_paga(-1, turn, regras.salario, "salario")
	_cai()


func _cai() -> void:
	var p: Dictionary = players[turn]
	var casa: int = p.casa
	var t: Dictionary = D.TABULEIRO[casa]
	match t.tipo:
		"lote", "transporte", "servico":
			if dono[casa] < 0:
				phase = "comprar"
				return
			if dono[casa] != turn and not penhor[casa]:
				var v := aluguel(casa) * (2 if _dobra else 1)
				if p.metade:
					p.metade = false
					v = maxi(1, v / 2)
				_diz("%s pagou %d de aluguel a %s" % [p.name, v, players[dono[casa]].name])
				_deve(turn, v, dono[casa], "aluguel")
		"taxa":
			_deve(turn, t.valor, -1, "taxa")
		"vai_preso":
			_prende(turn)
		"descanso":
			if pote > 0:
				var v := pote
				pote = 0
				p.notas += v
				_conta({"t": "paga", "de": -1, "para": turn, "valor": v, "porque": "pote"})
				_diz("%s achou %d na rede" % [p.name, v])
		"fofoca":
			_fofoca()
			return
	_segue()


func _fofoca() -> void:
	if _monte.is_empty():
		var guardada := players.any(func(q): return q.livres > 0)   # a carta de saída só volta ao monte depois de usada
		_monte = range(D.FOFOCAS.size()).filter(func(i): return not guardada or D.FOFOCAS[i].faz[0] != "livre")
		for i in range(_monte.size() - 1, 0, -1):   # com o sorteio do jogo (o shuffle() comum não aceita semente)
			var j := rng.randi() % (i + 1)
			var x = _monte[i]
			_monte[i] = _monte[j]
			_monte[j] = x
	carta = _monte.pop_back()
	_conta({"t": "carta", "quem": turn, "qual": carta})
	var p: Dictionary = players[turn]
	var faz: Array = D.FOFOCAS[carta].faz
	match faz[0]:
		"ganha":
			_paga(-1, turn, faz[1], "carta")
		"paga":
			_deve(turn, faz[1], -1, "carta")
		"anda":
			_anda(faz[1])
			return
		"vai":
			_vai(faz[1], true, true)
			return
		"perto":
			var c: int = p.casa
			while true:
				c = (c + 1) % D.CASAS
				if D.TABULEIRO[c].tipo == faz[1]:
					break
			_dobra = true   # regra oficial: quem chega por esta carta paga o dobro
			_vai(c, true, true)
			_dobra = false
			return
		"preso":
			_prende(turn)
		"livre":
			p.livres += 1
		"metade":
			p.metade = true
		"obras":
			var v := 0
			for c in D.CASAS:
				if dono[c] == turn and nivel[c] > 0:
					v += int(faz[1][1]) if nivel[c] >= D.ANDARES else int(nivel[c]) * int(faz[1][0])
			_deve(turn, v, -1, "carta")
		"cada":
			for i in vivos():
				if i != turn:
					_deve(i if faz[1] > 0 else turn, absi(faz[1]), turn if faz[1] > 0 else i, "carta")
	_segue()


func _prende(gi: int) -> void:
	var p: Dictionary = players[gi]
	_conta({"t": "anda", "quem": gi, "de": p.casa, "para": XILINDRO, "frente": false, "direto": true})
	_conta({"t": "preso", "quem": gi})
	p.casa = XILINDRO
	p.preso = 1
	_de_novo = false
	_diz("%s foi para o xilindró" % p.name)


func _solta(gi: int) -> void:
	players[gi].preso = 0
	_conta({"t": "solto", "quem": gi})
	_diz("%s saiu do xilindró" % players[gi].name)


func _compra(gi: int, casa: int, valor: int) -> void:
	_tira(gi, valor)
	dono[casa] = gi
	penhor[casa] = false
	nivel[casa] = 0
	_conta({"t": "compra", "quem": gi, "casa": casa, "valor": valor})
	_diz("%s comprou %s por %d" % [players[gi].name, D.TABULEIRO[casa].nome, valor])


func _mexe_casa(gi: int, nome: String, casa: int) -> void:
	var p: Dictionary = players[gi]
	var onde: String = D.TABULEIRO[casa].nome
	match nome:
		"construir":
			_tira(gi, custo_obra(casa))
			nivel[casa] += 1
			_conta({"t": "obra", "casa": casa, "nivel": nivel[casa], "quem": gi, "valor": -custo_obra(casa)})
			_diz("%s construiu em %s" % [p.name, onde])
		"vender":
			_da(gi, custo_obra(casa) / 2)
			nivel[casa] -= 1
			_conta({"t": "obra", "casa": casa, "nivel": nivel[casa], "quem": gi, "valor": custo_obra(casa) / 2})
			_diz("%s vendeu um andar em %s" % [p.name, onde])
		"penhorar":
			_da(gi, valor_penhor(casa))
			penhor[casa] = true
			_conta({"t": "penhor", "casa": casa, "sim": true, "quem": gi, "valor": valor_penhor(casa)})
			_diz("%s penhorou %s" % [p.name, onde])
		"resgatar":
			_tira(gi, custo_resgate(casa))
			penhor[casa] = false
			_conta({"t": "penhor", "casa": casa, "sim": false, "quem": gi, "valor": -custo_resgate(casa)})
			_diz("%s resgatou %s" % [p.name, onde])
	if phase == "divida":
		_segue()


# ---------------------------------------------------------------- leilão

func _abre_leilao(casa: int) -> void:
	leilao = {"casa": casa, "lance": 0, "quem": -1, "fora": range(players.size()).filter(func(i): return players[i].fora)}
	phase = "leilao"
	_conta({"t": "leilao", "casa": casa})
	_ve_leilao()


## Quem não alcança o próximo lance sai sozinho; sem ninguém para cobrir, fecha na hora.
func _ve_leilao() -> void:
	for i in vivos():
		if i != leilao.quem and not i in leilao.fora and players[i].notas < lance_min():
			leilao.fora.append(i)
	if vivos().all(func(i): return i == leilao.quem or i in leilao.fora):
		_fecha_leilao()


func _fecha_leilao() -> void:
	var l := leilao
	leilao = {}
	if l.quem >= 0:
		_compra(l.quem, l.casa, l.lance)
	else:
		_diz("Ninguém quis: %s" % D.TABULEIRO[l.casa].nome)
	_segue()


# ---------------------------------------------------------------- troca

## Um lado da troca que veio de fora: {casas, notas, livres} limpo, ou {} se não presta.
static func _lado(v: Variant) -> Dictionary:
	if not v is Dictionary:
		return {}
	var n = _int(v.get("notas", 0))
	var l = _int(v.get("livres", 0))
	var cs = v.get("casas", [])
	if n == null or l == null or n < 0 or l < 0 or not (cs is Array or cs is PackedInt32Array or cs is PackedInt64Array) or cs.size() > D.CASAS:
		return {}
	var casas: Array = []
	for x in cs:
		var c = _int(x)
		if c == null or c < 0 or c >= D.CASAS or c in casas:
			return {}
		casas.append(c)
	return {"casas": casas, "notas": n, "livres": l}


func _troca_ruim(t: Dictionary) -> String:
	for par in [[t.de, t.da], [t.para, t.quer]]:
		var p: Dictionary = players[par[0]]
		if p.fora:
			return "essa pessoa saiu do jogo"
		if p.notas < par[1].notas:
			return "faltam notas"
		if p.livres < par[1].livres:
			return "falta a carta de saída"
		for c in par[1].casas:
			if dono[c] != par[0]:
				return "a casa mudou de dono"
			if grupo_com_obra(c):
				return "venda as obras do grupo antes"
	for par in [[t.de, t.da, t.quer], [t.para, t.quer, t.da]]:
		var j := juros(par[2].casas)
		if j > 0 and players[par[0]].notas - par[1].notas + par[2].notas < j:
			return "faltam notas para os juros da penhorada"
	return ""


func _propoe(gi: int, arg: Variant) -> String:
	if not _mexe(gi, true):
		return NAO_VEZ
	if propostas[gi] >= MAX_PROPOSTAS:
		return "só duas propostas por vez"
	if not arg is Dictionary:
		return "proposta inválida"
	var para = _int(arg.get("para"))
	if para == null or para < 0 or para >= players.size() or para == gi or players[para].fora:
		return "escolha alguém"
	var da := _lado(arg.get("da"))
	var quer := _lado(arg.get("quer"))
	if da.is_empty() or quer.is_empty():
		return "proposta inválida"
	if [da, quer].all(func(l): return l.casas.is_empty() and l.notas == 0 and l.livres == 0):
		return "a proposta está vazia"
	if [da, quer].all(func(l): return l.casas.is_empty() and l.livres == 0):
		return "só notas não vale: ninguém empresta dinheiro"
	var t := {"de": gi, "para": para, "da": da, "quer": quer}
	var nao := _troca_ruim(t)
	if nao != "":
		return nao
	propostas[gi] += 1
	recusadas[chave(gi, para, quer.casas)] = rodada
	proposta = t
	_volta = phase
	phase = "proposta"
	_diz("%s fez uma proposta a %s" % [players[gi].name, players[para].name])
	return ""


static func chave(de: int, para: int, casas: Array) -> String:
	return "%d>%d>%s" % [de, para, casas]


func _responde(sim: bool) -> void:
	var t := proposta
	proposta = {}
	phase = _volta
	if sim and _troca_ruim(t) == "":
		for par in [[t.de, t.para, t.da], [t.para, t.de, t.quer]]:
			players[par[0]].notas -= par[2].notas
			players[par[1]].notas += par[2].notas
			players[par[0]].livres -= par[2].livres
			players[par[1]].livres += par[2].livres
			for c in par[2].casas:
				dono[c] = par[1]
		_conta({"t": "troca", "de": t.de, "para": t.para, "da": t.da, "quer": t.quer})
		_diz("%s e %s fizeram negócio" % [players[t.de].name, players[t.para].name])
		_paga(t.de, -1, juros(t.quer.casas), "juros")
		_paga(t.para, -1, juros(t.da.casas), "juros")
	else:
		_conta({"t": "recusa", "quem": t.para})
	if phase == "divida":
		_segue()


# ---------------------------------------------------------------- dinheiro

func _tira(gi: int, v: int) -> void:   # para o banco
	players[gi].notas -= v
	banco_entrou += v


func _da(gi: int, v: int) -> void:     # do banco
	players[gi].notas += v
	banco_saiu += v


## Passa dinheiro de um para outro (-1 = banco). Quem paga já tem. Taxas e multas vão para o pote, se a regra estiver ligada.
func _paga(de: int, para: int, v: int, porque: String) -> void:
	if v <= 0:
		return
	if de < 0:
		_da(para, v)
	elif para >= 0:
		players[de].notas -= v
		players[para].notas += v
	elif regras.descanso and porque != "juros":
		players[de].notas -= v
		pote += v
	else:
		_tira(de, v)
	_conta({"t": "paga", "de": de, "para": para, "valor": v, "porque": porque})


func _deve(quem: int, v: int, credor: int, porque: String) -> void:
	if v > 0:
		_fila.append({"quem": quem, "valor": v, "credor": credor, "porque": porque})


## Cobra o que está na fila; quem não tem trava o jogo na fase "divida". Sem dívida, a vez continua.
func _segue() -> void:
	if phase == "fim":
		return
	divida = {}
	while not _fila.is_empty():
		var d: Dictionary = _fila[0]
		if players[d.quem].notas < d.valor:
			divida = {"quem": d.quem, "valor": d.valor, "credor": d.credor}
			phase = "divida"
			return
		_fila.pop_front()
		_paga(d.quem, d.credor, d.valor, d.porque)
	if players[turn].fora:
		_passa()
	elif _passos > 0:
		var n := _passos
		_passos = 0
		_solta(turn)
		_anda(n)
	else:
		phase = "rolar" if _de_novo else "acoes"


## Saiu do jogo: as obras viram dinheiro e tudo vai para o credor, ou volta para o banco.
func _fale(gi: int, credor: int) -> void:
	var p: Dictionary = players[gi]
	var j := juros(range(D.CASAS).filter(func(c): return dono[c] == gi)) if credor >= 0 else 0
	for c in D.CASAS:
		if dono[c] == gi:
			if nivel[c] > 0:
				_da(gi, int(nivel[c]) * (custo_obra(c) / 2))
				nivel[c] = 0
			dono[c] = credor
			if credor < 0:
				penhor[c] = false
	var v: int = p.notas
	if credor >= 0:
		p.notas = 0
		players[credor].notas += v
		players[credor].livres += p.livres
	else:
		_tira(gi, v)
	p.livres = 0
	p.preso = 0
	p.metade = false
	p.fora = true
	_conta({"t": "faliu", "quem": gi, "credor": credor, "valor": v})
	_diz("%s faliu" % p.name)
	_fila = _fila.filter(func(d): return d.quem != gi and d.credor != gi)
	_deve(credor, j, -1, "juros")   # as penhoradas que o credor herdou
	if vivos().size() <= 1:
		_fim()
		return
	if phase == "proposta" and gi in [proposta.de, proposta.para]:
		proposta = {}
		phase = _volta
	if phase == "leilao":
		if leilao.quem == gi:   # o maior lance saiu junto: começa de novo com quem não passou
			leilao.quem = -1
			leilao.lance = 0
		_ve_leilao()
	elif phase == "divida":
		_segue()
	elif gi == turn and phase != "proposta":
		_passa()


# ---------------------------------------------------------------- vez e fim

func _passa() -> void:
	_duplas = 0
	_de_novo = false
	_passos = 0
	propostas.fill(0)
	for k in players.size():
		turn = (turn + 1) % players.size()
		if turn == _primeiro:
			rodada += 1
		if not players[turn].fora:
			break
	if regras.rodadas > 0 and rodada > regras.rodadas:
		rodada = regras.rodadas
		_fim()
		return
	phase = "rolar"


func _fim() -> void:
	var v := vivos()
	v.sort_custom(func(a, b):
		var x := [patrimonio(a), players[a].notas]
		var y := [patrimonio(b), players[b].notas]
		return a < b if x == y else x > y)
	winner = v[0]
	phase = "fim"
	leilao = {}
	proposta = {}
	divida = {}
	_fila = []
	_conta({"t": "fim", "quem": winner})
	_diz("%s é o dono da praça!" % players[winner].name)


func _conta(e: Dictionary) -> void:
	evento.lista.append(e)


func _diz(t: String) -> void:
	log_lines.push_front(t)
	if log_lines.size() > 8:
		log_lines.pop_back()


# ---------------------------------------------------------------- rede

const COPIA := ["players", "dono", "nivel", "penhor", "turn", "rodada", "dados", "phase", "leilao", "proposta", "divida", "carta", "pote", "log_lines", "winner", "evento", "regras", "propostas"]


func snapshot() -> Dictionary:
	var s := {}
	for k in COPIA:
		var v = get(k)
		s[k] = v.duplicate(true) if v is Array or v is Dictionary else v
	s["patrimonio"] = range(players.size()).map(func(i): return patrimonio(i))
	return s


## No cliente: um jogo só de leitura, para usar pode(), impede() e as contas.
static func de_snapshot(s: Dictionary) -> RefCounted:
	var g := new()
	for k in COPIA:
		if s.has(k):
			var v = s[k]
			g.set(k, v.duplicate(true) if v is Array or v is Dictionary else v)
	return g
