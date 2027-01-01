# Noite dos Ossos — proposta para revisão antes da implementação

Base 0.35.4. Este documento registra o estudo e as decisões propostas. Nada aqui altera a partida. Valores, nomes novos e tecla de câmera são sugestões para testar.

## 1. O que o dono já definiu

Ver logs/resumo_antigo_ate_0.35.1.md, linhas 200–224. Térreo amplo desde o início, andares pagos, inimigos sempre vindo de fora e de longe, tábuas com recompensa sonora, ondas mistas e dano baixo no começo. Classes antes da partida, com ícones e descrição também nas dicas. Cada uma começa com arma própria e mais munição inicial e máxima para ela. Médico revive mais rápido e recupera parte da vida de alguém a cada 3 a 5 minutos. Outras classes têm um pequeno bônus na sua arma. Apenas o Médico consta pelo nome nessa anotação.

Pedidos novos. Rever todos os mapas, economia em dentes, armas, som, mãos, corrida, agachamento, mira e câmera rápida. Terceira pessoa na Noite e no mata-mata. Caído pode rastejar de barriga para baixo e ajudar com a pistola. Melhorias para a pistola padrão. Pausa especial nas ondas de chefe.

## 2. O que foi observado

- arena_ondas.gd, funções _buraco, _janela e _solta. O jogo primeiro escolhe um ponto de jogador ou ronda. A janela só é tentada em 70% dos casos elegíveis, excluindo rastejantes e inimigos grandes. Se faltam pontos bons, a tentativa de reserva perde o filtro de distância. Essa lógica permite aparições internas.
- O Engenho já tem nove janelas e oito portas, de 750 a 1.250 dentes. Os outros três mapas da seleção de ondas não declaram barricadas nas plantas. A casa atual pertence ao esconde-esconde. Preservar os mapas dos outros modos.
- ondas_regras.gd e arena_ondas.gd. A primeira onda solo tem 6 inimigos. Na quinta, o comum tem 110 de vida e o Rei solo tem 2.420. Na sétima vêm só Canelas. A vida comum cresce 9% por onda após a nona. A onda 35 pode pular o chefe por coincidir com a especial. A pausa atual é de 9 s.
- O teste encaixe_armas, 5 personagens × 9 armas × 15 poses, acusou 16 combinações ruins. Jonento 10, Lola 2, Gata 2, Galinha 2, Jubisco 0. Máximo de 103 mm com Olheiro no Jonento deitado ou rastejando. O teste mede desvio da palma, tremor e interseção da arma com o corpo. Não prova que as falanges estejam livres, nem cobre a câmera local girando depressa. Log local em build/estudoOssos/encaixe.log.
- Revive atual. A interface procura o jogador até 1,9 m do corpo. O dono da sala aceita até 3 m a partir do olho. Uma barra local corre enquanto chegam pedidos a cada 0,25 s e o progresso do dono decai por outro cálculo. O ponto de ajuda usa o corpo caído, mas o retorno usa a posição do personagem. São riscos observados no código, ainda sem reprodução em rede externa.

## 3. Referências e aplicação

Na pasta referencias/videos armas recarregando foram examinadas amostras distribuídas de oito vídeos. Não houve reprodução integral nem escuta crítica em fones. Buckshot ficou fora deste estudo. Os quadros e medições estão em build/estudoOssos. Os tempos indicam o início dos trechos examinados.

| Vídeo | Trecho | Decisão para testar |
|---|---|---|
| Barriers Evolution | 00:55 | Mostrar o vão perdendo e recuperando uma tábua por vez. Ataque visível antes da entrada. |
| Perk-a-Cola | 00:16 | Guardar arma, consumir, confirmar efeito e voltar à mesma pegada. |
| Mystery Box | 00:38 | Separar abertura, sorteio, prêmio visível e retirada. |
| Michael’s Zombies | 00:31 | Movimento claro da mão de apoio com silhueta simples. |
| '83 | 00:21 | Inclinar a arma para dar espaço sem cobrir o centro da tela. |
| Satisfying Reload Animations & Sounds | 01:02 | Escopeta com abertura, ejeção, entrada e fechamento distintos. |
| Battlefield Hardline | 00:37 | Ler recuo, ejeção e retorno. Variações raras ficam opcionais. |
| Reload Super Compilation | 00:58 | Humor ligado à função dos objetos improvisados. |

