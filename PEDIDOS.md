# Tudo que foi pedido e ainda não está pronto (29/12/2026)
Feito relendo todas as mensagens de 14/12 a 29/12 e conferindo no código. Riscar ao publicar. Pedido novo entra aqui na hora.
(conferir) = já mexi, mas falta você aprovar ou achei sobra.

## 0. Feito na 0.34.0 (29/12)
Luz, céu com dia e noite, interruptores, filtros de imagem, nome e fala no chat, atualizador, móveis, mãos nas armas, câmeras, TV e controle, personalizar leve, dithering; do bloco 1: itens 1, 1b, 2 e 5.

## 0.0 SOBROU DA 0.35.0 (fazer primeiro na 0.35.1)
- [x] Rabo do Jubisco no pulo (medido: 0 ruins).
- [ ] Capas: o manto do Ziriguidum ainda entra até 3 cm no corpo (pulo) e a capa da Loba até 2 cm (virando); `pano_teste` acusa 5 ruins.
- [ ] Ouvir e conferir os sons das 3 armas novas (torradeira, grampeador, batedeira).
- [ ] Mão nas armas ao correr: com a costureira sobrou 1 pose ruim (Jonento, 35 mm no corpo). Conferir de novo o fuzil em todos.
- [x] Refazer as figurinhas do Personalizar e os retratos com o Pantera de roupão, a Loba ruiva e os calçados (as dos calçados são tiradas na hora, por enquanto).
- [ ] Chinelo como quinto calçado.
- [x] Fumaça do cigarro, charuto e cachimbo refeita e vista de perto (`fumaca_shot`).
- [ ] Foto grande da tela de opções com o caderno e da privada.
- [ ] Gravar a voz de 1 frase do Buldogue ("Se eu ganhar do senhor, saio com o cinturão?").
- [ ] Falas do Pantera em inglês: conferir se a voz masculina foi gravada em todas.
- [x] Bateria da 0.35.0: regras 348 sem falha; online 18 de 18; cenas sem erro novo (só a voz que falta acima).
- [ ] Tremor na dança "requebra" em 10 bichos (defeito antigo).
- [ ] Medir o peso do jogo depois dos horizontes e pisos novos (`peso_teste`).
- [ ] Reconectar sozinho quando a internet cai; opção de qualidade de luz para PC fraco; medir a abertura do jogo.

## 0.1 VERSÃO 0.35.0 (ordem aprovada por ele em 29/12; TUDO isto entra nela)
- [x] **Tirar a bandana e as bolinhas do pescoço do Pantera** (29/12).
- [x] **Chãos e tetos** (29/12): "melhorar os chãos e os tetos dos lugares tambem, o chão do lobby principal é liso, a textura é meio feia": taco, faixa, tábuas, mármore, granilite e tetos (`tools/gerar_pisos.py`).
- [x] **Horizonte** (29/12): prédios, montanhas e o resto que se vê de longe; "faz umas montanhas mais proximas e bota isso mais longe" (`tools/blender_horizonte.py`).
Ordem: 1 otimização; 2 conexão; 3 bugs e ajustes rápidos (braço torto, ragdoll no espaço, própria boca, fumaça, capa e rabo, mão no Pavio, corpo na câmera ao subir escada, caderno de conversas); 4 personagens (Loba, bocas do Jubisco e do Pantera, voz do Pantera); 5 móveis; 6 sapatos; 7 horizonte. Mata-mata (mirar, costureira), Buldogue, Jonento, Leão e queixo ficam para depois. Começar quando ele disser "pode começar".

Antes de tudo o que vem abaixo. Os relatos dele entram aqui, um por linha.

