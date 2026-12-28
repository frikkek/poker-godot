## Donos da Praça: tabuleiro, preços e cartas (tudo nosso). Só dados: as regras ficam em donos_game.gd.
## Casas em volta do tabuleiro, no sentido do relógio visto de cima, começando na Largada (0). Cantos: 0, 8, 16 e 24.
extends RefCounted

const CASAS := 32
## tipo: largada, cadeia, descanso, vai_preso, lote, transporte, servico, fofoca, taxa
const TABULEIRO := [
	{"tipo": "largada", "nome": "Largada"},
	{"tipo": "lote", "nome": "Carrinho de Pipoca", "grupo": 0, "preco": 60},
	{"tipo": "fofoca", "nome": "Fofoca"},
	{"tipo": "lote", "nome": "Banca do Jornal", "grupo": 0, "preco": 80},
	{"tipo": "transporte", "nome": "Ponto do Bonde", "preco": 200},
	{"tipo": "lote", "nome": "Barraca do Caldo", "grupo": 1, "preco": 100},
	{"tipo": "lote", "nome": "Barbearia do Bigode", "grupo": 1, "preco": 100},
	{"tipo": "lote", "nome": "Sebo da Coruja", "grupo": 1, "preco": 120},
	{"tipo": "cadeia", "nome": "Xilindró"},
	{"tipo": "lote", "nome": "Padaria do Sonho", "grupo": 2, "preco": 140},
	{"tipo": "servico", "nome": "Caixa-d'Água", "preco": 150},
	{"tipo": "lote", "nome": "Sorveteria Polar", "grupo": 2, "preco": 140},
	{"tipo": "lote", "nome": "Loja de Chapéus", "grupo": 2, "preco": 160},
	{"tipo": "transporte", "nome": "Balsa do Jacaré", "preco": 200},
	{"tipo": "lote", "nome": "Fliperama do Guaxinim", "grupo": 3, "preco": 180},
	{"tipo": "lote", "nome": "Estúdio do Sapo", "grupo": 3, "preco": 200},
	{"tipo": "descanso", "nome": "Rede na Sombra"},
	{"tipo": "lote", "nome": "Boteco da Sinuca", "grupo": 4, "preco": 220},
	{"tipo": "fofoca", "nome": "Fofoca"},
	{"tipo": "lote", "nome": "Cantina da Vó", "grupo": 4, "preco": 220},
	{"tipo": "lote", "nome": "Cinema Pipoca", "grupo": 4, "preco": 240},
	{"tipo": "transporte", "nome": "Balão do Tucano", "preco": 200},
	{"tipo": "lote", "nome": "Circo do Macaco", "grupo": 5, "preco": 260},
	{"tipo": "lote", "nome": "Teatro da Gata", "grupo": 5, "preco": 280},
	{"tipo": "vai_preso", "nome": "Camburão"},
	{"tipo": "lote", "nome": "Hotel Banheira", "grupo": 6, "preco": 300},
	{"tipo": "servico", "nome": "Vaga-lumes S.A.", "preco": 150},
	{"tipo": "lote", "nome": "Joalheria do Barão", "grupo": 6, "preco": 320},
	{"tipo": "transporte", "nome": "Trem da Meia-Noite", "preco": 200},
	{"tipo": "lote", "nome": "Cassino do Leão", "grupo": 7, "preco": 360},
	{"tipo": "taxa", "nome": "Taxa da Prefeitura", "valor": 120},
	{"tipo": "lote", "nome": "Palácio da Praça", "grupo": 7, "preco": 400}]

const CORES := [Color(0.55, 0.36, 0.22), Color(0.36, 0.76, 0.86), Color(0.93, 0.45, 0.68), Color(0.96, 0.56, 0.16),
	Color(0.86, 0.16, 0.18), Color(0.97, 0.8, 0.14), Color(0.16, 0.62, 0.32), Color(0.2, 0.28, 0.72)]
const OBRA := [50, 50, 100, 100, 150, 150, 200, 200]        # quanto custa cada andar, por grupo
const ANDARES := 5               # 1 a 4 = andares do sobrado; 5 = prédio com letreiro
## Aluguel de lote: preço × fator (arredondado de 5 em 5). [vazio, 1, 2, 3, 4 andares, prédio]
const FATOR := [0.09, 0.4, 1.0, 2.1, 2.7, 3.3]
const ALUGUEL_TRANSPORTE := [25, 50, 100, 200]              # por quantos do dono
const MULT_SERVICO := [4, 10]    # vezes a soma dos dados, por quantos do dono

## Cartas de fofoca. faz: ganha n | paga n | anda n | vai casa (recebe se passar na Largada) | perto "transporte" | preso | livre (guarda) |
## obras [por andar, por prédio] | cada n (recebe de cada um; negativo = paga a cada um) | metade (paga metade do aluguel na próxima vez)
const FOFOCAS := [
	{"texto": "Seu bolo ganhou o concurso da praça.", "faz": ["ganha", 100]},
	{"texto": "Acharam sua carteira. Com dinheiro dentro!", "faz": ["ganha", 50]},
	{"texto": "Você vendeu a sogra no brechó. Era um quadro.", "faz": ["ganha", 150]},
	{"texto": "O pombo levou seu troco.", "faz": ["paga", 40]},
	{"texto": "Multa por dançar em cima do chafariz.", "faz": ["paga", 80]},
	{"texto": "Dentista do Jacaré. São muitos dentes.", "faz": ["paga", 100]},
	{"texto": "Vento a favor: ande 3 casas.", "faz": ["anda", 3]},
	{"texto": "Esqueceu o fogão ligado: volte 3 casas.", "faz": ["anda", -3]},
	{"texto": "Atalho! Vá direto para a Largada.", "faz": ["vai", 0]},
	{"texto": "Convite para a estreia: vá ao Cinema Pipoca.", "faz": ["vai", 20]},
	{"texto": "O prefeito quer te ver: vá ao Palácio da Praça.", "faz": ["vai", 31]},
	{"texto": "Perdeu a hora: vá ao próximo transporte. Se tiver dono, pague o dobro.", "faz": ["perto", "transporte"]},
	{"texto": "Contaram que foi você. Direto para o Xilindró!", "faz": ["preso"]},
	{"texto": "O guarda te deve um favor. Guarde: sai do Xilindró de graça.", "faz": ["livre"]},
	{"texto": "Infiltração! Pague 25 por andar e 100 por prédio.", "faz": ["obras", [25, 100]]},
	{"texto": "É seu aniversário! Cada um te dá 25.", "faz": ["cada", 25]},
	{"texto": "Rodada por sua conta: pague 20 a cada um.", "faz": ["cada", -20]},
	{"texto": "O dono é seu primo: metade do próximo aluguel.", "faz": ["metade"]}]

## Peões (modelos donos_peao_<nome>.glb).
const PEOES := ["leao", "caca_niquel", "pato", "jukebox", "piano", "banana"]   # coisas do próprio jogo em miniatura


static func aluguel_lote(casa: int, nivel: int, completo: bool) -> int:
	var a: float = float(TABULEIRO[casa].preco) * float(FATOR[nivel])
	if nivel == 0 and completo:
		a *= 2.0
	return maxi(5, int(round(a / 5.0)) * 5)


static func do_grupo(g: int) -> Array:
	return range(CASAS).filter(func(i): return TABULEIRO[i].get("grupo", -1) == g)
