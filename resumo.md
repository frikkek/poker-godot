# Resumo do projeto — Poker (Godot)

_Última atualização: 2026-12-28_

## Estado atual
Jogável sozinho contra 7 bots. Abra `poker/project.godot` no Godot 4.8 e aperte F5.
- **Menu inicial**: nome do jogador, Jogar contra bots, Hospedar/Entrar (em breve), Opções, Sair.
- **Opções** (salvas em `user://settings.cfg`): volumes (geral, música, efeitos, voz), modo de tela e tamanho da janela, sensibilidade do mouse e inverter Y, **desenhar rosto** do boneco, skin das cartas (clássica/preta neon) e cor do verso (vermelho/azul).
- **Mesa 3D**: você vê pelos olhos do seu boneco (cadeira 0); botão direito + mouse vira a cabeça. Bots viram a cabeça para quem está jogando. Rostos desenhados num quadrado transparente na frente da cabeça.
- **Cartas na mão**: cada jogador segura as cartas em leque; animação do monte até a mão; no showdown as cartas descem abertas para a mesa; quem desiste devolve ao monte.
- **Fluxo da mão completo** (PDF seções 3–8): button, blinds, heads-up, ordem de ação, check/bet/call/raise/fold/all-in, aumento mínimo, all-in curto não reabre, side pots, split pot com ficha ímpar à esquerda do button.
- Fichas 3D com as cores da referência, pote no meio, botão do dealer, placas com nome/fichas/ação.
- **Tema visual**: fundo quase preto, dourado de destaque, fonte Bahnschrift na interface e Georgia itálico nos títulos (fontes do Windows).
- **Testes**: 23 do avaliador + 37 da mesa (incluindo 2000 mãos aleatórias sem perder ficha) — todos passando.

## 0.28.0 (2026-12-28)
- **Esconde-esconde** (`arena_esconde.gd`): terceiro modo da cripta, nos mapas do mata-mata e dentro da própria casa (`arena_mapa_casa.gd` + `casa_casco.gd`). Quem se esconde vira objeto do cenário; quem é achado passa a procurar.
- **Bar-restaurante** (`garcons.gd`, `ui/cardapio.gd`): quatro mesas de toalha vermelha no salão, cardápio de 12 itens no F, dois bichos de garçom que anotam, buscam e servem. O que chega é uma coisa de verdade (`coisas.gd`).
- **Discoteca** (`discoteca.gd`): Toca do Grave, no porão da sala dos fundos. Luzes que seguem a música, DJ, telão, fumaça, bar e sofás; música, luzes e fumaça iguais para todos. Músicas do Kevin MacLeod (CC BY) ou a pasta `musicas/disco`.
- **Noite dos Ossos**: Engenho dos Ossos, mapa próprio com portas pagas com dentes, e recorde da turma por mapa.
- Vidro das bebidas deixa ver o líquido. Rede: PROTOCOL 16.

## 0.27.0 (2026-12-28)
- **Levantar no meio da partida** (`levanta.gd`): T sai da cadeira, anda, pega bebida no carrinho, põe no porta-copo; a cadeira fica guardada e há aviso da vez. Vale em todas as mesas menos Pavio Curto e sinuca. PROTOCOL 15.
- **Dois bichos novos** (26 no total): Zé Pinhão (esquilo, serra de Lages) e Duda Nevasca (leopardo-das-neves, de Belém), com roupa, pose, falas, vozes e conversas.
- **Canais na TV** (`tv_canais.gd`, `assets/tv`): 10 curtas mudos em domínio público em 3 canais, em ciclo igual para todos; controle ao lado do sofá.
- Mesa do Donos da Praça redonda; bigode que segue o rosto; taco parado na vez certa; aviso "ÚLTIMA CARTA!" no canto.
- Esconde-esconde já começado (`arena_esconde.gd`), com o botão escondido até ficar pronto.

## 0.26.0 (2026-12-28): Noite dos Ossos
- Segundo modo da cripta: até 12 juntos contra ondas de esqueletos nos três mapas do mata-mata. 7 tipos (Osso, Meio-osso, Canela, Cozinheiro, Pavio, Durão e Rei dos Ossos), ossos desenhados todos juntos (MultiMesh) e corpo sem animação gravada.
- Dentes de ouro compram armas, munição, 4 bebidas, Caixão da sorte e Forja; prêmios no chão; socorro segurando E; bichos ajudam.
- Rede: PROTOCOL 14 (esqueletos no pacote de posições).
- Ideia para depois: esconde-esconde de objetos nos mapas do mata-mata e no salão.

## 0.25.0 (2026-12-28)
- Pés firmes: a passada segue a velocidade de verdade (andar, correr, de lado, de costas e pular) e sentar, levantar e deitar deslizam em vez de pular.
- Bichos do salão não nascem nem ficam presos dentro dos móveis.
- 168 sons gravados (CC0): passos por piso, armas, frigideira, vidro, moedas, mordida.
- Testes novos: passo_teste, esbarra_teste. Começado para a 0.26: Noite dos Ossos (ondas de esqueletos na arena).

## Estrutura
- `poker/scripts/poker/` — `cards.gd`, `deck.gd`, `hand_evaluator.gd`, `table.gd` (regras da mesa), `bot.gd`, `card_art.gd` (verso gerado por código).
- `poker/scripts/main.gd` — cena da mesa (montada por código).
- `poker/scripts/settings.gd` — autoload `Settings`.
- `poker/scripts/ui/` — `main_menu.gd`, `options_menu.gd`, `face_editor.gd`, `ui_theme.gd`.
- `poker/scenes/` — `menu.tscn` (inicial), `main.tscn` (mesa).
- `poker/tests/` — `run_tests.gd`, `run_table_tests.gd`.
- `prints/` — prints de como o jogo está ficando.

## Decisões
- Godot 4.8, GDScript, Forward+. 3D em primeira pessoa, bonecos palito, sala simples (foco na mesa).
- Cartas: frente clássica creme; verso vermelho/azul com padrão próprio; skin preta neon.
- Texas Hold'em No-Limit, fichas fictícias, blinds 5/10, 1000 fichas iniciais.
- Multiplayer: host autoritativo; amigos via rede virtual (Tailscale/ZeroTier/Radmin).
- Voz por proximidade: usar o áudio 3D nativo do Godot + captura de microfone (sem FMOD).
- O repositório VAMOS (assistente de poker com IA para navegador, Python/TypeScript, MIT) não tem nada de Godot; não usado.

## Pendente de decisão
- 12 jogadores: duas mesas ou 10 jogando + espectadores (mesa atual: 8 lugares).
- Fonte própria baixada (licença livre OFL) para substituir as fontes do Windows — precisa de ok para baixar.
- Publicar builds no GitHub (repositório + Releases).

## Próximos passos
1. Multiplayer: hospedar/entrar (host + clientes), sincronizar mesa, cabeças e rostos.
2. Sons (cartas, fichas) e música; depois voz por proximidade.
3. Arte das cartas (figuras J/Q/K) e melhorias visuais.
4. Futuro: jukebox; outros jogos de mesa (ver memória "super jogo").

## Atualização 2026-12-13 (tarde)
- **Jogável:** menu → "Jogar contra bots" (7 bots), "Hospedar mesa" (amigos entram pelo IP, porta 7777, + bots) ou "Entrar" com o IP.
- Skins de baralho: Clássica ilustrada, Padrão, Cartoon (recortadas das referências), Preta neon. Fichas 5/10/20/50/100/200 com a arte da referência.
- Estética: clima de bar escuro com lâmpada (inspirado em Buckshot Roulette), render retrô PS1/N64/Dreamcast (pixels 3x + pontilhado, ajustável em Opções); interface "suculenta" inspirada em Balatro. Sempre visual original.
- Próximos: sons, testar com amigos via Tailscale/Radmin, GitHub (repo privado + Releases), ajustes de visual (mãos segurando cartas, fichas melhores).

- **Entrar com amigos (Radmin):** todos na mesma rede do Radmin; um clica Hospedar mesa (Permitir no firewall); os outros veem a mesa na lista do menu e clicam. Portas: 7777 (jogo) e 7778 (lista de salas).
- Gameplay: sons, relógio de 30 s, atalhos de teclado, faixa de vitória.