**Relatos dele** (feitos na 0.35.0; o que sobrou está em "Sobrou da 0.35.0")
- [x] **Braço torto com o revólver** em 3ª pessoa, no salão (Bruna, vista de lado; print em `referencias/privado/braco_torto_bruna_revolver.png`): o braço sai curto e torto do ombro, quase sem antebraço, e a mão fica virada na arma. Conferir em todos os bichos e em todas as armas de uma mão.
- [x] **Boca da Loba e do Jubisco ainda ruins: muito largas** (depois da 0.34.0). Estreitar a abertura e o focinho; olhar foto real de loba e de raposa com a boca aberta antes; comparar de frente e de lado.
- [x] **Sapatos no Personalizar** (29/12): uma aba de calçados (tênis, bota, chinelo, sapato social...) mais "descalço", servindo no pé de todos os bichos (pata, casco, pé de ave), com figurinha de cada um e aparecendo para os amigos no online.
  - Jeito simples, ideia dele (29/12): ESCONDER o pé e pôr o sapato no lugar, em vez de moldar o sapato em volta de cada pé. Um modelo por calçado, só com ajuste de tamanho e altura por bicho; o cano cobre o corte no tornozelo. Conferir sola no chão, passada e agachar.
- [x] **Calças mais compridas** (29/12): opção de calça que vai até o fim da perna e encosta no sapato ou no pé, sem canela de fora, em todos os bichos. Fazer junto com os sapatos.
- [x] **Loba ruiva** (29/12): cabelo ruivo no lugar do escuro (`cabelo` e `cabelo_luz` em `loba()`, `blender_cabecas.py`), pelo continua cinza; combinar a sobrancelha e conferir com a capa vermelha. Fazer junto com a boca dela e refazer retrato e figurinhas.
- [x] **Pantera (Rosa Choque) é HOMEM** (29/12): a voz está de mulher. Trocar por voz masculina em `gravar_falas.py`, regravar todas as falas (português e inglês), ajustar o tom em `fala.gd` e revisar textos no feminino (falas, banco, diálogos, manual).
- [x] **Boca da Pantera** (29/12): melhorar; olhar referência antes e fazer junto com as da Loba e do Jubisco.
- [x] **Móveis ainda pequenos** (29/12, TERCEIRA vez que ele pede; a 0.34.0 não resolveu): altura e tamanho de TODOS, não só dos assentos. Medir cada móvel contra um boneco em pé e sentado (mesas, cadeiras, camas, armários, balcões, estantes, geladeira, fogão, pia, portas, piano, jukebox, móveis da praça, do quintal e dos mapas), fazer uma tabela com o tamanho certo, aplicar em lote e fotografar cada sala com bonecos do lado ANTES de dizer que está pronto. Rodar canela, medidas, esbarra e mapa_foto depois.
- [x] **Refazer os assentos se precisar** (29/12; parte 5 da 0.35.0): "se precisar, remodela todos os assentos pra caber melhor os personagens, é o que mais da problema". Pode modelar do zero cadeiras, sofás, poltronas, bancos e banquetas, com medidas tiradas dos personagens (largura do quadril, altura do joelho, rabo, braços), em vez de esticar os atuais. Regra dele (29/12): "não precisa que os pés dos personagens encostem no chão, só precisa que eles sentem direitinho".
- [x] **Rabo nas cadeiras** (29/12; parte 5 da 0.35.0): "faz uma maneira do rabo não ficar bugadissimo nas cadeiras". Ideia: cadeira com vão entre assento e encosto para o rabo sair por trás; em sofá e poltrona fechados, o rabo deita para o lado em cima do assento. Ver todos os bichos com rabo em todos os assentos.
- [x] **Mesas do jogo iguais às do salão** (29/12; parte 5 da 0.35.0): "a mesa do poker e do blackjack tem os modelos mais bonitos no lobby do que no jogo em si". Usar o modelo do salão dentro do jogo; conferir também roleta, dominó, Cartada, Donos e Pavio.
- [x] **Rosto e pescoço da Loba mais femininos** (29/12): pescoço mais fino e comprido, queixo e focinho delicados, bochecha menos larga, olhos e cílios mais elegantes. Diva elegante e vestida, sem sexualizar. Fazer no mesmo lote da boca e do cabelo ruivo; conferir que cabeça, pescoço e gola não se atravessam.
- [x] **Boneco mole (ragdoll) fica no chão até apertar ESPAÇO** (29/12): o jogador não levanta mais sozinho; aviso embaixo "[Espaço] Levantar" (e em inglês); os amigos veem caído até levantar, também no online. Bichos do computador continuam levantando sozinhos. Conferir: espaço não pode pular junto, e no mata-mata, no Pavio e nas mesas a queda da partida segue as regras de lá.
- [x] **Fumaça do cigarro** (29/12): melhorar o visual (hoje são bolinhas brancas): fio fino que sobe, enrola e some, saindo da brasa. Em 1ª pessoa ela NÃO aparece na cara de quem está usando; os outros e a 3ª pessoa continuam vendo. Vale para cigarro, charuto e cachimbo de todos.
- [x] **Ver a própria boca mexendo em 3ª pessoa no salão** (29/12, "ainda falta"): quando eu falo no microfone, o meu boneco também abre a boca na minha tela, como os amigos já veem. Conferir também o grito e as falas do personagem.
- [x] **Horizonte bonito e leve** (29/12): prédios, montanhas e o resto que fica longe viram imagens planas com transparência que parecem 3D de longe (como em Dark Souls 1 e nos mapas de GMod). Técnica: pintar ou renderizar no Blender com luz e volume e salvar em PNG leve; 2 ou 3 camadas em distâncias diferentes, para se mexerem um pouco entre si ao andar; névoa entre elas; cor acompanhando a hora do céu (`ceu.gd`) e janelas dos prédios acendendo à noite. Olhar referências antes, arte original, e medir o peso antes e depois. Vale para praça, quintal, janelas da casa e mapas; o Pavio Curto não muda.
- [x] **Corpo aparecendo na 1ª pessoa ao subir escada** (29/12, nos jogos; entra na parte 3 da 0.35.0): o próprio corpo invade a câmera na subida. Reproduzir em todas as escadas (mapas do mata-mata, Noite dos Ossos, esconde-esconde e salão), subindo, descendo, correndo, agachado e olhando para baixo, com bichos altos, baixos e barrigudos; achar a causa antes de mexer.
- [x] **Caderno de conversas** (29/12; parte 3 da 0.35.0): guardar em arquivo de texto o que o jogador fala com os bichos, para criar mais respostas. `ouvido.gd` já dá o texto (`ouvi`); anotar data, bicho, o que foi entendido, a resposta e se caiu em resposta genérica (= falta resposta). Só fala dirigida a um bicho no salão, só do próprio jogador, nunca dos amigos, nunca enviado pela rede. Opção liga/desliga (desligada de fábrica para os outros) e botões de abrir e apagar; limite de tamanho. NÃO vale no Pavio Curto (nada de texto da voz lá). Arquivo fora do git: o repositório é público e não se copia conversa de pessoa real; usar só os assuntos e escrever respostas originais em `banco_falas.gd` e `banco_en.gd`, depois `lista.py`.
- [x] **Tela e som do celular para quem está perto** (29/12; entrar na 0.35.0 se der): quem está ao lado vê o que aparece na tela do celular de outro jogador e ouve o som dele, mais baixo com a distância. Mandar pela rede só o que está aberto e em que ponto, nunca a imagem. Conversas e fotos particulares não aparecem para os outros. FEITO (cel_fora.gd).
- [x] **Animações sentado distorcem os braços** (29/12; parte 3 da 0.35.0): na maioria dos bichos o braço estica, torce ou dobra errado sentado. Ver TODAS as animações sentado (parado, cartas, beber, apostar, gestos, emotes, conversar) em todos os bichos e assentos; medir com `estica_teste`; estudar referência de pessoa sentada; foto grande antes e depois. Olhar junto com o braço torto do revólver.
- [x] **Vestidos e capas ao sentar** (29/12, versão 0.35.0): o pano não pode bugar quando o boneco senta (capa, vestido, saia, casaco comprido, manto), em todos os assentos
- [x] **Pantera de roupão com pantufa** (29/12; parte 6, junto com os sapatos): roupão felpudo até o joelho, gola xale larga, faixa amarrada com laço na cintura, bolsos grandes, manga com dobra; pantufa fechada na frente (serve também de calçado no Personalizar). Trocar a roupa verde de agora. Cor a escolher por mim: testar vinho, creme com dourado e azul-noite contra o pelo rosa, em foto.
- [x] **Vídeo da filmadora mais leve** (29/12; parte 2): demora muito para carregar para todo mundo. Medir o tamanho e o tempo de envio; menos peso por segundo, começar a passar antes de chegar tudo.
- [x] **Conexão de longe e atraso do microfone** (29/12; parte 2): testar com ms alto (`ferramentas/rede_ruim.py`) e diminuir o atraso da voz.
- (ele ainda vai relatar mais)

