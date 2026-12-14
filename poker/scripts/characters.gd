## Personagens do clube (bichos cartoon originais). Cada um tem visual, jeito de jogar,
## voz (tom dos "blips") e falas para cada situação.
## Estilo de jogo (bot.gd): skill = lê a mesa e calcula melhor (0..1), tight = joga menos mãos, aggr = aposta mais, bluff = blefa, loose = paga mais.
extends RefCounted

const LIST := [
	{
		"id": "tartaruga", "name": "Vó Cida", "species": "tortoise",
		"skin": Color(0.45, 0.7, 0.35), "shirt": Color(0.62, 0.42, 0.75),
		"pitch": 0.8, "item": "a dentadura de ouro",
		"style": {"skill": 0.85, "tight": 0.12, "aggr": 0.35, "bluff": 0.03, "loose": -0.05},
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
		"style": {"skill": 0.55, "tight": -0.12, "aggr": 0.55, "bluff": 0.22, "loose": 0.05},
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
		"style": {"skill": 0.95, "tight": 0.08, "aggr": 0.2, "bluff": 0.05, "loose": 0.0},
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
		"style": {"skill": 0.45, "tight": -0.05, "aggr": 0.15, "bluff": 0.04, "loose": 0.2},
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
		"style": {"skill": 0.75, "tight": 0.02, "aggr": 0.4, "bluff": 0.14, "loose": 0.0},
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
	{
		"id": "ziriguidum", "name": "King Ziriguidum", "species": "lion",
		"skin": Color(0.88, 0.68, 0.4), "shirt": Color(0.42, 0.28, 0.18),
		"pitch": 0.72, "item": "a coroa de diamantes",
		"style": {"skill": 0.7, "tight": -0.05, "aggr": 0.6, "bluff": 0.25, "loose": 0.08},
		"lines": {
			"greet": ["Respeita o Ziriguidum!", "Sorria, que a vida é boa!"],
			"check": ["O rei passa. Por bondade.", "Check real."],
			"call": ["Pago. Dinheiro não é problema.", "Call. Troco de pão pro rei."],
			"raise": ["Raise! Coroa não abaixa.", "Sobe! O mito vive!"],
			"allin": ["ALL-IN! Lenda absoluta!", "Tudo! Ziriguidum para sempre!"],
			"fold": ["Até o rei descansa.", "Fold. Deixo vocês brincarem."],
			"win": ["Respeita o Ziriguidum!", "Poder infinito, charme eterno!"],
			"lose": ["Isso foi traição no reino!", "Meus diamantes choram."],
			"bust": ["Minha coroa! O mito... cai?!"],
			"shock": ["Que ousadia com a realeza!", "Pelo meu trono!"],
			"taunt": ["Ajoelha que vem raise.", "Plebeu esperto, hein?"],
			"idle": ["Alguém viu meu foguete?", "Sorria que a vida é boa!"],
		},
	},
	{
		"id": "jonento", "name": "Jonento", "species": "hippo",
		"skin": Color(0.62, 0.58, 0.7), "shirt": Color(0.95, 0.75, 0.25),
		"pitch": 0.6, "item": "o travesseiro de pena",
		"style": {"skill": 0.35, "tight": 0.05, "aggr": 0.2, "bluff": 0.05, "loose": 0.12},
		"lines": {
			"greet": ["Ôoo, cheguei... tem lanche?", "Vamo jogar devagarinho."],
			"check": ["Check... *bocejo*", "Passo, tô de boa."],
			"call": ["Pago, pago... preguiça de pensar.", "Call. Fazer o quê."],
			"raise": ["Raise! Acordei agora.", "Sobe aí, gordinho tá com fome."],
			"allin": ["ALL-IN! Vou com a barriga toda!", "Tudo! E depois um cochilo."],
			"fold": ["Fold... vou tirar uma soneca.", "Larguei. Que sono."],
			"win": ["Ê! Vou comprar pastel!", "Hehe, o gordinho é esperto."],
			"lose": ["Ai... vou comer pra esquecer.", "Isso me deu fome."],
			"bust": ["Lá se vai meu travesseiro... zzz"],
			"shock": ["Hã?! Quem me acordou?!", "Opa! Caí da cadeira!"],
			"taunt": ["Joga logo, tô com sono.", "Calma, ninguém tem pressa."],
			"idle": ["Alguém tem biscoito?", "Zzz... hã? Minha vez?"],
		},
	},
	{
		"id": "jubisco", "name": "Jubisco", "species": "critter",
		"skin": Color(0.95, 0.45, 0.12), "shirt": Color(0.2, 0.3, 0.7),
		"pitch": 1.1, "item": "o fedora de feltro",
		"style": {"skill": 0.3, "tight": -0.1, "aggr": 0.5, "bluff": 0.3, "loose": 0.05},
		"lines": {
			"greet": ["Fala, chegados. Bora pro feltro.", "Jubisco na área, segura a carteira."],
			"check": ["Check, na manha.", "Tô olhando, parceiro."],
			"call": ["Call. Fumaça e coragem.", "Pago pra ver, chapa."],
			"raise": ["Raise! Malandro não espera.", "Subo, e com estilo."],
			"allin": ["ALL-IN! Segura o chapéu!", "Tudo, meu irmão!"],
			"fold": ["Fold. Saio de fininho.", "Essa não é minha, valeu."],
			"win": ["Hehe, golpe de mestre.", "Bota na conta do Jubisco!"],
			"lose": ["Ô, meu chapéu caiu!", "Fui passado pra trás?!"],
			"bust": ["Meu fedora! Ninguém leva meu fedora!"],
			"shock": ["Uô! Que isso, rapaz!", "Caí o cigarro!"],
			"taunt": ["Blefe? Sinto de longe.", "Tá tremendo, parceiro?"],
			"idle": ["Alguém tem fogo?", "Esse lugar tem jazz bom."],
		},
	},
	{
		"id": "coaxo", "name": "DJ Coaxo", "species": "frog",
		"skin": Color(0.55, 0.8, 0.18), "shirt": Color(0.15, 0.15, 0.18),
		"pitch": 1.45, "item": "o fone de ouvido dourado",
		"style": {"skill": 0.6, "tight": 0.0, "aggr": 0.45, "bluff": 0.18, "loose": 0.02},
		"lines": {
			"greet": ["Aumenta o som que o DJ chegou!", "Croac! Bora pro set!"],
			"check": ["Check no beat.", "Passo, sentindo a vibe."],
			"call": ["Call, entrei no ritmo.", "Pago! Solta o grave."],
			"raise": ["Raise! Subiu o BPM!", "Sobe o volume!"],
			"allin": ["ALL-IN! DROP DO BAIXO!", "Tudo! Croooac!"],
			"fold": ["Fold, troquei de faixa.", "Pulei essa música."],
			"win": ["Croac croac! Hit do verão!", "O DJ manda na pista!"],
			"lose": ["Arranhou o vinil!", "Quem tirou meu fone da tomada?"],
			"bust": ["Meu fone dourado! Silêncio total..."],
			"shock": ["Croac?! Que remix é esse!", "Parou a música!"],
			"taunt": ["Tá fora do ritmo, hein?", "Esse blefe desafina."],
			"idle": ["Alguém pede uma música aí?", "Tum tss tum tss..."],
		},
	},
]

## Seu boneco e o dos amigos: bonequinho cartoon com o rosto que a pessoa desenhou.
const HUMAN := {"id": "human", "species": "human", "skin": Color(0.98, 0.9, 0.78), "shirt": Color(0.9, 0.75, 0.2), "pitch": 1.0}


## Falas de boca-suja (Opções → "Bichos boca-suja"), misturadas com as falas de cada bicho.
const SWEAR := {
	"lose": ["Porra, de novo?!", "Que merda de carta é essa?!", "Caralho, eu tinha certeza!", "Puta que pariu, que azar do cacete!", "Ah, vai à merda, mão podre!"],
	"bust": ["Puta merda, quebrei!", "Caralho, perdi até as calças!", "Porra, acabou tudo! Que bosta!"],
	"shock": ["Puta que pariu!", "Caralho, que isso?!", "Ah, vai se ferrar!", "Porra, sério?!"],
	"taunt": ["Vem, seu bosta!", "Chora não, porra!", "Tá com medo, caralho?"],
	"win": ["Toma, porra!", "Chupa essa, caralho!"],
	"tiro": ["AI, CARALHO!", "Porra, quem atirou?!", "Puta que pariu, tô todo preto!", "Merda! Isso arde!", "Ei, seu desgraçado!", "Filho da mãe! Minha roupa nova!"],
}
## Versão sem palavrão (quando a opção está desligada).
const CLEAN := {
	"tiro": ["AI! Quem foi?!", "Minha nossa, tô todo preto!", "Isso arde!", "Ei! Minha roupa nova!", "Socorro, pólvora!"],
}

const HATS := {"": "Sem chapéu", "cartola": "Cartola", "bone": "Boné", "chapeu": "Chapéu", "touca": "Touca", "coroa": "Coroa", "festa": "Chapéu de festa"}


## Aceita "id" ou "id#chapeu" (o chapéu escolhido na personalização).
static func by_id(key: String) -> Dictionary:
	var parts := key.split("#")
	var base: Dictionary = HUMAN
	for c in LIST:
		if c.id == parts[0]:
			base = c
			break
	if parts.size() > 1 and HATS.has(parts[1]) and parts[1] != "":
		base = base.duplicate()
		base["hat"] = parts[1]
	return base


## Chave limpa e válida (o que vem pela rede passa por aqui).
static func sanitize(key: String) -> String:
	var c := by_id(key)
	var out := str(c.get("id", "human"))
	if c.has("hat"):
		out += "#" + str(c.hat)
	return out


static func line(id: String, event: String) -> String:
	var st: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")   # (nos testes não existe)
	var pool: Array = (SWEAR if (st == null or st.palavroes) else CLEAN).get(event, [])
	if not pool.is_empty() and (event == "tiro" or randf() < 0.45):   # boca-suja de vez em quando
		return pool.pick_random()
	var c := by_id(id)
	if not c.has("lines") or not c.lines.has(event):
		return ""
	var opts: Array = c.lines[event]
	return opts[randi() % opts.size()]
