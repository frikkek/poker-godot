## Personagens do clube (bichos cartoon originais). Cada um tem visual, jeito de jogar,
## voz (tom dos "blips") e falas para cada situação.
## Estilo de jogo (bot.gd): tight = joga menos mãos, aggr = aposta mais, bluff = blefa, loose = paga mais.
extends RefCounted

const LIST := [
	{
		"id": "tartaruga", "name": "Vó Cida", "species": "tortoise",
		"skin": Color(0.45, 0.7, 0.35), "shirt": Color(0.62, 0.42, 0.75),
		"pitch": 0.8, "item": "a dentadura de ouro",
		"style": {"tight": 0.12, "aggr": 0.35, "bluff": 0.03, "loose": -0.05},
		"lines": {
			"greet": ["Sentem-se, crianças. A vó vai ensinar.", "Trouxe bolo. Mas não vou dar fichas."],
			"check": ["Passo, meu bem.", "Mesa. Com calma se vai longe."],
			"call": ["Pago. Devagarinho.", "Tô dentro, querido."],
			"raise": ["Aumento! A vó não brinca.", "Hmm... mais um pouquinho."],
			"allin": ["TUDO! Igual no bingo de 1962!", "Vou com a casa toda!"],
			"fold": ["Essa não presta. Fora.", "Paciência é virtude."],
			"win": ["Hihihi! A vó ainda tem dente!", "Obrigada pela mesada!"],
			"lose": ["Ai, minha coluna...", "No meu tempo isso era proibido."],
			"bust": ["Lá se vai a dentadura... Socorro!"],
			"shock": ["Minha nossa senhora!", "Que menino ousado!"],
			"taunt": ["Cuidado, apressadinho.", "Quem corre cansa, sabia?"],
			"idle": ["Alguém quer um docinho?", "Esse feltro precisa de crochê."],
		},
	},
	{
		"id": "guaxinim", "name": "Juca Guaxinim", "species": "raccoon",
		"skin": Color(0.55, 0.55, 0.6), "shirt": Color(0.85, 0.25, 0.2),
		"pitch": 1.25, "item": "o boné da sorte",
		"style": {"tight": -0.12, "aggr": 0.55, "bluff": 0.22, "loose": 0.05},
		"lines": {
			"greet": ["E aí, otários! Digo... amigos!", "Quem quer perder primeiro?"],
			"check": ["Tô só olhando, hehe.", "Passo... por enquanto."],
			"call": ["Pago pra ver, malandro.", "Vai, eu vou."],
			"raise": ["Aumentei! Tá com medinho?", "Sobe essa aposta aí!"],
			"allin": ["ALL-IN! Confia no pai!", "Tudo! Sem medo de ser feliz!"],
			"fold": ["Era blefe... ou não. Hehe.", "Larguei. Dessa vez."],
			"win": ["HAHA! Limpei a mesa!", "Mais um golpe perfeito!"],
			"lose": ["Ei! Isso foi armado!", "Quem roubou meu pote?!"],
			"bust": ["Meu boné da sorte! NÃÃÃO!"],
			"shock": ["Opa! Que doido!", "Caraca, mano!"],
			"taunt": ["Isso aí é blefe, eu sinto o cheiro!", "Vai com calma, campeão."],
			"idle": ["Alguém viu meu lanche?", "Essas fichas são de chocolate?"],
		},
	},
	{
		"id": "coruja", "name": "Prof. Coruja", "species": "owl",
		"skin": Color(0.55, 0.38, 0.22), "shirt": Color(0.2, 0.35, 0.65),
		"pitch": 1.05, "item": "a calculadora de bolso",
		"style": {"tight": 0.08, "aggr": 0.2, "bluff": 0.05, "loose": 0.0},
		"lines": {
			"greet": ["Probabilidade a meu favor: 61,4%.", "Boa noite. Que a estatística nos guie."],
			"check": ["Passo. Calculado.", "Mesa, segundo a teoria."],
			"call": ["Pago. As chances justificam.", "Matematicamente aceitável."],
			"raise": ["Aumento, com base em dados.", "Elevo a aposta. Hu-hu."],
			"allin": ["All-in! A equação é clara!", "Tudo! Q.E.D.!"],
			"fold": ["Desisto. Valor esperado negativo.", "Os números não mentem."],
			"win": ["Exatamente como previ!", "Hu-hu! A ciência vence!"],
			"lose": ["Impossível! Refazer os cálculos!", "Um desvio padrão... de azar."],
			"bust": ["Minha calculadora! Isso não estava no modelo!"],
			"shock": ["Que jogada irracional!", "Hu?! Fascinante!"],
			"taunt": ["Sua aposta é estatisticamente duvidosa.", "Já calculei você."],
			"idle": ["Sabiam que existem 2.598.960 mãos?", "Vou anotar isso."],
		},
	},
	{
		"id": "buldogue", "name": "Bento Buldogue", "species": "bulldog",
		"skin": Color(0.82, 0.66, 0.45), "shirt": Color(0.35, 0.25, 0.15),
		"pitch": 0.65, "item": "a fivela de prata",
		"style": {"tight": -0.05, "aggr": 0.15, "bluff": 0.04, "loose": 0.2},
		"lines": {
			"greet": ["Uai, bora jogar um carteado!", "Cheguei, sô! Cadê o café?"],
			"check": ["Passo, sô.", "Deixa quieto."],
			"call": ["Pago! Sempre pago!", "Pago pra ver, uai!"],
			"raise": ["Aumento, trem bão!", "Bota mais lenha nessa fogueira!"],
			"allin": ["VAI TUDO, SÔ!", "Toda a boiada no pote!"],
			"fold": ["Hmpf. Larguei.", "Essa não deu, não."],
			"win": ["Iiiirrraaa! Ganhei!", "Trem bão demais!"],
			"lose": ["Arre égua!", "Grrr... perdi o rodeio."],
			"bust": ["Minha fivela de prata! Tô quebrado!"],
			"shock": ["Ôxe! Que coragem!", "Vixe Maria!"],
			"taunt": ["Eu pago qualquer coisa, viu?", "Pode aumentar, eu vou junto!"],
			"idle": ["Que saudade do meu cavalo.", "Alguém tem um ossinho?"],
		},
	},
	{
		"id": "gata", "name": "Madame Felina", "species": "cat",
		"skin": Color(0.32, 0.26, 0.42), "shirt": Color(0.1, 0.6, 0.58),
		"pitch": 1.4, "item": "a bola de cristal",
		"style": {"tight": 0.02, "aggr": 0.4, "bluff": 0.14, "loose": 0.0},
		"lines": {
			"greet": ["As cartas me disseram que eu vou ganhar.", "Miau... vejo fichas no meu futuro."],
			"check": ["Passo... por ora.", "As estrelas pedem calma."],
			"call": ["Pago. O destino quer.", "Hmm, vou acompanhar."],
			"raise": ["Aumento. Eu já sei o final.", "Os astros mandaram subir."],
			"allin": ["TUDO! O cristal brilhou!", "All-in! Está escrito!"],
			"fold": ["Vi algo ruim. Desisto.", "Mercúrio retrógrado. Fora."],
			"win": ["Eu avisei. Eu sempre aviso.", "Miaaau! Previsível."],
			"lose": ["Isso... não estava nas cartas!", "FFFFSSS!"],
			"bust": ["Minha bola de cristal! Não previ isso!"],
			"shock": ["Que energia caótica!", "Miau?!"],
			"taunt": ["Vejo um blefe no seu futuro.", "Seu destino é desistir."],
			"idle": ["Quer que eu leia sua mão?", "Sinto uma flush chegando."],
		},
	},
]

## Seu boneco e o dos amigos: bonequinho cartoon com o rosto que a pessoa desenhou.
const HUMAN := {"id": "human", "species": "human", "skin": Color(0.98, 0.9, 0.78), "shirt": Color(0.9, 0.75, 0.2), "pitch": 1.0}


static func by_id(id: String) -> Dictionary:
	for c in LIST:
		if c.id == id:
			return c
	return HUMAN


static func line(id: String, event: String) -> String:
	var c := by_id(id)
	if not c.has("lines") or not c.lines.has(event):
		return ""
	var opts: Array = c.lines[event]
	return opts[randi() % opts.size()]