**Otimização** (medir antes e depois, com e sem, duas vezes; GPU primeiro)
- Medir de novo o salão, a praça e as mesas com a luz e o céu da 0.34.0 (`peso_teste`, `peso_luz`, `fps_teste`) e cortar o que pesar mais.
- Animação dos bonecos (`toon.gd`): é o que mais pesa no processador; menos conta em quem está longe ou fora da tela.
- Opção de qualidade da luz (baixa, média, alta) para PC fraco.
- Tempo de abrir o jogo e de trocar de sala.

**Correção de bugs** (já conhecidos)
- `tombo_teste`: a cabeça para mais longe do que devia na queda.
- Capa do Ziriguidum e rabo do Jubisco entram no corpo no pulo.
- 6 poses de arma encostam 3 cm no corpo (costureira e fuzil).
- Pavio Curto: mão fica longe do item no meio da mesa.
- Conferir os sons das 3 armas novas.
- Susto do queixo no chão (Porco e Buldogue com mancha preta).

**Conexão entre jogadores**
- Medir atraso, perda e tamanho das mensagens com 3 e 5 cópias e internet ruim simulada.
- Movimento dos amigos mais liso (guardar um pouquinho e completar o que faltou).
- Reconectar sozinho quando cai, voltando para o mesmo lugar e as mesmas fichas.
- Mensagem clara quando não conecta (versão diferente, porta fechada, endereço errado) e aviso de conexão ruim na tela.
- Voz: menos corte e atraso.

