## Regras do mata-mata, sem cena nem rede: vida, dano, munição, times, pontos e tempo. Quem manda é o host.
## O modo de ondas pode usar o mesmo arquivo: quem é bicho e quem é gente é só um dado de cada um.
extends RefCounted

const Dados := preload("res://scripts/arena/arena_armas.gd")
const NOMES := ["pistola", "costureira", "escopeta", "fuzil", "olheiro", "frigideira", "torradeira", "grampeador", "batedeira"]   # o número da arma na rede
const TIMES := ["Vermelho", "Azul", "Verde", "Amarelo"]
const CORES := [Color(0.95, 0.25, 0.22), Color(0.25, 0.5, 1.0), Color(0.25, 0.8, 0.35), Color(1.0, 0.8, 0.2)]
const LOTACAO := 12
const VOLTA := 4.0
const PROTEGE := 2.0
const ALVOS := [10, 20, 30, 50]
const MINUTOS := [2, 3, 5, 10]
const RODADAS := [1, 2, 3, 4, 6]
const MAPAS := ["oeste", "vegas", "sombrio", "sorteio", "casa", "ossos"]
const PADRAO := {"modo": "mata", "alvo": 20, "rodadas": 3, "minutos": 5, "bichos": 5, "nivel": 1, "fogo_amigo": false, "mapa": "oeste"}

var regras := PADRAO.duplicate()
var fase := "espera"          # espera, jogo, fim
var tempo := 0.0              # segundos que faltam
var agora := 0.0
var gente := {}               # id → ficha (nova()); bichos têm id negativo
var _corte := -1              # em quantos times o "Equilibrar" dividiu da última vez


## Regras que vieram da tela ou da rede: só o que existe, dentro da faixa.
static func limpa(d: Variant) -> Dictionary:
	var r := PADRAO.duplicate()
	if not d is Dictionary:
		return r
	for k in r:
		if not (d as Dictionary).has(k):
			continue
		var v: Variant = d[k]
		if k == "fogo_amigo":
			if v is bool or v is int:
				r[k] = bool(v)
			continue
		if k == "modo":
			if v is String and v in ["mata", "ondas", "esconde"]:
				r[k] = v
			continue
		if k == "mapa":
			if v is String and v in MAPAS:
				r[k] = v
			continue
		if not (v is int or (v is float and is_finite(v))):
			continue
		var n := int(v)
		match k:
			"alvo": r[k] = n if n in ALVOS else r[k]
			"minutos": r[k] = n if n in MINUTOS else r[k]
			"rodadas": r[k] = n if n in RODADAS else r[k]
			"bichos": r[k] = clampi(n, 0, 10)
			"nivel": r[k] = clampi(n, 0, 2)
	if r.mapa == "ossos" and r.modo == "esconde":
		r.mapa = "sombrio"
	if r.mapa == "casa" and r.modo != "esconde":   # a casa é só do esconde-esconde
		r.mapa = "oeste"
	return r


func entra(id: int, nome: String, visual: String, bicho := false, time := -1) -> Dictionary:
	var f := {"nome": nome, "visual": visual, "bicho": bicho, "time": clampi(time, -1, 3), "arma": "fuzil", "vivo": false, "vida": 0.0, "volta": 0.0, "protegido": 0.0, "sem_dano": 0.0,
		"classe": "sobrevivente", "pares": [], "pente": {}, "reserva": {}, "abacaxis": 0, "rec": 0.0, "rec_arma": "", "ultimo": -10.0, "folga": 0.0, "abates": 0, "quedas": 0, "ajudas": 0, "pontos": 0, "danos": {}, "vidas": 0, "ping": 0}
	gente[id] = f
	return f


func sai(id: int) -> void:
	gente.erase(id)
	for f in gente.values():
		f.danos.erase(id)


## Ondas de esqueletos: todo mundo do mesmo lado, sem relógio e sem alvo de pontos (ondas_regras.gd).
func ondas() -> bool:
	return str(regras.modo) == "ondas"


## Esconde-esconde: time 0 procura, time 1 vira objeto. Rodadas e relógio são do arena_esconde.gd.
func esconde() -> bool:
	return str(regras.modo) == "esconde"


