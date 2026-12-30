## Falas extras: mais frases de cada bicho (com o sotaque dele) e papos gerais do salão.
## Dos papos gerais cada bicho usa só a parte dele: menos repetição e menos áudio gravado.
extends RefCounted

const EXTRA := {
	"tartaruga": {
		"greet": ["Boa noite, meus netinhos! Quem vai perder pra vó hoje?", "Cheguei. Saí de casa anteontem."],
		"call": ["Eu cubro, que nem cubro neto no frio."], "raise": ["Bota mais lenha nesse fogão!", "A vó vai é apertar vocês."],
		"fold": ["Largo, que vó sabida não se afoba."], "win": ["Eita, que o cofrinho da vó engordou!", "Vem cá, ficha, vem com vó."],
		"lose": ["Ô vida difícil! Isso é jogo de gente sem-vergonha.", "Vou contar tudo pra sua mãe."], "shock": ["Valha-me minha Nossa Senhora!"],
		"taunt": ["Eu jogava isso antes de você nascer, menino.", "Tira o cotovelo da mesa e aprende."],
		"idle": ["No meu tempo ficha era caroço de feijão.", "Alguém me ajuda a ler essa carta? Tá miudinha.", "Vou fazer um cafezinho pra vocês perderem acordado."]},
	"guaxinim": {
		"greet": ["Salve, salve! Esconde a carteira que eu cheguei!", "Opa, firmeza? Vim só olhar. Mentira."],
		"call": ["Tô dentro, mano, sem medo."], "raise": ["Taca mais ficha, tá suave!", "Vou subir que nem preço de busão, meu!"],
		"fold": ["Vazei. Fui no banheiro, já era."], "win": ["Passa pra cá, que o saco tá vazio!", "Tá vendo? Honestidade compensa. Às vezes."],
		"lose": ["Alguém revira esse lixo que tem carta aí!", "Perdi mais que o Corinthians na Série B!"], "shock": ["Que que é isso?!"],
		"taunt": ["Sua cara tá mais aberta que a Paulista no domingo.", "Relaxa, eu devolvo. Um dia."],
		"idle": ["Achei um relógio aqui. É de alguém? Não? Então é meu.", "Lata de lixo de rico é outro nível, meu.", "Isso aí no seu bolso é ficha?"]},
	"coruja": {
		"greet": ["Atenção, turma. Celular guardado, fichas na mesa.", "Boa noite. Quem fez a lição de casa?"],
		"call": ["Aceito a hipótese. Pago."], "raise": ["A evidência sugere aumentar.", "Corrijo a aposta de vocês: está baixa."],
		"fold": ["Reprovado. Largo esta mão."], "win": ["Nota dez para mim.", "A ciência venceu outra vez. Hu-hu."],
		"lose": ["Impossível! Refaçam a conta!", "Uma anomalia estatística."], "shock": ["Isso contraria a literatura!"],
		"taunt": ["Você calcula com os dedos?", "Vai cair na prova: por que você perdeu."],
		"idle": ["Curiosidade: ninguém pediu, mas eu vou explicar.", "Eu durmo de dia. E vocês, qual a desculpa?", "Quem apagou a lousa? Estava tudo lá."]},
	"buldogue": {
		"greet": ["Oi, gente! Cheguei!", "Boa noite pra vocês. Trem bom essa mesa."],
		"call": ["Eu vou nessa."], "raise": ["Bota mais um tiquinho de ficha aí.", "Agora vocês vão ver o que é mineiro, uai!"],
		"fold": ["Esse negócio tá esquisito. Tô fora."], "win": ["Que trem bom demais da conta!", "Quietinho, quietinho, e levei tudo."],
		"lose": ["Nossinhora, que mão difícil!", "Mas cadê minhas fichas?"], "shock": ["Que isso?!"],
		"taunt": ["Você late mais que morde.", "Tá nervoso? Come um queijo que passa."],
		"idle": ["Pão de queijo sem café é covardia.", "Lá na roça a gente joga é por galinha.", "Cadê o trem que tava aqui em cima do outro negócio?"]},
	"gata": {
		"greet": ["Boa noite, queridos. Os astros já me contaram tudo.", "Ó, cheguei. Podem ficar nervosos."],
		"call": ["Pago, meu querido. Eu já sabia."], "raise": ["Vênus mandou subir?", "Mais fichas. A lua tá gulosa hoje."],
		"fold": ["Mercúrio retrógrado. Largo."], "win": ["Estava escrito!", "Miau. Paguem a consulta."],
		"lose": ["As cartas mentiram pra mim!", "Alguém trocou o meu destino, que absurdo!"], "shock": ["Credo, até meu bigode arrepiou!"],
		"taunt": ["Vejo no seu futuro... uma carteira vazia.", "Tá doido? Eu leio até borra de café."],
		"idle": ["Sua aura tá precisando de um banho.", "Quer que eu leia a sua mão? A do jogo eu já li.", "Tem um espírito nessa mesa. Ele também tá perdendo."]},
	"ziriguidum": {
		"greet": ["O rei chegou! Toquem o tambor!", "Axé, meu povo! Quem vai beijar a coroa?"],
		"call": ["O rei cobre, na maciota."], "raise": ["Sobe o som e sobe a aposta!", "Aumento de rei!"],
		"fold": ["O rei descansa. É rede e água de coco."], "win": ["Aí sim! O leão comeu tudo!", "Ê, Bahia! Chora não, bichinho!"],
		"lose": ["Traição no meu próprio reino!", "Minha juba caiu toda agora!"], "shock": ["Eita!"],
		"taunt": ["Você não aguenta nem um batuque.", "Miado eu já ouvi. Quero ver rugir."],
		"idle": ["Um acarajé agora... com muita pimenta.", "Quem é rei não corre, dá uma volta no bloco.", "Essa coroa pesa. Mas é só charme."]},
	"jonento": {
		"greet": ["Buenas... já é hora de dormir?", "Me acordaram pra isso, tchê?"],
		"call": ["Vou junto. Dá menos trabalho."], "raise": ["Aumenta aí antes que eu durma.", "Cansado, mas subo."],
		"fold": ["Larguei. O travesseiro me chama."], "win": ["Ganhei dormindo!", "Muito bom. Agora me deixem deitar."],
		"lose": ["Capaz! Perdi e nem vi!", "Que pesadelo barbaridade!"], "shock": ["Eita!"],
		"taunt": ["Você me dá um sono.", "Fala baixo que eu tô blefando deitado."],
		"idle": ["Um mate e uma cama. Não peço mais nada.", "Sonhei que eu ganhava. Aí me acordaram.", "Eu não tô gordo. Tô de pijama por baixo."]},
	"cavalo": {
		"greet": ["Alguém viu um cavalo fugindo? Não? Ótimo.", "Boa noite, mesa! Boa noite, cadeira!"],
		"call": ["Pago e ainda relincho."],
		"raise": ["Sobe! Sobe! Na descida eu capoto!"],
		"fold": ["Essa mão eu mastiguei. Literalmente."],
		"win": ["Olha o páreo! Deu Zé Galope na cabeça!"],
		"lose": ["Apostei no cavalo errado. Era eu."],
		"shock": ["Ihhh, desconjuntou tudo!"],
		"taunt": ["Meu olho esquerdo tá vendo as suas cartas. O direito tá vendo o banheiro."],
		"idle": ["Se eu balançar a cabeça, ela demora pra parar. Quer ver?", "Tem reunião às nove. Eu não vou. Eu nunca vou.", "Quem inventou a ferradura não perguntou pra ninguém."]},
	"loba": {
		"greet": ["Chapeuzinho? Já fui. Hoje eu sou a atração principal.", "Que mesa bonita. Quem é o primeiro a perder pra mim?"],
		"call": ["Pago, e ainda canto junto."],
		"raise": ["Sobe uma oitava.", "Aumento. É pra te ver melhor."],
		"fold": ["Guardo a voz pra próxima."],
		"win": ["A loba venceu o conto dessa vez!", "Que pote grande você tinha..."],
		"lose": ["Quem escreveu esse final? Horrível!", "Até a lua ficou com pena de mim."],
		"shock": ["Pelas barbas do caçador!"],
		"taunt": ["Seu blefe tá cantando fora do tom.", "Eu farejo blefe a três quadras daqui."],
		"idle": ["Uivar é só cantar sem microfone.", "A Vovó? Tá ótima. Joga buraco comigo toda terça.", "Eu nunca devorei ninguém. Só reputações."]},
	"jubisco": {
		"greet": ["Rapaziada! Chegou o brabo!", "Fala! Bora ficar rico sem trabalhar?"],
		"call": ["Já é, tô nessa."], "raise": ["Vou meter o louco, valeu?", "Sobe aí, que o pai tá on!"],
		"fold": ["Sujou! Tô fora."], "win": ["Caraca, moleque! Que moral!", "Hoje tem churrasco na laje!"],
		"lose": ["Pô, aí você me quebra!", "Que isso, cara? Tava ganho, pô!"], "shock": ["Caraca, sinistro!"],
		"taunt": ["Você tá de caô, eu tô vendo daqui.", "Ih, alá, o cara tá suando!"],
		"idle": ["Altas ondas hoje, mas eu vim pro carteado.", "Tenho um esquema aí, só preciso das suas fichas.", "Alguém viu meu guarda-sol? Era alugado."]},
	"coaxo": {
		"greet": ["Solta o grave! DJ Coaxo na área.", "Boa noite, Recife! Quer dizer... boa noite, mesa!"],
		"call": ["Entro no compasso, boy."], "raise": ["Aumenta o volume e a aposta!", "Lá vem o refrão! Subi!"],
		"fold": ["Desliguei a caixa. Passo."], "win": ["É hit! É hit! Croac!", "Pode pedir bis, que eu ganho de novo!"],
		"lose": ["Arranhou o disco todinho.", "Que playlist triste!"], "shock": ["Eita, estourou a caixa!"],
		"taunt": ["Tá fora do ritmo.", "Seu blefe tá desafinado."],
		"idle": ["Tum, tis, tum, tis... foi mal, pensei alto.", "Essa mesa tá precisando de um brega funk.", "Engoli uma mosca. Tava com gosto de vitória."]},
	"porco": {
		"greet": ["Boa noite, plebe! Digo, amigos.", "Trouxeram só isso de ficha?"],
		"call": ["Pago. É troco de pinga."], "raise": ["Subo. O brasão da família exige.", "Mais alto, isso é uma mesa nobre!"],
		"fold": ["Largo. Não sujo o casco à toa."], "win": ["Oinc! Quer dizer... magnífico!", "Mais uma fazenda pra coleção."],
		"lose": ["Um ultraje! Chamem meu contador, sô!", "Vou ter que vender um chiqueiro!"], "shock": ["Pela gravata do meu avô!"],
		"taunt": ["Pobreza pega. Chega mais pra lá.", "Você aposta igual quem pede fiado."],
		"idle": ["Torresmo? Nesta mesa essa palavra é proibida.", "Meu mordomo joga melhor, e ele é uma porta.", "Lama importada, meu caro. Da Suíça mineira."]},
	"galinha": {
		"greet": ["Cocó! Quem mexeu no meu ovo?", "Ô, arreda aí que eu cheguei!"],
		"call": ["Pago, mas tô de olho."], "raise": ["Subi! E se reclamar eu bico!", "Bota mais, seus medrosos!"],
		"fold": ["Vou ciscar em outro canto."], "win": ["Cocoricó! Botei foi ovo de ouro!", "Que eu sou boa demais!"],
		"lose": ["Me depenaram todinha!", "Vou botar um ovo de raiva!"], "shock": ["Quase boto um ovo!"],
		"taunt": ["Você é mais mole que pinto molhado.", "Quem canta de galo aqui sou eu!"],
		"idle": ["Eu nasci antes do ovo. Fui eu que perguntei.", "Alguém falou em canja?! Eu ouvi!", "Meus pintinhos já jogam melhor que vocês."]},
	"jacare": {
		"greet": ["Boa. Cheguei sem fazer onda.", "Senta aí. Eu não mordo. Hoje."],
		"call": ["Pago. No sossego do rio."], "raise": ["Subi. Quem nada, nada. Quem não nada, vira janta.", "Mais. E sem espernear."],
		"fold": ["Afundei. Volto já."], "win": ["Nhac. Sem mastigar.", "Jacaré parado virou dono do pote."],
		"lose": ["Vou chorar. E é lágrima de verdade.", "Alguém secou meu rio."], "shock": ["Eita, bateu na água!"],
		"taunt": ["Você tá na beira. Eu tô dentro.", "Bolsa de couro? Repete, se for homem."],
		"idle": ["Tenho oitenta dentes. Um pra cada conselho.", "Lá no Pantanal a gente joga com piranha. Ela trapaceia.", "Tomar sol também é trabalho."]},
	"capivara": {
		"greet": ["Namastê. Senta na paz.", "Cheguei boiando."],
		"call": ["Acompanho, igual folha no lago."], "raise": ["Subo, mas com carinho.", "Mais ficha, menos ego."],
		"fold": ["Deixo ir. Tudo passa."], "win": ["Veio até mim. Eu só respirei.", "Gratidão, universo. Gratidão, otário."],
		"lose": ["Perdi ficha, ganhei leveza. Dói, mas é leve.", "Véi... até o zen tem limite."], "shock": ["Eita, abriu meu chacra!"],
		"taunt": ["Sua mente tá agitada. E suas cartas, ruins.", "Solta esse blefe, ele te prende."],
		"idle": ["Tem um passarinho na minha cabeça? Deixa ele.", "Água morna resolve noventa por cento da vida.", "Ninguém briga com capivara. Já reparou?"]},
	"caramelo": {
		"greet": ["É gente! É gente nova! Au, au!", "Oi! Joga a bolinha! Não? Então joga a carta!"],
		"call": ["Eu vou! Eu vou! Pra onde a gente vai?"], "raise": ["Sobe! Sobe! Eu subo até no sofá!", "Mais petisco! Digo, mais ficha!"],
		"fold": ["Larguei! Viu? Eu sei largar!"], "win": ["Eu fui um bom menino! Eu fui! Eu fui!", "Ganhei! Vou enterrar tudo no quintal!"],
		"lose": ["Cadê a bolinha? Cadê? Cê fingiu que jogou!", "Fiz cara de dó e nem funcionou!"], "shock": ["Trovão?! Foi trovão?!"],
		"taunt": ["Cheirei sua mão! Tá ruim! Tá muito ruim!", "Eu corro atrás de moto, cê acha que eu tenho medo?"],
		"idle": ["Quem é o carteiro aqui? Eu não gosto dele!", "Cocei atrás da orelha e esqueci minhas cartas.", "Se cê não vai comer isso, eu como!"]},
	"burro": {
		"greet": ["Senhoras e senhores, chegou a inteligência!", "Trouxe meu diploma. Tá em branco, mas é meu."],
		"call": ["Pago! Fiz as contas aqui e deu amarelo."], "raise": ["Subo a raiz quadrada de muito!", "Aumento, segundo o filósofo eu mesmo!"],
		"fold": ["Desisto, mas é por estratégia avançada."], "win": ["Eu falei! Inteligência é de nascença!", "Ganhei! Alguém me explica como?"],
		"lose": ["Isso não tava no livro!", "Hi-hó! Digo... que lástima acadêmica!"], "shock": ["Eita, bugou meu raciocínio!"],
		"taunt": ["Você é tão burro que eu me sinto em casa.", "Quer que eu desenhe? Eu não sei desenhar."],
		"idle": ["Dois mais dois é quatro. Às vezes cinco, no verão.", "Eu tenho três doutorados. Achei tudo na feira.", "Sócrates disse: gol!"]},
	"preguica": {
		"greet": ["Bom dia... já é noite? Égua...", "Cheguei... comecem sem mim..."],
		"call": ["Pago... quando a mão chegar lá..."], "raise": ["Vou... subir... espera... subindo...", "Mais uma ficha... que peso..."],
		"fold": ["Larguei... deu menos trabalho."], "win": ["Ganhei? Que horas foi isso?", "Oba... me acordem... pra comemorar."],
		"lose": ["Perdi... mas foi bem devagarinho.", "Ainda tô ficando... triste... pera."], "shock": ["Eu ia me assustar..."],
		"taunt": ["Você é... muito... esqueci.", "Calma... correr pra quê?"],
		"idle": ["Comecei a coçar o nariz ontem.", "Tem musgo no meu braço. É de estimação.", "Vou piscar. Já volto."]},
	"tucano": {
		"greet": ["Atenção, tripulação! Embarque imediato na mesa!", "Aqui é o comandante. Previsão de turbulência no seu bolso."],
		"call": ["Autorizado, mano. Pago."], "raise": ["Trem recolhido! Subindo!", "Mais potência nos motores!"],
		"fold": ["Arremeti. Pista molhada."], "win": ["Pouso perfeito! Palmas, por favor!", "Mano! Milhas em dobro!"],
		"lose": ["Mayday! Mayday! Caí no igarapé!", "Perdi o motor direito e metade das fichas!"], "shock": ["Égua, bateu um urubu!"],
		"taunt": ["Você tá voando baixo.", "Torre pra você: seu blefe tá no radar."],
		"idle": ["Em caso de derrota, máscaras cairão do teto.", "Eu sei voar, mas avião tem lanchinho.", "Bagagem extraviada? Chama-se perder no poker."]},
	"ovelha": {
		"greet": ["Oi, gente! Quem tá de lã sou eu. Não cutuca.", "Nossa, que olheira linda a de vocês! Combinou com a minha."],
		"call": ["Pago. Méé que mal tem?"], "raise": ["Bota mais novelo nessa mesa!", "Aumento, uai, e nem pisquei. Eu não pisco há dias."],
		"fold": ["Desisto. Vou tentar cochilar ali."], "win": ["Quem é a ovelha negra agora, hein?", "Ganhei e nem foi sonho! Me belisca!"],
		"lose": ["Me passaram a tesoura, gente!", "Perdi a lã e a esperança."], "shock": ["Lobo?! Cadê?! Ah, é só a carta."],
		"taunt": ["Blefe seu eu sinto no fio da lã.", "Você treme mais que eu em dia de tosa."],
		"idle": ["Esse suéter fui eu que fiz. De mim mesma.", "Noventa e oito, noventa e nove... ah não, perdi a conta.", "Meu sonho é ter um sonho."]},
	"chihuahua": {
		"greet": ["Au! Au! Pronto, já marquei meu território.", "Boa noite! Quem riu do meu tamanho sai agora!"],
		"call": ["Pago! Segura minha coleira!"], "raise": ["Mais! Eu como ração de cachorro grande!", "Aumento! Hoje eu tô impossível!"],
		"fold": ["Vou ali latir pro portão. Passo."], "win": ["Massa demais! Traz meu osso de ouro!", "Quem é o pequenininho agora, hein? Hein?"],
		"lose": ["Isso é porque eu sou baixinho! É perseguição!", "Pega essas fichas e enfia no canil!"], "shock": ["Foi um avião? Foi um gato? Foi um gato de avião?!"],
		"taunt": ["Eu já botei um rottweiler pra correr. Ele tava atrasado.", "Late aí! Não consegue, né?"],
		"idle": ["Me pega no colo? Digo... sai daqui!", "Meu avô era lobo. O resto da família encolheu na chuva.", "Se eu dormir na bolsa de alguém, me acorda."]},
	"macaco": {
		"greet": ["Uh uh! Cheguei pendurado!", "Boa noite! Guardaram meu galho?"],
		"call": ["Pago e ainda sobra uma banana!"], "raise": ["Subi! Quero ver quem escala!", "Põe mais banana nessa mesa!"],
		"fold": ["Pulei fora. Galho fraco."], "win": ["Eu escutei a carta chegando!", "Macaco velho não mete a mão em cumbuca. Mete nas fichas!"],
		"lose": ["Virei vitamina...", "Me deram uma banana. E não foi a boa."], "shock": ["Quase caí do galho!"],
		"taunt": ["Tá suando? Dá pra ouvir daqui.", "Seu blefe tem cheiro de casca."],
		"idle": ["Se eu bater a orelha com força, eu voo?", "Banana é a única fruta que já vem com cabo.", "Meu tio é gorila. Mas é gente boa."]},
	"bruna": {
		"greet": ["Cheguei de fininho. Bem de fininho. Eu sou uma salsicha.", "Oi. Alguém viu meu álibi?"],
		"call": ["Pago, mas meu olho tá em você."], "raise": ["Mais ficha. Sem movimento brusco.", "Aumento. Minha perna é curta, mas meu blefe é comprido."],
		"fold": ["Não gostei da cara dessa carta."], "win": ["Enterrei todo mundo. Igual osso.", "Deu bom! Disfarça, disfarça."],
		"lose": ["Foi o gato. Sempre é o gato.", "Me pegaram. De novo."], "shock": ["Barulho! Alguém ouviu? Barulho!"],
		"taunt": ["Por que você piscou duas vezes?", "Sua mão tá tremendo."],
		"idle": ["Em Curitiba salsicha é vina. Então eu sou uma vina de bigode.", "Eu não tenho cara de culpada. Eu tenho cara de quem sabe quem foi.", "Me chamaram pra passear ou pro banho? Tem diferença."]},
	"coelho": {
		"greet": ["Escolhe uma carta. Qualquer uma. Não, essa não.", "Fala, galera! Quem tá de cartola senta longe!"],
		"call": ["Pago. E a carta some em três, dois..."], "raise": ["Mais ficha! Eu serro essa mesa ao meio!", "Aumentei e ninguém viu a mão!"],
		"fold": ["Desapareço por aqui."], "win": ["O segredo? Não conto. É da associação.", "Sério! Aplausos pra mim!"],
		"lose": ["Devolve! Isso era truque meu!", "O coelho sai da cartola e as fichas saem do coelho."], "shock": ["Uma pomba?! Não, é só a carta. Ufa."],
		"taunt": ["Olha pra minha mão direita. Já perdeu.", "Você pisca quando mente. E pisca muito."],
		"idle": ["Cenoura? Não gosto. É preconceito.", "Pé de coelho dá sorte. Eu tenho dois e olha a minha situação.", "Já fui serrado ao meio três vezes. O cadarço nunca mais combinou."]},
	"pato": {
		"greet": ["A casa tá cheia! Cheira a maresia ou sou eu?", "Dá licença, que eu tô molhando o tapete."],
		"call": ["Tô na canoa. Vamos remar."], "raise": ["Mais isca nesse anzol!", "Subi! Vento a favor!"],
		"fold": ["Voltei pro rancho. Tá brabo o mar."], "win": ["Quem é o pato agora, hein? Hein?", "Rede cheia! Chama a vizinhança!"],
		"lose": ["Até a minhoca foi embora.", "Isso foi praga de siri, só pode."], "shock": ["Quá! Um tubarão!"],
		"taunt": ["Você nada, nada, e não sai do lugar.", "Mordeu a isca. Agora aguenta."],
		"idle": ["Na Lagoa tem uma bruxa que joga truco. Perdi pra ela.", "Pato não se afoga. Mas eu já cheguei perto.", "Segue reto toda vida e dobra na figueira. É lá que eu moro."]},
	"esquilo": {
		"greet": ["Tomei só seis cafés hoje. Tô calmo. Calmíssimo!", "Dá licença, essa cadeira é minha, eu marquei com o dente."],
		"call": ["Pago! Pago! Já paguei? Pago!"],
		"raise": ["Mais ficha, ligeiro, antes que esfrie!", "Aumento! E não mexe no meu montinho!"],
		"fold": ["Essa noz tava podre. Fora."],
		"win": ["Não olha pra onde eu vou guardar! Vira pra lá!", "Encheu as duas bochechas!"],
		"lose": ["Eu tinha enterrado a carta boa. Só não lembro onde.", "Roeram a minha sorte até o talo."],
		"shock": ["Gavião! Ah não, é só o garçom."],
		"taunt": ["Tu blefa igual pinha de plástico.", "Eu roo a tua pilha em dois minutos, vivente."],
		"idle": ["Lá em Lages faz tanto frio que o café congela no ar.", "Quem plantou essa mesa aqui? Madeira boa. Dá vontade de roer.", "Se vocês acharem um pinhão no sofá, é meu. Se acharem dois, também."]},
	"leopardo": {
		"greet": ["Cheguei! Trouxe açaí e um saco de gelo. O gelo é pra mim.", "Posso sentar perto da janela? Da janela aberta?"],
		"call": ["Vou contigo. De mansinho."],
		"raise": ["Bota gelo nessa mesa, que ela esquentou!", "Aumentei. Nem fez barulho, né?"],
		"fold": ["Recolhi as garrinhas."],
		"win": ["Vou forrar a caverna com essas fichas!", "Bola de neve, mana! Começa pequena e cresce!"],
		"lose": ["Escorreguei. Logo eu, que sou da neve.", "Me deu até vontade de me enrolar no meu rabo."],
		"shock": ["Avalanche! Todo mundo embaixo da mesa!"],
		"taunt": ["Tu tá suando mais que eu, e olha que eu tô de pelo.", "Fica gelado aí. É um conselho."],
		"idle": ["Eu não rujo, sabia? Eu só mio com muita convicção.", "Chuva em Belém tem horário marcado. Mais pontual que muita gente aqui.", "Já contaram as minhas pintas uma vez. Dormiram na trinta e oito."]},
	"rato": {
		"greet": ["Quem foi que mexeu no quadro de luz? Ah, fui eu.", "Dá licença, só vim ver a goteira. E ganhar umas fichas."],
		"call": ["Tá na garantia. Pago."],
		"raise": ["Puxei mais um fio! Aumento!", "Mais carga nessa mesa!"],
		"fold": ["Essa mão nem com solda."],
		"win": ["Serviço feito! São tantas fichas, mais a visita!", "Olha o queijo! Olha o queijo!"],
		"lose": ["Isso é problema da rede, não meu.", "Me venderam um baralho com defeito de fábrica."],
		"shock": ["Gato! Ah, é só a Madame. Boa noite, Madame."],
		"taunt": ["Essa tua cara de blefe pisca mais que lâmpada velha.", "Quer que eu conserte essa tua estratégia? Faço baratinho."],
		"idle": ["Eu conheço esse prédio por dentro. Por dentro da parede.", "Meu rabo já foi extensão de cinco metros.", "O segredo é três voltas de fita e sair andando sem olhar pra trás."]},
	"pantera": {
		"greet": ["Sem autógrafo na mesa, hein? Depois eu assino.", "Deixei o adversário lá fora. Dentro da lixeira."],
		"call": ["Aceito o desafio, meu."],
		"raise": ["Gongo! Segundo round, mais ficha!", "Chave de braço nesse pote!"],
		"fold": ["Saí das cordas. Volto já."],
		"win": ["Escuta a torcida! É tudo pra mim!", "Levantei o pote e o adversário junto!"],
		"lose": ["Doeu. Mas eu não mostro.", "Esse resultado foi combinado! Eu conheço telecatch!"],
		"shock": ["Entrou gente no ringue sem convite!"],
		"taunt": ["Tá tremendo, meu? O gongo nem tocou.", "Bonita sua aposta. Pena que vai pro chão."],
		"idle": ["Rosa é cor de brabo. Quem discordou tá de gesso.", "Nasci preto. Caí num tonel de groselha. Gostei e fiquei.", "Domingo tem macarronada na nonna. Lá quem apanha sou eu."]},
	"maca": {
		"greet": ["Cheguei. Não precisa levantar. Eu também não levantaria.", "Que alegria estar do outro lado da mesa. Esta é a minha cara de alegria."],
		"call": ["Pago. Tanto faz, tanto fruta."], "raise": ["Sobe. Eu também já estive lá em cima."],
		"fold": ["Desisto com dignidade. O resto eu já perdi."], "win": ["Ganhei. Vou contar para as sementes.", "Obrigado. A gorjeta também conta."],
		"lose": ["Que mão azeda.", "A fruta podre da mesa era a minha carta."], "shock": ["Alguém embaralhou mal. Não fui eu, estou de folga."],
		"taunt": ["Respire. Você está ficando mais vermelho que eu.", "Já vi blefe melhor em criança comendo escondido."],
		"idle": ["Um senhor uma vez sentou debaixo da minha tia. Descobriu a gravidade.", "Na salada de fruta eu sou sempre a que escurece primeiro.", "Me puseram um adesivo quando eu nasci. Ainda não saiu."]}
}