## 1. Personagens: corpo e rosto
[FEITO 0.34.0] 1. Maçã: rosto como a foto (olhos estreitos e verdes, SEM pálpebras, boca torta de lábio grosso, casca com pintinhas e brilho; `referencias/privado/maca_rosto.png`). Sapato melhor.
[FEITO 0.34.0] 1b. Boca da Loba e do Jubisco melhores. Jubisco parado: tirar os braços para trás; mão no bolso ou parecido.
[FEITO 0.34.0] 2. Cavalo: cabeça molenga e maluca, pescoço menor. Pescoço do pato, da galinha e de quem mais tiver longo demais.
3. Bocas por tipo de animal, por dentro como Muppet; clipagem do pescoço com a boca muito aberta.
4. Línguas de cada animal, sem parecer chiclete; a do sapo presa na frente. (conferir)
[FEITO 0.34.0] 5. Dentes: melhorar SÓ os de quem já tinha (29/12: "tira esses dentes dos bichos, era só pra melhorar aqueles que já tinham").
6. Orelhas de cada animal estudadas e refeitas. Bigodes finos com mini física em todos. (conferir)
7. Olhos: pupilas olhando para as pessoas, pálpebras e piscada em todos. (conferir)
8. Olhos esbugalhados: o queixo ainda não cai até o chão.
9. Ombro e cotovelo: nenhuma textura esticando, nenhum cotovelo torto, pose por pose.
10. Almofadas das patas nas mãos e nos pés, bem desenhadas; pés mais bonitos. (conferir)
11. Corpos diferentes: Buldogue, Jonento, peito largo, gordos. Rosto e juba do Leão. Cabelo da Loba. (conferir)
12. Sombra de desenho (cel-shading): cantos mal feitos. Textura leve de tecido nos bonecos.
13. Arquétipo, pose e paleta de cores de cada um.