func mata() -> bool:
	return not ondas() and not esconde()


## Quanto o dano de cada arma vale neste modo. Tiro de Olheiro na cabeça continua derrubando na hora.
func vale(nome: String, cabeca: bool) -> float:
	if not mata():
		return 1.0
	return 1.35 if nome == "olheiro" and cabeca else float(Dados.FORTES.get(nome, 1.0))


func inimigos(a: int, b: int) -> bool:
	if ondas() or a == b or not gente.has(a) or not gente.has(b):
		return false
	return int(gente[a].time) < 0 or gente[a].time != gente[b].time


## Pode tirar vida? (o próprio abacaxi machuca quem jogou)
func machuca(autor: int, alvo: int) -> bool:
	return autor == alvo or inimigos(autor, alvo) or (bool(regras.fogo_amigo) and gente.has(alvo) and not ondas())


func escolhe_time(id: int, t: int) -> void:
	if gente.has(id) and t >= -1 and t <= 3:
		gente[id].time = t


func escolhe_arma(id: int, nome: String) -> bool:
	if not gente.has(id) or not nome in Dados.PRINCIPAIS:
		return false
	gente[id].arma = nome
	return true


## Divide todo mundo em times iguais. Apertar de novo muda para 3 ou 4 times quando dá certo.
func equilibra(ordem: Array = []) -> void:
	var ids := ordem if not ordem.is_empty() else gente.keys()
	if ids.size() < 2:
		return
	var opcoes: Array = [2]
	for k in [3, 4]:
		if ids.size() % k == 0 and ids.size() / k >= 2:
			opcoes.append(k)
	_corte = (_corte + 1) % opcoes.size()
	var n: int = opcoes[_corte]
	var g := ids.filter(func(i): return not gente[i].bicho) + ids.filter(func(i): return gente[i].bicho)   # gente primeiro: os bichos ficam espalhados
	for i in g.size():
		gente[g[i]].time = i % n


func sem_times() -> void:
	for f in gente.values():
		f.time = -1
	_corte = -1


## Alguém escolheu time e os bichos não: eles completam os times (um time só → vão para o outro lado).
func completa_times() -> void:
	var cont := {}
	for f in gente.values():
		if not f.bicho and int(f.time) >= 0:
			cont[int(f.time)] = 0
	if cont.is_empty():
		return
	if cont.size() == 1:
		cont[1 if cont.has(0) else 0] = 0
	for f in gente.values():
		if cont.has(int(f.time)):
			cont[int(f.time)] += 1
	for f in gente.values():
		if f.bicho and int(f.time) < 0:
			var t: int = cont.keys()[0]
			for k in cont:
				if cont[k] < cont[t]:
					t = k
			f.time = t
			cont[t] += 1


## Só começa se existir alguém para enfrentar.
func pode_comecar() -> bool:
	if esconde():
		return gente.size() >= 2
	if ondas():
		return not gente.is_empty()
	for a in gente:
		for b in gente:
			if inimigos(a, b):
				return true
	return false


func comeca() -> void:
	fase = "jogo"
	tempo = float(regras.minutos) * 60.0
	for f in gente.values():
		f.merge({"abates": 0, "quedas": 0, "ajudas": 0, "pontos": 0, "vivo": false, "volta": 0.0, "danos": {}}, true)


func nasce(id: int) -> void:
	var f: Dictionary = gente[id]
	f.vivo = true
	if mata():
		f.vida_max = float(Dados.VIDA_MATA)
	elif esconde():
		f.erase("vida_max")
	f.vida = float(f.get("vida_max", Dados.VIDA)) if mata() else float(Dados.VIDA)
	f.protegido = PROTEGE
	f.sem_dano = 0.0
	f.rec = 0.0
	f.rec_arma = ""
	f.danos = {}
	f.vidas += 1
	if not ondas():
		f.pares = []
	if ondas() and int(f.vidas) > 1 and f.pente.has(f.arma):   # nas ondas a munição é a que sobrou
		return
	f.abacaxis = 1
	for n in [f.arma, "pistola", "frigideira"]:
		f.pente[n] = Dados.capacidade(n, f.pares)
		f.reserva[n] = int(Dados.ARMAS[n].reserva)


