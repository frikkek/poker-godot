## 31/12/2026 — 0.35.4 substituída e conferida

A publicação válida é https://github.com/frikkek/poker-godot/releases/tag/v0.35.4 no commit 12fc5da. Substitui a primeira 0.35.4 (0433f01). As entradas anteriores são históricas. Quem baixou a primeira precisa baixar novamente porque o número não mudou. Usar a mesma edição no online.

G:/jogos/POR-CARIA/PorCaria.exe e GitHub conferidos, 1.333.076.424 bytes, SHA-256 38967c645c8081283f06edc6977587b68df9061f58aacc5de09185b3e4df37c0. Backup da cópia intermediária em build/publicacao354/primeira354.bak. PorCaria-teste-0354.exe removido a pedido do dono.

A revisão final passou nas 348 verificações de regras, incluindo 93 do Pavio Curto, teste de clique, online local com três jogadores e abertura do exe por 200 quadros. Registros em build/publicacao354. Telas verificadas em 1280 × 720. Há avisos de recursos ao fechar testes. Não foi testado entre máquinas pela internet nem em todas as poses e combinações de roupa. Encerrar aqui a pedido do dono.

## Revisão da 0.35.4 — decisões do dono em 31/12/2026

- Base da 0.35.3. Pavio Curto com painel digital embutido e entrega nas marcações originais. Escopeta, quatro vidas. Deixar as demais mudanças de armas, mira, mãos e animações para depois.
- Referência mais recente da Lola é build/lola11p.png. Perfil do busto suavizado, sem macacão adicional. Equilibrar a projeção traseira e destacar as laterais do quadril, suavizar a curva das coxas até os joelhos sem alterar ossos ou altura. Preservar as orelhas antigas, cílios longos, tufos claros e fios curtos no focinho. A correção pedida era na linha do queixo, entre a lateral do rosto e o pescoço. Tirar as ondulações sem aumentar o volume abaixo dos olhos. Capa sem pérolas frontais, gola com acabamento e laço com movimento limitado.
- Personalizar → Cabeça → Cabelo. Solto por padrão ou Marias-chiquinhas com fitas vinho, mechas no topo e na nuca. A escolha usa o último campo opcional do visual. O teste do menu e da validação da chave passou.
- Gata com curva semelhante à da Lola, um pouco menor, preservando a cintura. Comparação dos três modelos com 3f83c8b confirmou zero pontos alterados na cintura. Conferir novamente ao regenerar no Blender, pois ele pode refazer as roupas.
- 348 verificações de regras, incluindo 93 do Pavio, cliques e partida local com três jogadores passaram antes dos últimos ajustes de malha. Registros em build/revisao354. Sem teste entre PCs pela internet. Há avisos de recursos ao sair. Falta conferir o laço em movimentos extremos e com todas as roupas.
- Últimos pedidos incluídos na revisão 12fc5da. Destacar as laterais do quadril da Lola e a curva da cintura mantendo o perfil equilibrado. Manguito floral no vestido da Lola, com longo, curto ou sem, bordas fora da dobra do cotovelo e dedos livres. Personalização com duas fileiras de abas, controle de frente, lado, costas e giro opcional. Atualizar retratos e miniaturas, ignorar a fumaça ao enquadrar o Jubisco. Conferido em 1280 × 720. Fotos em build/painelBoneco.png, build/painelCurto.png, build/quadrilLolap.png e build/queixoNovop.png.
- A pedido do dono, retirar PorCaria-teste-0354.exe e deixar apenas PorCaria.exe atualizado em G:/jogos/POR-CARIA. Substituir a publicação com o mesmo número e encerrar depois de atualizar os registros.
- A versão anterior com o mesmo número exige baixar novamente. Todos devem usar a mesma cópia online.


# Tudo o que falta (31/12/2026, versão 0.35.4)