## 2. Personagens: roupas e acessórios
14. Tecidos, blusas, texturas, gravatas e capuz de todos; roupas atravessando o corpo.
15. Sobretudo, jaleco e paletó com aba solta. Calça do Jubisco e o furo do rabo dela. Barra da calça como o pulso.
16. Jacaré: calça boca de sino de pano, com volume. Leopardo: espuminha do pescoço.
17. Leão: roupa de rei de verdade, coroa e capa sem entrar no corpo. Manto e vestido da Gata (feito; ela não muda mais).
18. Loba: capa, vestido e manguito transparente sem atravessar; capuz mole.
19. Chapéu que encaixa em qualquer cabeça, com furo para as orelhas (Tucano, Ovelha; estilhaço no peito da Ovelha; Macaco com capa).
20. Tudo removível: capa, coroa, casaco, capuz. Luvas novas (a mão antiga). Jeitos diferentes de barba; bigode, cachimbo e charuto na boca certa de cada um.
21. Salvar personagens editados com nome e trocar num clique. Tirar os bonecos clássicos.

## 3. Animação, encaixe e desempenho
22. Animação dos bonecos mais leve; pano e rabo na placa de vídeo; nada rodando longe ou em outra sala; menos memória.
23. Andar próprio de cada bicho (Gata desfilando, mão na cintura); corrida melhor; mais poses paradas.
24. Poses uma por uma: sentar, levantar, inclinar, braços cruzados, cumprimento sem mão dura.
25. A mão certa em cada coisa de todos os jogos: cartas, dominó, taco, copo, celular, livro, instrumentos, armas. Seis poses de arma ainda encostam no corpo.
26. Rabo do Jubisco no pulo; rabo e capa sem se atravessar.
27. Joinha e todos os gestos bonitos. (conferir)

## 4. Oficina (só no seu PC)
28. Ver e ligar/desligar cada área de acerto, apontar e ver nome e som, trocar o som, mexer no item da mão, marcar defeito com foto para eu ler.

## 5. Ajustes rápidos: sinuca, mesas e salão
29. Sinuca: câmera livre depois da tacada; bolas glitchando; colisões; ícones 3D das bolas; altura do taco com efeito (puxar, seguir, girar); mão da mesa parada; segurar o taco enquanto anda; arma de costas; altura da mesa. (parte feita na 0.31, conferir)
30. Levantar da cadeira melhor; dono da sala encerra a partida; câmera na altura certa em todos os jogos.
31. Ver a minha própria boca mexendo.
32. Braços do Q e E firmes, como no Big Walk.
33. Pular fácil em cima das coisas (cadeiras de praia); derrapar também no salão.
34. Itens do quintal todos de pegar; comer levando à boca; casca de banana mais bem feita.
35. Balanço: mãos nas correntes e corpo solto.
36. Quem leva tiro continua empurrável e a voz sai de onde o corpo está. Queda da cadeira no Pavio.
37. Armas e itens também em pé nas salas de jogo.
38. Chat no canto, para digitar, com as abas Mundo e Players; nada de balão na cabeça.
39. Colisões do mapa e dos móveis revistas, sem travar em quininha.

## 6. Visual, som e telas
40. Luz natural, noite que pareça noite, céu melhor, nuvens.
41. Texturas de chão e parede: nem lisas, nem pesadas.
42. Água com física: fonte, pia que enche e transborda, respingos. Fogo que espalha e apaga.
43. Telas de todos os jogos simples, com ícones e pouco texto (PEAK, R.E.P.O.); vida e munição no estilo poker; fonte nova.
44. Configurações refeitas; volume de cada som; ajuda de tecla.
45. Som: lista para você trocar, sons melhores, mixagem, sons das 3 armas novas conferidos com os vídeos.
46. Microfone: filtro forte (RNNoise) e fraco (Speex), aba no jeito do Discord, menos atraso, grito junto com o tiro.
47. Músicas dentro do jogo e uma pasta só, "PorCaria Mídias" (Fotos e Vídeos). A música do cassino é protegida: num jogo público precisa de uma livre parecida.
48. Jogo menor para baixar (hoje 1,2 GB).

