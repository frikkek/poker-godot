# Tudo o que falta (30/12/2026, depois da 0.35.2)
Só entra aqui o que **não** está pronto. Terminou: apagar daqui e anotar no log do dia. "(conferir)" = já teve uma versão feita; olhar em foto antes de refazer.

## 1. PRÓXIMA VERSÃO, 0.35.3 (o que sobrou da lista de 30/12; começar pelo item 2)
**0. IMPORTANTÍSSIMO: ícones do Personalizar quebrados** (pedido em 30/12)
- Causa: a 0.35.1 refez as folhas de `poker/assets/miniaturas` com 118 peças, mas o `mapa.json` ficou com 103. Consertado no código em 30/12 e conferido em foto: Cabeça (porco), Costas (loba), Roupa (guaxinim), Calça e pés (capivara).
- Falta: conferir Rosto, Pescoço, Desenho, Boneco e o boneco humano (`aba_shot.tscn --teste -- <png> "<aba>" <bicho>`), nos outros bichos também, e **publicar**: quem tem a 0.35.2 ainda vê errado.
- Peça nova no Personalizar = refazer as folhas (`tests/miniaturas.tscn`) e o mapa juntos.

**0b. Cavalo andando afundado: consertado no código em 30/12, falta publicar.** Era o calçado: duro, girava e entrava até 5 cm no chão (7 cm na gata de tênis), em todos os bichos. `_ponta_do_pe` em `toon.gd`; medir com `sola_teste` (`-- <bichos,>`, em mm). Sobra até 3 cm em alguns (correndo de tênis, Jonento). Se ele ainda vir o cavalo afundado, perguntar em que lugar e com que calçado.

**1. Deitar no Alt: feito em 30/12** (`deitado` em `arena_jogador.gd` e `arena_outro.gd`, bit 16 dos sinais; `deita_teste`, `encaixe_armas` poses "deitado" e "rasteja"). Sobra: fuzil e costureira entram 5 a 8 cm na barriga do Jonento deitado; os bichos ainda não deitam sozinhos.

**2. Interface do Pavio Curto: O PRÓXIMO A FAZER** (pedido de novo em 30/12; nada editado ainda, plano pronto)
Arquivos: `poker/scripts/pavio/pavio_main.gd`, `pavio_game.gd`, `mira.gd`, `usos.gd`, `regras.gd`.
- **Vida de 4 para 6**: `VIDAS := 6` em `pavio_game.gd`, sorteio de 2 a 6 em `next_round`, conferir os números de `run_pavio_tests` e as regras já salvas no PC dele (`Settings.pavio_regras` com vidas 4 passa para 6 uma vez).
- **Vidas na mesa, não no topo**: apagar a faixa de cima (`Hud.jogador(faixa...)` em `_update_hud`). Um painel analógico por pessoa em cima da mesa (na cadeira, z = -0,86; uns 0,36 x 0,16 m, inclinado): nome em cima e 6 ferraduras acesas embaixo (modelo `ferradura` menor, âmbar aceso, escuro quando perde, piscando ao perder). Vitórias, vez (nome dourado), FORA e quem está falando também nele. Em cada tela, os painéis viram para quem está olhando. Substitui as ferraduras soltas de `_draw_center`.
- **Itens na mesa, sem a barra de baixo**: tirar `truques_box`/`_desenha_truques` e `_desenha_roubo`. 8 lugares de giz por pessoa, 2x2 de cada lado das mãos (x = ±0,23 e ±0,36; z = -0,56 e -0,69), trocando `_vaga`. O item fica no lugar dele quando outro sai (guardar o lugar de cada um; o jogo sempre tira o primeiro daquele tipo). Mouse em cima levanta o item e mostra nome e o que faz; clique usa (em `mira.gd`, como já é com a espingarda). Adrenalina = clicar no item do outro, na mesa dele. Ficam só os botões "Pegar a espingarda", "Em mim mesmo" e "Voltar".
- A mão tem que chegar no item (hoje faltam até 40 cm; `bracos_teste -- pavio 30 ver`).
- **Maleta**: uma por pessoa desce na mesa (`pavio_maleta.glb`, a peça `Tampa` abre), os itens saltam para os lugares e ela vai embora. Troca `_caem_itens`.
- **Escopeta**: no começo da carga ela aparece flutuando no meio, a câmera chega perto (câmera só dessa cena; não mexer se estiver em 3ª pessoa), os cartuchos (2 a 8) ficam em fila à vista, entram todos de uma vez (ninguém vê a ordem), ela fecha e começa. Depois disso, nunca mostrar quantos faltam. Troca `_cena_carga`; `T_CARGA` (o host espera por ela) passa de 5,4 para uns 7 s, com prazo para não travar o online.
- Luz e imagem do Pavio não mudam. Referência: Buckshot Roulette (wiki e fotos da Steam). Testes: `run_pavio_tests`, `clique_pavio`, `online_pavio`, foto `scenes/pavio.tscn --teste -- --shot <png> --deal`.