## Papo de salão, cadeira, bar e bebedeira: listas grandes, um pedaço para cada bicho.
const CONVERSA := ["Apostei que eu parava de apostar. Perdi.", "Meu psicólogo mandou eu largar o jogo. Apostei com ele que não.", "Alguém me empresta uma ficha? Devolvo quando eu lembrar.",
	"Essa máquina caça-níquel piscou pra mim. É hoje.", "O segredo do blefe é acreditar. Eu não acredito em mais nada.", "A roleta parou no meu número. Ontem. Eu não tava aqui.",
	"Dominó é igual família: sempre tem uma peça que não encaixa.", "Vinte e um é fácil. Difícil é parar no vinte e dois.", "Eu ia embora cedo. Isso foi terça.",
	"Quem inventou o caiu fora não tinha amigos.", "Ouvi dizer que o dono da casa também tá devendo.", "Se eu ganhar, eu pago todo mundo. Se eu perder, eu nunca disse isso.",
	"Dança comigo? Prometo só pisar num pé.", "Já viram o buraco da caçapa do meio? Minha dignidade tá lá.", "Tô economizando. Hoje só vou perder metade."]
const CADEIRA := ["Essa cadeira me entende.", "Não levanto mais nem com guindaste.", "Guarda meu lugar? Eu já tô nele.", "Sentar é o meu esporte.", "Opa, ainda tá quentinha.", "Daqui a pouco eu jogo. Ou durmo."]
const BAR := ["Me vê o de sempre. O de sempre é o que tiver.", "Um suco pra mim, que eu tô dirigindo a conversa.", "Essa pimenta aí é bebida ou ameaça?", "Garçom, a conta. Mentira, mais um.",
	"Água? Isso não enferruja a gente?", "Brindo aos meus prejuízos!", "Capricha no colarinho, chefe!"]