## Caixa do mapa: enche a reserva e dá um abacaxi. false = não precisava de nada (a caixa fica).
func pega_caixa(id: int) -> bool:
	var f: Dictionary = gente.get(id, {})
	if f.is_empty() or not f.vivo:
		return false
	var mudou := false
	for n in [f.arma, "pistola"]:
		if int(f.reserva.get(n, 0)) < int(Dados.ARMAS[n].reserva):
			f.reserva[n] = int(Dados.ARMAS[n].reserva)
			mudou = true
	if int(f.abacaxis) < int(Dados.ABACAXI.leva):
		f.abacaxis += 1
		mudou = true
	return mudou


func tem_arma(id: int, nome: String) -> bool:
	return gente.has(id) and (nome == gente[id].arma or nome in ["pistola", "frigideira"])


## Um tiro: confere vida, cadência (com folga para a internet) e munição, e gasta. "" = valeu.
func gasta(id: int, nome: String) -> String:
	if fase != "jogo" or not gente.has(id) or not gente[id].vivo:
		return "morto"
	if not tem_arma(id, nome):
		return "sem a arma"
	var f: Dictionary = gente[id]
	var a: Dictionary = Dados.ARMAS[nome]
	if f.rec_arma != "":
		if f.rec_arma == nome and f.rec < 0.3:   # a recarga dele acabou um tiquinho antes da minha
			_enche(f)
		else:
			f.rec_arma = ""   # trocou de arma ou atirou no meio: a recarga não valeu
	# cadência: quem atira no ritmo certo junta uma folga pequena, que paga pacotes que chegaram embolados
	var cad := Dados.intervalo(nome, f.pares)
	f.folga = minf(float(f.folga) + (agora - float(f.ultimo)), maxf(cad * 1.2, 0.3))
	f.ultimo = agora
	if f.folga < cad * 0.9:
		return "rápido demais"
	f.folga -= cad * 0.96
	if int(a.pente) > 0:
		if int(f.pente.get(nome, 0)) <= 0:
			return "sem bala"
		f.pente[nome] -= 1
	f.protegido = 0.0
	return ""


func recarrega(id: int, nome: String) -> bool:
	if not tem_arma(id, nome) or not gente[id].vivo or gente[id].rec_arma == nome:
		return false
	var f: Dictionary = gente[id]
	if int(f.pente.get(nome, 0)) >= Dados.capacidade(nome, f.pares) or int(f.reserva.get(nome, 0)) <= 0:
		return false
	f.rec_arma = nome
	f.rec = Dados.tempo_recarga(nome, int(f.pente[nome]), int(f.reserva[nome]), f.pares) * float(f.get("rec_k", 1.0))
	return true


func _enche(f: Dictionary) -> void:
	var n: String = f.rec_arma
	var poe := mini(Dados.capacidade(n, f.pares) - int(f.pente[n]), int(f.reserva[n]))
	f.pente[n] += poe
	f.reserva[n] -= poe
	f.rec_arma = ""
	f.rec = 0.0


func joga_abacaxi(id: int) -> bool:
	if fase != "jogo" or not gente.has(id) or not gente[id].vivo or int(gente[id].abacaxis) <= 0:
		return false
	gente[id].abacaxis -= 1
	gente[id].protegido = 0.0
	return true


## Dano de um bago: inteiro até o alcance, caindo até a metade no dobro dele.
static func dano_de(nome: String, dist: float, cabeca: bool) -> float:
	var a: Dictionary = Dados.ARMAS[nome]
	var d := float(a.dano) * lerpf(1.0, 0.5, clampf(dist / float(a.alcance) - 1.0, 0.0, 1.0))
	return d * (float(a.cabeca) if cabeca else 1.0)


static func dano_abacaxi(dist: float) -> float:
	var r := float(Dados.ABACAXI.raio)
	return 0.0 if dist >= r else float(Dados.ABACAXI.dano) * lerpf(1.0, 0.25, clampf((dist - 0.8) / (r - 0.8), 0.0, 1.0))


