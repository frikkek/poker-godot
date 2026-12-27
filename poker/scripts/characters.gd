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
			"tiro": ["Oxente! Quem atirou na vó?!", "Valha-me! Tô torrada que nem panela de barro!"],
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
			"tiro": ["Orra, meu! Quem atirou?!", "Mano, fiquei tostado que nem pneu na Marginal!"],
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
			"tiro": ["Credo! Projétil de pólvora, trajetória perfeita!", "Hu! Fiquei chamuscado, isso não estava no modelo!"],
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
			"tiro": ["Uai! Quem atirou em mim, sô?!", "Nossinhora! Fiquei tostado igual pão de queijo esquecido!"],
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
			"tiro": ["FFFSSS! Tás tolo?! Meu pelo!", "Ó-lhó-lhó! Fiquei chamuscada... até que combina."],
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
			"tiro": ["Bah, tchê! Quem atirou?!", "Barbaridade! Fiquei tostado que nem costela de churrasco!"],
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
			"tiro": ["Caraca, mermão! Quem atirou?!", "Sinistro! Fiquei mais chamuscado que meu fedora!"],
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
			"tiro": ["Croac! Oxe, boy, quem atirou?!", "Fiquei torrado que nem amendoim, visse!"],
			"xingo": ["Oxe, porra!", "Fela da puta, boy!", "Caralho, visse, arranhou tudo!"],
		},
	},
	{
		"id": "porco", "name": "Barão Toicinho", "species": "pig", "classico": false,
		"skin": Color(1.0, 0.66, 0.7), "shirt": Color(0.2, 0.16, 0.3),
		"pitch": 1.05, "item": "a cartola de seda",
		"style": {"skill": 0.5, "tight": 0.0, "aggr": 0.55, "bluff": 0.35, "loose": 0.1},
		"lines": {
			"greet": ["Boa noite, plebe! O Barão chegou, uai!", "Nu! Que mesa mais simples. Sento assim mesmo."],
			"check": ["Passo, com elegância.", "Um nobre não tem pressa, sô."],
			"call": ["Pago. Põe na conta do castelo.", "Acompanho, é troco de pão de queijo."],
			"raise": ["Aumento! Isso pra mim é trocado!", "Sobe! O Barão num anda de carroça!"],
			"allin": ["TUDO! Aposto até o chiqueiro!", "Vai o castelo, a cartola e o monóculo!"],
			"fold": ["Retiro-me. Tenho um baile.", "Nu, que carta mais sem berço."],
			"win": ["Óinc! Digo... magnífico!", "O sangue azul venceu, uai!"],
			"lose": ["Óinc! Isso é um ultraje!", "Meu mordomo vai saber disso!"],
			"bust": ["Minha cartola! Voltei pro chiqueiro, uai!"],
			"shock": ["Óinc! Meu monóculo caiu!", "Nu! Que falta de modos!"],
			"taunt": ["Vossa senhoria tem ficha pra isso?", "Cheiro de blefe... ou sou eu?"],
			"idle": ["O bufê já abriu? Pergunto por um amigo.", "Alguém viu meu mordomo? Eu nunca tive um."],
			"tiro": ["Óinc! Quase virei torresmo!", "Ultraje! Estou no ponto de pururuca!"],
			"xingo": ["Porra, que ultraje!", "Vá à merda, plebeu!", "Puta que pariu, minha cartola!"],
		},
	},
	{
		"id": "galinha", "name": "Dona Cocota", "species": "chicken", "classico": false,
		"skin": Color(0.98, 0.96, 0.92), "shirt": Color(0.95, 0.45, 0.25),
		"pitch": 1.6, "item": "o ninho de estimação",
		"style": {"skill": 0.4, "tight": 0.18, "aggr": 0.25, "bluff": 0.05, "loose": -0.05},
		"lines": {
			"greet": ["Cocó! Valha, já começou? Tô atrasada?", "Vixe, quanta gente! Tô nervosa, macho!"],
			"check": ["Passo! Passo! Cocó!", "Deixa eu respirar, macho."],
			"call": ["Pago! Ai, meu coração!", "Vou, mas vou tremendo!"],
			"raise": ["Aumento! Valha, o que foi que eu fiz?!", "Subi! Cocoricó!"],
			"allin": ["TUDO! Botei todos os ovos na mesma cesta!", "Vai até a granja, macho!"],
			"fold": ["Fugi! Cocó!", "Arre égua, tenho amor às penas."],
			"win": ["Cocoricóóó! Ganhei, macho!", "Valha! Botei um ovo de alegria!"],
			"lose": ["Cocó... vou chocar essa mágoa.", "Arre égua, me depenaram!"],
			"bust": ["Meu ninho! Fui depenada, macho!"],
			"shock": ["COCÓ! Que susto da gota!", "Vixe, soltei uma pena!"],
			"taunt": ["Tá com medo? Eu tô, e nem é minha vez!", "Cê tá choco, é, macho?"],
			"idle": ["Alguém contou meus ovos hoje?", "Por que eu atravessei a rua? Num lembro."],
			"tiro": ["COCÓ! Virei galinha à passarinho!", "Valha! Tô assada!"],
			"xingo": ["Porra, macho, meu ovo!", "Arre égua, caralho!", "Vá se lascar, seu fela da puta!"],
		},
	},
	{
		"id": "jacare", "name": "Valdir Jacaré", "species": "gator", "classico": false,
		"skin": Color(0.2, 0.52, 0.25), "shirt": Color(0.95, 0.85, 0.55),
		"pitch": 0.62, "item": "a bota de couro sintético",
		"style": {"skill": 0.65, "tight": 0.05, "aggr": 0.65, "bluff": 0.12, "loose": 0.05},
		"lines": {
			"greet": ["Vôte! Cheguei do Pantanal agorinha.", "Ocês têm medo de jacaré? Bom."],
			"check": ["Tô só de tocaia, moço.", "Passo. Olho fora d'água, só olhando."],
			"call": ["Pago. Boca aberta não paga ficha.", "Vou junto, moço."],
			"raise": ["Aumento! Mordi, não largo!", "Sobe a água do rio aí, moço!"],
			"allin": ["TUDO! É o bote do jacaré!", "Vai o Pantanal inteiro, vôte!"],
			"fold": ["Mergulhei. Fui.", "Vou tomar um sol na beirada."],
			"win": ["Nhac! Engoli o pote inteiro!", "Vôte, que delícia de ficha!"],
			"lose": ["Chorei. É lágrima de jacaré, mas chorei.", "Vôte! Me passaram a perna curta!"],
			"bust": ["Minha bota! E é sintética, tá? Tenho princípio!"],
			"shock": ["Vôte! Que é isso, moço?!", "Até meus dentes tremeram!"],
			"taunt": ["Nadar com jacaré tem preço, moço.", "Tô sentindo cheiro de blefe na água."],
			"idle": ["Sentei nessa cadeira... num é couro, né?", "Quem tem braço curto num paga conta."],
			"tiro": ["Vôte! Quer fazer bolsa de mim?!", "Fiquei torrado que nem mato na seca!"],
			"xingo": ["Vôte, porra!", "Caralho, moço!", "Vai tomar no cu, bicho de duas pernas!"],
		},
	},
	{
		"id": "capivara", "name": "Mestre Capi", "species": "capybara", "classico": false,
		"skin": Color(0.66, 0.44, 0.26), "shirt": Color(0.55, 0.8, 0.75),
		"pitch": 0.78, "item": "a laranja sagrada",
		"style": {"skill": 0.8, "tight": 0.1, "aggr": 0.15, "bluff": 0.02, "loose": 0.0},
		"lines": {
			"greet": ["Paz, véi. Só entrei pela água quente.", "Respira. É só ficha, véi."],
			"check": ["Passo. Tudo passa.", "Deixa a carta fluir, véi."],
			"call": ["Pago. Sem apego.", "Vou junto. Eu vou junto com todo mundo."],
			"raise": ["Aumento, em paz.", "Subi. Sem maldade, véi."],
			"allin": ["Tudo. O universo provê.", "All-in. Tô suave."],
			"fold": ["Largo. Largar é viver.", "Soltei. Que alívio, véi."],
			"win": ["Que bom. Ou não. Tanto faz.", "A laranja sabia."],
			"lose": ["Perdi. E a água continua quentinha.", "Tudo certo, véi. Tudo certo."],
			"bust": ["Fiquei sem nada. Enfim, livre."],
			"shock": ["...Uau.", "Pisquei. Foi muito forte isso."],
			"taunt": ["Tua pressa te entrega, véi.", "Respira, tu tá blefando."],
			"idle": ["Cabe mais um aqui? Sempre cabe.", "Já sentou do lado de um jacaré? Gente boa."],
			"tiro": ["Ai. Mas eu perdoo.", "Virei carvão. Aceito."],
			"xingo": ["Porra... desculpa. Respira.", "Caralho, véi, perdi a paz!", "Puta merda. Pronto, passou."],
		},
	},
	{
		"id": "caramelo", "name": "Caramelo", "species": "dog", "classico": false,
		"skin": Color(0.88, 0.58, 0.26), "shirt": Color(0.98, 0.85, 0.2),
		"pitch": 1.2, "item": "o osso enterrado",
		"style": {"skill": 0.2, "tight": -0.2, "aggr": 0.5, "bluff": 0.02, "loose": 0.3},
		"lines": {
			"greet": ["AU! Oi! Oi! Oi! Cês têm comida?", "Moço! Moça! Me adota!"],
			"check": ["Passo! Au!", "Isso é de comer?"],
			"call": ["PAGO! Não sei o quê, mas pago!", "Eu vou! Eu vou! Eu vou!"],
			"raise": ["Mais! Mais! Joga mais!", "Aumento! Meu rabo decidiu!"],
			"allin": ["TUDO! AU AU AU!", "Vai o osso, a bola e a rua inteira!"],
			"fold": ["Larguei. Vi um carteiro.", "Fui... ó, um pombo!"],
			"win": ["GANHEI! Ganhei o quê? GANHEI!", "AU! Bom menino! Sou eu!"],
			"lose": ["Caim caim caim...", "Perdi? Mas eu fui um bom menino..."],
			"bust": ["Meu osso! Eu nem lembro onde enterrei!"],
			"shock": ["AU?! Foi trovão?!", "Que foi isso?! Que foi isso?!"],
			"taunt": ["Tô sentindo seu cheiro... é medo e coxinha.", "Eu mordo, hein! Mentira, eu lambo."],
			"idle": ["Alguém falou em passear?", "Eu era pra estar na nota de duzentos, sabia?"],
			"tiro": ["CAIM! Virei cachorro-quente!", "AU! Não foi eu que fiz xixi!"],
			"xingo": ["Porra! Au!", "Caralho, um gato!", "Vai pra puta que pariu, carteiro!"],
		},
	},
	{
		"id": "burro", "name": "Doutor Jumêncio", "species": "donkey", "classico": false,
		"skin": Color(0.56, 0.54, 0.6), "shirt": Color(0.3, 0.45, 0.35),
		"pitch": 0.9, "item": "o diploma por correspondência",
		"style": {"skill": 0.12, "tight": -0.1, "aggr": 0.6, "bluff": 0.2, "loose": 0.2},
		"lines": {
			"greet": ["Boa noite. Doutor Jumêncio, formado em tudo.", "Óia, eu li um livro uma vez. Tinha figura."],
			"check": ["Passo, cientificamente.", "Um gênio espera, homi."],
			"call": ["Pago. Dois mais dois dá flush.", "A lógica manda pagar. Acho."],
			"raise": ["Aumento! É matemática, homi, num adianta discutir!", "Subo ao quadrado! Ou ao triângulo!"],
			"allin": ["TUDO! Meu diploma garante!", "All-in! Cem por cento de chance de cinquenta!"],
			"fold": ["Desisto por excesso de inteligência.", "Larguei. Era carta de letra miúda."],
			"win": ["Ió! Ió! O gênio venceu!", "Eu num disse? Eu disse? Num lembro!"],
			"lose": ["Ió... o baralho é que é burro.", "Vou processar a matemática!"],
			"bust": ["Meu diploma! Custou três prestações, homi!"],
			"shock": ["Ió?! Isso num tava na apostila!", "Oxe, buguei!"],
			"taunt": ["Tu blefa mal. Falo como doutor.", "Eu sei tua carta. É de papel."],
			"idle": ["Sabia que a Terra é redonda? De lado.", "Quem me chamou de burro? É Doutor Burro!"],
			"tiro": ["Ió! Meu diploma pegou fogo!", "Fiquei tostado! Agora sou doutor em carvão!"],
			"xingo": ["Porra, homi, sou doutor!", "Caralho, errei a tabuada!", "Vá pra casa do cacete, seu analfabeto!"],
		},
	},
	{
		"id": "preguica", "name": "Lindalva Preguiça", "species": "sloth", "classico": false,
		"skin": Color(0.6, 0.5, 0.38), "shirt": Color(0.65, 0.8, 0.55),
		"pitch": 0.85, "item": "a rede de dormir",
		"style": {"skill": 0.6, "tight": 0.15, "aggr": 0.1, "bluff": 0.08, "loose": -0.05},
		"lines": {
			"greet": ["Oi... maninho... acabei de chegar... de ontem.", "Eu saí de casa... na terça."],
			"check": ["Passo... devagar...", "Calma... tô lendo a primeira carta."],
			"call": ["Pago... quando der.", "Vou... já, já..."],
			"raise": ["Aumento... ufa... cansei.", "Sobe... um pouquinho... maninho."],
			"allin": ["Tudo... pra não ter que jogar de novo.", "All... espera... in."],
			"fold": ["Larguei... meu braço dormiu.", "Desisto... pesa muito."],
			"win": ["Eba... comemoro amanhã.", "Ganhei? Que dia é hoje, maninho?"],
			"lose": ["Perdi... quando eu entender eu choro.", "Ah... não... que... pena."],
			"bust": ["Minha rede... e agora... onde eu durmo?"],
			"shock": ["Ai... que susto... de meia hora atrás.", "Égua... foi... rápido... demais."],
			"taunt": ["Tu é muito apressado... maninho.", "Eu espero... eu tenho o dia todo."],
			"idle": ["Pisquei... e perdi três rodadas.", "Será que eu deixei o fogão ligado... em março?"],
			"tiro": ["Ai... doeu... daqui a pouco.", "Quem... atirou... semana... passada?"],
			"xingo": ["Por... ra...", "Vai... à... merda... depois.", "Que... caralho... maninho."],
		},
	},
	{
		"id": "tucano", "name": "Comandante Bicudo", "species": "toucan", "classico": false,
		"skin": Color(0.1, 0.1, 0.14), "shirt": Color(0.96, 0.96, 0.96),
		"pitch": 1.3, "item": "o quepe de general",
		"style": {"skill": 0.55, "tight": -0.02, "aggr": 0.6, "bluff": 0.28, "loose": 0.03},
		"lines": {
			"greet": ["Égua, mano! Aqui quem fala é o comandante!", "Senhores passageiros, apertem as fichas!"],
			"check": ["Passo. Tráfego na pista.", "Mantendo altitude, mano."],
			"call": ["Pago. Autorizado o pouso.", "Câmbio, tô dentro!"],
			"raise": ["Aumento! Subindo pra dez mil pés!", "Turbulência à frente, mano! Subi!"],
			"allin": ["TUDO! Decolagem sem combustível!", "Mayday nada! É all-in, pai d'égua!"],
			"fold": ["Ejetar! Ejetar!", "Voo cancelado, mano."],
			"win": ["Pai d'égua! Pouso perfeito!", "Obrigado por voarem com o Bicudo!"],
			"lose": ["Égua! Perdemos o motor dois!", "Caixa-preta, registra: fui roubado!"],
			"bust": ["Meu quepe! Caí de bico, mano!"],
			"shock": ["Égua! Turbulência!", "Mayday! Mayday!"],
			"taunt": ["Meu bico sente blefe de longe, mano.", "Tu voa em baixa altitude, hein?"],
			"idle": ["Servem açaí com peixe nesse voo?", "Bico grande? É de família, mano."],
			"tiro": ["Égua! Fogo no motor!", "Mayday! Tostaram minhas penas!"],
			"xingo": ["Égua, porra!", "Caralho, mano, caí!", "Filho da puta, isso é espaço aéreo!"],
		},
	},
	{
		"id": "ovelha", "name": "Méri Lã", "species": "sheep", "classico": false,
		"skin": Color(0.42, 0.33, 0.35), "shirt": Color(0.95, 0.6, 0.72),
		"pitch": 1.35, "item": "o cachecol tricotado de si mesma",
		"style": {"skill": 0.5, "tight": 0.05, "aggr": 0.35, "bluff": 0.3, "loose": 0.04},
		"lines": {
			"greet": ["Mééé noite, gente! Tô três dias sem dormir!", "Uai, cheguei. Alguém conta carneirinho comigo?"],
			"check": ["Passo. Tô contando ainda.", "Mé... pode ir, uai."],
			"call": ["Pago, sô. Vai que dá sono.", "Vou atrás. Ovelha vai atrás, né?"],
			"raise": ["Aumento! O café bateu agora!", "Sobe aí, que hoje eu tô elétrica!"],
			"allin": ["TUDO! Até a lã das costas!", "All-in! Se eu perder, pelo menos eu durmo!"],
			"fold": ["Larguei. Essa mão me deu frio.", "Mé... tô fora. Nem lobo eu sou."],
			"win": ["Mééé-ravilha! Ganhei!", "Trem bão demais! Vou tricotar um troféu!"],
			"lose": ["Me tosquiaram de novo, gente!", "Nossa, agora que eu não durmo mesmo!"],
			"bust": ["Fiquei pelada! Levaram até a lã!"],
			"shock": ["MÉÉÉ! Quase soltei um novelo!", "Credo! Eu tava quase cochilando!"],
			"taunt": ["Você é lobo em pele de quem? De perdedor?", "Eu te conto igual carneirinho: um a menos."],
			"idle": ["Contei carneirinho a noite toda. Cheguei em mim e travei.", "Alguém tem um chazinho de camomila?"],
			"tiro": ["Mééé! Chamuscou meu pelinho!", "Virei churrasco de carneiro, gente!"],
			"xingo": ["Mé-rda!", "Que porra foi essa, sô?!", "Vai pastar, caralho!"],
		},
	},
	{
		"id": "chihuahua", "name": "Pitoco", "species": "chihuahua", "classico": false,
		"skin": Color(0.4, 0.25, 0.18), "shirt": Color(0.88, 0.2, 0.2),
		"pitch": 1.7, "item": "a coleira de espinhos (de plástico)",
		"style": {"skill": 0.45, "tight": -0.06, "aggr": 0.8, "bluff": 0.42, "loose": 0.08},
		"lines": {
			"greet": ["Quem é o brabo aqui? Achei! Sou eu!", "Iá! Abre espaço que chegou um pitbull!"],
			"check": ["Passo. Mas passo rosnando!", "Vai, vai, que eu tô de olho, iá!"],
			"call": ["Pago! Eu não tremo de medo, eu tremo de raiva!", "Vou! E vou latindo!"],
			"raise": ["AUMENTO! E me segura, me segura!", "Sobe! Pocar essa mesa, moço!"],
			"allin": ["TUDO! Tamanho não é documento!", "ALL-IN! Late quem pode!"],
			"fold": ["Larguei. Tive pena de vocês.", "Tô fora. Bateu uma gastura."],
			"win": ["POCOU! Eu avisei, eu avisei!", "Pequeno é o pote perto de mim!"],
			"lose": ["Que palha! Eu nem tava olhando!", "Vou morder a canela de alguém!"],
			"bust": ["Levaram meu osso, meu pote e minha honra!"],
			"shock": ["Iá! Quase fiz xixi! De raiva!", "AU! Quem mexeu?! Quem mexeu?!"],
			"taunt": ["Vem! Mas vem devagar, que eu sou forte demais!", "Tu é grande, mas não é dois!"],
			"idle": ["Eu não tô tremendo. A mesa é que treme.", "O carteiro mudou de rua por minha causa."],
			"tiro": ["AU! Acertaram um cachorrão!", "Iá! Tostou minha franja!"],
			"xingo": ["Porra! Me segura que eu mordo!", "Vai à merda, seu grandão!", "Caralho, moço, que palha!"],
		},
	},
	{
		"id": "macaco", "name": "Zeca Orelhão", "species": "monkey", "classico": false,
		"skin": Color(0.45, 0.27, 0.15), "shirt": Color(0.98, 0.78, 0.2),
		"pitch": 1.45, "item": "a última banana do cacho",
		"style": {"skill": 0.46, "tight": -0.08, "aggr": 0.62, "bluff": 0.4, "loose": 0.12},
		"lines": {
			"greet": ["E aí, macacada! Quem trouxe banana?", "Cheguei! Ouvi vocês lá da esquina!"],
			"check": ["Passo! Tô só escutando.", "Fico na moita, em cima do galho."],
			"call": ["Pago! Banana eu tenho de sobra!", "Tô dentro! Macaco velho não foge da raia!"],
			"raise": ["Aumento! Sobe, sobe, igual cipó!", "Mais ficha nesse cacho!"],
			"allin": ["TUDO! Até a última banana!", "All-in! Pulei do galho sem olhar!"],
			"fold": ["Largo. Essa banana tá verde.", "Desço da árvore, valeu!"],
			"win": ["Ganhei! Uh uh ah ah!", "Cacho cheio! Vem pro papai!"],
			"lose": ["Escorreguei na casca...", "Perdi. Quem mandou eu descer do galho?"],
			"bust": ["Acabou a banana, acabou a festa!"],
			"shock": ["Eita! Minha orelha até bateu palma!", "Uh ah! Que carta é essa?!"],
			"taunt": ["Eu ouvi seu coração batendo daqui, hein!", "Essa sua cara não engana macaco velho!"],
			"idle": ["Com essa orelha eu pego até rádio.", "Alguém tá falando de mim. Eu escutei."],
			"tiro": ["Ai, minha orelha! E olha que tem muita!", "Quem atirou?! Eu ouvi o gatilho antes!"],
			"xingo": ["Porra, pisaram na minha banana!", "Caralho, que macacada é essa?", "Vai catar coquinho, desgraçado!"],
		},
	},
	{
		"id": "bruna", "name": "Bruna", "species": "dachshund", "classico": false,
		"skin": Color(0.2, 0.165, 0.16), "shirt": Color(0.1, 0.14, 0.34), "pata": Color(0.72, 0.5, 0.31),
		"pitch": 1.35, "item": "o chinelo que ninguém achou",
		"style": {"skill": 0.55, "tight": 0.04, "aggr": 0.45, "bluff": 0.55, "loose": 0.04},
		"lines": {
			"greet": ["Oi. Não fui eu.", "Boa noite, daí. Quem falou do sofá? Ninguém? Ótimo."],
			"check": ["Passo. Tô só olhando de ladinho.", "Passo, daí. Finge que eu nem tô aqui."],
			"call": ["Pago. Mas tô desconfiada.", "Vou. Não me olha assim, guria."],
			"raise": ["Aumento. E não pergunta por quê.", "Subi. Foi sem querer. Mentira, foi querendo."],
			"allin": ["Tudo. Olha bem pra minha cara de inocente.", "All-in. Ai, meu Deus, o que eu fiz?"],
			"fold": ["Larguei. Vi vulto naquela carta.", "Tô fora. Vou ali me esconder debaixo da mesa."],
			"win": ["Ganhei? Eu? Juro que não mexi em nada.", "Capaz! Ganhei de novo, daí!"],
			"lose": ["Eu sabia. Eu vi pela sombra.", "Que piada, piá. Vou roer essa mesa."],
			"bust": ["Fiquei sem nada. Só me sobrou o bigode."],
			"shock": ["Eu não vi nada. Eu vi tudo.", "Capaz! Essa carta tava me encarando!"],
			"taunt": ["Você engoliu em seco. Eu reparei.", "Eu olho torto, mas eu enxergo reto, piá."],
			"idle": ["Tem alguém atrás de mim? Não olha agora.", "Se sumiu um chinelo, eu tava aqui o tempo todo."],
			"tiro": ["Ai, meu bigode!", "Eu confesso! O chinelo tá debaixo do sofá!"],
			"xingo": ["Porra, piá, que susto!", "Caralho, eu sabia que tinha alguém me olhando!", "Vai te catar, seu bocó!"],
		},
	},
	{
		"id": "coelho", "name": "Cartolino", "species": "rabbit", "classico": false,
		"skin": Color(0.76, 0.71, 0.84), "shirt": Color(0.36, 0.17, 0.55),
		"pitch": 1.4, "item": "o ás que ele jura que não estava na orelha",
		"style": {"skill": 0.62, "tight": -0.02, "aggr": 0.55, "bluff": 0.6, "loose": 0.05},
		"lines": {
			"greet": ["Boa noite, véi! Larguei o mágico, mas não larguei o truque!", "Cheguei! E já aviso: não entro em cartola nenhuma!"],
			"check": ["Passo, véi. Nada nesta mão, nada na outra.", "Passo. O truque ainda não tá pronto."],
			"call": ["Pago, véi! Abracadabra!", "Tô dentro. Olha bem pra minha orelha direita."],
			"raise": ["E agora... as fichas DOBRAM!", "Aumento! Uma salva de palmas, por favor!"],
			"allin": ["TUDO! E sem fundo falso, véi!", "All-in! O maior número da minha carreira!"],
			"fold": ["Sumi! Tcharam!", "Larguei. Essa carta era do outro baralho."],
			"win": ["Tcharam! Suas fichas estavam no meu bolso!", "Era essa a sua carta? Era a minha também!"],
			"lose": ["Paia, véi... o truque falhou.", "Alguém viu como ele fez isso?!"],
			"bust": ["Fiz minhas fichas sumirem. Agora não sei trazer de volta."],
			"shock": ["Que isso, véi?! Nem eu faço essa!", "Opa! Essa não tava no ensaio!"],
			"taunt": ["Pense numa carta. Errou.", "Teu blefe tem fundo falso, véi."],
			"idle": ["Doze anos dentro de uma cartola. Não tinha nem janela.", "O mágico ligou de novo. Falei que eu tinha sumido."],
			"tiro": ["Ai! Era pra ser bala de festim, véi!", "Tostou meu pompom!"],
			"xingo": ["Porra, véi!", "Caralho, isso não é mágica!", "Que paia do cacete!"],
		},
	},
	{
		"id": "pato", "name": "Seu Lagoa", "species": "duck", "classico": false,
		"skin": Color(0.06, 0.4, 0.28), "shirt": Color(0.98, 0.78, 0.1), "pata": Color(0.45, 0.36, 0.28),
		"pitch": 1.0, "item": "a tarrafa furada da sorte",
		"style": {"skill": 0.52, "tight": 0.08, "aggr": 0.36, "bluff": 0.3, "loose": -0.02},
		"lines": {
			"greet": ["Ô, istepô! Tem lugar aí pra um pescador?", "Boa noite, meus queridos! Deixei a canoa na porta."],
			"check": ["Passo. Hoje o mar tá liso.", "Fica aí, deixa a tainha chegar."],
			"call": ["Pago, meu quirido. Joguei a rede.", "Vou. Se qué, qué."],
			"raise": ["Aumento! Puxa a rede que tem peixe!", "Sobe, que a maré tá enchendo!"],
			"allin": ["TUDO! Até a canoa e o remo!", "Tudo, istepô! Ou volto rico, ou volto nadando!"],
			"fold": ["Larguei. Deu vento sul.", "Recolhi a rede. Só veio alga."],
			"win": ["Olhó-lhó! Dei um banho em vocês!", "Tainha gorda! Hoje tem pirão!"],
			"lose": ["Ai, ai... paguei o pato. De novo.", "Escapou bem na beirada, rapaz!"],
			"bust": ["Afundou a canoa, a rede e o pescador."],
			"shock": ["Tás tolo, rapaz?! Que carta é essa?", "Quá! Quase caí da canoa!"],
			"taunt": ["Mofas com esse blefe aí, meu quirido.", "Peixe que nem tu eu devolvo pro mar."],
			"idle": ["Acordei às quatro. Da tarde, que hoje é domingo.", "O peixe era deste tamanho. A mesa que é pequena."],
			"tiro": ["Quá! Isso é temporada de caça, é?!", "Acertaram o pato! Quem é que paga?"],
			"xingo": ["Puta que pariu, istepô!", "Caralho, espantou os peixes!", "Vai te catar no mangue, porra!"],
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
	"tiro": ["AI, CARALHO!", "Porra, quem atirou?!", "Puta que pariu, tô todo chamuscado!", "Merda! Isso arde!", "Ei, seu desgraçado!", "Filho da mãe! Minha roupa nova!"],
}
## Versão sem palavrão (quando a opção está desligada).
const CLEAN := {
	"tiro": ["AI! Quem foi?!", "Minha nossa, tô todo chamuscado!", "Isso arde!", "Ei! Minha roupa nova!", "Socorro, pólvora!"],
}

const Roupas := preload("res://scripts/roupas.gd")


## Aceita "id" ou "id#chapeu#rosto#pescoco#costas#roupa#estampa#camisa#calca#sapato" (personalização; ver roupas.gd).
static func by_id(key: String) -> Dictionary:
	var parts := key.substr(0, 2200).split("#")
	var base: Dictionary = HUMAN
	for c in LIST:
		if c.id == parts[0]:
			base = c
			break
	var dressed := false
	for i in Roupas.CAMPOS.size():
		var v := parts[i + 1] if parts.size() > i + 1 else ""
		if Roupas.valido(Roupas.CAMPOS[i], v):
			if not dressed:
				base = base.duplicate()
				dressed = true
			base[Roupas.CAMPOS[i]] = v
	return base


## Chave de um visual (dicionário do by_id), sem sobras no fim.
static func key_of(c: Dictionary) -> String:
	var out := str(c.get("id", "human"))
	for campo in Roupas.CAMPOS:
		out += "#" + str(c.get(campo, ""))
	return out.rstrip("#")


## Chave limpa e válida (o que vem pela rede passa por aqui).
static func sanitize(key: String) -> String:
	return key_of(by_id(key))


static func line(id: String, event: String) -> String:
	var st: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")   # (nos testes não existe)
	var dirty: bool = st == null or st.palavroes
	var c := by_id(id)
	var mine: Dictionary = c.get("lines", {})
	var quem := str(c.id)
	# Cada bicho tem o sotaque da sua região (Bento é mineiro, Vó Cida nordestina, Jonento
	# gaúcho, Juca paulista, Jubisco carioca...), com o palavrão do lugar em "xingo".
	if event == "tiro":
		if dirty and mine.has("xingo") and randf() < 0.5:
			return _nova(quem, mine.xingo)
		if mine.has("tiro") and randf() < 0.6:
			return _nova(quem, mine.tiro)
		return _nova(quem, geral(quem, "tiro", dirty))
	if dirty and event in ["lose", "bust", "shock", "taunt", "win"] and randf() < 0.35:   # boca-suja de vez em quando
		if event != "win" and mine.has("xingo") and randf() < 0.7:
			return _nova(quem, mine.xingo)
		return _nova(quem, geral(quem, event, true))
	return _nova(quem, Falas.do_bicho(quem, mine, event))


const Falas := preload("res://scripts/falas.gd")
static var _ditas := {}   # as últimas falas de cada bicho: não repete logo em seguida


## Palavrões (ou a versão limpa) que este bicho usa nesta situação.
static func geral(id: String, event: String, dirty: bool) -> Array:
	return Falas.parte(id, ((SWEAR if dirty else CLEAN).get(event, []) as Array) + ((Falas.PALAVRAO if dirty else Falas.LIMPO).get(event, []) as Array))


## Sorteia uma fala que o bicho não disse há pouco.
static func _nova(id: String, opts: Array) -> String:
	if opts.is_empty():
		return ""
	var ja: Array = _ditas.get_or_add(id, [])
	var livres := opts.filter(func(l): return l not in ja)
	var l: String = (livres if not livres.is_empty() else opts).pick_random()
	ja.append(l)
	if ja.size() > 14:
		ja.pop_front()
	return l


## Tudo o que cada bicho pode dizer (para gravar as vozes): {id: [falas]}.
static func todas() -> Dictionary:
	var npc := load("res://scripts/lobby_npc.gd")
	var out := {}
	for c in LIST:
		var l: Array = []
		for ev in c.lines:
			l.append_array(Falas.do_bicho(c.id, c.lines, ev))
		for ev in SWEAR:
			l.append_array(geral(c.id, ev, true))
		l.append_array(geral(c.id, "tiro", false))
		for lista in [npc.CHAT_LINES + Falas.CONVERSA, npc.SEAT_LINES + Falas.CADEIRA, npc.BAR_LINES + Falas.BAR, npc.BEBADO_LINES + Falas.BEBADO, Falas.PIANO_LICENCA, Falas.ALO, Falas.LINHA, Falas.RUSSA_VEZ, Falas.RUSSA_ALIVIO, Falas.RUSSA_GANHOU, Falas.ALVO_GANHOU, Falas.ULTIMA] + Falas.GESTO.values() + Falas.GESTO_DIZ.values():
			l.append_array(Falas.parte(c.id, lista))
		l.append_array(load("res://scripts/conversa.gd").todas(c.id))
		out[c.id] = l
	var dealer: Array = []
	for ev in load("res://scripts/maca.gd").FALAS.values():
		dealer.append_array(ev)
	out["maca"] = dealer
	return out