const BEBADO := ["Eu tô ótimo. O salão é que tá balançando.", "Hic! Vocês três são meus melhores amigos. Cadê os outros dois?", "Quem colocou uma parede aqui?", "Vou ligar pra minha ex. Hic! Que número é banana?",
	"Shhh... o tapete tá dormindo.", "Eu canto melhor assim. Hic! Todo mundo canta.", "Prometo que amanhã eu paro. Hic! Amanhã de outro dia."]
const PALAVRAO := {"lose": ["Vai tomar banho, baralho desgraçado!", "Puta merda, nem rezando!", "Que caralho de sorte é essa?!"], "win": ["É isso, porra! Aqui é brabo!"], "shock": ["Eita porra!", "Cacete, essa doeu!"],
	"taunt": ["Você não ganha nem par ou ímpar, cacete."], "bust": ["Fodeu! Fali!"], "tiro": ["Caralho, meu ouvido!", "Que porra é essa, tá maluco?!"]}
const LIMPO := {"tiro": ["Tá maluco? Isso aí tem licença?", "Chamem o segurança! Cadê o segurança?"]}


## Frases curtas, do jeito que se fala numa mesa entre amigos; cada bicho usa um terço delas.
const NATURAL := {
	"greet": ["Opa, tem lugar pra mais um?", "E aí, gente. Quem tá ganhando?", "Boa noite! Já começou?", "Fala, pessoal. Demorei, mas cheguei.", "Oi, oi. Guardaram meu lugar?", "Beleza? Bora jogar."],
	"check": ["Mesa.", "Passo.", "Vou de mesa.", "Pode ir, eu passo.", "Hum... mesa.", "Nada não. Passo."],
	"call": ["Pago.", "Tá, eu pago.", "Deixa eu ver essa.", "Hum... vou pagar.", "Vou junto.", "Tá barato, vou."],
	"raise": ["Subo um pouquinho.", "Aumento.", "Vamos deixar isso mais interessante.", "Mais um pouco. Só um pouco.", "Ah, não. Vou subir.", "Quem quiser ver, paga."],
	"allin": ["Quer saber? Tudo.", "Ai, meu Deus. All-in.", "Vai tudo. Não me olhem assim."],
	"fold": ["Não dá. Larguei.", "Tô fora dessa.", "Que carta horrível. Fora.", "Ah, deixa pra lá.", "Essa eu não pago, não.", "Fico pra próxima."],
	"win": ["Isso! Finalmente!", "Nem acredito que deu certo.", "Obrigado, obrigado.", "Boa! Tava precisando.", "Deu certo! Eu tava blefando no começo.", "Vem cá, fichinhas."],
	"lose": ["Ah, não acredito.", "Tava tão bom até agora...", "Sério? Com essa carta?", "Eu sabia que não devia ter pago.", "Tá bom, essa foi sua.", "Que raiva. De novo!"],
	"shock": ["Oi? Tudo isso?", "Peraí, sério?", "Nossa, que coragem.", "Calma, gente!", "Não esperava por essa.", "Como assim, tudo?!"],
	"taunt": ["Você tem certeza disso?", "Hum, tá pensando demais.", "Essa sua cara não me engana.", "Vai pagar ou vai olhar?", "Tá blefando, né?", "Joga aí, sem pressa. Mentira, com pressa."],
	"idle": ["Alguém quer alguma coisa da cozinha?", "Peraí, de quem é a vez?", "Vocês também estão com fome?", "Só mais essa e eu vou dormir.", "Que música é essa? Gostei.", "Tô distraído hoje, desculpa.", "Que horas são? Não, nem me fala.", "Faz tempo que eu não ria assim.", "Quem trouxe o petisco?"]}