## Tira vida e conta os pontos. Devolve {dano, morreu, ajudou}; dano 0 = não valeu.
func fere(alvo: int, autor: int, quanto: float) -> Dictionary:
	var nada := {"dano": 0.0, "morreu": false}
	if fase != "jogo" or not gente.has(alvo) or not is_finite(quanto) or quanto <= 0.0:
		return nada
	var f: Dictionary = gente[alvo]
	if not f.vivo or f.protegido > 0.0 or not (machuca(autor, alvo) or not gente.has(autor)):
		return nada
	var d := minf(quanto, f.vida)
	f.vida -= d
	f.sem_dano = 0.0
	if autor != alvo:
		f.danos[autor] = float(f.danos.get(autor, 0.0)) + d
	if f.vida > 0.01:
		return {"dano": d, "morreu": false}
	f.vida = 0.0
	f.vivo = false
	f.volta = VOLTA
	f.quedas += 1
	f.rec_arma = ""
	if autor != alvo and gente.has(autor):
		if inimigos(autor, alvo):
			gente[autor].abates += 1
			gente[autor].pontos += 1
		else:
			gente[autor].pontos -= 1
	elif autor == alvo:
		f.pontos -= 1
	for id in f.danos:
		if id != autor and gente.has(id) and inimigos(id, alvo) and float(f.danos[id]) >= 40.0:
			gente[id].ajudas += 1
	_confere_fim()
	return {"dano": d, "morreu": true}


## Relógio: cura, proteção, recarga e volta. Devolve {nasce: [ids], fim: bool, encheu: [ids]}.
func passa(delta: float) -> Dictionary:
	agora += delta
	var ev := {"nasce": [], "encheu": [], "fim": false}
	if fase != "jogo":
		return ev
	for id in gente:
		var f: Dictionary = gente[id]
		if not f.vivo:
			f.volta -= delta
			if f.volta <= 0.0:
				ev.nasce.append(id)
			continue
		f.protegido = maxf(0.0, f.protegido - delta)
		f.sem_dano += delta
		if f.sem_dano > (Dados.CURA_ESPERA_MATA if mata() else Dados.CURA_ESPERA):
			f.vida = maxf(f.vida, minf(float(f.get("vida_max", Dados.VIDA)), f.vida + (Dados.CURA_MATA if mata() else Dados.CURA) * delta))
		if f.rec_arma != "":
			f.rec -= delta
			if f.rec <= 0.0:
				_enche(f)
				ev.encheu.append(id)
	if not ondas():
		tempo = maxf(0.0, tempo - delta)
	if tempo <= 0.0 and not ondas() and not esconde():
		fase = "fim"
	ev.fim = fase == "fim"
	return ev


func _confere_fim() -> void:
	if ondas() or esconde():
		return
	for l in placar():
		if int(l.pontos) >= int(regras.alvo):
			fase = "fim"


## Placar: uma linha por time e uma por pessoa sem time, do maior para o menor.
func placar() -> Array:
	var t := {}
	var out: Array = []
	for id in gente:
		var f: Dictionary = gente[id]
		if int(f.time) < 0 or esconde():
			out.append({"nome": f.nome, "pontos": int(f.pontos), "time": -1, "id": id, "quedas": int(f.quedas), "cor": Color(0.92, 0.9, 0.84)})
			continue
		if not t.has(f.time):
			t[f.time] = {"nome": TIMES[f.time], "pontos": 0, "time": int(f.time), "id": 0, "quedas": 0, "cor": CORES[f.time]}
			out.append(t[f.time])
		t[f.time].pontos += int(f.pontos)
		t[f.time].quedas += int(f.quedas)
	out.sort_custom(func(a, b): return a.pontos > b.pontos or (a.pontos == b.pontos and a.quedas < b.quedas))
	return out


## Quem ganhou: a primeira linha, ou {} no empate de pontos.
func vencedor() -> Dictionary:
	var p := placar()
	if p.is_empty() or (p.size() > 1 and p[0].pontos == p[1].pontos):
		return {}
	return p[0]