## GitHub e .exe (2026-12-13)
- Repositório privado: https://github.com/frikkek/poker-godot (branch main).
- Gerar o .exe: `Godot_v4.8-stable_win64_console.exe --headless --path poker --export-release "Windows" G:/jogos/GODOT/build/novo/PorCaria.exe` (template em build/templates, fora do git).
- Publicar versão: `tools\publicar_versao.ps1 X.Y.Z "notas"` — só `PorCaria.exe` + `SHA256SUMS.txt` (desde 26/12 sem a cópia PokerDosAmigos.exe; quem tem a 0.12.0 ou anterior baixa pelo navegador).

## 2026-12-14 — Mesa jogável de novo (interface nova)
- **Bandeja embaixo da tela** com as cartas grandes em 2D: "Sua mão" (2 cartas + nome da jogada), "Mesa" (5 espaços) e a área de jogadas.
- Botões só aparecem na sua vez, coloridos: Desistir (cinza), Pagar/Mesa (azul), Apostar/Aumentar (verde), All-in (vermelho); atalhos F/C/R/A no nome. Barra de valor dourada + botões **½ Pote** e **Pote**.
- Fora da sua vez aparece "Vez de Fulano..."; com a mão acabada, "Próxima mão ▶ (contagem)".
- Canto esquerdo: Mão/rodada, **Pote** grande, suas fichas. Canto direito: Abrir sala/Copiar IP/+Bot, Opções, Sair e o histórico.
- **Bots mais lentos**: pensam 1,7–2,9 s (aleatório) e esperam +1,5 s quando abre flop/turn/river. Próxima mão sozinha em 9 s.
- Cartas da mesa em 3D 1,7× maiores; cartas do showdown maiores; baralho afastado; pilhas de fichas sem número (o número fica na placa do jogador).
- **Imagem nítida**: pixelado retrô desligado por padrão (opção continua nas Opções); o 3D agora é desenhado na resolução real do monitor (antes ficava esticado de 1280×720). Interface escala com a janela (stretch canvas_items).
- Luz da lâmpada mais fraca (cartas não estouram), paredes com arandelas de luz quente.
- Teste de print: `-- --shot arquivo.png --myturn --size 1920x1080`.
## 2026-12-14 (tarde) — Clube dos bichos cartoon (inspiração: jogos de poker com personagens que conversam)
- **5 bichos originais** (`scripts/characters.gd`): Vó Cida (tartaruga, cautelosa), Juca Guaxinim (blefador), Prof. Coruja (calculista), Bento Buldogue (paga tudo), Madame Felina (gata cartomante). Cada um tem cores, acessórios, voz (tom do "blá-blá"), estilo de jogo próprio no bot e falas em português.
- **Bonecos toon** (`scripts/toon.gd`): feitos de formas simples, sombreado toon + contorno preto, luvas brancas, olhos grandes. Física de desenho: respiram, piscam, pulam e esticam ao apostar, olhos saltam e queixo cai no all-in de alguém, murcham com gota de suor ao desistir, comemoram com confete, soltam fumaça pelas orelhas ao perder, estrelinhas girando + "puf" quando quebram.
- **Balões de fala** em cima da cabeça, com som de "blá" e boca mexendo. Opção "Conversa dos bichos": Calados / Normal / Tagarelas. Funciona também para os amigos (o host manda as falas pela rede).
- Câmera um pouco atrás da sua cabeça para enxergar os 5 bichos inteiros.
- **Torneio (modo solo)**: blinds sobem a cada 5 mãos; bicho que quebra sai da mesa; se foi você que quebrou ele, ganha o item que ele apostou (troféu). Fim: "Campeão do clube!" ou "Você quebrou!", com Novo torneio/Menu.
- **Desbloqueios**: cada torneio vencido libera uma cor de mesa (Opções → Cor da mesa). Menu tem botão **Troféus**.
- Com amigos (Abrir sala / Hospedar) continua jogo livre: quem quebra ganha fichas de novo; "+ Bot" senta o próximo bicho.
- Testes de print: `--say` (balões), `--pose shock|win|lose|allin|fold|bust [segundos]`, `--end win|lose`.
## 2026-12-14 (noite) — Dominó, vitória com mortal e botão de atualizar (versão 0.3.0)
- **Menu "Clube dos Bichos"**: Poker contra os bichos, Hospedar poker, Dominó contra bichos, Hospedar dominó. Quem hospeda escolhe o jogo; a lista de salas mostra "Poker de X" ou "Dominó de X" (n/4). O amigo entra e cai direto no jogo certo (o host manda o jogo no "welcome").
- **Dominó** (`scripts/domino/`): `domino_game.gd` (regras, sem desenho), `domino_art.gd` (peças desenhadas por código), `domino_main.gd` (cena). Mesa **quadrada** 3D com 4 cadeiras, bichos toon, 2 a 4 jogadores (amigos e/ou bichos; "+ Bicho"/"− Bicho" no saguão).
  - Regras: 28 peças, 7 cada; com 2–3 sobra monte para comprar; começa a maior carroça (depois quem ganhou); quem bate soma os pontos da mão dos outros; trancou → ganha quem tem menos pontos (empate ninguém pontua); partida até 50.
  - Peças na mesa em zigue-zague a partir da primeira (carroça atravessada). Sua mão na bandeja de baixo: as que encaixam acendem; se encaixa nas duas pontas, escolhe "◀ Ponta x" / "Ponta y ▶". Comprar/Passar aparecem só quando precisa.
  - Amigo que sai no meio da partida: um bicho assume as peças dele. Entrar com a partida rolando é recusado.
  - Testes: `tests/run_domino_tests.gd` (16, incluindo 300 partidas de bots).
- **Vitória**: o bicho que ganha sobe na mesa, esbugalha os olhos, dá um mortal para trás, solta confete e volta para a cadeira (poker e dominó).
- **Botão de atualizar** (`scripts/updater.gd`, igual ao HandDump): procura no GitHub Releases, baixa o PokerDosAmigos.exe, confere o SHA-256 com o SHA256SUMS.txt da Release, renomeia o .exe atual para .old.exe, põe o novo, reabre (o novo apaga o .old). Publicar: `tools\publicar_versao.ps1 0.3.1 "notas"`.
  - **Pendente**: o repositório `frikkek/poker-godot` é privado; a API do GitHub não deixa o jogo ver as Releases sem token. Precisa tornar o repositório público ou criar um repositório público só para as versões (decisão do usuário).
## LISTA DE PEDIDOS (2026-12-14, em etapas — riscar ao terminar)
**Etapa 1 (v0.4.0)**: voz consertada (dominó sem voz + mic sensível + teste "ouvir minha voz") ✔; jukebox lendo `musicas/` ✔; rede detectada + procura por pergunta (passa firewall) ✔; câmera acima da cabeça + 3ª pessoa girando (V) ✔; poker sem barra de baixo, RODADA no topo ✔; nome POR-CARIA; bichos novos: Ziriguidum (leão rei original), Jonento (hipopótamo gordinho), Jubisco (bicho laranja original c/ fedora e cigarro, inspirado no jeitão do Crash sem copiar), sapo DJ de fone (verde, olhos vermelhos); animação própria de cada bicho (comemorar/perder/susto); vozes dos bichos picotando `sons/fala.mp3` (fora do repo) com tom por bicho; sons menos estourados/spammados; termos do poker em inglês; regras conferidas com os manuais (regras-poker.pdf, poquer_texas_holdem_manual_table_games.pdf); no fim da mão mostrar mão do vencedor + mesa; colinha de combinações; trocar personagem e rosto dentro do jogo; desfazer/refazer no editor de rosto; olhos estilo emoji (desenho próprio); tela de personalização com boneco 3D girando + skins de carta + chapéus (cartola, boné, chapéu, touca...).
**Etapa 2 (v0.5)**: lobby andável (host abre o lobby, as mesas ficam dentro), 1ª/3ª pessoa, braços estilo Big Walk (Q/E + cliques), roda de emotes segurando B (em movimento), teclas configuráveis, itens arremessáveis que derrubam (ragdoll: debate no chão e levanta devagar), cenário: bar com bebidas, cortinas vermelhas, piso chevron, poltronas, estátua, luminárias; luz volumétrica + sombras suaves + fundo mais escuro; feltro com textura; jukebox mais detalhada (refs em referencias/privado/imagens).
**Etapa 3 (v0.6)**: sinuca 3D (regras de bilhar/8-ball, 1x1 ou 2x2, boneco segura o taco), roleta, blackjack, jogo de cartas de cores estilo UNO até 8 (nome e arte próprios; regras do manual bd-manual-uno.pdf).
**Etapa 4 (v0.7)**: idiomas PT/EN — 3 seletores: interface, termos dos jogos, fala dos bots.
## v0.4.0 (2026-12-14) — Etapa 1 concluída
- Nome do jogo: **POR-CARIA** (o arquivo baixado continua PokerDosAmigos.exe por causa do atualizador).
- Bichos novos: King Ziriguidum (leão), Jonento (hipopótamo), Jubisco (fedora e cigarro), DJ Coaxo (sapo verde-limão com olhos vermelhos e mãos laranja). Cada bicho tem animação própria de perder e de susto, e um truque diferente na mesa quando ganha.
- Vozes dos bots: pedaços de `sons/fala.mp3` (ao lado do exe; fora do GitHub) com o tom de cada bicho. Sem o arquivo, usa bipes. Falas com intervalo mínimo e sons mais baixos.
- Cartas HD próprias (tools/gerar_cartas.py): Clássico, 4 cores, Preto neon.
- Filtro PS1 removido: imagem nítida com antisserrilhado (só o low poly).
- HUD estilo referência: faixa de jogadores no topo (jogada em pílula, 5 cartas e mão no showdown), faixa de madeira com o POT, cartas grandes; botões dentro de "☰ Menu"; histórico (L) escondido.
- Personalização (menu e jogo): boneco em pé girando, fotos 3x4, chapéus (cartola, boné, chapéu, touca, coroa, festa), rosto e cartas. A troca aparece na hora para todos (rpc _look_up).
- Editor de rosto: Desfazer/Refazer (Ctrl+Z / Ctrl+Y) e olhos de emoji (desenho próprio).