## Falas próprias do bicho para a situação: as do cadastro + as extras.
static func do_bicho(id: String, base: Dictionary, evento: String) -> Array:
	return (base.get(evento, []) as Array) + ((EXTRA.get(id, {}) as Dictionary).get(evento, []) as Array) + (parte(id, NATURAL[evento]) if NATURAL.has(evento) else [])


## O pedaço da lista geral que é deste bicho (sempre o mesmo; nunca vazio).
static func parte(id: String, lista: Array) -> Array:
	var n := absi(hash(id)) % 3
	var out: Array = []
	for i in lista.size():
		if i % 3 == n:
			out.append(lista[i])
	return out if not out.is_empty() else [lista[n % lista.size()]]


## Coisas do nada no salão (bicho_eventos.gd).
const DO_NADA := ["Me deu vontade, ué.", "Olha o que eu sei fazer!", "Ninguém pediu, mas toma.", "Treinei isso no espelho.", "Alguém filma!", "Tava guardando essa energia desde segunda."]
const PUXA_DANCA := ["Vem todo mundo!", "Essa é a minha música!", "Bora, me acompanha!"]
const SURTO := ["AAAAAH! Eu esqueci o fogão ligado!", "Uma barata! Uma barata!", "Eu não aguento mais! AAAAH!", "Tem um bicho em mim! Tira, tira!", "Meu ex tá ali! Corre!", "Eu vi um fantasma! Juro!"]
const SURTO_JUNTO := ["Por que a gente tá correndo?", "Eu não sei, mas eu vou também!", "Ai meu Deus, o que foi?!"]
const PEGA := ["Devolve o meu sanduíche!", "Pega ladrão! Minhas fichas!", "Volta aqui! Você me deve dez!"]
const DESMAIO := ["Tá tudo girando...", "Acho que eu vou desmaiar.", "Opa. Baixou a pressão."]
const RISADA := ["Lembrei de uma piada!", "Para, não me faz rir!", "Olha a cara dele!"]
const FRIO := ["Vou só esquentar um pouquinho.", "Que friozinho. Chega mais, fogueira.", "Será que queima mesmo?"]
const QUEIMA := ["Minha bunda! Tá pegando fogo!", "Ai, ai, ai! Água! Água!", "Apaga! Apaga! Apaga!", "Tá quente, tá quente, tá quente!", "Quem assou o meu rabo?!", "Eu sabia que queimava!"]
## Garçom do restaurante (garcons.gd).
const GARCOM_ANOTA := ["Anotado! Já trago.", "Excelente escolha, chefe!", "É pra já!", "Deixa comigo, não demora nada.", "Saindo no capricho!", "Boa pedida! Eu volto num pulo."]
const GARCOM_SERVE := ["Prontinho! Bom apetite.", "Aqui está. Cuidado que tá uma delícia.", "Serviço de primeira! Aproveita.", "Fresquinho do balcão!", "Com os cumprimentos da casa.", "Voilà! Não caiu nem uma gota."]
const EVENTOS := [GARCOM_ANOTA, GARCOM_SERVE, DO_NADA, PUXA_DANCA, SURTO, SURTO_JUNTO, PEGA, DESMAIO, RISADA, FRIO, QUEIMA]

