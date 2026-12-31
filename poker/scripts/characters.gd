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
			"greet": ["Chegaram os meninos! Sentem aí que a vó vai ensinar.", "Trouxe cuscuz. Mas ficha eu não dou não."],
			"check": ["Passo.", "Mesa. Devagar se vai ao longe."],
			"call": ["Pago, devagarinho.", "Tô dentro."],
			"raise": ["Aumento! A vó não tá de brincadeira não!", "Bota mais um tiquinho aí."],
			"allin": ["TUDO! Igual no bingo da paróquia!", "Vou com a casa toda!"],
			"fold": ["Essa não presta não. Fora.", "Paciência, como mamãe dizia."],
			"win": ["Hihihi! A vó ainda tem dente!", "Obrigada pela mesada, meus amores!"],
			"lose": ["Ai, minha coluna... tô nervosa!", "Eita, que mão ruim danada!"],
			"bust": ["Lá se vai a dentadura... Valha-me Deus!"],
			"shock": ["Que menino ousado!", "Eita, minha nossa!"],
			"taunt": ["Cuidado, apressadinho.", "Quem corre cansa."],
			"idle": ["Alguém quer um bolo de rolo?", "Esse feltro precisa de um crochê."],
			"tiro": ["Quem atirou na vó?!", "Valha-me! Tô torrada que nem panela de barro!"],
			"xingo": ["Filho da puta!", "Eita porra, gente sem-vergonha!", "Vai pro inferno!", "Arrombado! Não se atira na vó não!"],
		},
	},
	{
		"id": "guaxinim", "name": "Juca Guaxinim", "species": "raccoon",
		"skin": Color(0.55, 0.55, 0.6), "shirt": Color(0.85, 0.25, 0.2),
		"pitch": 1.25, "item": "o boné da sorte",
		"style": {"skill": 0.55, "tight": -0.12, "aggr": 0.55, "bluff": 0.22, "loose": 0.05},
		"lines": {
			"greet": ["E aí! Bora perder umas fichinhas?", "Firmeza? Quem quer apanhar primeiro?"],
			"check": ["Tô só no sapatinho.", "Passo... por enquanto?"],
			"call": ["Pago pra ver!", "Vai, eu vou."],
			"raise": ["Aumentei! Tá com medinho?", "Sobe essa aposta aí!"],
			"allin": ["ALL-IN! Confia no pai!", "Tudo! É nós, mano!"],
			"fold": ["Era blefe... ou não. Tá ligado.", "Larguei. Dessa vez, mano."],
			"win": ["Limpei a mesa!", "Da hora! Mais um golpe perfeito!"],
			"lose": ["Ô loco! Isso foi armado!", "Mano do céu, quem roubou meu pote?!"],
			"bust": ["Meu boné da sorte! Que vacilo!"],
			"shock": ["Eita!", "Caraca, mano, que fita é essa?!"],
			"taunt": ["Isso aí é blefe, mano, eu sinto o cheiro!", "Vai com calma."],
			"idle": ["Alguém viu minha coxinha?", "Que fome. Rola um pastel de feira?"],
			"tiro": ["Quem atirou?!", "Mano, fiquei tostado que nem pneu na Marginal!"],
			"xingo": ["Puta que pariu!", "Vai se foder, mano!", "Caralho, meu, que vacilo!", "Filho da puta, tá tirando?"],
		},
	},
	{
		"id": "coruja", "name": "Prof. Coruja", "species": "owl",
		"skin": Color(0.55, 0.38, 0.22), "shirt": Color(0.2, 0.35, 0.65),
		"pitch": 1.05, "item": "a calculadora de bolso",
		"style": {"skill": 0.95, "tight": 0.08, "aggr": 0.2, "bluff": 0.05, "loose": 0.0},
		"lines": {
			"greet": ["Boa noite. Que a estatística nos guie.", "Probabilidade a meu favor: 61,4%."],
			"check": ["Passo. Calculado.", "Mesa, segundo a teoria."],
			"call": ["Pago. As chances justificam.", "Matematicamente aceitável."],
			"raise": ["Aumento, com base em dados. Hu-hu.", "Elevo a aposta."],
			"allin": ["All-in! A equação é clara!", "Tudo! Como queríamos demonstrar!"],
			"fold": ["Desisto. Valor esperado negativo.", "Credo, os números não mentem."],
			"win": ["Exatamente como previ!", "Hu-hu! A ciência vence!"],
			"lose": ["Impossível! Refazer os cálculos!", "Credo, um desvio padrão de azar."],
			"bust": ["Minha calculadora! Isso não estava no modelo!"],
			"shock": ["Credo! Que jogada irracional!", "Hu?! Fascinante!"],
			"taunt": ["Sua aposta é estatisticamente duvidosa.", "Já calculei você."],
			"idle": ["Sabiam que existem 2.598.960 mãos de cinco cartas?", "Alguém quer um pão com vina? Daí eu anoto."],
			"tiro": ["Credo! Projétil de pólvora, trajetória perfeita!", "Hu! Fiquei chamuscado, isso não estava no modelo!"],
			"xingo": ["Puta merda!", "Credo, que porra é essa?", "Caralho, piá, errei a conta!"],
		},
	},
	{
		"id": "buldogue", "name": "Bento Buldogue", "species": "bulldog",
		"skin": Color(0.82, 0.66, 0.45), "shirt": Color(0.35, 0.25, 0.15),
		"pitch": 0.65, "item": "a fivela de prata",
		"style": {"skill": 0.45, "tight": -0.05, "aggr": 0.15, "bluff": 0.04, "loose": 0.2},
		"lines": {
			"greet": ["Bora jogar um carteado?", "Cheguei, gente! Cadê o café com pão de queijo?"],
			"check": ["Passo.", "Deixa quieto."],
			"call": ["Pago! Sempre pago!", "Pago pra ver, sô. Cê tá blefando, né?"],
			"raise": ["Aumento! Trem bom demais da conta!", "Bota mais lenha nesse fogão!"],
			"allin": ["VAI TUDO, SÔ!", "Toda a boiada no pote!"],
			"fold": ["Hmpf. Larguei.", "Esse negócio não deu não."],
			"win": ["Ganhei!", "Trem bom demais da conta!"],
			"lose": ["Ô, mão ruim!", "Nossinhora, perdi o rodeio."],
			"bust": ["Minha fivela de prata! Tô quebrado!"],
			"shock": ["Que coragem!", "Quê que é isso, gente?"],
			"taunt": ["Eu pago qualquer coisa.", "Pode aumentar, uai, que eu vou junto!"],
			"idle": ["Que saudade do meu cavalo.", "Alguém tem um ossinho? Ou um queijinho?"],
			"tiro": ["Quem atirou em mim?!", "Nossinhora! Fiquei tostado igual pão de queijo esquecido!"],
			"xingo": ["Que coisa do capeta, porra!", "Puta merda!", "Ah, vai cagar no mato!", "Caralho, que negócio é esse?!"],
		},
	},
	{
		"id": "gata", "name": "Madame Felina", "species": "cat",
		"skin": Color(0.32, 0.26, 0.42), "shirt": Color(0.1, 0.6, 0.58),
		"pitch": 1.4, "item": "a bola de cristal",
		"style": {"skill": 0.75, "tight": 0.02, "aggr": 0.4, "bluff": 0.14, "loose": 0.0},
		"lines": {
			"greet": ["As cartas me disseram que eu vou ganhar, querido.", "Miau... vejo fichas no meu futuro!"],
			"check": ["Passo... por ora.", "As estrelas pedem calma."],
			"call": ["Pago. O destino quer.", "Hmm, vou acompanhar."],
			"raise": ["Aumento. Eu já sei o final.", "Os astros mandaram subir!"],
			"allin": ["TUDO! O cristal brilhou!", "All-in! Tá escrito nas estrelas!"],
			"fold": ["Vi algo ruim. Desisto.", "Mercúrio retrógrado. Fora, tá doido?"],
			"win": ["Eu avisei. Eu sempre aviso!", "Miaaau! Previsível."],
			"lose": ["Isso... não estava nas cartas!", "FFFSSS! Tá doido, é?!"],
			"bust": ["Minha bola de cristal! Não previ isso!"],
			"shock": ["Que energia caótica!", "Miau?! Eita!"],
			"taunt": ["Vejo um blefe no seu futuro.", "Seu destino é desistir."],
			"idle": ["Quer que eu leia sua mão?", "Sinto um flush chegando, ó-lhó-lhó."],
			"tiro": ["FFFSSS! Tá doido?! Meu pelo!", "Fiquei chamuscada... até que combina."],
			"xingo": ["Eita, porra!", "Tá doido, filho da puta?!", "Vai pra merda!"],
		},
	},
	{
		"id": "ziriguidum", "name": "King Ziriguidum", "species": "lion",
		"skin": Color(0.88, 0.68, 0.4), "shirt": Color(0.42, 0.28, 0.18),
		"pitch": 0.72, "item": "a coroa de diamantes",
		"style": {"skill": 0.7, "tight": -0.05, "aggr": 0.6, "bluff": 0.25, "loose": 0.08},
		"lines": {
			"greet": ["Respeita o Ziriguidum!", "Sorria, que a vida é massa!"],
			"check": ["O rei passa, por bondade.", "Check real."],
			"call": ["Pago. Dinheiro não é problema.", "Call. Troco de acarajé pro rei."],
			"raise": ["Raise! Coroa não abaixa!", "Sobe, que tá bom!"],
			"allin": ["ALL-IN! Lenda absoluta!", "Tudo! Ziriguidum para sempre!"],
			"fold": ["Até o rei descansa na rede.", "Fold. Deixo vocês brincarem."],
			"win": ["Respeita o Ziriguidum!", "Massa demais! Poder infinito, charme eterno!"],
			"lose": ["Oxe! Isso foi traição no reino!", "Tá difícil, viu... meus diamantes choram."],
			"bust": ["Minha coroa! O mito... cai?!"],
			"shock": ["Oxe! Que ousadia com a realeza!", "É o quê?!"],
			"taunt": ["Ajoelha, que vem raise.", "Plebeu ousado, hein?"],
			"idle": ["Alguém viu meu foguete?", "Sorria, que a vida é boa!"],
			"tiro": ["Atiraram no rei?!", "Tá difícil! Minha juba virou carvão!"],
			"xingo": ["Vá tomar no cu, véi!", "Eita, porra!", "Puta que pariu!", "Que porra é essa?!"],
		},
	},
	{
		"id": "jonento", "name": "Jonento", "species": "hippo",
		"skin": Color(0.62, 0.58, 0.7), "shirt": Color(0.95, 0.75, 0.25),
		"pitch": 0.6, "item": "o travesseiro de pena",
		"style": {"skill": 0.35, "tight": 0.05, "aggr": 0.2, "bluff": 0.05, "loose": 0.12},
		"lines": {
			"greet": ["Cheguei... tem churrasco?", "Bora jogar devagarinho."],
			"check": ["Check... *bocejo*... bah.", "Passo, tô de boa."],
			"call": ["Pago, pago... preguiça de pensar.", "Call. Fazer o quê, né."],
			"raise": ["Raise! Bah, acordei agora!", "Sobe aí, que o gordinho tá com fome."],
			"allin": ["ALL-IN! Vou com a barriga toda!", "Tudo! E depois uma sesta."],
			"fold": ["Fold... vou tirar uma sesta.", "Larguei. Bah, que sono."],
			"win": ["Muito bom! Vou pagar o churrasco!", "Hehe, o gordinho é muito esperto."],
			"lose": ["Ai, bah... vou comer pra esquecer.", "Isso me deu fome."],
			"bust": ["Lá se vai meu travesseiro... zzz"],
			"shock": ["Quem me acordou?!", "Barbaridade! Caí da cadeira!"],
			"taunt": ["Joga logo, tô com sono.", "Calma, ninguém tem pressa."],
			"idle": ["Alguém passa o chimarrão?", "Zzz... hã? Minha vez?"],
			"tiro": ["Bah! Quem atirou?!", "Fiquei tostado que nem costela de churrasco!"],
			"xingo": ["Que merda!", "Puta que pariu!", "Vai à merda!", "Caralho, que azar!"],
		},
	},
	{
		"id": "cavalo", "name": "Zé Galope", "species": "horse", "classico": false,
		"skin": Color(0.68, 0.3, 0.11), "shirt": Color(0.5, 0.71, 0.9),
		"pitch": 1.02, "item": "a sela de estimação",
		"style": {"skill": 0.22, "tight": -0.14, "aggr": 0.85, "bluff": 0.36, "loose": 0.24},
		"lines": {
			"greet": ["Oi! Isso aqui é a minha cara mesmo, tá? Não puxa.", "Cheguei galopando! O freio eu deixei em casa."],
			"check": ["Passo. Passo, trote, passo.", "Tô só olhando. Com um olho de cada vez."],
			"call": ["Pago! Eu nem sei o quê, mas pago!", "Vou! Eu sempre vou! Ninguém me segura!"],
			"raise": ["Aumento! As vozes falaram aumenta!", "Mais ficha! Mais ficha! IIIRRÍ!"],
			"allin": ["TUDO! E a sela também!", "ALL-IN! Sai da frente que eu não tenho freio!"],
			"fold": ["Dei marcha a ré. Cavalo tem, sabia?", "Fugi! Tchau! Voltei! Mas larguei."],
			"win": ["IIIRRÍ! Me dá um torrão de açúcar!", "Ganhei por um focinho! E olha que focinho!"],
			"lose": ["Perdi, mas a cabeça continua no lugar. Ó, balança.", "Quem trocou as minhas cartas por capim?"],
			"bust": ["Fui pro brejo! E o brejo é da vaca!"],
			"shock": ["QUE FOI ISSO?! Fui eu?!", "Minha crina ficou em pé! Ah não, ela não fica."],
			"taunt": ["Tá suando aí? Quer uma escovada?", "Eu durmo em pé, você perde sentado."],
			"idle": ["Já falei que não é máscara. É cara!", "Fugi do haras faz três anos. Será que notaram?"],
			"tiro": ["Ai! Isso é a largada?!", "Furou a borracha! Digo, a cara!"],
			"xingo": ["Puta que pariu, que coice!", "Vai se foder, seu pangaré!", "Caralho, pisei no meu casco!"],
		},
	},
	{
		"id": "loba", "name": "Lola Luar", "species": "wolf",
		"skin": Color(0.45, 0.46, 0.54), "shirt": Color(0.5, 0.03, 0.12),
		"pitch": 1.15, "item": "o capuz vermelho",
		"style": {"skill": 0.68, "tight": 0.0, "aggr": 0.5, "bluff": 0.24, "loose": 0.02},
		"lines": {
			"greet": ["Boa noite. Não tenha medo, a Vovó já jantou.", "Cheguei. Podem baixar a luz e subir a aposta."],
			"check": ["Passo. A noite é longa.", "Sem pressa. Eu gosto do caminho mais comprido."],
			"call": ["Pago. Tô curiosa.", "Vou contigo, coração. Só até a próxima carta."],
			"raise": ["Aumento. Que fichas grandes você tem...", "Sobe. O refrão vem agora."],
			"allin": ["ALL-IN! É pra te limpar melhor!", "Tudo! E a plateia prende a respiração."],
			"fold": ["Largo. Esse bosque eu já conheço.", "Fora. Toda diva sabe a hora de sair."],
			"win": ["Auuu! Bis? Eu aceito.", "Obrigada, obrigada. As flores ficam no camarim."],
			"lose": ["Me passaram a perna? Logo a mim?", "Desafinou... mas o show continua."],
			"bust": ["Meu capuz! Levem tudo, menos o meu capuz!"],
			"shock": ["Que susto! Até a lua piscou!", "Uau. Por essa eu não esperava."],
			"taunt": ["Que mãos trêmulas você tem...", "Tá perdido no bosque, meu bem?"],
			"idle": ["Trouxe docinhos pra Vovó. Ninguém encosta.", "Esse salão merecia um piano e uma lua cheia."],
			"tiro": ["Caçador? Aqui dentro?!", "No meu vestido, não!"],
			"xingo": ["Puta que pariu, minha capa!", "Vai pro inferno, meu bem!", "Caralho, borrou o meu rímel!"],
		},
	},
	{
		"id": "jubisco", "name": "Jubisco", "species": "critter",
		"skin": Color(0.95, 0.45, 0.12), "shirt": Color(0.2, 0.3, 0.7),
		"pitch": 1.1, "item": "o fedora de feltro",
		"style": {"skill": 0.3, "tight": -0.1, "aggr": 0.5, "bluff": 0.3, "loose": 0.05},
		"lines": {
			"greet": ["Fala! Bora pro feltro.", "Jubisco na área, segura a carteira."],
			"check": ["Check.", "Tô olhando."],
			"call": ["Call. Fumaça e coragem.", "Pago pra ver."],
			"raise": ["Raise! Malandro não espera, é ruim, hein?", "Subo, e com estilo."],
			"allin": ["ALL-IN! Segura o chapéu!", "Tudo! Sinistro!"],
			"fold": ["Fold. Saio de fininho.", "Essa parada não é minha, valeu."],
			"win": ["Hehe, golpe de mestre.", "Caraca! Bota na conta do Jubisco!"],
			"lose": ["Ih, meu chapéu caiu!", "Que parada sinistra, fui passado pra trás?!"],
			"bust": ["Meu fedora! Ninguém leva meu fedora!"],
			"shock": ["Caraca, que isso!", "Sinistro!"],
			"taunt": ["Blefe? Sinto de longe.", "Tá tremendo?"],
			"idle": ["Alguém tem fogo, parceiro?", "Esse lugar tem um jazz maneiro."],
			"tiro": ["Caraca! Quem atirou?!", "Sinistro! Fiquei mais chamuscado que meu fedora!"],
			"xingo": ["Porra!", "Caralho, que parada sinistra!", "Vai tomar no cu!", "Puta merda, amassou meu fedora!"],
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
			"call": ["Call, entrei no ritmo.", "Pago! Solta o grave!"],
			"raise": ["Raise! Subiu o BPM!", "Sobe o volume!"],
			"allin": ["ALL-IN! DROP DO BAIXO!", "Tudo! Croooac! Arretado!"],
			"fold": ["Fold, troquei de faixa.", "Pulei essa música."],
			"win": ["Croac croac! Hit do verão!", "Massa! O DJ manda na pista!"],
			"lose": ["Arranhou o vinil!", "Quem tirou meu fone da tomada?"],
			"bust": ["Meu fone dourado! Silêncio total..."],
			"shock": ["Croac?! Que remix é esse?!", "Parou a música!"],
			"taunt": ["Tá fora do ritmo.", "Esse blefe desafina."],
			"idle": ["Alguém pede um brega funk aí?", "Tum tss tum tss..."],
			"tiro": ["Croac! Quem atirou?!", "Fiquei torrado que nem amendoim!"],
			"xingo": ["Eita, porra!", "Filho da puta!", "Caralho, arranhou tudo!"],
		},
	},
	{
		"id": "porco", "name": "Barão Toicinho", "species": "pig", "classico": false,
		"skin": Color(1.0, 0.66, 0.7), "shirt": Color(0.2, 0.16, 0.3),
		"pitch": 1.05, "item": "a cartola de seda",
		"style": {"skill": 0.5, "tight": 0.0, "aggr": 0.55, "bluff": 0.35, "loose": 0.1},
		"lines": {
			"greet": ["Boa noite, plebe! O Barão chegou!", "Que mesa mais simples. Sento assim mesmo."],
			"check": ["Passo, com elegância.", "Um nobre não tem pressa."],
			"call": ["Pago. Põe na conta do castelo.", "Acompanho, é troco de pão de queijo."],
			"raise": ["Aumento! Isso pra mim é trocado!", "Sobe! O Barão não anda de carroça!"],
			"allin": ["TUDO! Aposto até o chiqueiro!", "Vai o castelo, a cartola e o monóculo!"],
			"fold": ["Retiro-me. Tenho um baile.", "Que carta mais sem berço."],
			"win": ["Óinc! Digo... magnífico!", "O sangue azul venceu!"],
			"lose": ["Óinc! Isso é um ultraje!", "Meu mordomo vai saber disso!"],
			"bust": ["Minha cartola! Voltei pro chiqueiro!"],
			"shock": ["Óinc! Meu monóculo caiu!", "Que falta de modos!"],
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
			"greet": ["Cocó! Já começou? Tô atrasada?", "Quanta gente! Tô nervosa, macho!"],
			"check": ["Passo! Passo! Cocó!", "Deixa eu respirar."],
			"call": ["Pago! Ai, meu coração!", "Vou, mas vou tremendo!"],
			"raise": ["Aumento! O que foi que eu fiz?!", "Subi! Cocoricó!"],
			"allin": ["TUDO! Botei todos os ovos na mesma cesta!", "Vai até a granja!"],
			"fold": ["Fugi! Cocó!", "Tenho amor às penas."],
			"win": ["Cocoricóóó! Ganhei!", "Botei um ovo de alegria!"],
			"lose": ["Cocó... vou chocar essa mágoa.", "Arre égua, me depenaram!"],
			"bust": ["Meu ninho! Fui depenada!"],
			"shock": ["COCÓ! Que susto danado!", "Soltei uma pena!"],
			"taunt": ["Tá com medo? Eu tô, e nem é minha vez!", "Cê tá choco, é?"],
			"idle": ["Alguém contou meus ovos hoje?", "Por que eu atravessei a rua? Não lembro."],
			"tiro": ["COCÓ! Virei galinha à passarinho!", "Tô assada!"],
			"xingo": ["Porra, meu ovo!", "Arre égua, caralho!", "Vá se lascar, seu filho da puta!"],
		},
	},
	{
		"id": "jacare", "name": "Valdir Jacaré", "species": "gator", "classico": false,
		"skin": Color(0.2, 0.52, 0.25), "shirt": Color(0.55, 0.27, 0.11),
		"pitch": 0.62, "item": "a bota de couro sintético",
		"style": {"skill": 0.65, "tight": 0.05, "aggr": 0.65, "bluff": 0.12, "loose": 0.05},
		"lines": {
			"greet": ["Cheguei do Pantanal agorinha.", "Vocês têm medo de jacaré? Bom."],
			"check": ["Tô só de tocaia.", "Passo. Olho fora d'água, só olhando."],
			"call": ["Pago. Boca aberta não paga ficha.", "Vou junto."],
			"raise": ["Aumento! Mordi, não largo!", "Sobe a água do rio aí!"],
			"allin": ["TUDO! É o bote do jacaré!", "Vai o Pantanal inteiro, vôte!"],
			"fold": ["Mergulhei. Fui.", "Vou tomar um sol na beirada."],
			"win": ["Nhac! Engoli o pote inteiro!", "Que delícia de ficha!"],
			"lose": ["Chorei. É lágrima de jacaré, mas chorei.", "Me passaram a perna curta!"],
			"bust": ["Minha bota! E é sintética, tá? Tenho princípio!"],
			"shock": ["Que é isso?!", "Até meus dentes tremeram!"],
			"taunt": ["Nadar com jacaré tem preço.", "Tô sentindo cheiro de blefe na água."],
			"idle": ["Sentei nessa cadeira... não é couro, né?", "Quem tem braço curto não paga conta."],
			"tiro": ["Quer fazer bolsa de mim?!", "Fiquei torrado que nem mato na seca!"],
			"xingo": ["Eita, porra!", "Caralho, moço!", "Vai tomar no cu, bicho de duas pernas!"],
		},
	},
	{
		"id": "capivara", "name": "Mestre Capi", "species": "capybara", "classico": false,
		"skin": Color(0.66, 0.44, 0.26), "shirt": Color(0.55, 0.8, 0.75),
		"pitch": 0.78, "item": "a laranja sagrada",
		"style": {"skill": 0.8, "tight": 0.1, "aggr": 0.15, "bluff": 0.02, "loose": 0.0},
		"lines": {
			"greet": ["Paz. Só entrei pela água quente.", "Respira. É só ficha."],
			"check": ["Passo. Tudo passa.", "Deixa a carta fluir."],
			"call": ["Pago. Sem apego.", "Vou junto. Eu vou junto com todo mundo."],
			"raise": ["Aumento, em paz.", "Subi. Sem maldade."],
			"allin": ["Tudo. O universo provê.", "All-in. Tô suave."],
			"fold": ["Largo. Largar é viver.", "Soltei. Que alívio."],
			"win": ["Que bom. Ou não. Tanto faz.", "A laranja sabia."],
			"lose": ["Perdi. E a água continua quentinha.", "Tudo certo. Tudo certo."],
			"bust": ["Fiquei sem nada. Enfim, livre."],
			"shock": ["...Uau.", "Pisquei. Foi muito forte isso."],
			"taunt": ["Sua pressa te entrega.", "Respira, você tá blefando."],
			"idle": ["Cabe mais um aqui? Sempre cabe.", "Já sentou do lado de um jacaré? Gente boa."],
			"tiro": ["Ai. Mas eu perdoo.", "Virei carvão. Aceito."],
			"xingo": ["Porra... desculpa. Respira.", "Caralho, perdi a paz!", "Puta merda. Pronto, passou."],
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
			"fold": ["Larguei. Vi um carteiro.", "Fui..., um pombo!"],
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
			"check": ["Passo, cientificamente.", "Um gênio espera."],
			"call": ["Pago. Dois mais dois dá flush.", "A lógica manda pagar. Acho."],
			"raise": ["Aumento! É matemática, homi, não adianta discutir!", "Subo ao quadrado! Ou ao triângulo!"],
			"allin": ["TUDO! Meu diploma garante!", "All-in! Cem por cento de chance de cinquenta!"],
			"fold": ["Desisto por excesso de inteligência.", "Larguei. Era carta de letra miúda."],
			"win": ["Ió! Ió! O gênio venceu!", "Eu não disse? Eu disse? Não lembro!"],
			"lose": ["Ió... o baralho é que é burro.", "Vou processar a matemática!"],
			"bust": ["Meu diploma! Custou três prestações!"],
			"shock": ["Ió?! Isso não tava na apostila!", "Buguei!"],
			"taunt": ["Você blefa mal. Falo como doutor.", "Eu sei sua carta. É de papel."],
			"idle": ["Sabia que a Terra é redonda? De lado.", "Quem me chamou de burro? É Doutor Burro!"],
			"tiro": ["Ió! Meu diploma pegou fogo!", "Fiquei tostado! Agora sou doutor em carvão!"],
			"xingo": ["Porra, sou doutor!", "Caralho, errei a tabuada!", "Vá pra casa do cacete, seu analfabeto!"],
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
			"raise": ["Aumento... ufa... cansei.", "Sobe... um pouquinho..."],
			"allin": ["Tudo... pra não ter que jogar de novo.", "All... espera... in."],
			"fold": ["Larguei... meu braço dormiu.", "Desisto... pesa muito."],
			"win": ["Eba... comemoro amanhã.", "Ganhei? Que dia é hoje?"],
			"lose": ["Perdi... quando eu entender eu choro.", "Ah... não... que... pena."],
			"bust": ["Minha rede... e agora... onde eu durmo?"],
			"shock": ["Ai... que susto... de meia hora atrás.", "Foi... rápido... demais."],
			"taunt": ["Você é muito apressado...", "Eu espero... eu tenho o dia todo."],
			"idle": ["Pisquei... e perdi três rodadas.", "Será que eu deixei o fogão ligado... em março?"],
			"tiro": ["Ai... doeu... daqui a pouco.", "Quem... atirou... semana... passada?"],
			"xingo": ["Por... ra...", "Vai... à... merda... depois.", "Que... caralho..."],
		},
	},
	{
		"id": "tucano", "name": "Comandante Bicudo", "species": "toucan", "classico": false,
		"skin": Color(0.1, 0.1, 0.14), "shirt": Color(0.96, 0.96, 0.96),
		"pitch": 1.3, "item": "o quepe de general",
		"style": {"skill": 0.55, "tight": -0.02, "aggr": 0.6, "bluff": 0.28, "loose": 0.03},
		"lines": {
			"greet": ["Aqui quem fala é o comandante!", "Senhores passageiros, apertem as fichas!"],
			"check": ["Passo. Tráfego na pista.", "Mantendo altitude."],
			"call": ["Pago. Autorizado o pouso.", "Câmbio, tô dentro!"],
			"raise": ["Aumento! Subindo pra dez mil pés!", "Turbulência à frente! Subi!"],
			"allin": ["TUDO! Decolagem sem combustível!", "Mayday nada! É all-in!"],
			"fold": ["Ejetar! Ejetar!", "Voo cancelado, mano."],
			"win": ["Pai d'égua! Pouso perfeito!", "Obrigado por voarem com o Bicudo!"],
			"lose": ["Perdemos o motor dois!", "Caixa-preta, registra: fui roubado!"],
			"bust": ["Meu quepe! Caí de bico!"],
			"shock": ["Turbulência!", "Mayday! Mayday!"],
			"taunt": ["Meu bico sente blefe de longe.", "Você voa em baixa altitude, hein?"],
			"idle": ["Servem açaí com peixe nesse voo?", "Bico grande? É de família."],
			"tiro": ["Fogo no motor!", "Mayday! Tostaram minhas penas!"],
			"xingo": ["Nossa, porra!", "Caralho, caí!", "Filho da puta, isso é espaço aéreo!"],
		},
	},
	{
		"id": "ovelha", "name": "Méri Lã", "species": "sheep", "classico": false,
		"skin": Color(0.42, 0.33, 0.35), "shirt": Color(0.95, 0.6, 0.72),
		"pitch": 1.35, "item": "o cachecol tricotado de si mesma",
		"style": {"skill": 0.5, "tight": 0.05, "aggr": 0.35, "bluff": 0.3, "loose": 0.04},
		"lines": {
			"greet": ["Mééé noite, gente! Tô três dias sem dormir!", "Cheguei. Alguém conta carneirinho comigo?"],
			"check": ["Passo. Tô contando ainda.", "Mé... pode ir."],
			"call": ["Pago. Vai que dá sono.", "Vou atrás. Ovelha vai atrás, né?"],
			"raise": ["Aumento! O café bateu agora!", "Sobe aí, que hoje eu tô elétrica!"],
			"allin": ["TUDO! Até a lã das costas!", "All-in! Se eu perder, pelo menos eu durmo!"],
			"fold": ["Larguei. Essa mão me deu frio.", "Mé... tô fora. Nem lobo eu sou."],
			"win": ["Mééé-ravilha! Ganhei!", "Trem bom demais! Vou tricotar um troféu!"],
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
			"greet": ["Quem é o brabo aqui? Achei! Sou eu!", "Abre espaço que chegou um pitbull!"],
			"check": ["Passo. Mas passo rosnando!", "Vai, vai, que eu tô de olho!"],
			"call": ["Pago! Eu não tremo de medo, eu tremo de raiva!", "Vou! E vou latindo!"],
			"raise": ["AUMENTO! E me segura, me segura!", "Sobe! Vou limpar essa mesa!"],
			"allin": ["TUDO! Tamanho não é documento!", "ALL-IN! Late quem pode!"],
			"fold": ["Larguei. Tive pena de vocês.", "Tô fora. Bateu uma preguiça."],
			"win": ["ESTOUROU! Eu avisei, eu avisei!", "Pequeno é o pote perto de mim!"],
			"lose": ["Que sacanagem! Eu nem tava olhando!", "Vou morder a canela de alguém!"],
			"bust": ["Levaram meu osso, meu pote e minha honra!"],
			"shock": ["Iá! Quase fiz xixi! De raiva!", "AU! Quem mexeu?! Quem mexeu?!"],
			"taunt": ["Vem! Mas vem devagar, que eu sou forte demais!", "Você é grande, mas não é dois!"],
			"idle": ["Eu não tô tremendo. A mesa é que treme.", "O carteiro mudou de rua por minha causa."],
			"tiro": ["AU! Acertaram um cachorrão!", "Tostou minha franja!"],
			"xingo": ["Porra! Me segura que eu mordo!", "Vai à merda, seu grandão!", "Caralho, que sacanagem!"],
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
			"greet": ["Oi. Não fui eu.", "Boa noite. Quem falou do sofá? Ninguém? Ótimo."],
			"check": ["Passo. Tô só olhando de ladinho.", "Passo, daí. Finge que eu nem tô aqui."],
			"call": ["Pago. Mas tô desconfiada.", "Vou. Não me olha assim."],
			"raise": ["Aumento. E não pergunta por quê.", "Subi. Foi sem querer. Mentira, foi querendo."],
			"allin": ["Tudo. Olha bem pra minha cara de inocente.", "All-in. Ai, meu Deus, o que eu fiz?"],
			"fold": ["Larguei. Vi vulto naquela carta.", "Tô fora. Vou ali me esconder debaixo da mesa."],
			"win": ["Ganhei? Eu? Juro que não mexi em nada.", "Ganhei de novo!"],
			"lose": ["Eu sabia. Eu vi pela sombra.", "Que piada. Vou roer essa mesa."],
			"bust": ["Fiquei sem nada. Só me sobrou o bigode."],
			"shock": ["Eu não vi nada. Eu vi tudo.", "Essa carta tava me encarando!"],
			"taunt": ["Você engoliu em seco. Eu reparei.", "Eu olho torto, mas eu enxergo reto."],
			"idle": ["Tem alguém atrás de mim? Não olha agora.", "Se sumiu um chinelo, eu tava aqui o tempo todo."],
			"tiro": ["Ai, meu bigode!", "Eu confesso! O chinelo tá debaixo do sofá!"],
			"xingo": ["Porra, que susto!", "Caralho, eu sabia que tinha alguém me olhando!", "Vai te catar, seu bocó!"],
		},
	},
	{
		"id": "coelho", "name": "Cartolino", "species": "rabbit", "classico": false,
		"skin": Color(0.76, 0.71, 0.84), "shirt": Color(0.36, 0.17, 0.55),
		"pitch": 1.4, "item": "o ás que ele jura que não estava na orelha",
		"style": {"skill": 0.62, "tight": -0.02, "aggr": 0.55, "bluff": 0.6, "loose": 0.05},
		"lines": {
			"greet": ["Boa noite! Larguei o mágico, mas não larguei o truque!", "Cheguei! E já aviso: não entro em cartola nenhuma!"],
			"check": ["Passo. Nada nesta mão, nada na outra.", "Passo. O truque ainda não tá pronto."],
			"call": ["Pago! Abracadabra!", "Tô dentro. Olha bem pra minha orelha direita."],
			"raise": ["E agora... as fichas DOBRAM!", "Aumento! Uma salva de palmas, por favor!"],
			"allin": ["TUDO! E sem fundo falso!", "All-in! O maior número da minha carreira!"],
			"fold": ["Sumi! Tcharam!", "Larguei. Essa carta era do outro baralho."],
			"win": ["Tcharam! Suas fichas estavam no meu bolso!", "Era essa a sua carta? Era a minha também!"],
			"lose": ["Que droga... o truque falhou.", "Alguém viu como ele fez isso?!"],
			"bust": ["Fiz minhas fichas sumirem. Agora não sei trazer de volta."],
			"shock": ["Que isso, véi?! Nem eu faço essa!", "Opa! Essa não tava no ensaio!"],
			"taunt": ["Pense numa carta. Errou.", "Seu blefe tem fundo falso."],
			"idle": ["Doze anos dentro de uma cartola. Não tinha nem janela.", "O mágico ligou de novo. Falei que eu tinha sumido."],
			"tiro": ["Ai! Era pra ser bala de festim!", "Tostou meu pompom!"],
			"xingo": ["Porra!", "Caralho, isso não é mágica!", "Que droga do cacete!"],
		},
	},
	{
		"id": "pato", "name": "Seu Lagoa", "species": "duck", "classico": false,
		"skin": Color(0.06, 0.4, 0.28), "shirt": Color(0.98, 0.78, 0.1), "pata": Color(0.45, 0.36, 0.28),
		"pitch": 1.0, "item": "a tarrafa furada da sorte",
		"style": {"skill": 0.52, "tight": 0.08, "aggr": 0.36, "bluff": 0.3, "loose": -0.02},
		"lines": {
			"greet": ["Ô! Tem lugar aí pra um pescador?", "Boa noite, meus queridos! Deixei a canoa na porta."],
			"check": ["Passo. Hoje o mar tá liso.", "Fica aí, deixa a tainha chegar."],
			"call": ["Pago. Joguei a rede.", "Vou. Se quer, quer."],
			"raise": ["Aumento! Puxa a rede que tem peixe!", "Sobe, que a maré tá enchendo!"],
			"allin": ["TUDO! Até a canoa e o remo!", "Tudo! Ou volto rico, ou volto nadando!"],
			"fold": ["Larguei. Deu vento sul.", "Recolhi a rede. Só veio alga."],
			"win": ["Olhó-lhó! Dei um banho em vocês!", "Tainha gorda! Hoje tem pirão!"],
			"lose": ["Ai, ai... paguei o pato. De novo.", "Escapou bem na beirada!"],
			"bust": ["Afundou a canoa, a rede e o pescador."],
			"shock": ["Tá doido?! Que carta é essa?", "Quá! Quase caí da canoa!"],
			"taunt": ["Vai mofar com esse blefe aí.", "Peixe que nem você eu devolvo pro mar."],
			"idle": ["Acordei às quatro. Da tarde, que hoje é domingo.", "O peixe era deste tamanho. A mesa que é pequena."],
			"tiro": ["Quá! Isso é temporada de caça, é?!", "Acertaram o pato! Quem é que paga?"],
			"xingo": ["Puta que pariu!", "Caralho, espantou os peixes!", "Vai te catar no mangue, porra!"],
		},
	},
	{
		"id": "esquilo", "name": "Zé Pinhão", "species": "squirrel", "classico": false,
		"skin": Color(0.74, 0.34, 0.13), "shirt": Color(0.24, 0.36, 0.2),
		"pitch": 1.5, "item": "o mapa de onde ele enterrou tudo",
		"style": {"skill": 0.5, "tight": 0.06, "aggr": 0.5, "bluff": 0.3, "loose": 0.02},
		"lines": {
			"greet": ["Buenas! Alguém viu onde eu enterrei as minhas fichas?", "Cheguei, tchê! Vim da serra e trouxe pinhão!"],
			"check": ["Passo. Tô guardando pro inverno.", "Passo, passo, passo. Falei rápido?"],
			"call": ["Pago! Essa vai pra bochecha!", "Tô dentro! Cabe mais uma aqui, ó!"],
			"raise": ["Aumento! Achei um buraco que eu tinha esquecido!", "Sobe! Sobe na árvore, piazada!"],
			"allin": ["TUDO! O estoque do inverno inteiro!", "All-in! Bah, minha mãe vai me matar!"],
			"fold": ["Larguei! Vou enterrar essas cartas no quintal.", "Fora! Carta sem casca eu não como."],
			"win": ["É meu! É meu! É tudo meu! Enterra, enterra!", "Capaz! Ganhei! Onde é que eu escondo isso?"],
			"lose": ["Levaram o meu estoque! Ladrão de pinhão!", "Bah... e o inverno já tá chegando."],
			"bust": ["Acabou o estoque. Alguém me adota até setembro?"],
			"shock": ["Capaz, tchê! De onde saiu essa carta?!", "Bah! Meu rabo até arrepiou!"],
			"taunt": ["Tá com medo? Eu tremo assim é de café.", "Eu decoro cem buracos. Tua cara eu decorei em um segundo."],
			"idle": ["Enterrei trezentos pinhões. Achei quatorze. O resto virou floresta.", "Isso na minha bochecha? Não é nada. É janta."],
			"tiro": ["Ai! Meu rabo! Foi no meu rabo!", "Socorro! Protejam os pinhões!"],
			"xingo": ["Puta merda, tchê!", "Porra, meu estoque!", "Bah, que merda!"],
		},
	},
	{
		"id": "leopardo", "name": "Duda Nevasca", "species": "snowleopard", "classico": false,
		"skin": Color(0.68, 0.64, 0.58), "shirt": Color(0.36, 0.62, 0.86),
		"pitch": 1.3, "item": "o ventilador de mão que nunca desliga",
		"style": {"skill": 0.64, "tight": 0.04, "aggr": 0.42, "bluff": 0.45, "loose": 0.0},
		"lines": {
			"greet": ["Égua, que calor! Alguém liga esse ar no máximo!", "Oi, gente! Desci do Himalaia só pra jogar com vocês!"],
			"check": ["Passo. Sem pressa, bem geladinha.", "Passo, mana. Tô só de olho."],
			"call": ["Pago. E pago de pantufa.", "Tô dentro! Minha pata já tá na mesa!"],
			"raise": ["Aumento! Olha a avalanche!", "Sobe! Lá em cima é que é bom!"],
			"allin": ["TUDO! Do pico até a base da montanha!", "All-in, mana! Segura o meu casaco!"],
			"fold": ["Larguei. Essa mão derreteu.", "Vou sair de fininho. Ninguém nunca me vê mesmo."],
			"win": ["Pai d'égua! Ganhei! Dá tchau pras fichas!", "Fofa eu sou. Boba eu não sou não!"],
			"lose": ["Poxa... entrou numa fria e fui eu.", "Égua, não! Eu já tinha até feito carinho nessas fichas!"],
			"bust": ["Fiquei sem nada. Mas ainda tenho o meu rabo de travesseiro."],
			"shock": ["Égua, mana! Fiquei até de pé!", "Que frio na barriga! E eu gosto de frio!"],
			"taunt": ["Eu pulo quinze metros. Passar por cima de ti é fácil.", "Já te vi piscar de longe. Eu vejo cabra a dois quilômetros."],
			"idle": ["Me mudei pra Belém sem olhar a temperatura. Primeiro erro.", "Quem quiser pode apertar a minha almofadinha. Uma ficha cada."],
			"tiro": ["Ai! Furou o meu casaco!", "Égua, quem foi?! Era a minha pinta preferida!"],
			"xingo": ["Porra, mana!", "Caralho, que susto!", "Égua, que merda!"],
		},
	},
	{
		"id": "rato", "name": "Tião Gambiarra", "species": "rat", "classico": false,
		"skin": Color(0.47, 0.42, 0.42), "shirt": Color(1.0, 0.46, 0.08), "pata": Color(0.93, 0.62, 0.62),
		"pitch": 1.4, "item": "o rolo de fita isolante",
		"style": {"skill": 0.55, "tight": 0.0, "aggr": 0.42, "bluff": 0.42, "loose": 0.04},
		"lines": {
			"greet": ["Boa noite, chefia! Me chamaram pra ver uma fiação aqui.", "Cheguei pelo ralo, que a porta tava trancada."],
			"check": ["Passo. Deixa eu testar a corrente primeiro.", "Passo. Tá sem energia essa mão."],
			"call": ["Pago. Põe na nota.", "Vou. Fio desencapado não me assusta."],
			"raise": ["Aumento! Liga na tomada de duzentos e vinte!", "Subi a voltagem, chefia!"],
			"allin": ["TUDO! Se der curto, corre!", "Tudo! Até a escada e a caixa de ferramenta!"],
			"fold": ["Desliguei o disjuntor.", "Larguei. Isso aí não tem conserto."],
			"win": ["Funcionou! Eu juro que não sei como!", "Fita isolante resolve tudo nessa vida!"],
			"lose": ["Queimou o fusível.", "Eu avisei que era provisório."],
			"bust": ["Fiquei sem um queijo no bolso. Alguém quer trocar um chuveiro?"],
			"shock": ["Eita! Deu choque daqui!", "Que é isso, chefia?! Cadê o fio terra?!"],
			"taunt": ["Teu blefe tá com mau contato.", "Eu já saí de ratoeira melhor que essa aposta."],
			"idle": ["Esse lustre tá preso só na fé. Fui eu que instalei.", "Tem três fios soltos nessa mesa. Não encosta no do meio."],
			"tiro": ["Ai! Acertou o meu disjuntor!", "Guarda isso, que tem fio aqui embaixo!"],
			"xingo": ["Puta merda, chefia!", "Caralho, deu curto!", "Vai pro esgoto, porra!"],
		},
	},
	{
		"id": "pantera", "name": "Rosa Choque", "species": "panther", "classico": false,
		"skin": Color(0.95, 0.38, 0.62), "shirt": Color(0.04, 0.42, 0.46),
		"pitch": 0.9, "item": "o cinturão de campeão",
		"style": {"skill": 0.6, "tight": 0.02, "aggr": 0.66, "bluff": 0.34, "loose": 0.02},
		"lines": {
			"greet": ["Rosa Choque na área! Pode aplaudir, meu!", "Boa noite, campeões. O campeão chegou."],
			"check": ["Passo. Tô estudando a guarda de vocês.", "Passo. Primeiro round é só de olho."],
			"call": ["Pago. Segura essa pegada.", "Tô no ringue, meu. Vem."],
			"raise": ["Aumento! Subi na terceira corda!", "Sobe! Quero ver quem fica de pé!"],
			"allin": ["TUDO! É voadora com os dois pés!", "Tudo! Conta até três, juiz!"],
			"fold": ["Bati no tatame. Essa é de vocês.", "Larguei. Campeão também descansa."],
			"win": ["Um! Dois! TRÊS! Nocaute!", "O cinturão fica comigo, belezas!"],
			"lose": ["Me pegou na contagem.", "Quero revanche. No sábado, com plateia."],
			"bust": ["Fui pra lona. Mas o cinturão eu não aposto."],
			"shock": ["Que golpe foi esse, meu?!", "Cadeirada! Isso foi cadeirada!"],
			"taunt": ["Seu blefe caiu antes do gongo.", "Já finalizei gente mais braba no aquecimento."],
			"idle": ["Minha mãe queria que eu fizesse balé. Eu fiz. Com voadora.", "Pantera nenhum tem mancha, dizem. Olha de perto."],
			"tiro": ["Ai! Isso é golpe baixo!", "Juiz! Cadê o juiz?!"],
			"xingo": ["Puta que pariu, meu!", "Caralho, minha unha!", "Vem na mão, porra!"],
		},
	},
	{
		"id": "maca", "name": "Seu Maçã", "species": "apple", "classico": false,
		"skin": Color(0.6, 0.06, 0.12), "shirt": Color(0.06, 0.3, 0.17), "pata": Color(0.97, 0.97, 0.95),
		"pitch": 0.9, "item": "o baralho que sobrou do expediente",
		"style": {"skill": 0.68, "tight": 0.07, "aggr": 0.34, "bluff": 0.3, "loose": -0.03},
		"lines": {
			"greet": ["Hoje é minha folga. E eu vim pro cassino. Pois é.", "Boa noite. Finjam que eu não trabalho aqui."],
			"check": ["Passo. Já passei a semana inteira.", "Mesa. Estou acostumado com ela."],
			"call": ["Pago. O salário caiu hoje. Caiu e se machucou.", "Vou. Não tenho nada em casa mesmo."],
			"raise": ["Aumento. Coisa que o meu chefe não conhece.", "Mais fichas. Que emoção. Viram a minha emoção?"],
			"allin": ["Tudo. Se eu perder, viro suco.", "Tudo. Já caí de uma árvore, isso aqui não é nada."],
			"fold": ["Largo. Igual aquele galho me largou.", "Fora. Vou ali amadurecer."],
			"win": ["Ganhei. Agora eu sou a casa e o inquilino.", "Olha só. O fruto do meu trabalho."],
			"lose": ["Perdi. Podem me descascar.", "Fui mordido. De novo."],
			"bust": ["Só sobrou o caroço."],
			"shock": ["Nossa. Quase levantei a sobrancelha.", "Isso eu nunca vi. E eu embaralho isso há vinte anos."],
			"taunt": ["Eu dou carta o dia inteiro. Eu conheço essa cara.", "Você está suando. Eu também, mas eu fico na geladeira."],
			"idle": ["Uma de nós foi parar numa torta. A gente não comenta.", "Tem um bicho em mim. Chama ansiedade."],
			"tiro": ["Errou o filho. O filho é que põe a maçã na cabeça.", "Ótimo. Agora eu sou purê."],
			"xingo": ["Puta que pariu, minha casca!", "Caralho, que dia podre.", "Merda. Bati do lado que já estava amassado."],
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


## Só o id de cada visual (sem a roupa).
static func ids_de(visuais: Array) -> Array:
	return visuais.map(func(v): return str(v).get_slice("#", 0))


## Funcionário da casa (DJ, crupiê): se um jogador está com aquele personagem, outro fica no lugar.
static func substituto(id: String, usados: Array) -> String:
	for q in [id, "tucano", "coruja", "pato", "galinha", "esquilo", "burro", "porco"]:
		if not q in usados:
			return q
	return id


static var pedido := ""   # bicho escolhido no quadro (ui/escolhe_bicho.gd); vazio = sorteado


## Um qualquer que ainda não está na lista (sem olhar o pedido do quadro).
static func sorteia_livre(sentados: Array, fora: Array = []) -> Dictionary:
	var ja := ids_de(sentados)
	var livres: Array = LIST.filter(func(c): return not c.id in ja and not c.id in fora)
	return {} if livres.is_empty() else livres.pick_random()


## Quem senta na próxima cadeira: o escolhido ou um sorteado que ainda não está na mesa ({} = não sobrou ninguém).
static func sorteia(sentados: Array, fora: Array = []) -> Dictionary:
	var ja := ids_de(sentados)
	var livres: Array = LIST.filter(func(c): return not c.id in ja and not c.id in fora)
	var args := OS.get_cmdline_user_args()
	var i := args.find("--looks")   # teste: escolhe os bichos, na ordem
	for id in [pedido] + (Array(args[i + 1].split(",")) if i != -1 else []):
		for c in livres:
			if c.id == id:
				return c
	return {} if livres.is_empty() else livres.pick_random()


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
	# Se todas já saíram, volte à que ficou mais tempo sem aparecer.
	if livres.is_empty():
		var antiga: String = opts[0]
		for candidata in opts:
			if ja.rfind(candidata) < ja.rfind(antiga):
				antiga = candidata
		livres.append(antiga)
	var l: String = livres.pick_random()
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
		for lista in [npc.CHAT_LINES + Falas.CONVERSA, npc.SEAT_LINES + Falas.CADEIRA, npc.BAR_LINES + Falas.BAR, npc.BEBADO_LINES + Falas.BEBADO, Falas.PIANO_LICENCA, Falas.ALO, Falas.LINHA, Falas.RUSSA_VEZ, Falas.RUSSA_ALIVIO, Falas.RUSSA_GANHOU, Falas.ALVO_GANHOU, Falas.ULTIMA] + Falas.GESTO.values() + Falas.GESTO_DIZ.values() + Falas.EVENTOS:
			l.append_array(Falas.parte(c.id, lista))
		l.append_array(load("res://scripts/conversa.gd").todas(c.id))
		l.append_array(load("res://scripts/dialogos.gd").falas(c.id))
		out[c.id] = l
	var dealer: Array = out["maca"]   # as da mesa de blackjack também
	for ev in load("res://scripts/maca.gd").FALAS.values():
		dealer.append_array(ev)
	out["maca"] = dealer
	return out