## 7. TV, livros e música
49. Som certo dos filmes da TV; trocar o canal girando o botão da própria TV.
50. Sala só para TV e livros; piano de cauda num palquinho no bar; piano de armário no faroeste.
51. Livros completos, curtos (até 30 minutos), nas duas línguas; conferir se algum está cortado; estante menor; mangá e gibi livres; conversor de PDF; Ursinho Pooh a partir de 01/01/2027.
52. Partitura no piano e no teclado, mostrando as teclas do computador.
53. Filmadora: vídeo com som, tocando certo na TV e bem comprimido.

## 8. Cenário e mapa novo
54. Começar numa praça maior, com árvores e vento; cada coisa no seu prédio.
55. Cassino separado da casa, com lustre, teto alto, cara de rico, mais máquinas, área de comida; máquinas melhores e funcionando (garra, bolinhas).
56. Discoteca do tamanho do salão, palco e mesa maiores; equipamento do sapo refeito.
57. Casa organizada com o quintal atrás; quarto de cada pessoa; paisagem fora da cerca.
58. Quintal: cooler com bebidas, marshmallow na fogueira.
59. Faroeste: areia, cavalos passando, bar com porta de saloon, tiro ao alvo dentro. Dardos em outro canto.
60. Tudo que é pequeno dá para pegar (panela, louça). Texturas piscando nas casinhas. Prédios ao fundo mais bonitos.
61. Roleta russa com casa própria; mata-mata com entrada própria; depósito com lugar certo.
62. Modelos fracos refeitos no Blender; altura de tudo na medida; estudar casas, cassinos, praças e depósitos antes.
63. Garçons: guardados, voltam com o bar-restaurante.
64. Mapa da tecla M atualizado com tudo isso.

## 9. Bichos: conversa e voz
65. Conversas de verdade, com assunto, usando o seu diário de conversas; falas naturais, por região.
66. Vozes em inglês com sotaque por personagem.
67. Mais eventos aleatórios e variados.

## 10. Pavio Curto
68. Oito lugares marcados na mesa; itens chegam numa maleta; clicar no item e a mão pega (a mão tem que alcançar).
69. A arma aparece no meio, a câmera chega perto, mostra os cartuchos, fecha e começa.
70. Até 6 de vida, com painel analógico na mesa.
71. A cadeira se desmonta no tiro e volta.
72. Mão mexida por você, tipo Hand Simulator.
73. Tela estudada do Buckshot (câmeras fixas, escuro no tiro, item perto do olho).
74. Modos de blefe do Liar's Bar: cartas, dados e pôquer do mentiroso.

## 11. Dinheiro e fliperama
75. Minijogos pagam fichas; dono da sala dá fichas; enviar e emprestar pelo celular; loja de personalização.
76. Fliperama: blocos, cobrinha, Pong para 2, luta simples e um mini beat'em up com os bichos.

## 12. Noite dos Ossos
77. Casa gigante para defender, 3 ou 4 andares, partes pagas, cemitério ao longe; esqueletos sempre vêm de longe.
78. Tábuas em todos os mapas, dinheiro com barulhinho (hoje só no Engenho). Mapas fechados e mais sombrios.
79. Classes com ícone e descrição; itens iniciais; várias pistolas; mais armas; arma de manivela; arma suprema rara; todos os prêmios.
80. Tipos misturados, chefe melhor, tênis e chapéu em poucos; ondas equilibradas; vida baixa no começo.
81. Escopeta em cone que desmonta o esqueleto; terceira pessoa; recargas variadas.
82. Alt para deitar; botão de inspecionar a arma. (vale também no mata-mata)
83. Ideias de CRUEL e Mullet MadJack; ler as wikis inteiras antes.
84. Armas novas: pistola de cola, furadeira, secador, rolo de fita.