## Pediram o piano no meio da música.
const PIANO_LICENCA := ["Pode sentar, artista. O banco já está quentinho.", "Ih, é a sua vez? Capricha aí!", "Toma o piano. Eu fico na plateia."]

## Roleta-russa de pólvora e tiro ao alvo.
const RUSSA_VEZ := ["Ai minha nossa, é a minha vez.", "Fecha os olhos e vai!", "Se eu ficar preto, a culpa é de vocês.", "Eu nasci com sorte. Eu acho.", "Alguém segura meu chapéu.", "Coragem, é só pólvora. É só pólvora."]
const RUSSA_ALIVIO := ["Clique! Que som lindo!", "Ufa! Quase molhei a cadeira.", "Hoje não! Próximo!", "Viu só? Nervos de aço.", "Meu coração parou um pouquinho.", "Passa pra lá, passa pra lá!"]
const RUSSA_GANHOU := ["O pote é meu! E o focinho tá limpinho!", "Eu sabia! Mentira, eu tava apavorado.", "Quem quer revanche? Eu não!", "Sorte de quem dorme cedo."]
const ALVO_GANHOU := ["O gatilho mais rápido do salão!", "Pode chamar de xerife.", "Os patos que me perdoem.", "Nem mirei, hein?"]

## Cartada Maluca: ficou com uma carta só, tem que gritar.
const ULTIMA := ["ÚLTIMA CARTA!", "ÚLTIMA! Só falta uma!", "OLHA A ÚLTIMA AÍ, GENTE!", "ÚLTIMA CARTA! Agora ninguém me segura!"]