**3 a 5. Fonte, texturas das casinhas e escada do Pavio: feitos em 30/12** (água em `shaders/agua_fonte.gdshader`, colisão em `_fonte` de `casa_jogos.gd`; `faces_coladas` lista faces no mesmo plano; fundo da escada em `_alcapao` de `casa.gd`). O modelo de mármore da fonte é o mesmo: remodelar só se ele ainda quiser. Se alguma textura ainda tremer, pedir print do lugar.

**6. Voltar sozinho quando a internet cai**
- Já existe (visto em 30/12): `_reconnect` em `net.gd` tenta 12 vezes (uns 60 s) com aviso, e poker, blackjack, cartada, dominó, donos, pavio, roleta e sinuca guardam o lugar (`keep_seat`/`take_seat`). Falta: botão de desistir, a arena guardar pontos, e o lugar só voltar pelo código secreto (`uid`), hoje também volta pelo nome.
- Quem hospeda guarda o lugar, as fichas e as cartas de quem caiu por um prazo, e devolve só para a mesma pessoa (código secreto por jogador, nunca só pelo nome). Se quem hospeda fechou de propósito, não tentar.
- Pronto quando: um teste com 3 cópias derruba uma no meio da mão e ela volta com as mesmas fichas, no poker e em pelo menos outro jogo.

**7. Medir o peso**
- `peso_teste` (`-- lobby` e `-- main`), `fps_teste` e `peso_luz`, com o PC livre, duas vezes, com e sem os horizontes e pisos novos. Anotar os números no log e cortar o que pesar. Depois, opção de luz baixa, média e alta.

**8. Bichos que resmungam em vez de falar** (30/12, feito em parte)
- Não trocar a voz de nenhum bicho: ele disse que são boas. As 30 vozes têm todas as falas da lista gravadas (conferido).
- Causa achada e corrigida: a frase de quem leva um dardo não tinha gravação. Pode haver outras: perguntar a ele qual bicho e onde.
- A partir da 0.35.2 o jogo dele anota sozinho em `falas_sem_voz.txt` (pasta `user://` do jogo) quem resmungou e a frase: ler, pôr em `falas.gd` e gravar.

**9. Chat: falta só testar a troca de recados entre 2 ou 3 cópias** (feito em 30/12: `poker/scripts/ui/chat.gd`, tecla `/`, abas Mundo e Players, embaixo à esquerda em cima da barra do jogo, com ícone para guardar e o microfone na mesma linha; `chat_teste` e `chat_lugar`).