## 13. Esconde-esconde e modos novos
85. Definir quem procura; quem morre fica em câmera livre.
86. Celular, instrumentos e emotes dentro de todos os modos; instrumento invisível para quem procura.
87. Assassino secreto (assassino, detetive, tarefas, tarefas em dupla).
88. Misturado com os NPCs, com tarefas.
89. Arena de itens aleatórios (Item Asylum).

## 14. Mata-mata (por último, como você pediu)
- [ ] **Falta a animação de mirar** no mata-mata e na Noite dos Ossos (29/12): ao apertar para mirar, a arma tem que subir até o olho e alinhar a mira de verdade, com o zoom entrando junto, e descer ao soltar; em 3ª pessoa e no online o boneco também levanta a arma. Conferir em todas as armas (as de mira própria e as sem) e com recuo, corrida e recarga no meio. Descobrir antes por que não aparece: se nunca foi feita ou se quebrou.
- [x] **Costureira: volante de trás girando errado** (29/12; print em `referencias/privado/costureira_volante.png`): a roda da manivela tomba para a frente da arma; tem que girar no próprio plano, como volante, no sentido horário visto por quem segura (eixo errado na animação de `arena_arma.gd`). Conferir girando em foto de várias fases e ver se outra arma com roda ou tambor tem o mesmo erro.
90. Vida 100 e dano ajustado; áreas de acerto; animação de dano; mira da pistola.
91. Bala atravessa garrafa e madeira conforme o material; barril que jorra; piano que toca e estoura; comida no mapa.
92. Mapas mais estratégicos; mesas mais baixas.

## 15. Bem no fim
93. Área de fora gigante com kart. 94. Trello (falta você conectar a conta). 95. Skate.

## Não entra
Astro Boy, Turma da Mônica e Snufkin (protegidos); música do YouTube ou SoundCloud por link.

## Deixado para depois (29/12)
- Susto do queixo caindo até o chão: pronto pela metade (`olhoes.gd` jeito "queixo", forma "chao" das cabeças, `queixo.gdshader`), fora da roda de emotes. Falta: Porco e Buldogue (mancha preta), sem degrau, reto e com textura boa.

- [ ] **Analisar 8 ferramentas** que ele mandou (29/12): Blender, FFmpeg, MCP for Blender, Blender Skills, Procedural Animation Skill, Camera Shakify, three.quarks e Tone.js. Lista e links em `referencias/ferramentas_para_analisar.md`. Dizer quais servem para o jogo.

## Jogos novos para depois (não entram na 0.35.0)
- [ ] **Xadrez e damas** (29/12): os dois na MESMA mesa, na mesma salinha; ao sentar, escolhe qual jogar. 2 jogadores (amigo ou bicho do computador) e os outros assistem. Host manda na partida, como nos outros jogos. Regras completas (xadrez: roque, en passant, promoção, xeque-mate e empates; damas: regra brasileira, a confirmar com ele). Estudar referência antes; peças e tabuleiro originais. Atualizar o Manual da Casa nas duas línguas, o mapa e os testes.
- **Boca do Pantera de novo** (29/12): "melhora a boca da pantera tambem, ta bem bugada": vermelho vazando com a boca fechada (0.35.0, passo 4).
- **Olhos do Pantera** (29/12): "o jeito que os olhos tão encaixados tambem": afundar na cara, não duas bolas coladas (0.35.0, passo 4).
- **Bocas ainda não estão boas; rosto da Loba** (29/12, depois da 1ª tentativa da 0.35.0): "a boca deles não ta boa ainda, estuda melhor, e deixa o rosto da loba mais sensual" (diva de cinema antigo: olhar semicerrado, cílios, lábios; vestida e elegante).
- **Cadeiras e jeito de sentar: horrível** (29/12): "cadeiras e jeito de sentar horrivel, personagens enfiados e clipando dentro das almofadas, não é pra ser assim": corpo APOIADO em cima da almofada, medir o afundamento em mm em todos os bichos (0.35.0, passo 5).
- **Pantera: a boca antiga estava boa** (29/12): "a boca antiga da pantera tava boa, o que eu quis dizer pra ajustar é que tem uma coisa rosa dentro da boca dela bugando": voltar a forma antiga e só tirar a coisa rosa de dentro.
- **Boca de animalzinho** (29/12): "a boca da loba não parece uma boca de animalzinho"; "faz mais sensual pra loba e mais masculino pro jubisco": almofadinhas do focinho, risco do nariz, linha em ω, queixo recuado; Loba com olhar de diva; Jubisco com queixo quadrado e sobrancelha grossa.