## Gestos com a mão: apontaram para o bicho, fizeram joinha, o dedo feio, a degola ou o "pirado".
const GESTO := {
	"negativo": ["Não gostou? Reclama com o baralho!", "Poxa, eu achei tão bom!", "Crítico, hein?"],
	"ok": ["Obrigado, eu treino em casa.", "Perfeito é meu nome do meio!", "Aí sim, me entendeu!"],
	"paz": ["Paz e amor, mas as fichas são minhas.", "Paz, irmão!", "Que energia boa!"],
	"rock": ["Aumenta esse som!", "Isso aí, rock pesado!", "Meu pescoço não aguenta mais isso."],
	"para": ["Tá bom, parei!", "Eu nem comecei ainda!", "Mandão, hein?"],
	"vem": ["Já tô indo, segura aí!", "Vem você!", "Olha que eu vou mesmo!"],
	"xiu": ["Falei alguma coisa?", "Minha boca é um túmulo. Um túmulo falante.", "Ninguém me cala!"],
	"beijo": ["Ai, que vergonha!", "Guardei no bolso.", "Beijo não paga aposta!"],
	"dinheiro": ["Hoje não tenho nem pro café.", "Te pago na próxima mão.", "Dinheiro? Que dinheiro?"],
	"apontar": ["Eu? O que foi que eu fiz?", "Tá apontando pra mim por quê?", "Fui eu não! Foi aquele ali!", "Aponta esse dedo pra lá!", "Sou eu mesmo. Autógrafo só depois do jogo.", "Quem, eu? Tô só olhando!"],
	"joinha": ["Tamo junto!", "Joia! É nós!", "Beleza pura!", "Valeu, parceiro!", "Isso aí, tá bonito!", "Gostei de você. Mas vou ganhar mesmo assim."],
	"dedo": ["Olha o respeito!", "Que isso! Minha mãe tá vendo!", "Guarda esse dedo que ele vai fazer falta!", "Ô, que falta de educação!", "Também te amo.", "Vou contar pro dono do salão!"],
	"degola": ["Opa! Calma, é só um joguinho!", "Tá me ameaçando? Eu tenho testemunha!", "Meu pescoço tá ótimo onde tá, obrigado.", "Engoli seco agora.", "Vem, então! Mas vem devagar.", "Ui, que medo. Tremi até o rabo."],
	"pirado": ["Pirado é você!", "Doido, eu? Só às quintas.", "O médico disse que é charme!", "Louco é quem aposta contra mim!", "Fala isso olhando no espelho!", "Eu ouvi vozes. Era você falando besteira."]}