Medições de energia em blocos de 50 ms. No trecho da escopeta há picos em +0,25, +1,20 e +3,05 s. Isso indica eventos separados, sem identificar sozinho a origem de cada som. Não copiar áudio, mapas ou animações. Fazer revisão auditiva e alinhar quadro e evento antes de produzir os sons definitivos.

- [COD Zombies, Shattered Veil](https://www.callofduty.com/guides/blackops6/zombies/call-of-duty-guides-black-ops-6-round-based-zombies-directed-mode-shattered-veil) e [Liberty Falls](https://www.callofduty.com/guides/blackops6/zombies/call-of-duty-guides-black-ops-6-round-based-zombies-liberty-falls). Usar escolhas entre caminhos, marcos para orientação e atalhos de retorno.
- [Left 4 Dead 2](https://store.steampowered.com/app/550/Left_4_Dead_2/) e [apresentação da Valve sobre o primeiro jogo](https://cdn.cloudflare.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf#page=81). Alternar pressão e recuperação. Usar a situação da equipe para espaçar entradas, mantendo a quantidade anunciada.
- [CRUEL](https://store.steampowered.com/app/2689470/CRUEL/). Inspirar decisões de gastar agora ou guardar para uma melhoria e pequenas rotas de risco.
- [Risk of Rain 2](https://store.steampowered.com/app/632360/Risk_of_Rain_2/). Classes com estilos reconhecíveis e combinações limitadas para evitar bônus multiplicados sem controle.
- [Splice, desenho de som de armas](https://splice.com/blog/design-weapon-sound-video-games/). Separar mecânica, impacto, proximidade, distância e reverberação.

## 4. Ordem proposta

### A. Mãos, câmera e movimento compartilhados

1. Ampliar o teste para medir ponta e segmentos dos dedos contra cabo, gatilho, guarda-mato, carregador e cano em cada quadro. Separar contato normal de atravessamento. Conferir os dois lados em fotos grandes. Guardar a pose original para comparação.
2. Definir encaixes locais por arma e família de mão. Fixar palma e punho direitos na empunhadura. Indicador acompanha o gatilho, polegar contorna o cabo, demais dedos fecham separadamente. A esquerda segue apoio ou peça móvel. Corrigir alcance pelo cotovelo e pela posição da arma sem esticar o braço. Tratar patas e cascos conforme o modelo.
3. Resolver câmera, arma, mãos e cotovelos na mesma atualização. Aplicar balanço e recuo uma única vez. Testar corrida interrompida por mira, disparo e recarga. Olhar de cima a baixo até os limites, inverter rápido e conferir mira desobstruída. Agachar dobrando quadril, joelhos e tornozelos, pés apoiados, sem amassar tronco. Verificar teto ao levantar.
4. Terceira pessoa opcional nos dois modos. Propor tecla configurável após conferir conflitos, pois V e F já acionam a frigideira. Câmera sobre o ombro com colisão. A mira indica o alvo e o cano precisa ter caminho livre até ele. Impedir disparos através de cobertura. Luneta aproxima e retorna à visão anterior. Quem observa vê a mesma ação.
5. Testar todas as armas e modelos em primeira e terceira pessoa, inclusive visão de outro cliente, a 30, 60 e 120 quadros por segundo. Incluir agachamento, salto, corrida, queda, chão e transições. Meta de zero atravessamento visível. Registrar cada exceção antes de expandir o conjunto.

### B. Queda, revive e classes

- Em grupo, controlar a queda até ficar de barriga para baixo. Rastejar para a frente, para trás e de lado com velocidade inicial de teste de 25% da caminhada. Apoiar um antebraço, empunhar a pistola com a outra mão e acompanhar a mira com o tronco. Usar pente e reserva reais, recarga mais lenta, sem arma principal, compras, corrida ou salto. Manter melhorias da pistola. Não ganhar munição ao cair.
- Mostrar tempo restante, distância e nome do socorrista. Propor 35 s para ajudar. Interação por E, mesma distância de 1,9 m para todos e linha livre. Ao começar, combinar posição com quem caiu, parar rastejo e tiro e mostrar mãos ajudando. Cancelar ao afastar, perder contato ou soltar E. Dono calcula tempo real, comunica a barra e paga uma vez. Dois ajudantes não duplicam a velocidade. Se o primeiro sair, outro assume.
- Voltar no ponto seguro junto ao corpo, de joelhos se houver teto, depois levantar com 60% da vida e proteção breve. Preservar munição e dinheiro. Testar escada, canto, parede, queda simultânea e desconexão. Solo continua encerrando com a morte, como no pedido antigo. Sem ninguém capaz de salvar, não obrigar a esperar 35 s.
- Médico proposto com pistola leve, socorro em 1,6 s em vez de 2,4 s, cura ativa de 25 de vida a cada 4 minutos em aliado ferido. Mostrar alcance, alvo e tempo restante. Em solo permitir autocura em vida.
- Outras classes propostas para discussão. Batedor com semiautomática e mobilidade ao mirar. Guarda com escopeta curta e foco na defesa das entradas. Atirador com carabina e foco em alvos distantes. Testar +8% de dano na especialidade e +25% na reserva inicial e máxima da arma própria. Evitar acumular com a Forja sem limite. Todos levam pistola de emergência. Equalizar o valor do equipamento inicial para não dar uma arma cara de graça a uma classe.
- Escolha antes da partida com ícone, descrição, equipamento e habilidade. Repetir nas dicas. Validar no dono e preservar ao reconectar.

### C. Mapas e entradas

Começar por uma planta simples navegável do Engenho. O piloto tem térreo grande, dois caminhos desde o começo, duas escadas que convergem no andar superior, terceiro piso com oficina e quarto piso opcional. O cemitério fica visível de longe. A porta paga deve mudar uma rota, dar acesso a recurso ou abrir uma volta. Não exigir uma compra para sair da primeira sala.

| Tema | Térreo aberto | Expansão e retorno | Rotas externas de ataque |
|---|---|---|---|
| Engenho dos Ossos | Salão, cozinha e varanda | Galeria, oficina e sótão, escada de serviço | Cemitério, canavial e estrada |
| Velho Oeste | Saloon, recepção e estábulo integrado | Hotel e cofre, passarela voltando ao salão | Rua, curral e trilhos |
| Cassino | Jogos, bar e palco | Camarotes e cobertura, escada dos funcionários | Estacionamento, jardim e doca |
| Vila Fantasma | Casarão com biblioteca e refeitório | Quartos e torre, passagem pela sacristia | Névoa da vila, bosque e ruínas |

Todos os inimigos começam em rotas externas fixas e caminham até entradas, sem usar pontos de jogador ou patrulha. Conferir distância de todos os vivos e visibilidade da criação. Se a rota estiver ocupada, adiar a entrada. Reservar portões largos para Rei e Durão e acessos baixos para rastejantes. Validar caminhos antes e depois de cada compra. Nenhum nascimento dentro, nem em sala recém-liberada. Evitar que a última criatura parada bloqueie a próxima onda. Tábuas com animação de retirada e reparo, som de madeira e pagamento separado. Limitar saltos que contornem trancas.

### D. Ondas, chefe e pausas

Primeiro modelo para simulação. Rodadas de 1 a 10 com 8, 10, 12, 14, 16, 18, 20, 22, 24 e 26 inimigos comuns e especiais somados. Multiplicar por 1 + 0,18 por participante adicional, arredondar e limitar a 100. Fixar o grupo no começo da rodada. Comparar humanos e bots porque os bots hoje repõem munição toda onda. Chefes adicionais à contagem. Depois da décima, testar mais dois a cada duas ondas até 40 na base.

| Onda | Hoje solo | Proposta solo | Trio | Vida do comum proposta | Pressão |
|---|---:|---:|---:|---:|---|
| 1 | 6 | 8 | 11 | 30 | Duas entradas, normais |
| 3 | 10 | 12 | 16 | 50 | Um corredor por grupo |
| 5 | 15 | 16 | 22 | 75 | Primeiro Rei com escolta |
| 7 | 20 | 20 | 27 | 95 | Mistura com Canelas |
| 10 | 26 | 26 | 35 | 130 | Rei com segunda ação |

- Com revólver de dano 34, o comum na quinta exigiria 3 acertos de corpo em vez de 4, sem bônus. Décima, 4 em vez de 7. Testar intervalos curtos em grupos, limite simultâneo inicial de 4 no solo e 6 no trio, aumentando gradualmente até o teto atual de 22. Começar com 10 a 12 de dano por golpe normal. Proibir várias explosões ou agarrões impossíveis de evitar ao mesmo tempo.
- Após a décima, testar vida crescendo 4% por rodada até a vigésima e depois crescimento linear. Preferir variar rotas e combinação de inimigos a absorver cada vez mais tiros. Medir tempo sem contato, tiros por abate, dano recebido, quedas e tempo por onda. Se o time estiver caído, espaçar os próximos grupos sem retirar inimigos já presentes.
- Rei a cada quinta, inclusive na 35. Ataque avisado por som e gesto, abertura após errar e ponto fraco. Calibrar para 35–60 s de combate no primeiro encontro com equipamento acessível, verificando também grupos e jogadores sem Forja. Nada de travar a rota obrigatória.
- Propor 12 s entre ondas comuns, 30 s antes do chefe e 45 s após derrotá-lo e limpar a escolta. Sem inimigos novos durante a pausa. Permitir abrir portas, consertar, reabastecer e melhorar a pistola. Cronômetro compartilhado e antecipação se todos os humanos ativos confirmarem. Testar tempo real de ida e volta da oficina.

### E. Dentes e progressão

Hoje são 500 iniciais, 60 por abate no corpo, 130 na cabeça, 150 com frigideira, 10 por acerto sem matar, 100 por socorro, 10 por tábua até 25 por onda e 1.000 pelo Rei para quem finaliza. Munição custa 500, Caixão 950, Forja 3.500. Na primeira onda, só com eliminações de corpo, solo termina com 860. Um trio divide 10 abates e fica com média de 700 por pessoa. A porta de 750 sai inteira do bolso de um jogador. Um médico dedicado ou alguém que perde o golpe final pode ficar atrás.

Proposta para testar, em dentes da própria partida, sem mexer na carteira do salão.

- Manter 500 iniciais. Ao concluir uma onda, pagar a cada participante ativo 30 × a quantidade solo da onda. Cada eliminação rende mais 30 para dividir entre quem participou do dano e do apoio. Bônus de precisão de 20 e de frigideira de 30, sem pagar repetidamente por tiros fracos. Rei paga 250 por participante, sem prêmio exclusivo ao último tiro. Testar 100 por socorro real, 10 por tábua até 20 por onda e bloquear repetição artificial. Não duplicar os pagamentos fixos com o prêmio Dobro.
- Fundo de portas independente, compartilhado, com 25 × a quantidade solo ao fim da onda. Assim há 450 após a segunda e 750 após a terceira. Aceitar complemento voluntário com dentes pessoais. Mostrar preço, falta e quem pagou. Validar compra uma vez no dono inclusive com dois cliques simultâneos. Não cobrar duas vezes ao reconectar.
- Preços de teste. Reposição parcial 150, completa 400, primeira passagem 750, atalhos 500, andares seguintes 1.000 e 1.250. Caixão 950. Forja 3.500. Regular recompensas gratuitas de munição e o preço de repetir uma arma. Impedir compra sem benefício. Preservar saldo em reconexão e limitar bônus de entrada tardia a uma vez.

| Ao concluir | Solo | Média no trio | Média com 6 | Média com 12 | Fundo acumulado sem compras |
|---|---:|---:|---:|---:|---:|
| 1 | 980 | 850 | 815 | 800 | 200 |
| 2 | 1.580 | 1.290 | 1.210 | 1.175 | 450 |
| 3 | 2.300 | 1.810 | 1.685 | 1.625 | 750 |
| 5 | 4.350 | 3.370 | 3.120 | 3.000 | 1.500 |
| 10 | 11.200 | 8.410 | 7.715 | 7.373 | 4.250 |

Contas teóricas sem gastos, sem bônus de precisão, socorro ou tábuas, com participação igual e os chefes pagos. Não são resultados de partidas. Exemplo de trio na onda 5, cada um gastando 600 na pistola e 400 em munição, sobra em média 2.370. Em solo sobram 3.350. Medir também o saldo de quem ganha menos. A meta é chegar ao primeiro chefe com arma viável, abrir uma rota até a terceira onda e ter uma escolha real entre melhorar a arma e guardar para a Forja.

### F. Armas, animação e som

- Pistola padrão sempre útil. Primeiro aprimoramento por 600, escolher reserva maior ou recarga mais rápida. Segundo por 1.200, escolher precisão ou dano moderado. Mostrar antes/depois, manter ao cair, eliminar acúmulo infinito e testar a combinação com poções e Forja. Queda não recarrega o pente automaticamente.
- Primeiro lote proposto com pistola semiautomática, carabina de alavanca e pistola de cola para atrasar grupos. Depois arma de manivela, furadeira, secador e rolo de fita. Arma suprema original rara do Caixão, com munição limitada. Nomes e visuais próprios. Testar uma por vez e preservar o equilíbrio separado do mata-mata.
- Rever revólver, Costureira, escopeta, Lenhador, Olheiro, torradeira, grampeador, batedeira, frigideira e arremesso. Separar equipar, repouso, corrida, mira, tiro, recuperação, recarga vazia e parcial, interrupção, inspeção e truque. Manter os marcos já existentes de arena_arma.gd. Variar recargas sem alterar o tempo competitivo. Escopeta já lança nove projéteis. Conferir distribuição em cone e impacto que desmonta ossos de perto.
- Som original por arma. Separar disparo seco, mecanismo, corpo grave, reflexo do ambiente e impacto no material. Recarga por contato de peça. Sons locais próximos e externos posicionados no mundo, sem tocar em dobro. Reduzir repetição em rajadas, proteger voz, pistas dos especiais e aviso de socorro. Medir sincronismo em câmera lenta e ouvir em fones e caixas.

## 5. Entrega e limites do estudo

Antes de mudar o jogo, apresentar este plano ao dono. Aprofundar plantas, regras e prêmios do Michael’s Zombies e COD Zombies, conferir as wikis solicitadas e ouvir os trechos-chave integralmente antes de fechar mapas ou áudio. A pesquisa atual é parcial. Testar primeiro uma arma e uma sala simples em ambas as câmeras. Depois provar uma partida de dez ondas no Engenho. Só então replicar nos outros mapas. Em cada lote, fotos grandes, comparação antes/depois, testes de regras, cenas e rede, registro de defeitos e commit separado. Não editar nem republicar a 0.35.4 nesta etapa.

## 6. Prioridade nova — revisão da escopeta e das armas atuais

O dono relatou que a escopeta está ruim no geral. Usá-la como primeira arma de teste da etapa A, antes de acrescentar modelos. Nenhuma mudança de jogo nesta revisão do plano.

### Diagnóstico da arena

- arena_armas.gd, arena_jogador.gd e arena_main.gd. Dois cartuchos, intervalo de 0,42 s, recarga de 2,3 s. Já existem nove projéteis de dano 13, um no centro e oito aleatórios. Abertura de 5,5° ou 4° mirando, ampliada por movimento, salto e tiros anteriores. A mira precisa mostrar a dispersão efetiva.
- arena_regras.gd, dano_de. Até 9 m cada projétil ainda vale 13 no corpo. Aos 18 m cai para 6,5 e daí continua em 6,5. O projétil central segue a mira mesmo de longe. Verificar se o alcance prático faz sentido por modo. Os 117 possíveis a curta distância dependem de acertar os nove, sem bônus.
- Simulação geométrica de 10.000 disparos por cenário com o padrão do código, semente 35. Alvo retangular de 45 × 75 cm, centrado, parado, sem recuo acumulado, obstáculos, cabeça ou bônus. Média de acertos em 9, sem mirar e mirando respectivamente. 2 m = 9 e 9. 4 m = 6,56 e 8,20. 6 m = 3,58 e 5,87. 9 m = 2,17 e 3,18. A 4 m, oito ou mais acertos ocorreram em 24,67% e 81,02% dos disparos. É uma estimativa para comparar dispersão, não uma partida nem uma medida da chance de matar um personagem.
- A recarga normal em arena_arma.gd remove e repõe dois cartuchos mesmo quando arena_jogador.gd permite começar com um intacto. Verificar animação e contagem de munição separadamente. A detecção local parte da câmera e o efeito visual parte do cano. Testar o caso de uma cobertura baixa entre eles.

### O que testar e ajustar

1. Registrar uma referência por disparo com marca dos nove impactos, alvo e região atingida, dano confirmado, munição e tempo. Comparar a 1, 2, 4, 6, 9, 12 e 18 m, com um e vários alvos, escada, batente, vidro e cobertura. Repetir parado, correndo, agachado, em giro rápido e com atraso de rede.
2. Comparar o padrão atual com uma distribuição por setores, com pequena variação em cada setor para evitar grandes vazios. Testar a queda de dano e a abertura separadamente. Objetivo de consistência no centro de perto e vantagem das outras armas de longe. Conferir no mata-mata e na Noite separadamente. Não aumentar dano global para compensar falhas de detecção.
3. Conservar o cartucho intacto na recarga parcial. Animar um ou dois estojos, mão de apoio, fechamento e retorno da mira. Conferir reserva final de um, cancelamento, troca, queda, retomada e visão remota. Som de cada ação só quando ocorre, disparo único por cartucho e impactos separados sem som nove vezes mais alto.
4. Rever a coronha no ombro, indicador, mão de apoio, elevação e retorno. Impacto proporcional à distância e aos acertos, desmontagem de esqueleto em abate próximo. No salão conferir o sistema separado arma_mao.gd. Preservar as regras próprias do Pavio Curto.
5. Revisar o restante por função. Revólver com tambor coerente e primeiro tiro preciso. Costureira com rajadas legíveis. Lenhador com recuperação de mira previsível. Olheiro com luneta e transição sem atravessar o corpo. Torradeira com ejeção clara. Grampeador com alimentação sincronizada. Batedeira com som contínuo sem sobreposição. Frigideira com contato só no arco do golpe. Abacaxi com passagem da mão para o lançamento sem salto.
6. Critérios de conclusão. Nenhum cartucho perdido ou duplicado entre animação e saldo. Conferir impactos visíveis e dano aceito pelo dono da sala, sem atravessar cobertura. Zero interseção visível nas poses aprovadas. Repetir as 675 combinações e ampliar para os demais personagens. Mostrar gravações e tabela antes/depois, incluindo recargas e falhas restantes.

## 7. Classes de tamanhos diferentes — estudo de Team Fortress 2

A [Valve, figura 2](https://steamcdn-a.akamaihd.net/apps/valve/2007/NPAR07_IllustrativeRenderingInTeamFortress2.pdf#page=2) compara os nove personagens coloridos com os contornos em preto. O objetivo é reconhecer a função à distância. A [comparação de atributos das nove classes](https://games.gg/team-fortress-2/guides/team-fortress-2-characters-all-9-classes-real-names-roles/) mostra que mobilidade, resistência e papel também variam. Um [teste comunitário de projéteis](https://www.youtube.com/watch?v=1wGcNzFd3as) ilustra a diferença entre o volume usado por certos projéteis e o acerto de tiros instantâneos. Não assumir que todos os ataques em TF2 usam a mesma geometria.

| Referência | Aplicação original proposta |
|---|---|
| Scout e Heavy | Batedor com passada rápida e conjunto leve. Guarda com ombros protegidos, arma baixa e passada firme. |
| Medic e Engineer | Médico reconhecível pela bolsa lateral e postura de socorro. Testar Mecânico com cinto de ferramentas, reparos e pistola de cola. |
| Soldier e Demoman | Explorar controle de entradas e impacto em grupo como especializações, evitando começar com duas classes que fazem o mesmo. |
| Sniper e Spy | Atirador com postura de precisão. Aproveitar discrição e marcação de ameaças no Batedor. Não depender de disfarce contra a IA. |
| Pyro | Controle de corredor com ferramenta de curto alcance, som e efeito identificáveis, sem tapar a visão dos aliados. |

### Aplicação no POR-CARIA

Manter espécie e classe independentes. Um bicho pequeno pode ser Guarda e um grande pode ser Médico. Preservar a anatomia escolhida. Criar variação aparente de tamanho pela largura do equipamento, postura, posição da arma e marcha. Não dar bônus escondido por espécie. Se a diferença continuar insuficiente, fazer prévias com escala uniforme apenas na Noite antes de mudar colisões. No mata-mata, manter o equilíbrio competitivo separado.

Hoje arena_alvo.gd usa cinco cápsulas que seguem os ossos, com raios comuns. As pernas compartilham uma cápsula. arena_jogador.gd parte de olho a 1,1 e raio de movimento 0,25. Separar o espaço para passar em portas, a altura dos olhos, o encaixe das mãos e as zonas de dano. Testar cabeça, tronco, braços e pernas de cada porte em pé, agachado, deitado e durante o socorro. Mochila, chapéu, capa e cauda não devem contar como dano de corpo. Verificar tiro entre as pernas, canto de parede, cobertura baixa e visada sobre o ombro. Não alongar dedos ou braços para compensar diferença de tamanho.

Primeiro comparar Batedor, Guarda e Médico em três portes, de frente, lado e costas, em silhueta e com roupas personalizadas a 5, 15 e 25 m. Conferir em movimento e com pouca luz. Validar com armas trocadas, para que o papel continue legível sem depender só da arma. Se classes ficarem parecidas, ajustar primeiro o contorno e o gesto. Somente depois escolher quais entram na primeira versão.