## Próximo: Etapa 2
Lobby para andar (o host abre e as mesas ficam dentro), 1ª/3ª pessoa, braços (Q/E + cliques), roda de emotes (B), keybinds, itens arremessáveis com ragdoll, cenário (bar, cortinas, piso chevron, poltronas, estátua, luz volumétrica, feltro), jukebox detalhada. Depois a Etapa 3: sinuca, roleta, blackjack e UNO próprio.
## v0.4.1 (2026-12-14) — lobby
- Lobby para andar (menu → "Entrar no lobby"): salão com móveis feitos no **Blender** (tools/blender_modelos.py → poker/assets/models/*.glb; rodar: `blender.exe -b --factory-startup -P tools/blender_modelos.py`, Blender em G:\SteamLibrary\steamapps\common\Blender): mesas, cadeiras estofadas, poltronas capitonê, balcão acolchoado, banquetas, luminárias, lustre de cristal, pendentes verdes, vasos, estátua de leão e cortinas de pano com bandô. Jukebox refeita (CSG arredondado, tubos curvos, cúpula, alto-falante em leque). Feixe de luz volumétrico (FogVolume em cone) sobre as mesas.
- Bichos andando pelo lobby (lobby_npc.gd) com animação de andar, olhar em volta e emotes.
- Bonecos em pé com braços e pernas em pivôs: andar balançando, braços Big Walk (Q/E levanta, + clique do mesmo lado abre), roda de emotes segurando B (8 emotes).
- Garrafas: F no bar pega, clique arremessa; acertou → ragdoll (RigidBody), se debate e levanta devagar; vidro quebra com som e cacos.
- F entra na mesa (E virou braço direito). Controles só no painel do Esc.
- Falta: lobby em rede (ver os amigos andando), keybinds configuráveis.
## v0.4.2 (2026-12-14)
- Corpo novo e simples para todos (tools/blender_corpo.py → assets/models/corpo_*.glb): tronco liso camisa/calça, braços e pernas de tubo com cotovelo e joelho que dobram ao andar, mão de bolinha, pé redondo. A cor de cada material vem do personagem (toon.gd _part).
- Salão: luz das mesas macia (ângulo maior, borda suave, sombra em penumbra, luz de preenchimento embaixo da mesa, neblina mais fraca).

## v0.5.0 (2026-12-14) — mundo
- Menu simplificado: só "Criar mundo" + lista de mundos na rede + IP. Criar mundo = hospedar o lobby (Net.start_group("lobby")); amigos entram e andam juntos.
- Lobby em rede (net.gd: lobby_send/_lb_up, lobby_broadcast/_lb_down 15x/s, roster, eventos "throw"/"knock"/"table"/"ready"). Bichos simulados no host; clientes têm fantoches (lobby_npc.puppet). Garrafas simuladas em cada PC; queda dos bichos decidida pelo host. Amigos na camada 4 (não se empurram).
- F na mesa (qualquer um) → host leva todo mundo: Net.start_group(jogo) avisa (_go), fecha e reabre; clientes reconectam sozinhos no mesmo IP. Host saindo da mesa volta todos ao lobby.
- Voz no mundo (som 3D da cabeça do amigo) + indicador do microfone no canto. Na mesa já existia. Dominó ainda sem voz.
- Tela cheia sem borda por padrão (F11 / Alt+Enter alterna); chave salva "window_mode2".
- Jukebox: continua a música entre cenas, unit_size 25 (ouve na sala toda), cache do mp3.
- Bonecos em pé chibi (toon.CHIBI 0.7: tronco/membros curtos); sentados iguais.
- Testar: host "-- --world-auto" + cliente "-- --join-auto 127.0.0.1 [--ask-table]"; "--fake-voice --voice-log" mede a voz.

## O que falta (pedidos do usuário, 2026-12-14)
1. Teclas configuráveis (keybinds) e mais cenários (etapa 2).
2. Jogos novos (etapa 3): blackjack, roleta, jogo de cartas próprio estilo UNO (até 8), sinuca 3D (bola 8, 1x1 ou 2x2, boneco segurando o taco).
3. Idiomas PT/EN com 3 seletores (etapa 4).
4. Mais de 10 pessoas: duas mesas ou espectadores (decisão pendente).
5. Testar mundo + voz pelo Radmin com um amigo de verdade (só testado no mesmo PC). Voz do dominó já existia no código; teste automático não conclusivo.
6. Detalhes do mundo: rosto desenhado (boneco "Você") não aparece para os amigos no salão; garrafada no amigo só dá susto (sem ragdoll de jogador); bonecos sentados não estão chibi.

## v0.6.0 (2026-12-14) — Blackjack
- scripts/blackjack/blackjack_game.gd (regras: 4 baralhos, banca para em 17, BJ 3:2, dobrar, sem split; empréstimo de 500 se quebrar) + tests/run_blackjack_tests.gd (22 testes).
- scenes/blackjack.tscn + blackjack_main.gd: mesa oval, 5 lugares em arco, banca = King Ziriguidum em pé; apostas +10/+25/+50/+100; H/S/D; host/cliente/solo igual ao dominó. Print: "res://scenes/blackjack.tscn -- --shot f.png --deal [--third]".
- Salão: mesa de blackjack em (-4.5, 4.6) com a banca em pé; Net.SCENES tem "blackjack".
- Olhos: pupilas (nó "pupil" dentro de cada olho) seguem a câmera de quem está jogando; olhadinhas aleatórias quando a câmera está atrás. No salão os bichos viram a cabeça para você quando chega perto.
- Próximos jogos: roleta (lugar reservado em (4.5, 4.6)), cartas tipo UNO, sinuca.

## v0.6.1 (2026-12-14) — correções
- Mouse sumindo: toda troca de cena (Net._go/start_group/menu) e o _ready de cada mesa soltam o mouse (o salão prende).
- Sinais presos: funções anônimas ligadas a Net/Settings continuavam rodando após trocar de cena (erros "Lambda capture freed", telas trocando sozinhas). Agora usam Net.hook(self, sinal, func) e Net.after(self, segs, func) (Timer filho que morre junto).
- Bonecos em pé: cabeça encostada no tronco (head y = 0.6*CHIBI-0.05).
- Salão: tudo construído vai para o nó "Cenario" com escala SET=0.8 (proporcional aos chibis); EYE 1.05; nomes a 1.45 m.
- Ragdoll do jogador: garrafada em mim → _knock_me (cai, 3ª pessoa por 3 s) e evento "pknock" para os amigos verem. Teste: lobby "--hitme".
- Música: mp3 lido em thread (WorkerThreadPool) — não trava mais ao trocar de cena.
- Áudio: Settings.apply não reinicia mais o dispositivo de som nem a janela se nada mudou (dava estalo ao mexer em volume).
- Interface: tema do jogo vale em todas as telas (ThemeDB default); painel vazio do dominó some.
- Opção nova: Qualidade (Baixa/Média/Alta) — sombras, neblina volumétrica, SSAO, escala 3D.

## v0.7.0 (2026-12-14) — Roleta
- scripts/roulette/roulette_game.gd: roleta europeia (0-36), apostas número 35x, dúzia/coluna 2x, cor/par/ímpar/metades 1x; todos apostam e clicam Pronto → gira. tests/run_roulette_tests.gd (24 testes).
- scenes/roulette.tscn + roulette_main.gd: mesa oval, roda 3D com 37 casas girando e bolinha (resultado só aparece quando a bolinha para), tabuleiro de apostas na tela (ficha 5/25/100, Limpar, Pronto/Espaço), crupiê Madame Felina. Print: "-- --shot f.png --deal|--spin [--third]".
- Salão: mesa da roleta em (4.5, 4.6). Net.SCENES tem "roulette" (máx. 5).
- Rede: Net.last_state/last_faces guardam o último estado; as mesas leem ao carregar (o 1º estado chegava antes da cena e o amigo ficava preso em "esperando").
- Teste de rede: host "-- --host-game roulette|blackjack|domino" e cliente "-- --join-auto 127.0.0.1 --shot f.png".
- Próximos: jogo de cartas estilo UNO (original, até 8) e sinuca 3D.

## v0.8.0 (2026-12-14) — Cartada Maluca
- Jogo de descartar cartas original (estilo "mesma cor ou mesmo número"), 2 a 8 jogadores. Cores próprias: laranja, roxo, turquesa, rosa. Especiais: Pula, Volta, +2, Curinga, Curinga +4. Rodada: quem zera a mão soma os pontos das cartas dos outros (número = valor, especial 20, curinga 50); partida até 300.
- scripts/cartada/cartada_game.gd (códigos "o7", "pS", "tV", "r+", "wC", "w4"; CG.is_number trata o +4 como especial) + tests/run_cartada_tests.gd (28 testes, inclui 60 rodadas de 2-8 bichos).
- scenes/cartada.tscn + cartada_main.gd: mesa redonda de 8 (cada um se vê embaixo: ângulo pela cadeira relativa), mão na tela como cartas clicáveis, painel de cor do curinga, anel colorido mostrando a cor e o sentido, C = comprar, P = passar. Rede: cliente manda "play:código:cor".
- Salão: mesa em (0, -5) com 8 cadeiras.
- Testes no total: poker 23, mesa 37, dominó 16, blackjack 22, roleta 24, cartada 28.
- Próximo: sinuca 3D (8-ball, 1x1/2x2, taco na mão do boneco).

## v0.9.0 (2026-12-14) — Sinuca
- scripts/sinuca/sinuca_game.gd: física própria em 2D (240 passos/s, atrito, batida elástica, tabelas, 6 caçapas) + regras bola 8 (mesa aberta, grupos lisas/listradas, faltas: branca caiu, não acertou, bateu na do outro, sem tabela; 8 cedo perde; branca volta para a cabeceira). Times: jogadores pares = A, ímpares = B (1x1 ou 2x2, revezando dentro do time). Bicho mira pela bola fantasma com o corte mais reto. tests/run_sinuca_tests.gd (17 testes; bichos terminam 12/12 partidas).
- scenes/sinuca.tscn + sinuca_main.gd: mesa 3D, bolas rolando, taco + linha-guia + bola fantasma; quem taca fica em pé atrás da branca, fora da mesa, com os braços para a frente (Toon arm_pose 3) e o taco; câmera atrás da branca (V = de cima). Mira: mouse (Shift fino); força: segurar clique/Espaço e soltar. Rede: cliente manda "shoot:ângulo:força"; todos simulam a tacada e o host manda as posições finais (cliente aplica quando a animação acaba).
- Salão: mesa de sinuca em (0, 5.4). Print: "res://scenes/sinuca.tscn -- --shot f.png --deal|--break [--top]".
- Os 4 jogos novos pedidos estão feitos. Falta (lista antiga): teclas configuráveis, mais cenário, idiomas PT/EN, decisão dos 12 jogadores, teste real no Radmin, rosto desenhado no salão (feito na v0.9.1).

## v0.9.1 (2026-12-14)
- Salão: o host junta os rostos desenhados (lobby_faces, por peer id) e manda para todos (Net.broadcast_faces); cada amigo com o visual "Você" aparece com o próprio rosto. Atualiza quando alguém troca o visual.

## v0.10.0 (2026-12-14) — bichos mais espertos e salão vivo
- Estudo: o usuário mandou um zip com relatórios de análise de outro jogo de poker. Usado só como ESTUDO de ideias (nada do código/arte deles entrou no projeto, que é público).
- scripts/poker/bot.gd reescrito (código próprio): avaliador rápido com inteiros; chance de ganhar por simulação (70–220 mãos conforme a habilidade), adversários que aumentaram recebem mãos melhores; preço do pote; outs de flush/sequência (regra do 4 e do 2); aposta por valor, semi-blefe, aposta de continuação, blefe (menos contra muita gente), slowplay; tamanhos em BB no pré-flop (2,5 BB + 1 por limper, re-aumento ~3x) e fração do pote depois; push/fold com até 12 BB; mano a mano mais solto. Cabeça por bicho: skill (characters.gd style.skill), agressividade, humor normal/solto/travado/tiltado (muda com fichas em BB, sequência e perda grande), anotações dos adversários (bichos espertos pagam mais leve contra quem aumenta muito). last_reason guarda o motivo.
- Tells: às vezes (mais nos bichos de pouca habilidade) o bicho faz um gesto antes de jogar — estufa o peito (mão boa, toon "tell_good") ou balança a cabeça inquieto ("tell_bad").
- main.gd: _observe() antes de cada jogada (bichos, amigos e você); bot.hand_finished() no fim da mão.
- tests/run_bot_tests.gd (21): avaliador rápido = oficial em 1500 duelos, outs, AA~85%/72~35%, decisões, 240 mãos sem ação ilegal, fichas conservadas, humor.
- lobby_npc.gd: intenções (passear, assistir mesa, bar, conversar em dupla revezando a fala, acenar quando você chega perto); emote e fala vão pela rede. Teste: lobby -- --shot f.png --wait 60 (imprime as intenções).

## v0.14.0 (2026-12-14) — vozes femininas, revólver, falas em todos os jogos, móveis do Blender
- Falas: acentos consertados (o pipe do PowerShell 5 mandava "?" ao Piper; agora vai por arquivo via cmd) + lista de palavras reescritas (all-in, check, DJ...). Vó Cida e Madame Felina com voz feminina (Kokoro pf_dora, Apache 2.0; vozes/kokoro com venv). Falas agora em OGG (10 MB): gravar_falas.ps1 grava WAV em vozes/cache e converte (ferramentas/wav_para_ogg.py).
- Tons: todos mais rápidos/agudos; leão e hipopótamo graves (Fala.VOICE_PITCH).
- Revólver cartoon no Blender (tools/blender_revolver.py → revolver.glb): tambor gira e cão bate no tiro (Pistola.fire_anim).
- Falas dos bichos em dominó, blackjack, roleta, Cartada e sinuca (scripts/bicho_fala.gd): host escolhe pelo tipo de reação, manda junto com Net.broadcast_toon; balão 3D na cena (filho do boneco não aparecia) + voz 3D. Um bicho cumprimenta no começo da partida.
- Bichos mais lentos (1,5–3 s por jogada; sinuca estuda antes de mirar).
- Móveis do Blender dentro dos jogos (scripts/moveis.gd; tools/blender_jogos.py → pe_mesa, perna, taco): cadeira estofada do salão, pé torneado, borda de couro e feltro com textura; sinuca com pernas torneadas e taco novo.
- Jukebox: a música toca num AudioStreamPlayer na raiz (static), não reinicia ao trocar de cena.
- Câmera 3ª pessoa: gira arrastando com botão direito ou do meio (pega antes da interface), Q/E ou setas.
- Rede testada: mundo + amigo + mesa de poker + voz de teste (--fake-voice) nos dois sentidos. Corrigidos erros de clear_buffer da voz e RPC depois de desconectar.
## v0.15.0 (2026-12-26) — revisão geral
- **Corpo dos bonecos** (tools/blender_corpo.py): continua simples, tipo avatar; agora com manga curta fazendo o ombro, barra da camisa, mão com polegar, sapato com sola; cabeça encostada no tronco também sentado. Gravata da coruja no colarinho (estava em altura fixa e ia parar no bico quando em pé). Conferir: tests/corpo_shot.tscn.
- **Braços**: a direção estava espelhada (toon.gd); andar, gestos e poses revistos (tests/pose_shot.tscn).
- **Danças** novas (scripts/dancas.gd): samba, forró, frevo (com sombrinha), passinho, ginga, discoteca, robô, deslize, galinha, sapateado, onda, agachadinho. Cada uma diz por batida onde vão quadril, pés, mãos e cabeça; toon.gd dobra joelhos/cotovelos (_reach). Duram 16 s ou até andar. Conferir: tests/danca_shot.tscn.
- **Cartada Maluca**: 54 cartas novas próprias (tools/gerar_cartada.py) e regras completas: efeito da 1ª carta, +4 com Duvidar, "ÚLTIMA!" (U) e Pegar no flagra (G), compra final antes de contar, partida até 500.
- **Sinuca**: mesa do Blender nas medidas da física (tools/blender_sinuca.py), bocas com bico de tabela, bola numerada (tools/gerar_bolas.py) que cai no buraco, placar de bolinhas. Regras: derrubar a própria bola não é mais falta (bug), abertura com mesa aberta e 8 volta, toda falta = branca na mão (clique para pôr; B muda), 2x2 em rodízio.
- **Dominó**: 1ª rodada abre com a maior carroça. **Blackjack**: baralho só é trocado entre rodadas; banca não compra se só há estouros/naturais.
- **Salas** (scripts/sala.gd + tools/gerar_sala.py): uma sala só para os 6 jogos, cor por jogo: tábuas, lambri, papel de parede, tapete, cartazes, arandelas, feixe de luz, poeira.
- **Rede** (PROTOCOL 2, todos precisam atualizar): trocar de mesa não desconecta ninguém; quem cai volta sozinho para a mesma cadeira (6 tentativas de 5 s) e um bicho joga enquanto isso; estados do salão em bytes; aviso quando o host fecha; jogador parado 45 s (sinuca 60 s) tem a jogada feita sozinha; volume por amigo.
- Outros bugs: bichos jogando em dobro; balão de fala apagado dava erro no meio da jogada.
- **Testes novos**: run_rede_tests; partida.tscn (cartada|blackjack|roulette|sinuca) e bichos_mesa.tscn (main|domino) jogam a cena de verdade; online.tscn (3 cópias: host, Ana, Beto).
- **Não conferido**: internet de verdade entre casas (só 3 cópias no mesmo PC), microfone real, 12 pessoas.
- **Ideias**: ver logs/2026-12-26.md.

## v0.13.0 (2026-12-14) — falas gravadas com vozes neurais livres
- 689 falas gravadas (9 bichos × falas próprias + palavrões/papo gerais) com o Piper e as vozes pt-BR faber/cadu/jeff (CC0) e edresson (CC BY 4.0). Créditos em CREDITOS_VOZES.md.
- ferramentas/gravar_falas.ps1 lê characters.gd e lobby_npc.gd e grava em poker/assets/vozes/<bicho>/<md5 12>.wav (só o que falta; apaga o que não existe mais). Rodar de novo ao mudar falas. vozes/ e poker/assets/vozes/ ficam fora do git (85 MB); o .exe leva tudo comprimido (QOA, importer_defaults wav compress/mode=2) → exe ~127 MB.
- Fala.speak: nos modos Falada e Esquisita toca a gravação com o tom do bicho (Fala.VOICE_PITCH); sem gravação cai na voz do Windows. Pedido do usuário: mais rápido e agudo; hipopótamo e leão normais e graves (0.85).
- Piper 2023.11.14 não lê o mapa de fonemas novo das vozes faber/cadu/jeff (fonemas com 2 letras): tirei essas 5 entradas do .onnx.json (original guardado como .original).
- Piper não tem voz feminina pt-BR. Opção: Kokoro (Apache 2.0) com a voz pf_dora — instalação foi bloqueada pela permissão automática; falta o usuário liberar.

## v0.12.3 (2026-12-14) — sotaques regionais
- Cada bicho tem região: Bento Buldogue mineiro (uai, sô, trem, nó, nossinhora), Vó Cida nordestina (oxente, visse, abestado), Juca Guaxinim paulista (mano, meu, orra, da hora), Prof. Coruja curitibano (piá, daí, credo, vina), Madame Felina manezinha (ó-lhó-lhó, tás tolo, ixtepô), King Ziriguidum baiano (meu rei, oxe, barril, massa), Jonento gaúcho (bah, tchê, tri, barbaridade, chimarrão), Jubisco carioca (mermão, sinistro, parada), DJ Coaxo recifense (visse, boy, massa, brega funk).
- Novos eventos por bicho: "tiro" (fala ao levar tiro) e "xingo" (palavrão com o sotaque, usado com a opção boca-suja). O papo do salão mistura falas do bicho com as gerais.
- Vozes melhores: baixado em vozes/ (fora do git) o Piper (rhasspy, MIT) e 4 vozes pt-BR (faber, cadu, jeff = CC0; edresson = CC BY 4.0). Ainda NÃO ligado no jogo: rodar o piper.exe foi bloqueado pela permissão; falta o usuário liberar para testar.

## v0.12.2 (2026-12-14) — Criar mundo voltou a funcionar
- Bug da v0.12.1: o PokerDosAmigos.exe se RENOMEAVA para PorCaria.exe enquanto aberto; o Godot lê as cenas de dentro do próprio .exe durante o jogo, então depois de renomear não carregava o mundo (travava). Agora ele COPIA para PorCaria.exe, abre a cópia e fecha; o PorCaria.exe apaga o PokerDosAmigos.exe. Nunca renomear o .exe que está rodando (o atualizador só renomeia logo antes de fechar).
- Testado com o .exe exportado: nome antigo → vira PorCaria.exe → mundo abre; anfitrião + amigo conectam.

## v0.12.1 (2026-12-14) — atualização consertada e nome novo do .exe
- Bug: o jogo se achava sempre na 0.6.0 (config/version nunca foi aumentado desde a v0.6.0), então pedia atualização sem parar. Agora config/version = 0.12.1. **Toda versão nova precisa aumentar config/version em poker/project.godot.**
- O executável agora se chama **PorCaria.exe**. A Release leva também uma cópia PokerDosAmigos.exe (mesmo arquivo) para as versões antigas conseguirem se atualizar; o SHA256SUMS.txt lista os dois. Ao abrir, um PokerDosAmigos.exe novo se renomeia para PorCaria.exe; o atualizador instala sempre como PorCaria.exe e apaga os .old.exe dos dois nomes.
## v0.12.0 (2026-12-14)
- Mochila (I) e barra de itens (1 mãos, 2 pistola). Pistola de pólvora (modelo próprio, scripts/pistola.gd): tiro por raio do centro da tela; quem leva fica todo preto (só o branco dos olhos), solta fumaça, cai estabanado (ragdoll) e levanta em ~3 s. Funciona em bichos (host decide a queda) e entre amigos (quem leva se derruba e avisa os outros). Testado host+cliente.
- Animações da pistola: sacar girando, balanço ao andar, atraso atrás do mouse, coice com molinha, boca de sino que abre, estrela de clarão, fiozinho de fumaça; no boneco o braço coiça.
- Sons de desenho opcionais em sons/cartoon/*.mp3 (tiro, ricochete, bonk, queda, grito, levanta, sacar, guardar), escolhidos da pasta Soundpad do usuário. NÃO vão para o GitHub (terceiros); sem eles usa o estouro gerado por código.
- Ícones gerados pelo jogo ("-- --icons"): silhueta do boneco em cada pose de emote e foto da pistola (assets/icons). Roda de emotes e barra só com ícones; menos texto na tela.
- Emote novo: mortal para trás.
- Vozes: modos Resmungo / Falada / Bichês (língua de bicho sintetizada) / Falada esquisita; padrão Falada com tom moderado (mais fácil de entender); bichês sem chiado. Opção "Bichos boca-suja" (palavrão ao perder, quebrar, levar tiro).
- Decompilação: o usuário pediu para copiar o código; recusado (código de terceiros, repo público). Só ideias.
## v0.11.0 (2026-12-14)
- Salão maior (30 x 22), com colunas de mármore, 3 lustres, lambri de madeira na parede do bar, sanca dourada, vigas no teto e canto de estar (sofá, poltronas, mesinha de mármore, tapete).
- Modelos novos no Blender (tools/blender_modelos.py): mesa de blackjack (meia-lua), roleta (roda + tabuleiro), sinuca (pés torneados, caçapas), Cartada (redonda), coluna, sofá, mesinha; mesa de poker e cadeira refeitas.
- Texturas geradas por código (scripts/materiais.gd, ruído, triplanar): feltro, madeira com veio e verniz, veludo, couro, latão escovado, mármore; o chão ganhou relevo e verniz. Trocadas pelo nome do material ao carregar os modelos.
- Colisões: cadeiras, banquetas, colunas, sofá e mesas novas têm colisão; cápsula dos bonecos mais fina (0,24).
- Sentar: tecla C senta na cadeira/sofá/poltrona/banqueta livre mais perto (andar ou C levanta). Os bichos também sentam (intenção "sentar"); sincroniza na rede.
- Roda de emotes (B) com abas Gestos / Danças / Zoeira (rodinha do mouse, Tab ou 1-2-3). 9 danças próprias (robô, galinha, hélice, polichinelo, sapateado, agachadinho, onda, gingado, requebra) + chorar, bravo, desmaiar.
- Vozes faladas: o computador lê as falas dos bichos (TTS do Windows, voz pt-BR) com tom e velocidade de cada personagem (scripts/fala.gd). Opção "Voz dos bichos" (Resmungo / Falada). No salão os bichos falam frases quando você está perto (balão em cima da cabeça).
- Blackjack: interface igual à do poker (faixa de madeira embaixo, menu ☰, histórico com L).
- Danças tipo Fortnite: não dá (são da Epic). Opção futura: o usuário baixa danças do Mixamo (conta Adobe grátis) em pasta ignorada pelo git, e um script do Blender converte para os pivôs do boneco.
## v0.10.1 (2026-12-14)
- Sinuca estava injogável: a raiz Control (tela cheia) engolia o mouse (mouse_filter STOP) e cursor batia na borda. Agora mouse_filter IGNORE; mouse preso na câmera atrás da branca durante a sua vez; vista de cima (V) = taco aponta para o cursor; força enche em 1,3 s e para no máximo; botão direito/Esc cancela; A/D giram a mira. Teste com eventos reais: sinuca.tscn -- --shot f.png --play [--top].
- Blackjack com os termos em inglês (Hit, Stand, Double, Bet, Bust, Push, Win, Lose, Dealer; placa BLACKJACK PAYS 3 TO 2 / DEALER STANDS ON 17), resto em português como no poker.

## v0.16.0 (2026-12-26) — bichos novos, salão com brinquedos, menu novo
- **Personagens:** 17 bichos + humano, corpo chibi de uma peça só (`tools/blender_chibi.py`), esqueleto com molinha (`toon.gd`: `_ossos`, `_mola`, `_desclipar`), pose parada e andar próprios (`poses.gd`). Clipping medido: 0,7% dos quadros acima de 1,2 cm. Bonecos antigos continuam em Opções.
- **Personalização:** chapéu, rosto, pescoço, costas, roupa, cor livre de tudo (até a pele) e **desenho na camisa** (`ui/camisa_editor.gd`, 48x48, viaja na chave do visual).
- **Falas:** `falas.gd` + `characters.gd`: 1375 falas, uma voz diferente por bicho (`ferramentas/gravar_falas.py`: Kokoro misturado + Piper). As gravações ficam fora do git e vão dentro do .exe.
- **Salão:** bar com garrafas (beber, ficar bêbado), brinquedos (dardos, cesta, caça-níquel, cama elástica, dados...), mãos soltas com Q/E.
- **Jogos:** `olhar.gd` (olhar para os lados: botão direito, Q/E, setas ou mouse na lateral), bichos se espiam e a mesa reage às jogadas (`bicho_fala.gd: plateia`), cartas 3D com canto redondo e espessura (`carta3d.gd`), cartas do blackjack saem do sapato, botões do canto viraram ícones, nomes e balões encolhem perto da câmera (grupo "rotulo", `settings.gd`).
- **Fichas** valem em todos os jogos (`user://fichas.cfg`). Fotos e testes não mexem nas configurações nem nas fichas (`Settings.teste()`).
- **Menu:** cena 3D (`ui/menu_cena.gd`), fonte Lilita One, ícones Phosphor, ícone do jogo (`tools/gerar_icone.py`).
- **Poker:** all-ins curtos somados reabrem a aposta; sobra não paga volta ao dono; não pergunta nada a quem não tem mais adversário com fichas.
- **Roleta e sinuca:** roda e bola refeitas; sinuca com física de efeito e som real de bolas.

## Próximos passos possíveis
- Blackjack: dividir par e seguro. Roleta: apostar em 2, 4 ou 6 números e repetir a aposta. Dominó: duplas 2x2. Poker: 2ª mesa ou espectadores quando passar de 8. Cartada: regras opcionais.
- Testar com 12 pessoas pela internet de verdade.
- Jogos novos: truco, buraco, dados (craps/general), bingo, caça-palpite de blefe com dados, dardos valendo fichas.

## v0.16.1 (2026-12-26) — atualizador consertado
- O download era cortado aos 30 s (parava em ~75%). Agora só desiste se a internet parar por 30 s, baixa ~3x mais rápido e mostra os MB. Quem tem a 0.16.0 ou anterior precisa baixar a 0.16.1 pelo navegador uma vez.
- Publicada: https://github.com/frikkek/poker-godot/releases/tag/v0.16.1

## v0.17.0 (2026-12-27): casa, instrumentos, gestos e roupas
- **Salão maior:** quartos, banheiro, cozinha, sala do faroeste, portas que abafam o som (`acustica.gd`, `ui/porta.gd`, `casa.gd`), sofás e cadeiras modelados onde dá para sentar.
- **Coisas para fazer:** piano e instrumentos tocáveis (sax, flauta, ocarina, escaleta, keytar; teclas no padrão do FL Studio), celular flip (ligar, mensagens, Blocos, Cobrinha), roleta-russa de brincadeira, tiro ao alvo, pistola e espingarda de 2 canos. Mochila: 1 mãos, 2 pistola, 3 espingarda, 4 celular, 5 a 9 instrumentos.
- **Bichos:** ovelha, chihuahua, macaco, Bruna (salsicha) e a maçã dealer do blackjack; 22 bichos com mãos novas, ombro que não rasga, boca que abre conforme a anatomia, boneco mole ao cair, 30 emotes novos.
- **Roupas padrão modeladas** (`tools/alfaiate.py` + `tools/tecidos.py` → `roupa_<espécie>.glb`): cada bicho tem um traje próprio; mexeu na roupa no armário, volta ao corpo comum. Porco = terno de mafioso preto (`Roupas.mafioso`), tucano = farda. O cigarro do Jubisco é aceso e solta fumaça.
- **Conversa:** os bichos entendem o que se fala no microfone (Vosk, offline, só Windows) e respondem com voz gravada (~7100 falas).
- **Mesas:** segurar Q (ou a mãozinha) abre os gestos com a mão; cartas e peças seguradas direito; suporte de dominó; mesa nova da Cartada; botão ÚLTIMA! (U); quadro de informações só ao passar o mouse no "i"; na sinuca quem espera anda pela sala; guias da mira nas Opções.
- **Baralho comum:** figuras tradicionais inglesas (CC0, Dmitry Fomin) recoloridas em `tools/gerar_cartas.py`; ás de espadas e naipes redesenhados.
- **Q e E não giram mais a câmera nas mesas** (setas, botão direito ou mouse na lateral).
- Protocolo de rede 4: todo mundo precisa atualizar junto. Publicada: https://github.com/frikkek/poker-godot/releases/tag/v0.17.0

## Lista da 0.18.0
1. Jogo novo e original de espingarda por turnos, 2 a 4 jogadores (inspirado na ideia do Buckshot Roulette, sem copiar nada).
2. Espectador: entrar só para assistir, andar no salão e tocar piano; bichos entrando nas mesas no meio do jogo.
3. Configurações redesenhadas, com volume de cada jogador.
4. Apontar no salão: a pessoa ou o bicho apontado sabe e responde.
5. Personagens novos: coelho e pato.

## Lotes combinados (pedido de 2026-12-27, riscar ao terminar)
**0.17.1, defeitos (PUBLICADA em 2026-12-27: https://github.com/frikkek/poker-godot/releases/tag/v0.17.1):** Esc não fecha as opções e tela de configurações refeita (com volume por jogador); cartas do blackjack difíceis de ver; itens parados enquanto as mãos mexem (têm de seguir a mão); tiro no bicho que toca piano e ele fica maluco; altura da tábua do tiro ao alvo; roleta-russa com todos se olhando; fogo e água da cozinha e do banheiro; olhos dos jogadores se mexendo; emotes dentro dos jogos; cigarro para qualquer um; otimizar e conferir GPU NVIDIA/AMD.
**0.18.0, salão (PUBLICADA em 2026-12-27: https://github.com/frikkek/poker-godot/releases/tag/v0.18.0):** uma sala por jogo, fácil de entrar e sair; área externa; espectador e bichos entrando nas mesas; apontar e ter resposta; bichos obedecem por voz (me segue, fica parado); câmera que salva foto PNG na pasta escolhida.
**0.18.1, bonecos e sons (PUBLICADA em 2026-12-27: https://github.com/frikkek/poker-godot/releases/tag/v0.18.1):** chapéus e acessórios encaixados em cada um; bocas; modelos feios refeitos no Blender; coelho e pato; sons mais convincentes (tiros).
**0.19.0 (PUBLICADA em 2026-12-27: https://github.com/frikkek/poker-godot/releases/tag/v0.19.0):** jogo novo da espingarda (2 a 4); textos em inglês.
**A estudar:** compartilhar a tela e ver vídeos na TV da sala; hospedagem mais estável; diminuir o download (460 MB).
**Vozes de pessoas reais por IA (tipo LivePix):** não usar sem autorização da pessoa.

## v0.18.0 (2026-12-27): salas de jogo, quintal, pedidos aos bichos e câmera
- **Salas:** `casa_jogos.gd`: corredor e uma sala por jogo, cada uma com sua cor; ao sair de uma partida você volta na sala dela. Só é desenhado o que dá para ver pelas portas abertas (`casa._mostra`). `mapa_salao.gd` (tecla M): "Ir para…".
- **Quintal:** fogueira, gol que grita, balanços, churrasqueira, piquenique, varal de luzes. No salão: pista de dança com globo.
- **Mesas vivas:** `mesa_viva.gd` (Viva): amigo entra no meio e pega o lugar de um bicho, ou assiste; bichos chegam e vão embora entre as rodadas; botão do olho põe um bicho jogando por você.
- **Bichos obedecem:** `ordens.gd` (F num bicho), voz ("fulano, me segue", "todo mundo dança") e `lobby_npc.obedece`. Eles têm sede, cansaço e solidão e escolhem o que fazer por isso; correm de tiro. Botão do meio aponta e eles respondem.
- **Câmera:** `fotos.gd` (F9 em qualquer tela, PNG) e `camera_item.gd` (item 0, zoom, selfie). Pasta em Configurações > Tela; padrão Imagens/POR-CARIA.
- **Rede:** `PROTOCOL = 5`: todos precisam da 0.18.0 para jogar juntos.
- **Testes novos:** `viva_teste`, `online_meio`, `pedidos_teste`.

## v0.18.1 (2026-12-27): coelho, pato, chapéus sob medida e tiros de verdade
- **Bichos novos (23 no total):** Cartolino (coelho de mágico aposentado, Brasília) e Seu Lagoa (pato pescador, manezinho), com 354 falas gravadas cada um.
- **Chapéus:** 21 modelos novos (`tools/blender_chapeus.py`); `roupas.gd` mede a cabeça de cada bicho (`secao`, `topo`) e ajusta o tamanho. Hastes dos óculos seguem a mesma medida.
- **Bocas:** coruja, gata e preguiça agora abrem a boca de verdade; a da Bruna virou um sorrisinho.
- **Estátua do leão** refeita (`tools/blender_estatua.py`).
- **Sons:** pistola e espingarda usam gravações de armas reais (CC0), torneira e descarga gravadas, grilos no quintal: `tools/cortar_sons_gravados.py`.
- **Rede:** `PROTOCOL = 6` (quem tem a versão antiga não conhece os bichos novos).

## v0.19.0 (2026-12-27): Pavio Curto e jogo em inglês
- **Pavio Curto** (2 a 4, sala nova no fim do corredor): bacamarte de fuligem com cartuchos cheios e secos embaralhados. Seco em você = joga de novo; cheio = perde uma das 4 ferraduras. 8 truques (olho de vidro, manivela, pimenta, panela, bolo de fubá, ímã, espelho, sineta). Leva a partida quem ganhar 2 rodadas; prêmio de 200 fichas. Nome, regras, itens e modelos próprios.
  - Regras em `scripts/pavio/pavio_game.gd` (sem cena, 23 testes); mesa em `pavio_main.gd`. O host nunca manda a ordem dos cartuchos: só o que cada um espiou.
  - Cada tela guarda os estados que chegam e mostra uma cena por vez (tiro, truque, carga); o host espera a cena acabar antes de os bichos jogarem.
  - Modelos: `tools/blender_pavio.py`; ícones: `tests/icones_itens.tscn`; cartaz: `tools/gerar_sala.py`.
- **Inglês:** Configurações > Tela > Idioma, ou o botão no menu. `idioma.gd` é uma `Translation` que traduz na hora de mostrar, inclusive frases com nomes e números; o código e a rede continuam em português, então cada amigo escolhe a sua língua na mesma mesa. Textos em `idioma_en.gd`; legendas das falas em `idioma_en_falas.gd`. Quem não usa Windows em português começa em inglês.
  - Continuam em português: as vozes gravadas, o que os bichos entendem no microfone, os cartazes e o desenho do pano da roleta.
  - Texto novo no jogo = linha nova em `idioma_en.gd`; `tests/idioma_teste.tscn -- <cena>` lista o que faltou.
- **Rede:** `PROTOCOL = 7`: todos precisam da 0.19.0 para jogar juntos.

## v0.20.0 (27/12) — primeira parte da lista grande
- **Celular:** câmera embutida (`cel_camera.gd`), com zoom, selfie e galeria. Na selfie dá para fazer gestos e emotes. A rodinha passa por todos os itens.
- **Emotes:** ícones próprios (`tools/gerar_icones_emotes.py`), "Boneco mole" (ragdoll), pés refeitos (`toon._tornozelo`) e **emotes andando** (`toon._pisa`: o corpo dança e as pernas dão os passos).
- **Gestos com a mão:** 14, com aba "Mãos" na roda do salão (B) e na roda das mesas (Q).
- **Instrumentos:** rodinha (`roda_instr.gd`, tecla 5), violão, bateria de mesa de 7 pads com 4 timbres (`tools/gerar_bateria.py`), keytar de lead. Tocando, os números e letras não trocam de item.
- **Pegada:** pistola, espingarda e taco segurados direito, dedo no gatilho; as cartas são seguradas pelo pé do leque.
- **Blackjack:** o Dealer maçã aparece no salão. Mão com Ás mostra os dois valores ("6 ou 16") e avisa quando o Ás passa a valer 1. Conta conferida com 20 mil mãos.
- **Sinuca:** caçapas fechadas, sem o círculo no meio.
- **Bichos:** eventos do nada (`bicho_eventos.gd`): emote, dança em grupo, surto gritando, pega-ladrão, desmaio, risada e bunda na fogueira (você também queima). Falas mais naturais.
- **Salão:** textos flutuantes viraram plaquinhas (`plaquinha.gd`). Tecla **N** mostra ou esconde os nomes.
- **Outros:** teclas trocáveis (`teclas.gd`), 1ª pessoa que vê a barriga, banheiro sem travada. PROTOCOL 8.

### Falta da lista (0.21.0)
1. Área subterrânea. 2. Pavio Curto sombrio e analógico. 3. Salão de jogos aberto e temático (não um corredor). 4. Mapa de fora gigante com pista de kart. 5. Pula-pula no quintal e pista de dança com jukebox que toca música do PC para os amigos.

## v0.20.1 (mãos, mira e conversa de verdade)
- Mãos refeitas em todos os bichos (dedos separados, polegar no lugar); braço não fica mais esticado depois do piano (`toon.agarra` solta sozinho).
- Mira das armas com o botão direito, mira no centro exato, câmera centralizada (V) e zoom na rodinha.
- Keytar com 5 sons (F1 a F5), o principal mono com glide. Casa na proporção dos bonecos (espelho, pias, cozinha, quadros).
- **Voz:** o reconhecedor agora é o whisper.cpp (modelo small; base em PC com menos de 8 núcleos) junto com o Vosk preso à lista do jogo; `ouvido.gd melhor()` escolhe. Português ou inglês conforme a língua do jogo. Pacote `ouvir.zip` com 332 MB (fora do git; `ferramentas/ouvir/montar.py`). Depois de mudar nomes ou assuntos: `ferramentas/ouvir/lista.py`.
- **Conversa** (`conversa.gd`): chama uma vez e continua 16 s sem repetir o nome; o bicho para, vira e olha (`lobby_npc.atende`); xinga de volta (`REVIDES`); "para", "toca piano" etc. por voz; comandos e nomes em inglês (`banco_en.gd`).
- **Som:** `tools/nivelar_sons.py` põe os efeitos na mesma régua; canal "Bichos" com volume próprio nas Opções; compressor nos efeitos e limitador na saída. FMOD: decidido não usar.
- **Decisões:** só português e inglês; o tamanho do jogo pode crescer se valer a pena. Lista do que falta: memória `o-que-falta`.

## v0.21.0 — filmadora, mochila e bichos que conversam
- **Filmadora** (`filmadora.gd`, `clipe.gd`): 854x480, 30 fps, som, até 1 minuto. [G] tira a fita (`fita.gd`), que entra no videocassete da sala de música (`tv_clipes.gd`); todos assistem juntos (`correio.gd` manda o arquivo aos poucos).
- **Pasta "PorCaria - arquivos"** ao lado do exe: Fotos, Videos, Audios, Recebidos. Fotos vão por mensagem no celular.
- **Mochila** no Tab (`mochila.gd`): guardar, tirar e escolher o número de cada item.
- **Bichos conversam** (`dialogos.gd`): 48 conversas de 6 falas, cada uma para uma dupla, gravadas e com legenda em inglês. O anfitrião conduz e avisa os amigos (evento "papo").
- **Seu Maçã jogável** (espécie `apple`): cabeça menor que a do dealer (`cabeca_maca_dealer.glb` é a da mesa), roupa de crupiê, falas próprias. Não aparece como bot no blackjack nem andando no salão.
- **Câmera livre** nas mesas (`orbit_cam.gd`): V passa por olhos → em volta → livre (W A S D, Q e E, botão direito olha).
- **Música por área** (`musica.gd`): cassino com Kevin MacLeod (CC BY 4.0), as antigas só na sala de música; tela nova da jukebox e do rádio. Balanços do quintal funcionam.
- **Ferramentas de 3D** que o usuário mandou: avaliadas em `referencias/ferramentas_3d.md`; nada instalado.
- **Câmera em 1ª pessoa** (`olhar.gd`, `_nos_olhos`): altura dos olhos de cada bicho, recuada ao olhar para a frente e deslizando para a frente do pescoço ao olhar para baixo.
- **Próximo (0.22):** Pavio Curto sombrio com mesa quadrada, jukebox, mesa da roleta e cenário refeito no Blender. Depois: itens interagíveis, giz, esquilo e leopardo-das-neves.

## v0.21.1 — filmadora leve
- O visor da filmadora usa imagem pequena (15 por segundo, sem sombras); acabou a travada ao pegá-la (111 → 15 ms) e a mão tremendo ao virar a câmera (68 → 1,7 mm). PC fraco grava menos quadros em vez de engasgar.

## v0.22.0 — porão do Pavio Curto, cenário refeito, luz natural e estante de livros
- **Pavio Curto** (`pavio/`): mesa quadrada escura no **porão** do depósito (`porao.gd`, alçapão e escada), cadeiras temáticas, escopeta e só os itens combinados, cada um com sua animação (`usos.gd`). Ninguém vê a contagem de cartuchos. PROTOCOL 11.
- **Chatzinho dos bichos** (`ui/papo.gd`): ícone no canto; passa o mouse para ler, clica para prender. Texto em inglês quando o jogo está em inglês.
- **Volume por pessoa** (botão de vozes nas opções). **Ligação** ouvida baixinho por quem está perto. Vozes atrás de porta já saíam abafadas.
- **Cenário inteiro refeito no Blender**: `blender_quintal.py`, `blender_moveis_casa.py`, `blender_mobilia.py` (salão), `blender_salao.py` (jukebox e mesa da roleta), `blender_faroeste.py` (alvos e saloon), piano em `blender_casa.py`. Os mesmos tamanhos e origens dos antigos. Materiais novos em `materiais.gd` (tecido, pedra, casca, cromado).
- **Luz** (`luz.gd`): um céu invisível de duas cores ilumina tudo por igual e reflete nos metais; as lâmpadas são enfeite que também acende. Os tetos ficam na camada `Luz.TETO`, onde as lâmpadas não batem (era daí o clarão). `tests/luz_shot.tscn` fotografa cada sala e mede o que estourou.
- **0.22.3:** falas dos bichos no canto de cima à esquerda, escondidas (o ícone só aparece com o mouse perto); quem está sentado ou dormindo leva tiro e garrafada (`_mira_em` passa por encosto, nunca por parede).
- **0.22.2:** visor da filmadora em todo quadro, com lente própria só visual; a fita grava com outra lente.
- **0.22.1 (portas e bancos):** portas com peso, empurradas pelo corpo (`porta_fisica.gd`), sons gravados; peças do avesso consertadas em 16 modelos (`tools/desvirar_modelos.py`).
- **Estante** (`livro.gd`, `ui/leitor.gd`): livros e quadrinhos em domínio público, em português e inglês. O livro vai na mochila, os amigos veem a capa, e ele lembra a página. Acervo em `assets/livros`, montado por `tools/montar_livros.py`; direitos em `CREDITOS_LIVROS.md`.
- **Estante**: livros de verdade na prateleira do meio, título na lombada, pega e devolve pela mira, sem janela (`livros_estante.gd`, `livro.gd`). 24 textos e 4 ilustrados; fontes em `CREDITOS_LIVROS.md`.
- **Manual da Casa**: regras dos 7 jogos com fotos e sumário clicável (`tools/manual/`), na estante e no botão do livrinho de cada mesa. No livro, a mão segura por trás da capa e leva a folha (`livro.gd`, `retrato.gd mao`).
- **Bichos nas mesas**: sorteados (`Chars.sorteia`) ou escolhidos num quadro com retratos (`ui/escolhe_bicho.gd`); com a mesa cheia, o escolhido troca de lugar com outro. A sala de espera mostra o retrato de cada um com a roupa e o chapéu que está usando (`ui/retrato.gd`). Mesa do dominó nova no jogo.
- **Pesquisa no GitHub** para os próximos modos: `referencias/github_proximos_modos.md` (nada instalado).
- **Próximo, nesta ordem:** 1. salão de jogos ABERTO e temático no lugar do corredor de salinhas; 2. mapa na tecla M visto de cima, por andar, com os jogadores; 3. as coisas pequenas pedidas (levantar da mesa sem sair da partida, bebida no suporte...); jogos novos e coisas gigantes por último; depois o jogo de propriedades original ("Donos da Noite"), itens interagíveis e o resto da memória `o-que-falta`. Cada jogo novo: equipe de 5 ou 6 agentes, um foco cada.

## v0.23.0 (2026-12-27): Pavio Curto com a espingarda na mão
Mira que gruda (`pavio/mira.gd`), algema por pulso (`algema.gd`), regras da partida (`regras.gd`, guardadas em `Settings.pavio_regras`), arma na mesa apontada para quem é a vez, morte súbita. Protocolo 12. A seguir: salão de jogos aberto, mapa no M, levantar no meio da partida.

## v0.24.0 — Mata-mata, Donos da Praça, maquininhas e praça (2026-12-28)
- **Mata-mata** (`scripts/arena/`, `scenes/arena.tscn`, projeto em `referencias/mata_mata.md`): até 12, times opcionais, três mapas (`arena_mapa_{oeste,vegas,sombrio}.gd`), quem atira acerta na própria tela e o host confere. Armas em `arena_armas.gd`. Entrada: cripta na praça.
- **Donos da Praça** (`scripts/donos/`, `referencias/donos_da_praca.md`, regras conferidas em `referencias/regras_propriedades.md`): até 6.
- **Maquininhas** (`parque.gd`): tíquetes e balcão de prêmios. **Coisas pequenas** (`coisas.gd`): pegar, jogar, comer, escorregar.
- **Pegada** (`pegada.gd`): a mão fecha no formato de cada item; item novo que se segura entra na tabela `ITENS` e passa no `pegada_teste`.
- **Praça da Sorte** (`casa_jogos.gd`): casinhas em volta do chafariz. **Mapa no M** (`mapa_salao.gd`): mudou a casa, rodar `mapa_foto.tscn` e `--import`.
- Próximo: animações e colisões, sons gravados, ondas de esqueletos, prop hunt.
