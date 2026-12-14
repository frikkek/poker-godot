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
			"greet": ["Oxente, chegaram os menino! Sentem aí que a vó vai ensinar.", "Trouxe cuscuz, visse? Mas ficha eu num dou não."],
			"check": ["Passo, meu bichinho.", "Mesa. Devagar se vai ao longe, visse?"],
			"call": ["Pago, devagarinho.", "Tô dentro, meu fi."],
			"raise": ["Aumento! A vó num tá de brincadeira não!", "Bota mais um tiquinho aí."],
			"allin": ["TUDO! Igual no bingo da paróquia!", "Vou com a casa toda, arretado!"],
			"fold": ["Essa num presta não. Fora.", "Paciência, como mainha dizia."],
			"win": ["Hihihi! A vó ainda tem dente, abestado!", "Obrigada pela mesada, meus amor!"],
			"lose": ["Ai, minha coluna... tô aperreada!", "Eita, que mão ruim da peste!"],
			"bust": ["Lá se vai a dentadura... Valha-me Deus!"],
			"shock": ["Oxente! Que menino ousado!", "Eita, mainha do céu!"],
			"taunt": ["Cuidado, apressadinho, visse?", "Quem corre cansa, cabra."],
			"idle": ["Alguém quer um bolo de rolo?", "Esse feltro precisa de um crochê, visse?"],
			"tiro": ["Oxente! Quem atirou na vó?!", "Valha-me! Tô preta que nem panela de barro!"],
			"xingo": ["Fela da puta, viu!", "Eita porra, cabra safado!", "Vá pra baixa da égua, abestado!", "Arrombado! Num se atira na vó não!"],
		},
	},
	{
		"id": "guaxinim", "name": "Juca Guaxinim", "species": "raccoon",
		"skin": Color(0.55, 0.55, 0.6), "shirt": Color(0.85, 0.25, 0.2),
		"pitch": 1.25, "item": "o boné da sorte",
		"style": {"skill": 0.55, "tight": -0.12, "aggr": 0.55, "bluff": 0.22, "loose": 0.05},
		"lines": {
			"greet": ["E aí, mano! Bora perder umas fichinha?", "Firmeza, truta? Quem quer apanhar primeiro?"],
			"check": ["Tô só no sapatinho, meu.", "Passo... por enquanto, tá ligado?"],
			"call": ["Pago pra ver, meu!", "Vai, mano, eu vou."],
			"raise": ["Aumentei! Tá com medinho, meu?", "Sobe essa aposta aí, mano!"],
			"allin": ["ALL-IN! Confia no pai, meu!", "Tudo! É nóis, mano!"],
			"fold": ["Era blefe... ou não. Tá ligado.", "Larguei. Dessa vez, mano."],
			"win": ["Orra, meu! Limpei a mesa!", "Da hora! Mais um golpe perfeito!"],
			"lose": ["Ô loco, meu! Isso foi armado!", "Mano do céu, quem roubou meu pote?!"],
			"bust": ["Meu boné da sorte! Mó vacilo, mano!"],
			"shock": ["Orra, meu!", "Caraca, mano, que fita é essa?!"],
			"taunt": ["Isso aí é blefe, mano, eu sinto o cheiro!", "Vai com calma, truta."],
			"idle": ["Alguém viu minha coxinha?", "Mó fome, meu. Rola um pastel de feira?"],
			"tiro": ["Orra, meu! Quem atirou?!", "Mano, fiquei preto que nem asfalto da Marginal!"],
			"xingo": ["Puta que pariu, meu!", "Vai se foder, mano!", "Caralho, meu, que vacilo!", "Filho da puta, tá tirando, truta?"],
		},
	},
	{
		"id": "coruja", "name": "Prof. Coruja", "species": "owl",
		"skin": Color(0.55, 0.38, 0.22), "shirt": Color(0.2, 0.35, 0.65),
		"pitch": 1.05, "item": "a calculadora de bolso",
		"style": {"skill": 0.95, "tight": 0.08, "aggr": 0.2, "bluff": 0.05, "loose": 0.0},
		"lines": {
			"greet": ["Boa noite, piazada. Que a estatística nos guie.", "Probabilidade a meu favor: 61,4%, daí."],
			"check": ["Passo. Calculado, daí.", "Mesa, segundo a teoria."],
			"call": ["Pago. As chances justificam, piá.", "Matematicamente aceitável."],
			"raise": ["Aumento, com base em dados. Hu-hu.", "Elevo a aposta, daí."],
			"allin": ["All-in! A equação é clara!", "Tudo! Como queríamos demonstrar!"],
			"fold": ["Desisto. Valor esperado negativo.", "Credo, os números não mentem."],
			"win": ["Exatamente como previ, piá!", "Hu-hu! A ciência vence!"],
			"lose": ["Impossível! Refazer os cálculos, daí!", "Credo, um desvio padrão de azar."],
			"bust": ["Minha calculadora! Isso não estava no modelo, piá!"],
			"shock": ["Credo! Que jogada irracional!", "Hu?! Fascinante, daí!"],
			"taunt": ["Tua aposta é estatisticamente duvidosa, piá.", "Já calculei você."],
			"idle": ["Sabiam que existem 2.598.960 mãos de cinco cartas?", "Alguém quer um pão com vina? Daí eu anoto."],
			"tiro": ["Credo! Projétil de pólvora, trajetória perfeita!", "Hu! Fiquei preto, isso não estava no modelo!"],
			"xingo": ["Puta merda, daí!", "Credo, que porra é essa?", "Caralho, piá, errei a conta!"],
		},
	},
	{
		"id": "buldogue", "name": "Bento Buldogue", "species": "bulldog",
		"skin": Color(0.82, 0.66, 0.45), "shirt": Color(0.35, 0.25, 0.15),
		"pitch": 0.65, "item": "a fivela de prata",
		"style": {"skill": 0.45, "tight": -0.05, "aggr": 0.15, "bluff": 0.04, "loose": 0.2},
		"lines": {
			"greet": ["Uai, sô! Bora jogar um carteado?", "Cheguei, gente! Cadê o café com pão de queijo?"],
			"check": ["Passo, sô.", "Deixa quieto, uai."],
			"call": ["Pago, uai! Sempre pago!", "Pago pra ver, sô. Cê tá blefano, né?"],
			"raise": ["Aumento! Trem bão demais da conta!", "Bota mais lenha nesse fogão, sô!"],
			"allin": ["VAI TUDO, SÔ!", "Nó! Toda a boiada no pote, uai!"],
			"fold": ["Hmpf. Larguei, uai.", "Esse trem num deu não, sô."],
			"win": ["Nó, sô! Ganhei, uai!", "Trem bão demais da conta, sô!"],
			"lose": ["Ô trem ruim, sô!", "Nossinhora, perdi o rodeio."],
			"bust": ["Minha fivela de prata! Tô quebrado, uai!"],
			"shock": ["Nó! Que coragem, sô!", "Uai?! Quê que é isso, gente?"],
			"taunt": ["Eu pago qualquer trem, viu, sô?", "Pode aumentar, uai, que eu vou junto!"],
			"idle": ["Que saudade do meu cavalo, sô.", "Alguém tem um ossinho? Ou um queijim?"],
			"tiro": ["Uai! Quem atirou em mim, sô?!", "Nossinhora! Fiquei preto igual fundo de panela!"],
			"xingo": ["Ô trem do capeta, porra!", "Puta merda, sô!", "Ah, vai cagar no mato, uai!", "Caralho, sô, que trem é esse?!"],
		},
	},
	{
		"id": "gata", "name": "Madame Felina", "species": "cat",
		"skin": Color(0.32, 0.26, 0.42), "shirt": Color(0.1, 0.6, 0.58),
		"pitch": 1.4, "item": "a bola de cristal",
		"style": {"skill": 0.75, "tight": 0.02, "aggr": 0.4, "bluff": 0.14, "loose": 0.0},
		"lines": {
			"greet": ["As cartas me disseram que eu vou ganhar, querido.", "Miau... vejo fichas no meu futuro, ó-lhó-lhó!"],
			"check": ["Passo... por ora.", "As estrelas pedem calma, tás?"],
			"call": ["Pago. O destino quer.", "Hmm, vou acompanhar, queridinho."],
			"raise": ["Aumento. Eu já sei o final.", "Os astros mandaram subir, ó!"],
			"allin": ["TUDO! O cristal brilhou!", "All-in! Tá escrito nas estrelas!"],
			"fold": ["Vi algo ruim. Desisto.", "Mercúrio retrógrado. Fora, tás tolo?"],
			"win": ["Eu avisei. Eu sempre aviso, ó-lhó-lhó!", "Miaaau! Previsível."],
			"lose": ["Isso... não estava nas cartas!", "FFFSSS! Tás tolo, é?!"],
			"bust": ["Minha bola de cristal! Ixtepô, não previ isso!"],
			"shock": ["Ó-lhó-lhó-lhó! Que energia caótica!", "Miau?! Ixtepô!"],
			"taunt": ["Vejo um blefe no teu futuro, querido.", "Teu destino é desistir, tás?"],
			"idle": ["Queres que eu leia tua mão?", "Sinto um flush chegando, ó-lhó-lhó."],
			"tiro": ["FFFSSS! Tás tolo?! Meu pelo!", "Ó-lhó-lhó! Fiquei preta... até que combina."],
			"xingo": ["Ixtepô, porra!", "Tás tolo, filho da puta?!", "Vai pra merda, ó-lhó-lhó!"],
		},
	},
	{
		"id": "ziriguidum", "name": "King Ziriguidum", "species": "lion",
		"skin": Color(0.88, 0.68, 0.4), "shirt": Color(0.42, 0.28, 0.18),
		"pitch": 0.72, "item": "a coroa de diamantes",
		"style": {"skill": 0.7, "tight": -0.05, "aggr": 0.6, "bluff": 0.25, "loose": 0.08},
		"lines": {
			"greet": ["Respeita o Ziriguidum, meu rei!", "Sorria, que a vida é massa, painho!"],
			"check": ["O rei passa, por bondade.", "Check real, meu rei."],
			"call": ["Pago. Dinheiro não é problema, viu?", "Call. Troco de acarajé pro rei."],
			"raise": ["Raise! Coroa não abaixa, meu rei!", "Sobe, que tá barril!"],
			"allin": ["ALL-IN! Lenda absoluta, oxe!", "Tudo! Ziriguidum para sempre, meu rei!"],
			"fold": ["Até o rei descansa na rede.", "Fold. Deixo vocês brincarem, painho."],
			"win": ["Respeita o Ziriguidum, meu rei!", "Massa demais! Poder infinito, charme eterno!"],
			"lose": ["Oxe! Isso foi traição no reino!", "Tá barril, viu... meus diamantes choram."],
			"bust": ["Minha coroa! O mito... cai, meu rei?!"],
			"shock": ["Oxe! Que ousadia com a realeza!", "É o quê, véi?!"],
			"taunt": ["Ajoelha, meu rei, que vem raise.", "Plebeu arretado, hein?"],
			"idle": ["Alguém viu meu foguete, véi?", "Sorria, meu rei, que a vida é boa!"],
			"tiro": ["Oxe! Atiraram no rei, véi?!", "Tá barril! Minha juba virou carvão!"],
			"xingo": ["Vá tomar no cu, véi!", "Oxe, porra!", "Puta que pariu, meu rei!", "Que porra é essa, painho?!"],
		},
	},
	{
		"id": "jonento", "name": "Jonento", "species": "hippo",
		"skin": Color(0.62, 0.58, 0.7), "shirt": Color(0.95, 0.75, 0.25),
		"pitch": 0.6, "item": "o travesseiro de pena",
		"style": {"skill": 0.35, "tight": 0.05, "aggr": 0.2, "bluff": 0.05, "loose": 0.12},
		"lines": {
			"greet": ["Bah, cheguei, tchê... tem churrasco?", "Bora jogar devagarinho, guri."],
			"check": ["Check... *bocejo*... bah.", "Passo, tô de boa, tchê."],
			"call": ["Pago, pago... preguiça de pensar, tchê.", "Call. Fazer o quê, né, guri."],
			"raise": ["Raise! Bah, acordei agora!", "Sobe aí, que o gordinho tá com fome, tchê."],
			"allin": ["ALL-IN! Vou com a barriga toda, barbaridade!", "Tudo! E depois uma sesta."],
			"fold": ["Fold... vou tirar uma sesta, tchê.", "Larguei. Bah, que sono."],
			"win": ["Bah! Tri legal! Vou pagar o churrasco!", "Hehe, o gordinho é tri esperto."],
			"lose": ["Ai, bah... vou comer pra esquecer.", "Capaz... isso me deu fome, tchê."],
			"bust": ["Lá se vai meu travesseiro... barbaridade... zzz"],
			"shock": ["Bah! Quem me acordou, tchê?!", "Barbaridade! Caí da cadeira!"],
			"taunt": ["Joga logo, guri, tô com sono.", "Calma, tchê, ninguém tem pressa."],
			"idle": ["Alguém passa o chimarrão?", "Zzz... hã? Bah, minha vez?"],
			"tiro": ["Bah, tchê! Quem atirou?!", "Barbaridade! Fiquei preto que nem carvão de churrasco!"],
			"xingo": ["Bah, que merda, tchê!", "Puta que pariu, guri!", "Mas bah, vai à merda!", "Caralho, tchê, que tri azar!"],
		},
	},
	{
		"id": "jubisco", "name": "Jubisco", "species": "critter",
		"skin": Color(0.95, 0.45, 0.12), "shirt": Color(0.2, 0.3, 0.7),
		"pitch": 1.1, "item": "o fedora de feltro",
		"style": {"skill": 0.3, "tight": -0.1, "aggr": 0.5, "bluff": 0.3, "loose": 0.05},
		"lines": {
			"greet": ["Fala, mermão! Bora pro feltro.", "Jubisco na área, segura a carteira, parceiro."],
			"check": ["Check, na moral.", "Tô olhando, parceiro."],
			"call": ["Call. Fumaça e coragem, mermão.", "Pago pra ver, chapa."],
			"raise": ["Raise! Malandro não espera, é ruim, hein?", "Subo, e com estilo, parceiro."],
			"allin": ["ALL-IN! Segura o chapéu, mermão!", "Tudo! Sinistro!"],
			"fold": ["Fold. Saio de fininho, na moral.", "Essa parada não é minha, valeu."],
			"win": ["Hehe, golpe de mestre, parceiro.", "Caraca! Bota na conta do Jubisco!"],
			"lose": ["Ih, mermão, meu chapéu caiu!", "Que parada sinistra, fui passado pra trás?!"],
			"bust": ["Meu fedora! Ninguém leva meu fedora, mermão!"],
			"shock": ["Caraca, que isso, rapaz!", "Sinistro, mermão!"],
			"taunt": ["Blefe? Sinto de longe, parceiro.", "Tá tremendo, mermão?"],
			"idle": ["Alguém tem fogo, parceiro?", "Esse lugar tem um jazz maneiro."],
			"tiro": ["Caraca, mermão! Quem atirou?!", "Sinistro! Fiquei mais preto que meu fedora!"],
			"xingo": ["Porra, mermão!", "Caralho, que parada sinistra!", "Vai tomar no cu, parceiro!", "Puta merda, amassou meu fedora!"],
		},
	},
	{
		"id": "coaxo", "name": "DJ Coaxo", "species": "frog",
		"skin": Color(0.55, 0.8, 0.18), "shirt": Color(0.15, 0.15, 0.18),
		"pitch": 1.45, "item": "o fone de ouvido dourado",
		"style": {"skill": 0.6, "tight": 0.0, "aggr": 0.45, "bluff": 0.18, "loose": 0.02},
		"lines": {
			"greet": ["Aumenta o som que o DJ chegou, visse!", "Croac! Bora pro set, boy!"],
			"check": ["Check no beat, visse.", "Passo, sentindo a vibe."],
			"call": ["Call, entrei no ritmo, boy.", "Pago! Solta o grave!"],
			"raise": ["Raise! Subiu o BPM, massa!", "Sobe o volume, visse!"],
			"allin": ["ALL-IN! DROP DO BAIXO!", "Tudo! Croooac! Arretado!"],
			"fold": ["Fold, troquei de faixa.", "Pulei essa música, boy."],
			"win": ["Croac croac! Hit do verão, visse!", "Massa! O DJ manda na pista!"],
			"lose": ["Arranhou o vinil, boy!", "Oxe, quem tirou meu fone da tomada?"],
			"bust": ["Meu fone dourado! Silêncio total, visse..."],
			"shock": ["Croac?! Que remix é esse, boy?!", "Oxe, parou a música!"],
			"taunt": ["Tá fora do ritmo, visse?", "Esse blefe desafina, boy."],
			"idle": ["Alguém pede um brega funk aí?", "Tum tss tum tss... massa."],
			"tiro": ["Croac! Oxe, boy, quem atirou?!", "Fiquei preto que nem vinil, visse!"],
			"xingo": ["Oxe, porra!", "Fela da puta, boy!", "Caralho, visse, arranhou tudo!"],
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
	var dirty: bool = st == null or st.palavroes
	var c := by_id(id)
	var mine: Dictionary = c.get("lines", {})
	# Cada bicho tem o sotaque da sua região (Bento é mineiro, Vó Cida nordestina, Jonento
	# gaúcho, Juca paulista, Jubisco carioca...), com o palavrão do lugar em "xingo".
	if event == "tiro":
		if dirty and mine.has("xingo") and randf() < 0.5:
			return (mine.xingo as Array).pick_random()
		if mine.has("tiro") and randf() < 0.7:
			return (mine.tiro as Array).pick_random()
		return ((SWEAR if dirty else CLEAN).tiro as Array).pick_random()
	if dirty and event in ["lose", "bust", "shock", "taunt", "win"] and randf() < 0.4:   # boca-suja de vez em quando
		if event != "win" and mine.has("xingo") and randf() < 0.7:
			return (mine.xingo as Array).pick_random()
		return (SWEAR[event] as Array).pick_random()
	if not mine.has(event):
		return ""
	var opts: Array = mine[event]
	return opts[randi() % opts.size()]