## 2. Sobras pequenas
- [ ] Capas: o manto do Ziriguidum ainda entra até 3 cm no corpo (pulo) e a capa da Loba até 2 cm (virando); `pano_teste` acusa 5 ruins.
- [ ] Ouvir e conferir os sons das 3 armas novas (torradeira, grampeador, batedeira).
- [ ] Mão nas armas ao correr: com a costureira sobrou 1 pose ruim (Jonento, 35 mm no corpo). Conferir de novo o fuzil em todos.
- [ ] Chinelo como quinto calçado.
- [ ] Foto grande da tela de opções com o caderno e da privada.
- [ ] Fonte nova: andar e pular nela, `esbarra_teste` e os bichos desviando. Deitar: rodar `online_ondas` e as cenas.
- [ ] Falas do Pantera em inglês: conferir se a voz masculina foi gravada em todas.
- [ ] Tremor na dança "requebra" em 10 bichos (defeito antigo).
- [ ] Opção de qualidade de luz para PC fraco; medir o tempo de abrir o jogo e de trocar de sala.
- [ ] Outros acessórios ainda simples: jato, balões, peixe, corda, asas de morcego, cachecol, medalha.
- [ ] Testar o caderno com um amigo de verdade falando no microfone.
- [ ] `tombo_teste`: a cabeça para mais longe do que devia na queda.
- [ ] `clip_teste`: 1,6% dos quadros passam de 1,2 cm; o pior é o Jacaré no chão (6,6 cm).

## 3. Conexão entre jogadores
- Medir atraso, perda e tamanho das mensagens com 3 e 5 cópias e internet ruim simulada.
- Mensagem clara quando não conecta (versão diferente, porta fechada, endereço errado) e aviso de conexão ruim na tela.

## 4. Jogos novos para depois
- [ ] **Xadrez e damas** (29/12): os dois na MESMA mesa, na mesma salinha; ao sentar, escolhe qual jogar. 2 jogadores (amigo ou bicho do computador) e os outros assistem. Host manda na partida, como nos outros jogos. Regras completas (xadrez: roque, en passant, promoção, xeque-mate e empates; damas: regra brasileira, a confirmar com ele). Estudar referência antes; peças e tabuleiro originais. Atualizar o Manual da Casa nas duas línguas, o mapa e os testes.

## 5. Mata-mata (por último, como você pediu)
- [ ] **Falta a animação de mirar** no mata-mata e na Noite dos Ossos (29/12): ao apertar para mirar, a arma tem que subir até o olho e alinhar a mira de verdade, com o zoom entrando junto, e descer ao soltar; em 3ª pessoa e no online o boneco também levanta a arma. Conferir em todas as armas (as de mira própria e as sem) e com recuo, corrida e recarga no meio. Descobrir antes por que não aparece: se nunca foi feita ou se quebrou.
90. Vida 100 e dano ajustado; áreas de acerto; animação de dano; mira da pistola.
91. Bala atravessa garrafa e madeira conforme o material; barril que jorra; piano que toca e estoura; comida no mapa.
92. Mapas mais estratégicos; mesas mais baixas.

## 6. Personagens: corpo e rosto
3. Bocas por tipo de animal, por dentro como Muppet; clipagem do pescoço com a boca muito aberta.
4. Línguas de cada animal, sem parecer chiclete; a do sapo presa na frente. (conferir)
6. Orelhas de cada animal estudadas e refeitas. Bigodes finos com mini física em todos. (conferir)
7. Olhos: pupilas olhando para as pessoas, pálpebras e piscada em todos. (conferir)
8. Olhos esbugalhados: o queixo ainda não cai até o chão.
9. Ombro e cotovelo: nenhuma textura esticando, nenhum cotovelo torto, pose por pose.
10. Almofadas das patas nas mãos e nos pés, bem desenhadas; pés mais bonitos. (conferir)
11. Corpos diferentes: Buldogue, Jonento, peito largo, gordos. Rosto e juba do Leão. Cabelo da Loba. (conferir)
12. Sombra de desenho (cel-shading): cantos mal feitos. Textura leve de tecido nos bonecos.
13. Arquétipo, pose e paleta de cores de cada um.