## O que o personagem diz enquanto faz o gesto.
const GESTO_DIZ := {
	"negativo": ["Fraco, muito fraco.", "Não gostei, não.", "Que jogada feia!"],
	"ok": ["Perfeito!", "No capricho!", "Assim que eu gosto!"],
	"paz": ["Paz e amor!", "Sem briga hoje.", "Só coisa boa!"],
	"rock": ["Rock and roll!", "Hoje a mesa pega fogo!", "Aumenta o volume!"],
	"para": ["Pode parar!", "Opa, opa, calma aí!", "Nem mais um passo!"],
	"vem": ["Vem cá, vem!", "Pode vir quente!", "Quero ver você me pagar!"],
	"xiu": ["Silêncio na mesa!", "Fala baixo, tô pensando.", "Fica quietinho aí."],
	"beijo": ["Um beijo pra você!", "Beijinho no ombro!", "Esse é de boa sorte!"],
	"dinheiro": ["Cadê as minhas fichas?", "Vai passando pra cá!", "Hoje eu saio rico!"],
	"apontar": ["Você aí!", "Ei, é contigo mesmo!", "Tô de olho em você!"],
	"joinha": ["Valeu!", "Joia, hein!", "Boa! Gostei de ver!"],
	"dedo": ["Aqui pra você!", "Toma essa!", "Olha o que eu acho de você!"],
	"degola": ["Você já era!", "Tá acabado, hein!", "Vou te depenar!"],
	"pirado": ["Tá doido, é?", "Esse aí pirou de vez!", "Bateu a cabeça, foi?"]}

## Celular: atendendo a ligação e puxando assunto quando fica silêncio na linha.
const ALO := ["Alô? Quem fala?", "Fala rápido que eu tô com fichas na mesa!", "Alô! Se for cobrança, é engano.", "Oi! Tava esperando essa ligação faz três dias.", "Alô, alô! Tá me ouvindo?",
	"Oi, sumido! Achei que tinha perdido meu número.", "Pode falar, eu sou todo ouvidos.", "Alô? Se for meu cunhado, eu não tô.", "Atendi! Milagre, né?"]
const LINHA := ["Alô? A linha caiu ou você dormiu?", "Tô aqui ainda. Pode falar.", "Esse silêncio tá me saindo caro.", "Você ligou só pra ouvir minha voz? Eu entendo.", "Tô escutando sua respiração. Meio estranho.",
	"Cadê você? Vem pro salão jogar uma!", "Se não tiver assunto, eu conto do dia que eu quase ganhei.", "Fala mais alto que tem música aqui.", "Será que eu desliguei sem querer?"]