**0.35.4 publicada e conferida em 31/12/2026.** https://github.com/frikkek/poker-godot/releases/tag/v0.35.4 — commit 0433f01. Executável principal atualizado em G:/jogos/POR-CARIA/PorCaria.exe, 1.326.828.712 bytes. SHA-256 local e remoto e748e4ebc736b6672b16702e17c63d3d060bde125fdc80e6de8011fb7c7fb257. Backup em build/fim354/PorCaria.antes354.bak. A prévia PorCaria-teste-0354.exe é antiga. Entrega encerrada a pedido do dono.

350 verificações de regras passaram, incluindo 95 do Pavio. Lote online local com 18 execuções sem falha de verificação, com aviso de pacote ao desconectar. Executável aberto por 200 quadros sem janela. Das 40 execuções de cenas, houve falhas e um limite de tempo. Porão, instrumentos e diálogo passaram ao repetir, com falhas intermitentes anteriores. Pendências reproduzidas em build/fim354/final-*.log — levantar com mochila, proteção do jogador sentado, física de queda (capivara e antes chihuahua). Teste de tremor em quatro partes apontou Requebra da capivara, Bruna, cavalo e ovelha. Avisos de recursos ao fechar o Godot. Não houve teste entre PCs diferentes.

31/12 — Decisão final do dono para 0.35.4. Fechar o Pavio Curto, voltar ao encaixe da 0.35.3 nas armas ao mirar, registrar os demais pedidos e publicar. Essa decisão substitui a condição anterior de concluir quatro frentes. Encerrar após a entrega.

- Pavio Curto. Seis vidas, painel digital no tampo, oito espaços na fileira original sem círculos extras, maleta, clique nos itens e adrenalina. Revólver de oito câmaras, cabo maior, diâmetro intermediário, clique direto sem botão de pegar nem opção de largar durante a vez. Ao mirar em si, personagem sentado, braço direito junto à lateral da cabeça em ambas as câmeras e olhos dilatados. A mão usa o formato do cabo para dobrar os dedos. Não foi garantida ausência de interseções em todos os bichos.
- Mira e animações. Retomadas as poses da pistola e escopeta da 0.35.3 em arena_arma.gd e arma_mao.gd e os limites anteriores do pulso e da correção de posição em toon.gd. Mantidos saque suavizado, inspeção H, recargas e sons, manobras e área de acerto da frigideira. A base de mira, movimentação e inspeção continua no projeto. Testes do pulso anteriores à reversão não validam a pegada restaurada.
- Pendências registradas. Revisar em primeira e terceira pessoa, salão, mata-mata e Noite dos Ossos a mão direita que oscila ou tampa a mira, o corpo na câmera, dedos, recuo, recarga e sons. Revisar panela, skins de máfia e velho oeste, flip, poses e roupas da Loba, falas e pacotes de idioma. Nos Ossos revisar mapas, mansão com andares liberáveis, surgimento fora da casa e balanceamento. Demais pedidos preservados abaixo.

### Histórico anterior à decisão final


1. Armas — conferir dedos, mãos, pulso, câmera, sons, recargas, inspeção H e frigideira (manobras e área de acerto) no salão e modos. Repetir testes completos com o ajuste final.
2. Pavio Curto — conferir a interface, maletas, cartuchos, tiro em si e queda, sem mudar a iluminação.
3. Animações — revisar braços e corpo nas câmeras, celular flip, sentar, deitar e solas, sem amassar personagens.
4. Loba — corpo ainda não remodelado. Ler item 11a do PEDIDOS, estudar referencias/privado/loba_proporcoes_3012.png e manter as proporções da turma, identidade e rosto. Conferir roupas, poses e mãos em imagens grandes. Não publicar referência privada.