## 7. Personagens: roupas e acessórios
21. Tirar os bonecos clássicos. (salvar visual com nome: feito na 0.35.1)
14. Tecidos, blusas, texturas, gravatas e capuz de todos; roupas atravessando o corpo.
15. Sobretudo, jaleco e paletó com aba solta. Calça do Jubisco e o furo do rabo dela. Barra da calça como o pulso.
16. Jacaré: calça boca de sino de pano, com volume. Leopardo: espuminha do pescoço.
17. Leão: roupa de rei de verdade, coroa e capa sem entrar no corpo. Manto e vestido da Gata (feito; ela não muda mais).
18. Loba: capa, vestido e manguito transparente sem atravessar; capuz mole.
19. Chapéu que encaixa em qualquer cabeça, com furo para as orelhas (Tucano, Ovelha; estilhaço no peito da Ovelha; Macaco com capa).
20. Tudo removível: capa, coroa, casaco, capuz. Luvas novas (a mão antiga). Jeitos diferentes de barba; bigode, cachimbo e charuto na boca certa de cada um.

## 8. Animação, encaixe e desempenho
22. Animação dos bonecos mais leve; pano e rabo na placa de vídeo; nada rodando longe ou em outra sala; menos memória.
23. Andar próprio de cada bicho (Gata desfilando, mão na cintura); corrida melhor; mais poses paradas.
24. Poses uma por uma: sentar, levantar, inclinar, braços cruzados, cumprimento sem mão dura.
25. A mão certa em cada coisa de todos os jogos: cartas, dominó, taco, copo, celular, livro, instrumentos, armas. Seis poses de arma ainda encostam no corpo.
26. Rabo do Jubisco no pulo; rabo e capa sem se atravessar.
27. Joinha e todos os gestos bonitos. (conferir)

## 9. Ajustes rápidos: sinuca, mesas e salão
29. Sinuca: câmera livre depois da tacada; bolas glitchando; colisões; ícones 3D das bolas; altura do taco com efeito (puxar, seguir, girar); mão da mesa parada; segurar o taco enquanto anda; arma de costas; altura da mesa. (parte feita na 0.31, conferir)
30. Levantar da cadeira melhor; dono da sala encerra a partida; câmera na altura certa em todos os jogos.
32. Braços do Q e E firmes, como no Big Walk.
33. Pular fácil em cima das coisas (cadeiras de praia); derrapar também no salão.
34. Itens do quintal todos de pegar; comer levando à boca; casca de banana mais bem feita.
35. Balanço: mãos nas correntes e corpo solto.
36. Quem leva tiro continua empurrável e a voz sai de onde o corpo está. Queda da cadeira no Pavio.
37. Armas e itens também em pé nas salas de jogo.
39. Colisões do mapa e dos móveis revistas, sem travar em quininha.

## 10. Visual, som e telas
40. Luz natural, noite que pareça noite, céu melhor, nuvens.
41. Texturas de chão e parede: nem lisas, nem pesadas.
42. Água com física: fonte, pia que enche e transborda, respingos. Fogo que espalha e apaga.
43. Telas de todos os jogos simples, com ícones e pouco texto (PEAK, R.E.P.O.); vida e munição no estilo poker; fonte nova.
44. Configurações refeitas; volume de cada som; ajuda de tecla.
45. Som: lista para você trocar, sons melhores, mixagem, sons das 3 armas novas conferidos com os vídeos.
46. Microfone: filtro forte (RNNoise) e fraco (Speex), aba no jeito do Discord, menos atraso, grito junto com o tiro.
47. Músicas dentro do jogo e uma pasta só, "PorCaria Mídias" (Fotos e Vídeos). A música do cassino é protegida: num jogo público precisa de uma livre parecida.
48. Jogo menor para baixar (hoje 1,2 GB).