## 0.35.1 (30/12): tudo o que ele pediu e foi feito
- [x] **Cabeça do Cavalo** de volta à da 0.33.2 (queixo cheio); a da 0.34.0 tinha ficado com o queixo fino.
- [x] **Calças** do Pato, do General Tucano, da Coruja e de todos os outros como antes; comprida só quando escolhida no Personalizar.
- [x] **Boca de sino** virou opção para todos; joelho sem vão e sem sobra ao andar.
- [x] **Voz em texto:** o jogo jogava fora toda frase sem bicho nem assunto; agora anota tudo ("conversa solta"). Pausa curta não parte mais a frase. Reconhecedor compara várias hipóteses (medido com 48 frases e chiado: erro de 44% para 34%).
- [x] **Falas dos amigos no caderno de quem hospeda:** só texto, com o nome; cada amigo precisa ligar "Mandar minhas falas para quem hospeda" no PC dele (vem desligado).
- [x] **Acessórios:** mochila, asas, violão e casco refeitos; novos: cesto de pães, escudo, sax, keytar e fone de ouvido. Não esticam mais em corpo largo.
- [x] **Personalizar:** aba "Meus visuais" (guarda até 20, com foto e nome), abas mais limpas, prévia maior e zoom na roda do mouse.
- [x] **Rodela da costureira** (e o carretel) girando no próprio plano, no sentido do relógio.
- [x] **Mesa do DJ Coaxo:** dois tocadores tipo CDJ, mixer de 4 canais e notebook, virados para ele.

**Sobrou destes pedidos**
- [ ] **PRIMEIRO DA 0.35.2: deitar no Alt** no mata-mata e na Noite dos Ossos (pedido de novo em 30/12): pose de bruços, câmera baixa, arma apoiada com precisão máxima, acerto de tiro deitado junto, amigos vendo, não levantar embaixo de teto baixo (`arena_jogador.gd`, `arena_outro.gd`, `arena_alvo.gd`, estado da rede).
- [ ] **SEGUNDO DA 0.35.2: interface do Pavio Curto** ("ajusta aquelas coisas que eu falei"): reler o que ele pediu sobre o Pavio no `resumo.md` e nos logs, e a mão longe do item no meio da mesa.
- [ ] **TERCEIRO DA 0.35.2: fonte da praça** (30/12): remodelar, colidir inteira (bacia, pratos e coluna) e melhorar a água.
- [ ] **QUARTO DA 0.35.2: texturas tremendo nas casas dos jogos da praça** (30/12): paredes e chãos com duas faces no mesmo lugar ("clipando e bugando"); procurar em todas as casas.
- [ ] **QUINTO DA 0.35.2: escada do Pavio Curto** (30/12): a parte de trás da escada mostra um limbo (buraco vazio); fechar com parede e teto.
- [ ] Outros acessórios ainda simples: jato, balões, peixe, corda, asas de morcego, cachecol, medalha.
- [ ] Testar o caderno com um amigo de verdade falando no microfone.
- [ ] Criar respostas para as frases que ficaram "FALTOU RESPOSTA" no caderno dele (ex.: "o que acontece no mapa", "como canta blackjack", "escolhe um jogo").