### Estudos de skins solicitados para as armas
- Máfia — estudar a silhueta da Thompson no [Mob Museum](https://themobmuseum.org/blog/artifact-spotlight-hollywood-prop-guns/). Ideia para a Costureira com tambor, madeira escura, aço azulado e pequenos detalhes de naipes.
- Velho Oeste — [revólver histórico do Met](https://www.metmuseum.org/art/collection/search/24848) e [rifle de galeria do Buffalo Bill Center](https://centerofthewest.org/2016/05/21/treasures-shooting-gallery-rifle/). Ideias com latão, couro, estrela e madeira gasta. Criar modelos originais mantendo pontos de apoio, mira, alcance e dano. Estudo registrado, skins ainda não modeladas.


30/12 — MAPA_CODIGO.md cobre os 184 scripts. Conversa prioriza respostas próprias, evita repetição e entende pedidos de continuação em português e inglês. assuntos_teste e papo_teste passaram, inclusive duas piadas diferentes do mesmo bicho. Conferidos 13.319 OGG Vorbis de 30 bichos (180,32 MB) e tamanho dos dados de boca, sem erros. Sem regravação. Kokoro local com 20 estilos americanos e 8 britânicos, dublagem inglesa ainda pendente. Falta testar continuação no microfone real e online.

Só entra aqui o que **não** está pronto. Terminou: apagar daqui e anotar no log do dia. "(conferir)" = já teve uma versão feita; olhar em foto antes de refazer.

## Ordem dos lotes
Atualização de 30/12 — aviso dos 40% dispensado em 31/12. Revisar código e facilitar buscas, conferir OGG e tamanho das falas, melhorar respostas naturais e explicar modelos de inglês. Após autorização, deixar a publicação, atualização do PC e resumo em processo independente se a sessão estiver no fim. Sempre que possível, reservar tempo para publicar uma versão antes de a sessão terminar, sem pular os testes. Se a transferência demorar, deixar o envio verificado em andamento e registrar onde conferir.
Pedido de 30/12: adiantar o que é leve e o que ajuda vários modos. Esta é a ordem de execução. As seções numeradas abaixo guardam os detalhes. Cada lote grande pode levar várias versões. Salvar cada parte no Git. Em toda versão, testar, atualizar resumo e log, publicar no GitHub, copiar para o PC com o jogo fechado e mostrar fotos.

| Ordem | Começar por | Como conferir antes de avançar | Seções |
|---|---|---|---|
| A · Fechar a 0.35.4 | Pavio, reconexão, peso, transições e calçados. Fotografar interfaces. | Regras, cenas, rede, fotos e executável verificado. | 1 |
| B · Consertos leves | Botões escondidos, chat sobreposto, recados cortados, falas sem voz e volumes destoantes. | Fotos de espera e partida com chat aberto e fechado. Testar os cliques e ouvir as falas. | 2, 9, 10, 13 |
| C · Câmera e mãos | Primeiro reproduzir em uma arma curta e uma longa. Corrigir o corpo na câmera e o alcance das mãos. Depois celular flip e demais objetos. | Medir dedos, palma e distância ao corpo em cada pose. Comparar 1ª pessoa, 3ª e visão do amigo. Reaproveitar a medição na Oficina local. | 2, 5, 8, 9, 18 |
| D · Falas e som | Conversa com continuidade, variedade e personalidade. Revisar primeiro os efeitos das armas e o atraso do microfone. | Repetir conversas, conferir legendas e voz. Ouvir tiro, impacto e recarga perto e longe. | 10, 13 |
| E · Rede e desempenho | Medir com 3 e 5 cópias, tráfego, atraso e perda. Reduzir trabalho distante comprovadamente caro. | Comparar antes e depois na mesma cena. Nenhuma ação perdida nem piora na mira. | 2, 3, 8, 10 |
| F · Noite dos Ossos | Testar um andar, entrada de fora, barreiras e escada paga. Depois expandir a mansão e adaptar os mapas. | Nenhum inimigo nasce dentro. Comparar duração, dificuldade e dinheiro por onda sozinho e em grupo. | 16 |
| G · Personagens e mesas | Ajustes pequenos da sinuca e do salão, gestos e roupas. Depois anatomia, tecido e animações por bicho. | Conferir em fotos por personagem e manter os visuais aprovados. | 2, 6–9, 14 |
| H · Casa e lazer | TV, livros, instrumentos, mídia e fliperama. Depois prédios, praça, casa, bar e mapa. | Conferir cada ambiente, colisões e desempenho antes de ampliar. | 10–12, 15 |
| I · Modos novos | Xadrez e damas, blefe, esconde-esconde e novos modos. | Uma regra e seu teste por vez, manual nas duas línguas e partida online. | 4, 14, 17 |
| J · Final | Pendências adiadas e Oficina particular. Mata-mata completo por último entre os modos de combate. Kart, Trello e skate no fim. | Conferir o escopo antes de publicar. Oficina e referências privadas ficam no PC. | 5, 18–21 |

## 1. PRÓXIMA VERSÃO, 0.35.4
**0. Ícones do Personalizar e cavalo afundado: consertados em 30/12, vão na 0.35.3.** Sobras: o calçado ainda entra até 3 cm no chão em alguns casos (`sola_teste`; pior: Jonento e quem corre de tênis). `passo_teste` acusa pulo do corpo ao sentar (12 cm) e ao deitar na cama (34 cm): defeito antigo, consertar. Peça nova no Personalizar = refazer folhas e `mapa.json` juntos (`tests/miniaturas.tscn`).

**1. Deitar no Alt: feito em 30/12** (`deitado` em `arena_jogador.gd` e `arena_outro.gd`, bit 16 dos sinais; `deita_teste`, `encaixe_armas` poses "deitado" e "rasteja"). Sobra: fuzil e costureira entram 5 a 8 cm na barriga do Jonento deitado; os bichos ainda não deitam sozinhos.

**2. Pavio Curto** interface implementada localmente. Pendem a medição final dos braços, a verificação de poses e o teste completo. Painel digital estampado no tampo, sem placa elevada. Ver seção 14.

**3 a 5. Fonte, texturas das casinhas e escada do Pavio: feitos em 30/12** (água em `shaders/agua_fonte.gdshader`, colisão em `_fonte` de `casa_jogos.gd`; `faces_coladas` lista faces no mesmo plano; fundo da escada em `_alcapao` de `casa.gd`). O modelo de mármore da fonte é o mesmo: remodelar só se ele ainda quiser. Se alguma textura ainda tremer, pedir print do lugar.

**6. Reconexão** testar o botão Desistir e a recuperação do placar da arena. Repetir as quedas de poker e dominó depois dos ajustes de teste.

**7. Medir o peso**
- `peso_teste` (`-- lobby` e `-- main`), `fps_teste` e `peso_luz`, com o PC livre, duas vezes, com e sem os horizontes e pisos novos. Anotar os números no log e cortar o que pesar. Depois, opção de luz baixa, média e alta.

**8. Bichos que resmungam em vez de falar** (30/12, feito em parte)
- Não trocar a voz de nenhum bicho: ele disse que são boas. As 30 vozes têm todas as falas da lista gravadas (conferido).
- Causa achada e corrigida: a frase de quem leva um dardo não tinha gravação. Pode haver outras: perguntar a ele qual bicho e onde.
- A partir da 0.35.2 o jogo dele anota sozinho em `falas_sem_voz.txt` (pasta `user://` do jogo) quem resmungou e a frase: ler, pôr em `falas.gd` e gravar.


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
- Avaliar e explicar otimizações possíveis da conexão, incluindo envio de dados, atrasos e volta após queda.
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
11a. Loba: ajustar o contorno do corpo com base na folha da Penny de Go! Go! Hypergrind enviada pelo usuário (referencias/privado/loba_proporcoes_3012.png). Manter a altura, o tamanho relativo da cabeça, o comprimento dos membros e as proporções da turma. Adaptar só o contorno do tronco, cintura, quadril e pernas sem alongar o corpo. Manter rosto, boca e identidade da Loba. Conferir de frente, perfil, costas e 3/4, roupas, poses e câmera. Não publicar a folha.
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
- Analisar e explicar como melhorar as animações e os braços com defeito nas câmeras, comparar primeira e terceira pessoa.
22. Animação dos bonecos mais leve; pano e rabo na placa de vídeo; nada rodando longe ou em outra sala; menos memória.
23. Andar próprio de cada bicho (Gata desfilando, mão na cintura); corrida melhor; mais poses paradas.
24a. Tirar o efeito de amassar e esticar os bonecos dentro dos jogos. Manter proporções ao respirar, reagir, pular e cair.
24. Poses uma por uma: sentar, levantar, inclinar, braços cruzados, cumprimento sem mão dura.
25. A mão certa em cada coisa de todos os jogos: cartas, dominó, taco, copo, celular, livro, instrumentos, armas. Seis poses de arma ainda encostam no corpo.
25a. Estudar a pegada antes de editar. Conferir palma, gatilho, mão de apoio e corpo entrando na câmera em primeira pessoa. Ver também a câmera de outro jogador, recarga, corrida, mira, deitar e rastejar. Registrar fotos grandes e distâncias por pose.
25b. Celular flip: o polegar não acerta as teclas. Vincular movimento à posição de cada botão, conferir contato, retorno e as duas câmeras.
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
- Depois do Pavio, conversar sobre uma revisão geral dos efeitos sonoros. Prioridade alta para as armas em todos os modos com armas. Comparar tiro, eco, distância, impacto e recarga.
40. Luz natural, noite que pareça noite, céu melhor, nuvens.
41. Texturas de chão e parede: nem lisas, nem pesadas.
42. Água com física: fonte, pia que enche e transborda, respingos. Fogo que espalha e apaga.
43a. Analisar e mostrar em fotos os elementos mal posicionados e sobrepostos nas interfaces de cada jogo. Conferir partida, sala de espera, chat e botões, em mais de uma proporção de tela.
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
65. Priorizar falas que respondam ao que foi dito, evitem repetição e mantenham personalidade. Investigar resmungos sem trocar as vozes aprovadas. Conversas de verdade, com assunto, usando o seu diário de conversas; falas naturais, por região.
66. Vozes em inglês com sotaque por personagem.
67. Mais eventos aleatórios e variados.

## 14. Pavio Curto
68. Conferir a mão chegando ao item em todas as poses. Já implementados oito lugares, maletas, câmera de carga e seis ferraduras digitais no tampo.
71. A cadeira se desmonta no tiro e volta.
72. Mão mexida por você, tipo Hand Simulator.
73. Tela estudada do Buckshot (câmeras fixas, escuro no tiro, item perto do olho).
74. Modos de blefe do Liar's Bar: cartas, dados e pôquer do mentiroso.

## 15. Dinheiro e fliperama
75. Minijogos pagam fichas; dono da sala dá fichas; enviar e emprestar pelo celular; loja de personalização.
76. Fliperama: blocos, cobrinha, Pong para 2, luta simples e um mini beat'em up com os bichos.

## 16. Noite dos Ossos

- Ajustar os nove cabos à mão cartoon no Blender. Usar a curva e a base alargada das referências enviadas, incluindo Max. Manter polegar articulado, dedos separados e encaixe sem atravessar a malha. Conferir os dois lados, pulso, cotovelo e mão de apoio em giro brusco e corrida. Validar também recarga e diferenças entre personagens.
- Grampeador em uma mão, sem esticar a tampa na recarga. Pares por melhoria e Pistoleiro com duas armas iniciais. Fotos pessoais fora do repositório.

- Pedido novo. Melhorar modelo e recarga do revólver da arena, corrigir o braço torcido durante a animação. Armas tipo pistola, inclusive grampeador, devem ser usadas com uma mão. Permitir duas armas por melhoria e uma classe que já comece com duas. Conferir as duas mãos, recarga, visão externa e rede.
- Descartar a proposta de silhuetas por classe. Começar pela escopeta. Recarga mais rápida para os dois cartuchos e para reposição parcial. Continuar a revisão das armas, mãos, animações e câmeras.
- Priorizar a revisão geral da escopeta e refinar todas as armas existentes antes de expandir o arsenal. Diagnóstico e testes planejados na seção 6 do estudo.
- Estudar e apresentar o plano detalhado antes de implementar. Ver [estudo e propostas](referencias/estudos/NOITE_DOS_OSSOS.md). Referências locais de tiro, recarga e SFX, COD Zombies, Michael’s Zombies, Left 4 Dead 2, CRUEL e Risk of Rain 2.
- Recuperado do resumo antigo, linhas 206 e 220. Escolha antes da partida, ícones e descrições das classes e itens iniciais também nas dicas. Médico revive mais rápido e cura um pouco a cada 3 a 5 minutos. Arma própria, mais munição inicial e reserva. Outras classes com pequeno bônus de dano na sua arma.
- Priorizar rig dos dedos sem atravessamento, todas as armas, corrida, mira, agachamento e movimentos rápidos de câmera, primeira e terceira pessoa no mata-mata e na Noite. Adicionar mais armas e melhorias para a pistola padrão.
- Rever mapas, ondas e economia em dentes. Melhorar o revive. Caído rasteja de barriga para baixo com a pistola e pode ajudar. Pausa maior nas ondas de chefe para avançar no mapa e gerenciar recursos. Valores no estudo ainda são propostas.
- Revisar TODOS os mapas e o balanceamento. O cemitério é o mais próximo do pedido pelas áreas que se liberam. Fazer casa ou mansão grande com escadas e andares superiores que se abrem aos poucos. Impedir que inimigos nasçam dentro da casa. Conferir entradas, progressão, preços, número e força por onda.
77. Casa gigante para defender, 3 ou 4 andares, partes pagas, cemitério ao longe; esqueletos sempre vêm de longe.
78. Tábuas em todos os mapas, dinheiro com barulhinho (hoje só no Engenho). Mapas fechados e mais sombrios.
79. Classes com ícone e descrição; itens iniciais; várias pistolas; mais armas; arma de manivela; arma suprema rara; todos os prêmios.
80. Tipos misturados, chefe melhor, tênis e chapéu em poucos; ondas equilibradas; vida baixa no começo.
81. Escopeta em cone que desmonta o esqueleto; terceira pessoa; recargas variadas.
82. Botão de inspecionar a arma. (vale também no mata-mata)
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
93 e 95. Apenas ideia para o futuro. Área externa grande com corrida cartoon e “grid” (termo do pedido, mecânica a definir). Referências de corrida: Mario Kart e Crash Kart. Estética e movimento inspirados em Bomb Rush Cyberfunk, Jet Set Radio e Go! Go! Hypergrind. Veículos: skate, patins, patinete, bicicleta, kart e motocicleta. Arte, personagens, pistas e sons originais. Não implementar agora.
94. Trello (falta conectar a conta).

## 21. Não entra
Astro Boy, Turma da Mônica e Snufkin (protegidos); música do YouTube ou SoundCloud por link.

Prioridade de 30/12 — conferir mãos, dedos, câmera e animações em todas as armas do salão e dos modos. Melhorar recargas e efeitos sonoros. Para depois, oferecer downloads separados PT e EN e deixar ambos juntos na mesma versão do PC do dono.
31/12 — Inspecionar arma com H em primeira pessoa, sem bloquear tiro ou recarga.
31/12 — Estudar referências históricas de armas de mafiosos para skins originais, preservando encaixes.
31/12 — Corrigir animação do tiro em si mesmo no Pavio, incluir o Pavio na 0.35.4. Estudar skins de máfia e Velho Oeste. Foco atual somente nas armas.
31/12 — Manobras originais e inspeção da frigideira, com giro no ar e volta à mão. Prioridade para eliminar atravessamentos dos dedos e das mãos nas armas.
31/12 — Melhorar pegada de descanso, som e área de acerto da frigideira.
31/12 — Corrigir braço e mão tortos na frigideira. Preservar o limite anatômico do pulso.

31/12 00h24 — A pedido do dono, cópia local de teste do commit a7c9f0c em G:\jogos\POR-CARIA\PorCaria-teste-0354.exe (1.326.370.568 bytes). Inicialização sem janela por 200 quadros e SHA-256 da cópia conferidos. PorCaria.exe original preservado. Menu ainda indica 0.35.3. Nenhuma publicação. Logs em build/local354.