## 11. TV, livros e música
49. Som certo dos filmes da TV; trocar o canal girando o botão da própria TV.
50. Sala só para TV e livros; piano de cauda num palquinho no bar; piano de armário no faroeste.
51. Livros completos, curtos (até 30 minutos), nas duas línguas; conferir se algum está cortado; estante menor; mangá e gibi livres; conversor de PDF; Ursinho Pooh a partir de 01/01/2027.
52. Partitura no piano e no teclado, mostrando as teclas do computador.
53. Filmadora: vídeo com som, tocando certo na TV e bem comprimido.

## 12. Cenário e mapa novo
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

## 13. Bichos: conversa e voz
65. Conversas de verdade, com assunto, usando o seu diário de conversas; falas naturais, por região.
66. Vozes em inglês com sotaque por personagem.
67. Mais eventos aleatórios e variados.

## 14. Pavio Curto
68. Oito lugares marcados na mesa; itens chegam numa maleta; clicar no item e a mão pega (a mão tem que alcançar).
69. A arma aparece no meio, a câmera chega perto, mostra os cartuchos, fecha e começa.
70. Até 6 de vida, com painel analógico na mesa.
71. A cadeira se desmonta no tiro e volta.
72. Mão mexida por você, tipo Hand Simulator.
73. Tela estudada do Buckshot (câmeras fixas, escuro no tiro, item perto do olho).
74. Modos de blefe do Liar's Bar: cartas, dados e pôquer do mentiroso.

## 15. Dinheiro e fliperama
75. Minijogos pagam fichas; dono da sala dá fichas; enviar e emprestar pelo celular; loja de personalização.
76. Fliperama: blocos, cobrinha, Pong para 2, luta simples e um mini beat'em up com os bichos.

## 16. Noite dos Ossos
77. Casa gigante para defender, 3 ou 4 andares, partes pagas, cemitério ao longe; esqueletos sempre vêm de longe.
78. Tábuas em todos os mapas, dinheiro com barulhinho (hoje só no Engenho). Mapas fechados e mais sombrios.
79. Classes com ícone e descrição; itens iniciais; várias pistolas; mais armas; arma de manivela; arma suprema rara; todos os prêmios.
80. Tipos misturados, chefe melhor, tênis e chapéu em poucos; ondas equilibradas; vida baixa no começo.
81. Escopeta em cone que desmonta o esqueleto; terceira pessoa; recargas variadas.
82. Alt para deitar; botão de inspecionar a arma. (vale também no mata-mata)
83. Ideias de CRUEL e Mullet MadJack; ler as wikis inteiras antes.
84. Armas novas: pistola de cola, furadeira, secador, rolo de fita.

## 17. Esconde-esconde e modos novos
85. Definir quem procura; quem morre fica em câmera livre.
86. Celular, instrumentos e emotes dentro de todos os modos; instrumento invisível para quem procura.
87. Assassino secreto (assassino, detetive, tarefas, tarefas em dupla).
88. Misturado com os NPCs, com tarefas.
89. Arena de itens aleatórios (Item Asylum).

## 18. Oficina (só no seu PC)
28. Ver e ligar/desligar cada área de acerto, apontar e ver nome e som, trocar o som, mexer no item da mão, marcar defeito com foto para eu ler.

## 19. Deixado para depois (29/12)
- Susto do queixo caindo até o chão: pronto pela metade (`olhoes.gd` jeito "queixo", forma "chao" das cabeças, `queixo.gdshader`), fora da roda de emotes. Falta: Porco e Buldogue (mancha preta), sem degrau, reto e com textura boa.

- [ ] **Analisar 8 ferramentas** que ele mandou (29/12): Blender, FFmpeg, MCP for Blender, Blender Skills, Procedural Animation Skill, Camera Shakify, three.quarks e Tone.js. Lista e links em `referencias/ferramentas_para_analisar.md`. Dizer quais servem para o jogo.

## 20. Bem no fim
93. Área de fora gigante com kart. 94. Trello (falta você conectar a conta). 95. Skate.

## 21. Não entra
Astro Boy, Turma da Mônica e Snufkin (protegidos); música do YouTube ou SoundCloud por link.
