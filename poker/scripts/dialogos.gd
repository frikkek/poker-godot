## Conversas de verdade entre os bichos do salão: cada uma é de uma dupla, com começo, meio e fim, no jeito de falar da região de cada um.
## O primeiro da dupla começa e eles vão se revezando. As legendas em inglês estão em idioma_en_falas.gd. Quem usa: lobby_npc.gd.
extends RefCounted

const LISTA := [
	["tartaruga", "guaxinim", [
		"Juca, meu filho, tu viu meus óculos?",
		"Vi não, vó. Tão na sua testa.",
		"Ô, meu Deus. E a minha dentadura?",
		"Aí já não sei... quanto a senhora paga se eu achar?",
		"Bote a mão nesse bolso agora, menino.",
		"Olha só! Que coincidência, meu!",
	]],
	["tartaruga", "preguica", [
		"Lindalva, faz quanto tempo que tu tá nesse canto?",
		"Desde... que horas são?",
		"Quinze pras oito, minha filha.",
		"Então... desde ontem.",
		"Oxe, e eu achando que a lenta aqui era eu!",
		"A senhora... corre demais, vó.",
	]],
	["tartaruga", "galinha", [
		"Cocota, tu tá magrinha. Tá comendo direito?",
		"Tô nada, macho! É de nervoso! Todo mundo aqui me olha com fome!",
		"Isso é coisa da tua cabeça, mulher.",
		"O jacaré me perguntou se eu gosto de alecrim!",
		"Vixe. Aí senta aqui do meu lado.",
		"Posso botar um ovo na tua bolsa? É rapidinho!",
	]],
	["tartaruga", "coelho", [
		"Moço, tu não era aquele do circo?",
		"Era do teatro, dona Cida. Teatro!",
		"E tu sumia mesmo, ou era mentira?",
		"Sumia. O problema era o cachê, que sumia junto.",
		"Pois faça sumir essa dor nas minhas costas.",
		"Isso aí nem com cartola, vó.",
	]],
	["guaxinim", "buldogue", [
		"Ô Bento, cê ainda é delegado, meu?",
		"Aposentei, uai. Mas o olho num aposenta não.",
		"Que bom, que bom. E essa carteira aí é sua?",
		"Era pra tá no meu bolso, sô.",
		"Pois é, caiu! Eu ia devolver agorinha!",
		"Caiu pra cima, né, Juca?",
	]],
	["guaxinim", "bruna", [
		"Bruna, na moral, foi você que comeu o sofá?",
		"Que sofá?",
		"O que tava aqui ontem, mano.",
		"Eu não vi sofá nenhum. Tinha espuma, mas sofá, não.",
		"Tem um pedaço no seu dente.",
		"Isso é meu. Eu nasci com isso.",
	]],
	["guaxinim", "macaco", [
		"Zeca, cê que ouve tudo: falaram de mim hoje?",
		"Falaram, uai. Sumiu o rolex do Barão.",
		"E falaram o quê, exatamente?",
		"Que o ladrão é baixinho, listrado e come do lixo.",
		"Nossa, pode ser qualquer um, né?",
		"Juca, tá fazendo tique-taque no seu bolso.",
	]],
	["coruja", "burro", [
		"Doutor Jumêncio, o senhor é formado em quê, afinal?",
		"Em doutorado, óia. Fiz os doze.",
		"Doze doutorados?",
		"Doze meses. O diploma vinha de brinde no sabão em pó.",
		"Isso explica a caligrafia, daí.",
		"E o senhor, professor, estudou ou foi de nascença?",
	]],
	["coruja", "preguica", [
		"Dona Lindalva, eu lhe fiz uma pergunta na semana passada.",
		"Eu sei... tô pensando ainda...",
		"Era só se a senhora queria água.",
		"Então... quero.",
		"O copo já evaporou, piá.",
		"Tudo bem... passou a sede.",
	]],
	["coruja", "ovelha", [
		"Ainda sem dormir, Méri Lã?",
		"Três dias, professor! Eu conto carneirinho e reconheço todo mundo!",
		"Tente contar números primos.",
		"Contei os primos. Tenho quarenta e sete, e tudo fala alto.",
		"Não esse tipo de primo, minha senhora.",
		"Uai, tem outro? Pronto, agora que eu não durmo mesmo!",
	]],
	["buldogue", "jacare", [
		"Valdir, cê num acha que tá quente pra usar esse casacão não?",
		"Isso é a minha pele, Bento.",
		"Uai, e num tira pra lavar?",
		"Rapaz, da última vez que tiraram, virou bolsa do meu tio.",
		"Nossa Senhora! Meus sentimentos, sô.",
		"Tá na vitrine até hoje. Bonito que só.",
	]],
	["buldogue", "galinha", [
		"Ô Cocota, cê num tem uns ovo aí não? É pro pão de queijo.",
		"Meus ovos?! Tu tá me pedindo os meus FILHOS, macho?!",
		"Uai, eu achei que... deixa quieto.",
		"E tu bota o quê mais nesse pão de queijo?!",
		"Leite, polvilho... Mas eu compro no mercado, viu?",
		"No mercado! Meu Deus, minha prima mora no mercado!",
	]],
	["buldogue", "caramelo", [
		"Menino, senta.",
		"Sentei! Sentei! Cê viu que eu sentei?",
		"Vi, uai. Muito bem.",
		"E agora? Tem biscoito? Sempre tem biscoito depois!",
		"Tem não, sô. Era só pra ocê descansar as perna.",
		"Eu não sei descansar! Ninguém me ensinou!",
	]],
	["gata", "coruja", [
		"Professor, vi nas cartas que o senhor vai receber uma visita.",
		"Estatisticamente, todo mundo recebe visita, Madame.",
		"Uma visita alta, morena, com uma conta na mão.",
		"Isso é o carteiro.",
		"Tás vendo, querido? Eu nunca erro.",
		"A senhora cobrou vinte fichas por isso, daí.",
	]],
	["gata", "porco", [
		"Barão, sua linha da vida é tão... curtinha.",
		"Como assim, curtinha?!",
		"Calma, querido. Vejo também muito tempero.",
		"Tempero?! Madame, a senhora está lendo a minha mão ou um cardápio?",
		"As cartas não mentem. Elas só dão fome.",
		"Quero falar com o gerente do destino!",
	]],
	["gata", "jubisco", [
		"Tu tás apaixonado, Jubisco. Eu sinto.",
		"Eu? Eu só amo o meu trompete, boneca.",
		"E ele te ama também?",
		"Ele só fala quando eu sopro, né.",
		"Isso é um relacionamento abusivo, ó.",
		"Pô, por isso que ele chora tanto nas baladas.",
	]],
	["ziriguidum", "porco", [
		"Barão de onde mesmo, meu rei?",
		"De Toicinho. É um condado. Fica longe.",
		"Eu sou rei, viu, e nunca ouvi falar.",
		"É que é muito exclusivo. Só tem eu e um cocho.",
		"Oxente! Então a gente é vizinho de coroa!",
		"O senhor tem mordomo? Eu também não tenho!",
	]],
	["ziriguidum", "galinha", [
		"Dona Cocota, por que você treme quando eu chego?",
		"Tu é um leão, macho! LEÃO!",
		"Relaxe, minha rainha. Eu só como acarajé.",
		"Jura? Nem uma asinha de vez em quando?",
		"Ó, teve um carnaval aí... mas a gente não fala disso, não.",
		"Valha! Vou sentar perto da saída!",
	]],
	["ziriguidum", "coaxo", [
		"Coaxo, meu pai, bota um axé aí nesse som!",
		"Rapaz, axé eu até boto, mas só depois do brega.",
		"Brega primeiro? Eu sou o rei, viu?",
		"No meu som o rei é o grave, visse?",
		"E se a gente misturar os dois?",
		"Oxe! Aí o mangue treme até Salvador!",
	]],
	["jonento", "preguica", [
		"Tu também tava dormindo, tchê?",
		"Tava... e tu?",
		"Bah, eu tô dormindo agora.",
		"Então a gente... tá sonhando a mesma coisa?",
		"Pior que tá. E nesse sonho tem costela.",
		"Não me acorda... não...",
	]],
	["jonento", "capivara", [
		"Mestre, tu que entende de água: rio ou açude?",
		"A água é uma só. Quem separa é a cerca.",
		"Bah, que profundo.",
		"Dois metros. Eu medi.",
		"E dá pra levar o chimarrão pra dentro?",
		"Dentro da água tudo já é chimarrão.",
	]],
	["jonento", "chihuahua", [
		"Guri, tu tá brabo ou tá com frio?",
		"Eu tô é me segurando pra não te bater!",
		"Bah, e tu bate onde? No meu tornozelo?",
		"Eu subo na cadeira! Eu já subi em maior!",
		"Tá, mas cuida pra não cair no meu mate.",
		"Ninguém se mexe! Alguém me ajuda a subir!",
	]],
	["jubisco", "coaxo", [
		"DJ, teu som é bom, mas falta alma, parceiro.",
		"Alma eu tenho, visse? Tá no canal quatro.",
		"Jazz não tem canal. Jazz tem fumaça.",
		"Fumaça eu também tenho, aluguei a máquina!",
		"Mermão, então a gente é uma banda!",
		"Bora! Mas quem carrega as caixa é tu.",
	]],
	["jubisco", "macaco", [
		"Zeca, tua orelha pega que rádio, hein?",
		"AM, FM e a conversa da vizinha.",
		"Pô, e jazz?",
		"Jazz só de madrugada, se eu virar pra janela.",
		"Vira aí um pouquinho pra eu ouvir.",
		"Peraí... tá dando propaganda de colchão.",
	]],
	["coaxo", "pato", [
		"Seu Lagoa, o senhor nada bem?",
		"Eu não nado, ó. Eu boio com estilo.",
		"Pois no mangue tem uma festa sábado, visse?",
		"E tem peixe?",
		"Tem. Mas eles são convidado.",
		"Ih, então eu vou é de barriga cheia.",
	]],
	["porco", "galinha", [
		"Dona Cocota, a senhora aceita jantar comigo?",
		"Jantar contigo ou jantar EU, macho?",
		"Comigo! Eu também tenho medo de cozinha, minha cara.",
		"Pois então a gente é do mesmo time!",
		"O time do café da manhã. Infelizmente.",
		"Vira essa boca pra lá, Barão!",
	]],
	["porco", "bruna", [
		"Mocinha, esse chinelo no seu queixo é de grife?",
		"Que chinelo?",
		"O que a senhorita está mastigando.",
		"Eu tô guardando pra um amigo.",
		"Curioso. Ele é idêntico ao meu.",
		"Seu amigo tem bom gosto. É macio.",
	]],
	["porco", "burro", [
		"Doutor, o senhor que é culto: como se come lagosta?",
		"Óia, primeiro cê tira a pilha.",
		"Pilha?",
		"É, a minha veio apitando.",
		"Isso era o micro-ondas, meu caro.",
		"Então tá explicado por que tava dura.",
	]],
	["galinha", "chihuahua", [
		"Pitoco, tu me protege se o jacaré vier?",
		"Protejo! Eu e mais ninguém!",
		"E tu já brigou com jacaré, macho?",
		"Já! Ele fugiu! Quer dizer, a gente fugiu. Pro mesmo lado.",
		"Ai, meu Pai eterno...",
		"Confia! Fica atrás de mim! Abaixa mais! Mais!",
	]],
	["galinha", "ovelha", [
		"Tu dorme de pé, Méri?",
		"Eu não durmo de jeito nenhum, uai! E você?",
		"Eu durmo com um olho aberto, por causa da panela!",
		"Que panela?",
		"Sempre tem uma panela, mulher. SEMPRE.",
		"Pronto. Agora tem mais uma coisa pra eu pensar de noite.",
	]],
	["jacare", "capivara", [
		"Mestre, por que você nunca teve medo de mim?",
		"Porque você já tinha almoçado.",
		"Rapaz... e se eu não tivesse?",
		"Aí eu te convidava pra almoçar.",
		"Você é muito tranquilo, sabia?",
		"Sobe aí nas minhas costas. Hoje é a minha vez.",
	]],
	["jacare", "pato", [
		"Seu Lagoa, o senhor pesca de quê?",
		"De rede, ó. E tu, Valdir?",
		"De boca. É mais prático.",
		"E não fica com espinha presa no dente?",
		"Fica. Por isso que eu gosto de amizade com passarinho.",
		"Eu sou pato, tá? Pato! Não alcanço ali não!",
	]],
	["capivara", "caramelo", [
		"Você está correndo atrás de quê, pequeno?",
		"Do meu rabo! Eu quase peguei!",
		"E quando pegar, o que vai fazer com ele?",
		"Eu... eu nunca pensei nisso.",
		"Às vezes o rabo é que corre atrás da gente.",
		"Uau! Tem comida nessa história?",
	]],
	["capivara", "preguica", [
		"Lindalva, você é a pessoa mais sábia desta casa.",
		"Por quê... mestre?",
		"Porque nunca chega antes da hora.",
		"É que... eu me perdi... no corredor.",
		"Todo corredor é um caminho.",
		"Esse aí... era o banheiro.",
	]],
	["caramelo", "bruna", [
		"Bruna! Bruna! Cê quer ser minha amiga?",
		"Depende. Você viu alguma coisa ontem à noite?",
		"Vi você cavando no vaso de planta!",
		"Então a gente é amigo. Melhor amigo. Não conta pra ninguém.",
		"Eu tenho uma melhor amiga! Eba! Vou contar pra todo mundo!",
		"Não. Volta aqui. Caramelo. Volta.",
	]],
	["caramelo", "chihuahua", [
		"Oi, pequenininho! Cê é filhote?",
		"Filhote é a tua vó! Eu tenho nove anos!",
		"Nove! Cê é um senhorzinho! Posso te carregar?",
		"Encosta em mim que eu te arranco um pelo! Um!",
		"Pode arrancar, eu tenho um monte! Cai sozinho!",
		"Que ódio! Ninguém respeita!",
	]],
	["burro", "macaco", [
		"Zeca, cê que escuta bem: o que é que o mar fala na concha?",
		"Fala pra devolver a concha, uai.",
		"Óia! Eu sabia que tinha alguém ali dentro.",
		"Cê respondeu pra ela?",
		"Respondi. A gente conversou umas duas horas.",
		"Doutor, aquilo era um telefone.",
	]],
	["burro", "tucano", [
		"Comandante, como é que o avião não cai?",
		"Sustentação, meu amigo. O ar segura a asa.",
		"E quem segura o ar?",
		"Olha... essa pergunta não tinha na prova.",
		"Por isso que eu vou de carroça. O chão eu conheço.",
		"Égua, agora eu que fiquei com medo de voar.",
	]],
	["preguica", "tucano", [
		"Comandante... eu perdi o meu voo...",
		"Qual voo, minha senhora?",
		"O de março...",
		"Mas nós estamos em dezembro!",
		"Então... eu cheguei cedo... pro próximo.",
		"Embarque imediato! A senhora já pode ir saindo de casa!",
	]],
	["tucano", "pato", [
		"Seu Lagoa, o senhor tem brevê pra voar?",
		"Tenho asa, ó. Precisa de papel também?",
		"Precisa! E o plano de voo?",
		"Meu plano é não bater na ponte.",
		"Isso é... na verdade é um bom plano.",
		"Trinta anos de canoa e nunca caí de lá de cima.",
	]],
	["tucano", "coelho", [
		"Cartolino, você já voou?",
		"Já. O mágico errou o truque e eu saí pela janela.",
		"E o pouso?",
		"Num carrinho de pamonha. Fui recebido com aplausos.",
		"Pouso macio! Nota dez!",
		"Sua companhia aceita coelho sem documento?",
	]],
	["ovelha", "gata", [
		"Madame, vê aí na bola se eu durmo hoje.",
		"Vejo uma cama... vejo um travesseiro...",
		"E eu? Eu tô na cama?",
		"Tás na cozinha, comendo queijo às três da manhã.",
		"Uai, isso é o futuro ou é ontem?",
		"Com a insônia, querida, é tudo o mesmo dia.",
	]],
	["chihuahua", "ziriguidum", [
		"Ô leão! Você tá na minha cadeira!",
		"Sua cadeira, meu pequeno rei?",
		"Pequeno não! Compacto!",
		"Pois sente aqui do meu lado, que cabe nós dois.",
		"Eu... é sério? Ninguém nunca deixou!",
		"Rei que é rei divide o trono, viu?",
	]],
	["macaco", "gata", [
		"Madame, eu escutei você treinando a previsão no banheiro.",
		"Tu não ouviste nada, orelhudo.",
		"Ouvi sim! Você disse: \"uso a do moço alto ou a da viagem?\"",
		"Vejo... vejo um macaco ganhando dez fichas pra ficar quieto.",
		"Que coincidência! Eu também tô vendo!",
		"O futuro é uma coisa linda, né, querido?",
	]],
	["esquilo", "leopardo", [
		"Duda, tu que é da neve, não tem frio nunca?",
		"Frio? Mana, eu tô procurando frio desde que cheguei em Belém.",
		"Vem pra Lages! Lá o vento corta até a orelha!",
		"Me leva na bochecha?",
		"Não cabe. Tá cheia de ficha.",
	]],
	["caramelo", "esquilo", [
		"Um esquilo! Um esquilo de verdade! Posso correr atrás?",
		"Não, tchê! A gente tá num jogo de cartas!",
		"E depois do jogo?",
		"Depois do jogo eu te dou três segundos de vantagem.",
		"Fechou! Melhor dia da minha vida!",
	]],
	["gata", "leopardo", [
		"Prima, você cresceu um bocado.",
		"É só pelo, mana. Molhada eu fico do teu tamanho.",
		"E o seu futuro? Quer que eu leia a almofadinha?",
		"Lê aí! Tem ar condicionado nele?",
		"Vejo... vejo um ventilador. Quebrado.",
	]],
	["coelho", "coruja", [
		"Professor, escolha uma carta.",
		"A chance de o senhor acertar é de uma em cinquenta e duas.",
		"É o sete de copas!",
		"Errou. É o rei de espadas.",
		"Então olha dentro do seu chapéu.",
		"Quem foi que botou uma cenoura aqui, piá?!",
	]],
	["pato", "tartaruga", [
		"Ô, dona Cida, a senhora também é da água?",
		"Sou de terra, meu filho. A água estraga o casco.",
		"Pois lá na Ilha tem tartaruga que é uma beleza nadando.",
		"Isso é minha prima, que casou bem.",
		"Ela me deve um puçá, a tua prima!",
		"Eita! Pois não me conhece mais!",
	]],
	["bruna", "coruja", [
		"Professor, o senhor enxerga no escuro, né?",
		"Perfeitamente. Por quê?",
		"Por nada. E ontem, lá pelas duas, o senhor tava olhando pra onde?",
		"Para a cozinha, daí. Vi uma salsicha comendo outra salsicha.",
		"Era um sonho seu.",
		"Eu anotei a hora, a data e o tempero.",
	]],
	["jubisco", "jacare", [
		"Valdir, tu sorri assim ou tá me medindo?",
		"É o meu rosto, rapaz. Descansando.",
		"Cara, dava um retrato de capa de disco.",
		"E como é que ia chamar o disco?",
		"Lágrimas de Crocodilo.",
		"Eu sou jacaré. Mas gostei, pode fazer.",
	]],
]

static var _ja := {}   # as que já tocaram nesta sessão: só repetem depois de todas


## Conversas possíveis entre dois bichos (índices da LISTA).
static func deles(a: String, b: String) -> Array:
	return range(LISTA.size()).filter(func(i): return LISTA[i][0] == a and LISTA[i][1] == b or LISTA[i][0] == b and LISTA[i][1] == a)


## A melhor conversa desta dupla agora: [índice, já tocou?], ou [] se não têm nenhuma.
static func escolhe(a: String, b: String) -> Array:
	var l := deles(a, b)
	if l.is_empty():
		return []
	var novas := l.filter(func(i): return not _ja.has(i))
	return [novas.pick_random(), false] if not novas.is_empty() else [l.pick_random(), true]


static func usou(i: int) -> void:
	_ja[i] = true
	if _ja.size() >= LISTA.size():
		_ja.clear()


## Todas as falas de um bicho (para gravar a voz dele).
static func falas(id: String) -> Array:
	var out: Array = []
	for d in LISTA:
		for k in d[2].size():
			if d[k % 2] == id:
				out.append(d[2][k])
	return out
