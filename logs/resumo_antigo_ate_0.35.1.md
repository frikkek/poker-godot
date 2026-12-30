> Cópia do resumo como era até a 0.35.1. Só consulta: detalhes dos pedidos por jogo e história das versões. O que vale agora está em `resumo.md` e `PEDIDOS.md`.

# Resumo do projeto: POR-CARIA (Godot)

## >>> COMEÇAR POR AQUI: estado em 30/12, versão 0.35.1
**Feito na 0.35.1** (detalhe na seção "0.35.1" do `PEDIDOS.md`): cabeça do Cavalo e calças como eram; boca de sino como opção; voz em texto melhor e anotando tudo; falas dos amigos no caderno de quem hospeda (com permissão de cada um); acessórios refeitos e 5 novos; "Meus visuais"; rodela da costureira; mesa do DJ Coaxo.

**Falta, nesta ordem**
0. **0.35.2, começar por aqui:** deitar no Alt (mata-mata e Noite dos Ossos), a interface do Pavio Curto e a fonte da praça: modelo, colisão e água (detalhe em "Sobrou destes pedidos" do `PEDIDOS.md`).
1. Sobras: "Sobrou destes pedidos" (seção 0.35.1) e seção 0.0 do `PEDIDOS.md` (capas do Leão e da Loba no pulo, mão do Jonento com a costureira, tremor no "requebra", voz de 1 frase do Buldogue, sons das 3 armas, voz do Pantera em inglês, chinelo).
2. Mata-mata e Noite dos Ossos: animação de mirar.
3. Personagens: corpos do Buldogue e do Jonento, rosto e juba do Leão, susto do queixo até o chão, orelhas, tecidos e paletas.
4. Xadrez e damas na mesma mesa.
5. Voltar sozinho quando a internet cai; qualidade de luz para PC fraco; medir o peso com os cenários novos.
6. Analisar as 8 ferramentas (`referencias/ferramentas_para_analisar.md`) e os outros itens numerados do `PEDIDOS.md`.

## Estado em 29/12: versão 0.35.0 PUBLICADA (lista completa e detalhada em `PEDIDOS.md`)
**Feito na 0.35.0**
- Rede: movimento dos amigos com hora marcada, avisos que insistem, ping que se corrige, voz com menos atraso, vídeo da filmadora leve e que começa antes de chegar inteiro.
- Desempenho: bonecos longe ou fora da tela animam menos.
- Bugs: braço reto com o revólver; braços sentados sem esticar; corpo fora da câmera na escada; no chão até apertar Espaço; fumaça nova e fora da 1ª pessoa; ver a própria boca falando; mãos fora das mesas.
- Caderno de conversas (texto do que se fala com os bichos); tela e som do celular para quem está perto.
- Personagens: Loba ruiva, rosto e boca novos (aprovados); Jubisco com a boca antiga; Pantera homem, voz masculina, roupão vinho e pantufa, sem bandana.
- Assentos refeitos com vão para o rabo; vestidos e capas com forma de sentado; móveis da casa no tamanho dos bonecos; mesas de poker e blackjack iguais às do salão.
- Personalizar: aba "Calça e pés" (tênis, bota, social, pantufa, descalço; calça comprida ou curta).
- Horizontes em 360° (cidade, deserto, vegas, castelo) que mudam com a hora; chãos e tetos com relevo.

**Falta** (detalhe em `PEDIDOS.md`)
1. Sobras da 0.35.0: ver seção 0.0 do `PEDIDOS.md`.
2. Mata-mata e Noite dos Ossos: animação de mirar; volante da costureira (feito na 0.35.1).
3. Personagens: corpos do Buldogue e do Jonento, rosto e juba do Leão, susto do queixo até o chão, orelhas, tecidos e paletas.
4. Xadrez e damas na mesma mesa, na mesma salinha.
5. Analisar as 8 ferramentas (`referencias/ferramentas_para_analisar.md`).
6. Os outros itens numerados do `PEDIDOS.md` (reconexão, qualidade de luz, novos jogos).


_Última atualização: 2026-12-29_

> **Chat novo? Comece por aqui.** Leia esta parte de cima até "Histórico", depois o `CLAUDE.md` (regras, testes e ferramentas) e o log mais recente em `logs/`. O histórico mais abaixo é só consulta: descreve cada versão como era na época.

## Situação agora
- Versão publicada (Latest no GitHub): **0.34.0** (29/12, conferida). **PROTOCOL 23**. O jogo dele fica em **`G:\jogos\POR-CARIA`** (exe, fotos e vídeos, musicas, sons): copiar toda versão nova para lá, com o jogo fechado.
- **LISTA OFICIAL E COMPLETA: [`PEDIDOS.md`](PEDIDOS.md)** (95 pedidos em ordem; ele reclamou que faltava coisa; esperando o ok dele para começar pelo bloco 1).
- **RETOMAR AQUI (0.34.0):** feita com luz, céu, interruptores, filtros, nomes no chat, atualizador, móveis, TV, personalizar, Maçã, pescoços, bocas, dentes e pose do Jubisco (detalhes no log de 29/12). **PRÓXIMO, ordem dele (29/12): otimização, correção de bugs e conexão entre jogadores (bloco 0.1 de `PEDIDOS.md`; ele vai relatar os problemas no chat).** Depois: o que sobrou do bloco 1 de `PEDIDOS.md`: corpos do Buldogue e do Jonento, rosto e juba do Leão, cabelo da Loba, orelhas, ombro e cotovelo, tecido e paletas; e o susto do queixo no chão (deixado para depois).
- **0.33.2:** FEITO nela: celular na mão ao olhar para cima e para baixo; braço firme em 3ª pessoa com item; braços dos emotes de olhos (em "L" ou baixos, como as referências dele); 4 dedos em todos menos Maçã e humano; polegar com as costas para fora no punho; risco da pálpebra na lateral; traço da boca vazando (loba e outros); rosto novo da Pantera; pose antiga da Bruna; zoom da filmadora e do celular como câmera de verdade (lente até 5x, digital até 15x, régua W–T); sofás, poltronas e cadeiras na proporção e rabo que não fura o encosto; estampa da manga na medida.
  - **Pedido dele (29/12): depois de publicar a 0.33.2, PARAR e explicar bem detalhada a ordem do que quero fazer; só seguir com o ok dele.**
  - Sobras conhecidas: `tombo_teste` falha igual na 0.33.1 (a cabeça para a 3,67 m, o teste aceita 3,4); 6 poses de arma encostam 3 cm no corpo (costureira e fuzil); capa do Ziriguidum até 3 cm no pulo; rabo do Jubisco no pulo.
  - **Ombro e cotovelo:** medido (`estica_teste`), os pesos já estão no ponto: alargar melhora um lugar e piora outro; osso extra também piorou. Se ele ainda vir pano esticando, pedir print da pose.
  - **PRÓXIMO, ordem dele (personagens e otimização antes do cenário):** otimizar a animação dos bonecos (`toon.gd`); pescoços (cavalo, pato, galinha); dentes por animal; roupas, gravatas, capuz; línguas e orelhas; furos de chapéu; acessórios removíveis (e luva); depois sombra/luz, HUD, cenário, Pavio ao estilo Buckshot.
- **0.33.1 (publicada)** (fim de personagens e otimização): casco da Vó Cida, mãos/pulsos/pés, encaixe das 10 armas. Se `gh release view v0.33.1` ainda for rascunho, rodar `sobe.sh 0.33.1`. **Depois, nesta ordem:** o que sobrou de personagens (pescoços, dentes, roupas, acessórios), só então cenário.
  - **FEITO na 0.33.1:** `blender_casco.py` (casco); mãos finas sem emenda (`mao_desenho.py`; `LUVA = True` gera a mão gorda antiga, guardada para virar luva), mão dentro da manga, tornozelo e calcanhar (a Gata ficou como estava, aprovada); armas: `acha_lugar` em `toon.gd` (71 → 9 poses com encostada, sem tremer).
  - **Tentado e descartado (29/12):** malha única só para a sombra de cada bicho (300 desenhos a menos): sem ganho no quadro. Uma medida só engana: alternar com/sem, duas vezes.
  - **Medido (29/12):** o pano segura o jogo só 0,035 ms por bicho (a conta roda em outro núcleo); passar para a GPU não daria quadros. Quem limita agora é a animação dos bonecos na linha principal (~0,27 ms por bicho). Próximo passo de desempenho: `toon.gd` "resto" (`peso_boneco`).
  - **Sobra no Pavio (junto com a reforma):** ao pegar item no meio da mesa a mão não alcança (até 40 cm; `bracos_teste -- pavio 30 ver`). Costureira ainda encosta 3 a 4 cm no Coaxo e no Jonento em poses extremas.
  - **PEDIDOS (29/12, à noite), ORDEM DELE: "organiza bem as coisas, foca em ajustar tudo de personagem e otimização primeiro, depois cenário do mapa".**
    - *Personagens:* (1) **pálpebras** atravessando o olho/rosto (print: a pálpebra sai pela borda do olho; é isso o "piscar esquisito"); (2) **polegar invertido** em vários gestos: usar de referência o lado da mão que tem a pantufa (almofada = palma); (3) **celular flip**: segurar com UMA mão só, encaixado na mão nova; em 3ª pessoa os braços bugam todos; (4) **olhos esbugalhados**: fazer as reações que faltam; (5) **sentados**: estudar poses de sentar, bonecos sentados, animações de sentar e levantar, e o rig; (6) **bichos novos: um RATO e uma PANTERA COR-DE-ROSA** (desenho nosso, não copiar a do desenho animado); (7) **cel-shading** ainda precisa melhorar; depois casco da Vó Cida, mão/pulso/pés, encaixe das armas.
      - **FEITO para a próxima versão (29/12):** pálpebras justas (estavam do avesso); polegar com limite de pulso (`polegar_teste` 0 casos em 12 bichos); celular com uma mão só (o aparelho vai até a palma: `na_mao` em `toon.gd`, foto `celular_shot`); personagem de jogador não se repete como bicho, crupiê ou DJ (`repete_teste`, 0 falhas; exceção: o Seu Maçã, que é o dealer do blackjack); aba **Olhões** na roda com 6 esbugalhados (`olhoes.gd`, foto `olhoes_shot`; o queixo não vai até o chão). Sentados: cada bicho com o seu jeito (`SENTA`/`sentado` em `poses.gd`, foto `senta_shot`), tronco vai à frente ao sentar e levantar. **Bichos novos:** Tião Gambiarra (`rato`/`rat`, eletricista) e Rosa Choque (`pantera`/`panther`, lutadora), completos (falas nas duas línguas, voz, retratos, roupa, rabo, poses). **Cel-shading:** `shaders/cel.gdshader`, uma camada depois do contorno que multiplica a cor (um corte duro, sombra fria, fio de luz na beirada); direção fixa em relação à tela, tudo na GPU; mesma velocidade com e sem (5,9 e 6,2 ms). O crupiê Maçã (`maca.gd`) usa o mesmo traço. **Próximos:** trocar de música no meio dos jogos, casco da Vó Cida, mão/pulso/pés, encaixe das armas, pano e rabo na GPU; só depois o cenário.
    - *Organização:* bicho escolhido por um jogador **não aparece repetido como NPC** no mapa (e nas mesas).
    - *Cenário (depois):* altura dos locais junto com a dos móveis (feito na 0.32.2, conferir com ele).
    - FEITO na 0.32.2: jogo fechando no Personalizar (peça com dois materiais: `Instr.por_cima`, testes `guarda_teste` e `personaliza_teste`), mouse sumindo com o Personalizar aberto pelo Esc, pernas dentro dos móveis (`canela_teste`: 72 → 0 de 162 assentos), móveis com proporção certa (`tools/abaixa_moveis.py` faz os `_b.glb`; rodar de novo quando gerar um deles no Blender), pé-direito mais alto (casa 3,4 m; cassino 4,2 m).
  - **Pose parada da Bruna:** ele prefere a antiga; voltar (29/12).
  - **"Ajustar a altura de tudo, tá bem baixo, parece claustrofóbico"** (29/12): móveis encurtando só os pés (não esmagar), e teto, portas e luminárias mais altos.
  - **Som das referências:** `python ferramentas/som_do_video.py <video> [ini] [fim]` lista cada batida (quando, duração, grave/agudo). Conferir os sons da Torradeira, do Grampeador e da Batedeira contra os vídeos. Vídeos novos dele: `referencias/privado/<assunto>`.
  - **Sobras conhecidas:** capa do Ziriguidum entra até 3 cm no corpo andando/pulando; rabo do Jubisco encosta no braço no pulo; treme_teste passou do tempo (não concluiu).
  - **PEDIDOS NOVOS DELE (29/12, nesta ordem):**
    1. **Andar e correr**: "tão horríveis ainda". Estudar **baixando animações, vendo vídeos e quadros** e refazer; melhorar as animações de movimento em geral (andar, correr, de lado, de costas, pulo, parar e virar).
    2. **Encaixe na mão de TODAS as armas** (são 10): revisar uma por uma; se precisar, mudar o **modelo da arma** ou os **dedos** para encaixar bem.
    - **Mão e pulso (antes do encaixe das armas):** a mão não pode parecer luva: a emenda do pulso tem que sumir, braço virando mão. O modelo de agora fica guardado para virar **luva** (acessório) no futuro. Dedos um pouquinho de nada mais finos.
    - **Pés e tornozelo** ("pulso pedioso"): mesma ideia da mão: a canela afina no tornozelo e vira pé sem emenda, sem parecer pantufa calçada. Fazer junto com a mão e o pulso.
    3. **Rabos:** a Loba não tem rabo; em **todos** o rabo tem que nascer onde a coluna acaba (sacro, logo acima do bumbum), como osso de verdade, e não colado nas costas; o do **Jacaré é largo demais**.
    - **Casco da Vó Cida**: refazer estudando casco de verdade (carapaça, plastrão na barriga, ponte dos lados, placas e anéis) e como ele funciona.
    - **Rabos balançando sem sentido ao andar e correr**: só um balanço pequeno no ritmo do passo; inércia só ao arrancar, frear, virar e pular.
    - **Otimizar CPU e GPU**: a CPU pesa demais e a GPU quase não trabalha; medir por parte e passar trabalho para a GPU ou para outras threads.
    - **Piscar esquisito em alguns bichos**: rever a animação das pálpebras em todos (logo depois da otimização, junto com os móveis achatados).
    - **GPU sempre que possível, CPU só onde precisa** (regra dele). Feito na 0.32.1: panos em outro núcleo, móveis numa malha só, jukebox sem sombra. **Falta:** passar o pano e o rabo para a GPU (shader ou esqueleto calculado na placa), menos nós por boneco, juntar os scripts do salão que rodam todo quadro sem precisar.
    - **FEITO na 0.32.1:** andar e correr novos, rabos na base da coluna, Jacaré com rabo fino, rabo da Loba, rabo sem sacudir ao andar. **Próximos, nesta ordem:** piscar e móveis achatados; depois casco da Vó Cida, mão/pulso/pés, encaixe das 10 armas, música no meio dos jogos.
    4. **Móveis achatados demais** desde o ajuste de altura (`medidas.gd` só esmaga a altura): refazer com a proporção certa.
    5. Mandar a foto de **todas as armas**.
    6. **Trocar de música no meio dos jogos** (qualquer mesa, mata-mata e Noite dos Ossos), sem sair da partida.
  - **0.32, armas (em andamento):**
    - FEITO: recargas raras 1 em 25 (`sorteia_rara`, `_recarga_rara` em `arena_arma.gd`; o truque vai no evento "rec" e os outros veem): revólver some e volta (mágica) ou gira na palma com balas caindo no tambor; cartuchos caem do alto nos canos; pente vem voando quando a mão chama.
    - FEITO: Torradeira (cospe torrada, só no Caixão da sorte), sons próprios (`tools/gerar_sons_torradeira.py`), sorteio do Caixão passando as armas, tranquinho da vista nas batidas da recarga, armas longas fora da barriga ao mirar para baixo.
    - Fotos: `arena_shot -- --shot <png> raras [arma:truque,]`, `caixao_shot -- <png>`, `soco_teste`.
    - FEITO: poção bebida de verdade (`bebe()` em `arena_arma.gd`, modelo `arma_pocao`, foto `raras bebe:0..3`).
    - FEITO: janelas com tábuas no Engenho (`arena_tabuas.gd`, `tabuas_teste`); Grampeador e Batedeira (só no Caixão).
    - FALTA: encostada leve (3 a 5 cm) da arma em Jonento, Porco, Jacaré e Coaxo ao inclinar ou mirar muito alto; ouvir os sons novos com ele (feitos por código, eu não ouço); outras armas (pistola de cola, furadeira, secador, rolo de fita) se ele gostar destas.
  - **Depois, personagens:** pescoços e cabeça do cavalo, dentes por animal, olhos esbugalhados, espuma do Leopardo, boca de sino do Jacaré. Ver os PEDIDOS (29/12) abaixo.
  - O plano antigo, por blocos (o que não foi riscado continua valendo):
  - **B. 0.31.1, encaixe dos bichos:** arma na barriga (jonento, jacaré, coruja, burro); segurar copo, cartas, taco e instrumentos com a mão nova (`pegada_teste`, `encaixe_teste`, `pianista_teste`); Pavio com braço longe (`bracos_teste -- pavio`); quepe do tucano; barbas e cachimbo; roupa atravessando; polir os braços cruzados do jacaré.
  - **C. 0.31.2, coisas pequenas do salão:** **partituras** (é leve, ele pediu para adiantar em 28/12); própria boca mexendo; Q e E firmes; pular nos objetos; derrapar no salão; itens do quintal, comer na boca e casca de banana; balanço; fonte e casas; som da TV; corpo caído com colisão e voz; sinuca (câmera depois da tacada, bolas glitchando, ícones 3D, taco na mão rodeando a mesa, arma de costas, efeito na bola).
  - **D. 0.31.3, colisões e personagens:** colisões do salão e dos móveis com formas simples (`esbarra_teste`); arquétipo, pose e paleta de cada bicho (abrir imagens antes; regra 60-30-10; cabeças não mudam).
  - **E. 0.32** visual e som + Oficina. **F. 0.33** Pavio Curto. **G. 0.34** resto dos bichos.
  - **H. 0.35** salão, TV e livros (conferir se `en_alice`, `en_treasure_island`, `en_three_men_in_a_boat` e `en_just_so` estão inteiros). **I. 0.36** Alt para deitar, inspecionar arma, Noite dos Ossos com arma de manivela, escopeta em cone.
  - **J. Depois:** mundo novo, dinheiro, filmadora, discoteca, esconde-esconde. **Mata-mata por último.** Detalhe de cada item: "ORDEM DOS PATCHES", mais abaixo.
- **Envio lento:** `tools/publicar/sobe.sh <V>` sobe em segundo plano e publica sozinho; olhar `build/sobe.txt`.
  - **ESTUDOS PEDIDOS (28/12): estudar e ir ajustando tudo.** Cada um logo antes do bloco dele; abrir imagens e exemplos, anotar 5 regras, aplicar e fotografar:

**Do usuário (28/12):** "pode vasculhar de verdade, não é pra ver rapidinho e já ir fazendo, vai pensando como se fosse algo sério mesmo". Notas, fontes e o que falta de cada tema: `referencias/estudos/README.md` (só a primeira leitura feita). Também pediu: não esquecer de atualizar o exe na pasta certa (`G:\jogos\POR-CARIA`).
**Pedido novo (28/12, do usuário):** "estudar sobre anatomia de olhos, pra fazer as pupilas mexerem direito, ajustar as bocas os recortes, acessórios dos bonecos clipando, ajustar diversas colisões do mapa, encaixar tudo direito e ir revisando sempre". Onde entra: 0.31.1 = pupilas, recorte das bocas e acessórios atravessando (sem mudar o formato das cabeças); 0.31.3 = colisões do mapa e móveis. Em toda versão: revisar encaixe em foto antes de entregar.
**Bronca justa (28/12):** pose de inclinar (Q/E) do jacaré dobrada no quadril como dobradiça; eu disse que estava boa sem estudar. "faz isso com tudo cara, é chato ter que dizer pra TUDO". A 0.31.0 só sai depois de estudar e refazer a inclinação e rever em foto grande TODAS as poses com arma.
**CORPO NOVO (28/12, com 3 fotos de bonecos do Sonic):** "eu tava pensando em corpos mais estilizados assim, mãos mais definidas, acho que seria melhor ter os 5 dedos pra ter mais referencias". Decidido: 5 DEDOS. Só proporção, desenho nosso. Medidas da foto (em % da altura): cabeça 47, tronco 19 de altura e 21 de largura (quase bola), braço e perna 5 de grossura iguais do começo ao fim, mão 13, punho grosso em rosca, pé 26 de comprimento e 17 de altura. Cabeças não mudam. Também: "pega referencias de jogos, de videos, de rigs, de bonecos menores fazendo".
**Junto do corpo novo (28/12):** "e teria que ajustar todos os rigs, e hitboxes e animações, e melhorar como os bonecos seguram as coisas em todos os jogos". Ordem: protótipo em 3 bichos para ele ver → 26 bichos → hitbox → animações → pegada em cada jogo. Dedo anelar = osso d3, segue a média do médio e do mindinho (as poses de 9 números continuam valendo).
**Fontes (28/12):** "pega referencias de lugares BONS ta pegando só do google imagens". Usar primeiro: Sketchfab (girar o modelo), ArtStation, Blender Studio, GDC Vault, gameanim.com, Animation Mentor, AnimSchool. Busca de imagens só para achar.
**Bocas (28/12):** "pesquisa a referencia das bocas de fantoches muppets". Estudar construção e fala de fantoche e usar só a lógica (nada copiado).
**Baixar modelos (28/12):** autorizado: "baixa modelos, procura modelos gratis, pode ir baixando, revisando, anotando e depois apagando". Só grátis, licença conferida, fora do projeto, medir, anotar em referencias/estudos e apagar.
**FEITO no protótipo (28/12):** mão de 5 dedos (d3 = anelar), corpo menor em cima, membros finos, pé 1,5 mais comprido, inclinação Q/E refeita (`tests/inclina_shot`). Cópia do anterior em %TEMP%/antes5. Lote dos 26 rodando. O usuário gostou da mão da Sophia e liberou baixar rigs e animações também.
**PEDIDO (28/12, durante o corpo novo):** estilizar mais o torso; estudar roupas e encaixar melhor; personagens com proporções diferentes e legais (a GATA está APROVADA: **não mexer mais nela**, nem usar como molde para os outros; cópia em %TEMP%/gata_ok); ajustar acessórios, chapéus, roupas e calças de todos.
**PEDIDO (29/12):** o corpo novo do BULDOGUE ficou "todo torto": estudar anatomias diferentes (cartoons, One Piece, personagens de peito largo) antes de refazer; estudar poses em 3D, rigs e gestos com a mão, baixando modelos de verdade (já autorizado).
**PEDIDO (29/12):** estudar sombreamento, iluminação e shaders, e mixagem de áudio, para melhorar o jogo inteiro; estudar a interface de jogos parecidos (PEAK, R.E.P.O.).
**PEDIDO (29/12):** estudar melhor CADA pose do jogo (braços cruzados melhorou, mas ainda clipava; ainda há personagens com roupa defeituosa); rabo com colisão contra as outras partes do corpo, e estudar como rabo funciona (modelos, anatomia e texto) em cada tipo de animal.
**PEDIDO (29/12):** melhorar o corpo do hipopótamo (Jonento): estudar personagens gordos, Eggman e afins.
**PEDIDO (29/12):** raposa nova "mais sensual": fazer como diva de filme noir (elegante, vestida, charme na silhueta/pose/voz; sem sexualizar), com estudo de personagens assim. O Jubisco continua.
**DECISÃO (29/12):** no lugar da raposa nova, uma LOBA (prateada, olhos âmbar, vestido de gala vinho, luvas, cantora de cabaré), no mesmo estilo diva noir.
**PEDIDO (29/12):** no estudo de roupas: ajustar a calça do Jubisco; sobretudo, jaleco e paletó COM FÍSICA (aba solta); ajustar a coroa do rei e estudar jubas de leão para deixá-lo mais bonitinho (aqui pode mexer na juba). Rabo: física só visual, SEM hitbox de dano nem colisão com o mundo. Jonento: barriga de fora aprovada; tirar a pele entre os pés.
**PEDIDO (29/12):** baixar modelos de roupa e tecidos (licença livre, fora do projeto, apagar depois), estudar tecidos e o movimento de cada um.
**PEDIDO (29/12):** capa de rei para o leão (com o estudo de tecidos). Capa, coroa, casacos etc. são ACESSÓRIOS: dá para tirar e pôr na personalização. Fazer uma maneira de o chapéu encaixar bem na cabeça de qualquer personagem, independente da roupa escolhida.
**ESCLARECIDO (29/12):** estudo das telas do PEAK e R.E.P.O. = como as INTERFACES e HUDs deles são feitos (olhar as imagens dos jogos), para melhorar as nossas.
**PEDIDO (29/12):** estudar interfaces de CONFIGURAÇÃO de jogo em livros e guias de gamedev e melhorar a nossa tela de opções.
**PEDIDO (29/12), para quando chegar a vez:** cenários (0.31.3 / 0.35): estudar bem a infraestrutura real de casas, cassinos, praças, depósitos e afins antes de modelar. Pavio Curto (0.33): estudar a interface do MULTIPLAYER do Buckshot Roulette.
**PEDIDO (29/12), logo depois da capa:** pulso da mão atravessando o fim da manga em alguns personagens; e trabalhar na LOBA.
**PEDIDO (29/12):** a roupa do Rei (leão) ainda não parece roupa de rei: estudar e refazer quando fizer as roupas.
**PEDIDO (29/12):** a loba (Lola Luar, `loba`/`wolf`) com tema de Chapeuzinho Vermelho: capa e capuz vermelhos, corpete com fita, vestido longo (diva elegante e vestida). A capa e o rabo não podem se atravessar.
**PEDIDO (29/12), logo depois da loba:** BOCAS e LÍNGUAS. Bicos e o Jacaré já estão bons (bocas longas). As dos OUTROS estão mal feitas: estudar cada tipo de animal abrindo a boca (cachorro, gato, leão, porco, burro, hipopótamo, macaco, coelho, sapo, ovelha...) e os fantoches tipo Muppets, e refazer a abertura parecida com o animal de verdade. Estudar a língua de cada animal (forma, comprimento, movimento) e melhorar a física dela.
**PEDIDO (29/12):** loba SEM cabelo branco, mais jovem (adulta) e charmosa; pulso certo em TODOS os bichos (roupa e terno), conferido em foto; juba do Leão MENOR, sem ficar gigantesca.
**PEDIDO (29/12):** rosto do Leão refeito: SEM óculos, dentes arrumados, cara de rei. Tecidos sem atravessar pernas e PÉS (colisão medida em cada bicho).
**PEDIDO (29/12):** BIGODES: estudar os pelinhos do focinho dos animais e refazer em TODOS: fininhos, suaves, com uma mini física. Ver o "negócio amarelo" no focinho do Jubisco.
**PEDIDO (29/12):** loba com o capuz ABAIXADO (nos ombros), sem o tracinho vermelho no focinho e sem o laço no peito; busto só com um leve volume.
**PEDIDO (29/12):** ORELHAS: estudar a orelha de cada animal e refazer a de cada um. CHAPÉUS com furo de verdade no lugar das orelhas, sem atravessar. Pulsos de todos.
**PEDIDO (29/12):** BARRA DA CALÇA no tornozelo igual ao pulso (não pintar o peito do pé). LOBA: o vermelho do braço vira manguito de tecido fino meio transparente, bem ajustado. BOCA POR DENTRO estudada como a dos Muppets (chão e céu de feltro, dobra no fundo, garganta escura, língua de feltro) e os personagens com uma TEXTURA LEVE DE TECIDO.
**PEDIDO (29/12):** ALMOFADINHAS DAS PATAS ("pantufinhas") nos mamíferos: sutis, na palma e na ponta dos dedos, mantendo os 5 dedos (e na sola do pé). LÍNGUA acompanha a boca nova, sem parecer chiclete jogado. CAVALO MALUCO: cabeça de borracha molenga, no espírito da máscara do meme (desenho nosso).
**PEDIDO (29/12):** ROUPAS DE TODOS: estudar os tipos de blusa e roupa que há no jogo e melhorar texturas e tecidos, gravatas e capuz ("se tiver flash de roupa, bota também": confirmar o que é); ajustar a ESPUMINHA do pescoço do Leopardo (gato cinza). BOCAS: revisar pescoço e clipagem com a boca muito aberta; LÍNGUA DE SAPO de verdade (presa na frente, bote). CALÇA DO JACARÉ: mais volume, boca de sino de pano com física. ROUPAS TROCADAS: Jacaré = aventureiro do deserto (colete de couro, calça mostarda rasgada, chapéu com dentes); Zé Galope (cavalo) = macacão jeans.
**PEDIDO (29/12):** DENTES: estudar a dentição real de cada animal e melhorar todos os que têm dente. COTOVELO do Leopardo torto na pose do aceno (procurar o mesmo nas outras poses com a mão no alto).
**PEDIDO (29/12):** Leopardo (gato cinza) SEM PÁLPEBRA parada; todos os personagens PISCAM (conferir um por um).
**ORDEM (29/12, noite):** publicar JÁ uma versão para ele testar antes de dormir; depois, sozinho durante a noite (quando o limite voltar): seguir os estudos, dar andamento em tudo e ir publicando.
**PEDIDO (29/12): OLHOS ESBUGALHADOS, mais jeitos (MANTER o atual e somar; estudar antes "3D cartoon eyes popping out"):** 1) cone de pele que sai da cara e termina em dois olhões chatos; 2) cone branco comprido e pontudo com a pupila na ponta (lobo do Tex Avery); 3) fileira de olhos repetidos saindo, cada par maior, com o queixo caindo até o chão; 4) olho amarelo com coração pulsando; 5) olhos que se soltam e voam em fila, com língua para fora. Seis imagens que ele mandou estão no transcrito da sessão (29/12). Fazer logo depois da publicação desta noite.
**PEDIDO (29/12):** CAVALO: melhorar a cabeça e o pescoço. PESCOÇOS longos demais bugam com ombro e corpo (cavalo, pato, galinha): encurtar e revisar todos.
**PEDIDO (29/12):** mão de CASCO ou de 2 dedos (cavalo, burro, porco, ovelha): POLEGAR em casco que combine, oposto aos dois dedos; refazer a pegada deles.
**ORDEM DA NOITE (29/12), trabalhar sozinho e ir atualizando este resumo a cada passo:** estudar armas e encaixar o melhor possível em cada personagem; melhorar rigs e animações SEM ombro torto, cotovelo errado ou mão virada para o lado errado; procurar animações grátis na internet; pôr gestos dos OLHOS, gestos de MÃO e gestos de CORPO TODOS NA MESMA RODA, com uma imagem bem feita para cada um.
**TELA AZUL (29/12, ~02:46):** ao abrir a 0.31.0 de teste o PC reiniciou. Windows: 0x000000D1 (erro de um DRIVER, ainda sem saber qual; despejo em C:\WINDOWS\Minidump\122926-16390-01.dmp, precisa de administrador). Na hora também rodavam a gravação de vozes e o envio do git. ENVIO AO GITHUB SEGURADO até descobrir; não rodar tarefa pesada enquanto ele joga.
**PEDIDO (29/12): EXPRESSÕES DE OLHO como no R.E.P.O.** (6 caras que ligam/desligam e se COMBINAM, até 3 juntas; ficam até desativar): bravo, triste, desconfiado, sono, maníaco (pupila pequena), feliz (pálpebra de baixo sobe). Para os players; nos bichos NPC quando combinar com a fala. Adaptar aos olhos de cada um; aparecer na mesma roda com imagem.
**PEDIDO (29/12): PATAS E PÉS.** Almofadinhas das mãos MAIS volumosas (o 1,6 mm ficou pouco), pôr também na SOLA dos pés; redesenhar os PÉS de todos ("faz algo mais bem desenhado, tá muito estranho"). Na madrugada, quando o limite voltar: encaixe das mãos nas ARMAS, estudando mão e arma juntas.
**Feito, falta foto e publicar:** caras dos olhos (6, misturam até 3) na aba Olhos da roda B; mãos, olhos e corpo na mesma roda, no salão e nas mesas; bichos fazem a cara da fala; PROTOCOL 20; teste `caras_teste` (sem janela: conta; `-- <png> bichos`: fotos).
**0.31.1, primeiro item:** arma na barriga: 32 poses ruins no encaixe_armas (jonento 11, jacaré 10, coruja 5, burro 4, guaxinim 1, caramelo 1); mãos todas certas. `falta_braco` puxa a arma de volta para dentro depois que `tira_do_corpo` afastou.
    - **Armas 3D cartoon** (silhueta grossa, poucas peças grandes, chanfro largo, cor em 2 ou 3 tons): 0.31.1 e 0.36.
    - **Efeitos de som** (camadas: ataque, corpo e cauda; variação de tom; volume parelho; som para cada toque): 0.32, com `lista_sons.py` e `nivelar_sons.py`.
    - **Organização de casa** (caminho livre de 90 cm, móveis em grupos, um ponto de destaque por cômodo, luz em camadas): 0.35, com `passeio_teste` e `luz_shot`.
    - **Interface de jogo** (hierarquia, menos texto, contraste, mesma margem e fonte em tudo): 0.32.
    - **Animações** (antecipação, atraso das pontas, arcos, peso): em todos os blocos.
    - **Bancos de coisas do Godot** (Asset Library, Godot Shaders, Kenney, KayKit, Quaternius, freesound): só licença livre, com crédito; juntar com `referencias/ferramentas_3d.md`.
- **Deixou o PC ligado (28/12): seguir sozinho pelo plano, publicando e mandando fotos no chat para ele revisar.**
- **Trabalho liberado por ele.** Seguir o **plano de volta** acima. Testar, publicar, mandar o que mudou com imagens e seguir. Ele vai ditando pedidos: anotar aqui sempre.
- `prints/x.png` aparece modificado no git de propósito: não incluir em commit.

## O que é o jogo hoje
- Mundo 3D em primeira pessoa para andar com amigos: salão, casa, quintal, praça, porão e discoteca. Quem cria o mundo é o host; os amigos entram pela rede do Radmin (portas 7777 e 7778). Fichas de mentira.
- **Mesas:** poker, dominó, blackjack, roleta, Cartada, sinuca, Pavio Curto e Donos da Praça. Dá para levantar no meio da partida (menos no Pavio Curto e na sinuca).
- **Modos na cripta:** mata-mata (3 mapas, times), Noite dos Ossos (ondas de esqueletos, 4 mapas) e esconde-esconde (mapas do mata-mata e a casa).
- 26 bichos com vozes, celular, filmadora, instrumentos, TV com filmes, livros, bar-restaurante com garçons, maquininhas. Português e inglês.

## LISTA DE PEDIDOS EM ABERTO (ditada em 28/12/2026)

### Ordem (aprovada por ele em 28/12)
Limite semanal em 87% no dia 28/12; volta em 03/01/2027 01:00 UTC. Na mesma semana saíram umas 12 versões grandes (0.17 a 0.28), cerca de 7% cada: o que resta dá um lote leve.
- ~~**Lote 1**~~ **feito na 0.29.0:** 1, 2, 3, 14, 15, 17, 20, 26 e o volume dos amigos do 13.
- **Depois que o limite voltar:** 2) texturas e luz (29, 16); 3) Noite dos Ossos (4 a 9); 4) interface e fonte (11, 12, 13); 5) assassino secreto e esconde-esconde (28, 10); 6) discoteca e DJ (18, 19); 7) mapas do mata-mata (27). Sons (21 a 24) e pasta de mídias (25) entram junto dos lotes.

### Pavio Curto (PRÓXIMA VERSÃO, 0.30.0, logo depois da 0.29.0)
- Tirar a barra de itens de baixo da tela. **8 lugares marcados** na mesa por pessoa; clicar no item na mesa e a mão pega. Adrenalina: clicar no item do outro, na mesa dele.
- Itens chegam numa **maleta** na frente de cada um (modelo pronto: `pavio_maleta.glb`, a peça `Tampa` abre): a pessoa tira cada um e põe no lugar que quiser. Com prazo, para não travar o online.
- **Carregar a espingarda:** ninguém recarrega na mão e nada de balas em roda. A arma aparece no meio, a câmera chega perto, mostra os cartuchos nela (de 2 a 8, sempre pelo menos um cheio e um seco, perto de meio a meio: 4 e 4, 5 e 3), a arma fecha, a câmera volta e começa.
- **A cadeira se desmonta inteira no tiro:** estoura em pedaços que voam, com barulho de madeira, e depois se junta de novo no lugar.
- **Até 6 de vida** e um **painelzinho analógico** (de objeto mesmo, na mesa) com a vida de todo mundo, no lugar dos nomes lá em cima.
- Conferir de novo a tela das outras coisas com arma (ele pediu interfaces melhores).

### Mata-mata
1. **Inclinar no Q e no E** para espiar na quina da parede. Hoje o Q volta para a arma anterior (mudar de tecla) e o E é usar/socorrer nos Ossos (não pode brigar). Os amigos precisam ver o corpo inclinado, e a cabeça que leva tiro vai junto. Código: `arena_jogador.gd`, `arena_outro.gd`.
2. **Derrapar (slide):** correndo + Ctrl, para jogadas mais interessantes.
3. **Aviso de dano melhor:** ficar claro que está apanhando e de que lado. Hoje: `arena_tela_mira.gd` e `arena_tela_hud.gd` (`levei`).

26. **Vida durar mais** no mata-mata: hoje se morre rápido demais. É um modo "pra ficar fazendo graça", não competitivo. Rever vida, dano e cura com boas referências.
27. **Mapas do mata-mata mais estratégicos**, estudando boas referências de disposição.

### Mata-mata: tiro e dano (28/12, pedido novo; fazer logo depois da 0.30.1)
- **Animação de dano** dos personagens bem melhor.
- **Vida 100** (não 220): baixar o dano das armas na mesma proporção.
- **Hitbox** dos bonecos, das armas e das balas: "tá muito ruim". A **escopeta de perto** não pega direito.
- **Tiro no cenário:** a bala atravessa garrafa (que quebra) e acerta quem está atrás; madeira e parede protegem de verdade, conforme o material.
- **Coisas que estouram:** barril de água fura e jorra água, garrafas, caixas. "Um negócio bem complexo mesmo."
- Junto das balas espalhadas pelo mapa, pôr também **itens de comer**.
- Ele perguntou se vale trocar de engine: recomendei **ficar no Godot**.
- **Deitar com a arma no Alt** (mata-mata e Noite dos Ossos): deitado = precisão máxima. Os amigos veem deitado, e a hitbox deita junto.
- **Inspecionar a arma** com um botão: a pistola gira no dedo, as outras o boneco vira e olha dos lados.
- **Mira física da pistola** (olhar pela alça e massa): "muito ruim ainda".
- **Escopeta** = maior dano de todos de perto. **Sniper (AWP, o nosso Olheiro)** = dano fixo de longe; sem mirar, a pior precisão de todas.
- **Escopeta em cone (vale já na Noite dos Ossos):** cada bago é um tiro de verdade. De perto todos acertam numa área pequena, com dano enorme, e **pega dois bichos lado a lado, forte nos dois**; quanto mais longe, mais espalha e menos dano dá.
- **Piano do cenário** tocável; levou tiro, faz barulho de piano estourando.
- **Mesas do cenário** altas demais para os bonecos: diminuir (usar a tabela de medidas do boneco).

### Noite dos Ossos (reformular)
> **DESENHO QUE VALE (28/12, ele corrigiu; passa por cima do que estiver diferente abaixo).** Ele achou o modo atual "todo errado": é para **defender uma área**.
> - **Uma casa gigante** por mapa, no tema dos mapas que ele já falou. **Não** começar trancado num cantinho e ir liberando áreas: o andar de baixo já é grande e aberto desde o início.
> - Dentro da casa, **alguns lugares pagos**: por exemplo, pagar para abrir a passagem ao segundo andar.
> - **Muitas janelas e portas** com **estacas de madeira**. Os esqueletos arrancam, a gente prega de volta e **cada conserto dá dinheiro, com barulhinho de dinheiro**.
> - Os esqueletos **sempre vêm de longe, andando** até a casa. **Nunca nascem perto da gente**, nem dentro da casa.
> - **Ondas maiores** que as de hoje (`POR_RODADA` começa em 6), chegando juntos. Por número de gente, aumenta **só um pouco**: 1 pessoa = quantidade justa; 3 pessoas = já um pouco mais. O dano deles continua baixo no começo.
> - **Classes** (não esquecer), com **ícone e descrição** do que cada uma faz, também na tela de dicas. O mesmo para os **itens iniciais**: ícone e descrição.
> - **Pedido de 28/12 (quando for mexer no modo, não agora):** antes de desenhar, ver **imagens e plantas dos mapas** do COD Zombies e do Michael's Zombies e, se der barato, a **legenda de um vídeo** que explique tudo. Entender como se anda neles: ninguém entra em qualquer lugar nem pula por cima de tudo; os caminhos são fechados e se abrem de propósito (conferir se há pulo).
> - **Mais armas** (ainda tem pouca), cada uma configurada de um jeito que faça sentido.
> - **Nada de onda de um bicho só.** Os tipos vêm misturados: um mais rápido ou especial aparece sozinho no meio dos normais. Ondas mais balanceadas.

4. **Lugar mais fechado**, sem tanta área aberta, e mapas mais estratégicos. Um deles bem no espírito dos mapas do COD Zombies (planta nossa).
5. **Tábuas nas janelas e portas** por onde os esqueletos entram: eles arrancam, a gente prega de volta e **ganha dinheiro consertando**.
6. **Mais sombrio:** pouca luz, difícil de enxergar, nada de clima animado.
7. **Ler direito as wikis** do COD Zombies e do **Michael's Zombies** (Roblox, co-op; ele acha a melhor base) e ter tudo o que há lá: caixa misteriosa, a arma mais poderosa de todas (rara), todos os power-ups. Já existem: Caixão da sorte (caixa), 4 bebidas, Forja e 4 prêmios (`ondas_regras.gd`). Faltam as tábuas e a arma suprema; comparar o resto com as wikis.
8. **Misturar ideias de dois FPS roguelike:** **CRUEL** (https://store.steampowered.com/app/2689470/CRUEL/) e **Mullet MadJack** (nome entendido do ditado; ele ainda não confirmou). Nomes, visual e sons nossos.
   - **Pedido de 28/12 (mais detalhes; fazer no lote 3):**
     - Dano dos esqueletos bem menor nas primeiras rodadas e número fixo por rodada, sem vir multidão (primeiro ajuste já na 0.29.0; conferir de novo com as wikis). Sozinho: morreu, acabou, vale o recorde. Com amigos: fica caído um tempo e alguém revive.
     - A cada tantas rodadas vem um **chefe** junto (hoje: Rei dos Ossos de 5 em 5; caprichar).
     - Esqueletos mais temáticos e sorteados: só **tênis e chapéu** (calça talvez; camisa não), e em **poucos** deles. O rapidinho com algo de corredor.
     - **Classes** escolhidas antes: médico (revive mais rápido e, a cada 3 a 5 min, recupera um pouco da vida de alguém) e outras com um pouco mais de dano na arma delas. Cada classe começa com uma arma, com mais balas dela, e carrega mais balas dela.
     - **Vários tipos de pistola inicial**, das antigas às modernas (nomes nossos).
     - Animação de **olhar e rodar a arma** e **várias animações de recarga**. Ele lembra de um jogo com muitas animações de recarga e não sabe o nome: procurar.
     - Os esqueletos **nunca nascem em lugar aleatório**: só em áreas certas, sempre as mesmas (janelas com tábuas, buracos), num mapa fechado.
     - **Escopeta de perto:** o esqueleto voa para trás e se desmonta, osso para todo lado. Cada arma com o seu impacto.
     - **Tiro na cabeça** com mais dano e mais dinheiro (reforçado na 0.29.0; mostrar bem na tela).
     - **Terceira pessoa** como opção, com a câmera bem ajustada (sem entrar em parede).
     - **Colisão:** não travar em quininhas; deslizar pelas quinas dos mapas.
     - Vida dos esqueletos baixa no começo (primeiro ajuste na 0.29.0).
     - **Mapa novo principal:** um prédio fechado e gigante de 3 ou 4 andares. Embaixo bem espaçoso; subindo, mais apertado, com salinhas. Áreas trancadas que se **paga para abrir**, subindo, e nelas ficam as outras armas à venda.
     - **Baú (caixão da sorte)** em lugares fixos, alternando entre eles.
     - **Cemitério do lado de fora**, à vista de longe (pelas janelas): os esqueletos saem das covas de lá, vêm andando, e dá para atirar neles no caminho. Também entram por outros pontos fixos.
     - Wiki dele, tipos e comportamento dos zumbis: https://callofduty.fandom.com/wiki/Zombie
     - Mapa de referência que ele mandou (Nuketown Zombies, só a ideia da planta): https://call-of-duty-zombies.fandom.com/pt-br/wiki/Nuketown_Zombies
     - Left 4 Dead 2 (mandado por ele; olhar reviver, hordas e inimigos especiais): https://left4dead.fandom.com/wiki/Left_4_Dead_2
     - Wikis dele: https://cruel.wiki.gg/ e https://michaels-zombies-roblox.fandom.com/wiki/Michael%27s_Zombies_Wiki
9. **Jogar só com pessoas, sem NPC, ou sozinho:** já dá (Bichos em 0 na tela de espera); deixar mais claro na tela.

### Esconde-esconde
10. **Estilo Prop Hunt do Garry's Mod:** poder **definir quem procura**; quem morre fica em **câmera livre** vendo tudo (hoje quem é achado passa a procurar). O outro jogo que ele lembra, com cópias de si mesmo, fica para depois.

### Pedidos em aberto, por jogo (28/12; os detalhes estão nas listas de baixo)
- **Pavio Curto (roleta russa):**
  - Feito na 0.30.0: clique atira (a tela engolia o clique; `clique_pavio` testa com clique de verdade), botão "Em mim mesmo" sem mostrar aos outros, suspense antes do tiro em si, corpo voa longe, câmera presa à cabeça de quem cai, última vida fica no chão com a cadeira, sem mortal na vitória, lupa quebra na mesa.
  - Falta: **mãos no estilo Hand Simulator** (mexer a própria mão e os dedos em primeira pessoa, com graça); maleta e pegar item clicando; painel analógico de vidas; cadeira que se desmonta; **modos de blefe** do Liar's Bar; casa própria na praça.
- **Mesas de poker, blackjack, roleta, Cartada, dominó, Donos:** interfaces mais simples; assentos na medida.
- **Salão, casa e praça:** mundo novo, casa separada do cassino, quintal atrás da casa, tudo interagível, árvores com vento, casinhas piscando, dardos, faroeste, fliperama, sala da TV, partitura.
- **Bichos:** chat no canto com Mundo e Players; andar próprio; roupas; **conversas melhores usando o diário** `user://conversas.jsonl` (opção "Guardar as conversas com os bichos", desligada de fábrica: só texto, só a fala de quem ligou, só naquele PC). Ler o arquivo dele em `%APPDATA%/Godot/app_userdata/` e escrever respostas novas para o que ficou sem assunto.
- **Mata-mata, Noite dos Ossos, esconde-esconde:** ver os lotes; modos novos no fim.
- **Voz:** RNNoise/Speex, aba no jeito do Discord. A boca exagerada no grito (0.30.0) é **só dos jogadores**, nunca dos bichos.
- **Dinheiro e loja:** ver a lista.

### ORDEM QUE VALE (28/12, a mais recente; passa por cima da ORDEM NOVA abaixo)
**1. Jogo padrão (sinuca e salão) → 2. TV e livros → 3. Noite dos Ossos → 4. o resto → MATA-MATA POR ÚLTIMO ("é o mais foda-se de todos").**
- **CORPO PADRÃO (28/12, ele aprovou; vem antes das mãos e animações):** um tamanho só em todos os modos (hoje: salão 1,25, sinuca 1,45, em pé na mesa 1,12, sentado 1,0); braços 10 a 15% mais compridos, pernas um pouco; ombro, cotovelo e quadril na mesma altura para todos; um pouco mais finos nos braços e pernas, **mas gordo continua gordo**; cabeças e roupas não mudam; hitbox justa e igual. Mesas e cadeiras na medida. **Revisar tudo**: "é muito chato ter que ficar falando umas coisinhas simples".
- **Animações: sempre um agente de fundo estudando referências reais** (sites, posições do corpo, vídeos, quadros) antes de mexer. **Joinha está com o dedo torto**: consertar primeiro.
- **Braços esticados ("tudo alongado, tudo errado")**: o braço não pode virar borracha; quem chega perto é o corpo. Revisar e testar em todos os bichos e modos.
- **ORDEM DOS PATCHES (28/12, ele mudou: visual e som para já; Pavio e bichos para a frente; passa por cima das outras ordens):**
  - **0.31** corpo, braços, hitbox, joinha/mãos, sinuca + encaixe nos bichos (barbas, cachimbo, rabo, roupa atravessando)
  - **TODAS as coisas pequenas entram já na 0.31** (28/12): as da lista "Salão (ajustes rápidos)", som da TV, corpo caído com colisão e voz, encaixes. O grande vai ficando para depois.
  - **Corpo de mascote (28/12, pedido):** estudar chibi, criança e anão; proporção no estilo Sonic e Looney Tunes SEM copiar (tronco em ovo, braço e perna em tubo, mão e pé grandes); conferir as rigs; pulso não pode girar mais que o de verdade. **Não mexer nas cabeças** (é o que está bom). Dedos: ficou em 4; perguntou se 5 (como o Sonic) seria pior: não, só mais trabalho.
  - **Feito (28/12):** corpo novo (`TB, TP, PEZAO` em `blender_chibi.py`), pulso com limite de verdade (`_pulso_real`), bordas de roupa e pintura limpas (`cruza` em `pintar`, bainha, `alisa_normais`), mãos juntas sem atravessar (`MAOS_JUNTAS`), golas de todos.
  - **Hitbox (pedido: só cilindros, simples e leve):** cinco por boneco (cabeça, tronco, pernas e um em cada braço), iguais para todos, em `arena_alvo.gd`; só conta, sem corpo de física.
  - **Móveis na proporção do corpo (28/12, irritado com a sinuca):** ninguém se deita na mesa para jogar. Proporção de gente de verdade: tampo um pouco abaixo do quadril (~0,87 da altura dele), tronco dobrando pouco, pés no chão. Mexeu no tamanho do boneco = mexer no móvel junto, e olhar em foto ANTES de seguir.
  - **ALTURA de TODOS os móveis do jogo na medida do boneco (28/12, repetido e irritado):** bancos, cadeiras, sofás, mesas, balcões. "Tu tá botando uns bancos altíssimos." Sinuca: comprimento de sinuca de verdade, só a altura desce. Alvo na escala 1,25: assento ~0,24 do chão (hoje 0,37 a 0,69), pé no chão.
  - **Isso vale para TODAS as mesas de TODOS os jogos** (sinuca era só exemplo): boneco encaixado na mesa como uma pessoa, nunca de braços abertos e duro.
  - **Mão:** a palma é minúscula perto dos dedos; palma maior, dedos mais curtos, rig de mão de verdade.
  - **Referência de mão que ele mandou:** `referencias/privado/mao_joinha.webp` (luva de desenho: palma grande, três dedos gordos empilhados sem vão, polegar grosso saindo da palma em curva, ponta redonda). Só para olhar.
  - **Modelar a mão de verdade no Blender** (28/12), em TODOS os gestos, com malha limpa como nas referências; ele liberou **usar modelos gratuitos** da internet (só CC0 ou licença que permita, com crédito).
  - ~~Organizar as pastas dele~~ feito em 28/12: `GODOT` = fazer o jogo, `POR-CARIA` = jogar.
  - **Roupa no pescoço do Caramelo** torta (28/12): arrumar a gola.
  - **Rabo com física** em todos os bichos (28/12): balança e fica para trás quando o corpo anda ou gira.
  - **Mão de 4 dedos** (28/12): polegar, indicador, o do meio (médio + anelar juntos, mais largo) e mindinho; fechados, ficam paralelos.
  - **Arquétipos, poses, temática e paletas** (28/12): estudar referências e aplicar em cada personagem (forma, pose parada e cores).
  - **Estudar ANTES de mexer** (28/12): abrir e olhar imagens de referência, não só ler o resumo da busca.
  - **Colisões e hitboxes** (28/12): revisar TODAS (salão, móveis, corpos, armas), estudando antes, com formas simples e baratas.
  - **Língua** (28/12): continua para fora, mas MOLE (balança quando a cabeça mexe); sapo, caramelo e guaxinim têm; o Pitoco (chihuahua) não tem mais.
  - **Mão cartoon certinha no joinha** (28/12, terceira vez que pede).
  - **0.32** visual e som (telas simples, fonte, texturas, luz, sons melhores, voz sem ruído) + Oficina
  - **0.33** Pavio Curto (mãos Hand Simulator, conferir maleta/painel de vidas/cadeira, blefe)
  - **0.34** resto dos bichos (presets, tirar clássicos, andar próprio, conversas, chat Mundo/Players, vozes em inglês)
  - **0.35** salão, TV e livros
  - **0.36** Alt para deitar, inspecionar arma, Noite dos Ossos e escopeta em cone
  - Pedido de 28/12 para a 0.36: **botão de inspecionar a arma** (não esquecer) e, na Noite dos Ossos, uma **arma de girar manivela** (metralhadora de manivela: a mão gira de verdade e a cadência sobe com o giro).
  - Depois: mundo novo, dinheiro, partituras, filmadora, discoteca, esconde-esconde. **Mata-mata por último.**
- **OFICINA (28/12, logo depois do corpo padrão):** modo só do PC dele, ligado por um arquivo especial ao lado do exe (os amigos nunca veem). Ver hitboxes e ligar/desligar cada uma; apontar para uma coisa e ver nome, tamanho e **sons dela, ouvir outros e escolher**; mover/girar/escalar o item na mão; tecla de **marcar defeito** (foto + lugar + texto) salvando num arquivo que o Claude lê. Não é editor do Godot: tem que ser fácil.
- **Deitar com a arma no Alt** entra nesta rodada (ele repetiu).
- **Sinuca (primeiro de tudo):**
  - Depois da tacada a **câmera trava**: tem que dar para olhar e andar vendo as bolas.
  - Bolas às vezes **glitcham no meio da mesa**; colisões não batem direito.
  - **Ícones das bolas** no topo: as listradas estão tortas, sem listra de verdade. Fazer modelinhos 3D.
  - Rodeando a mesa (sem ser a vez): **segurar o taco**, não só a arma. E o boneco segura a **arma de costas**: corrigir.
  - **Altura do taco na bola** (efeito): bater embaixo puxa a bola de volta, em cima ela segue, dos lados gira, como no bilhar 3D.
  - **Mãos no taco:** a mão da mesa fica **parada**; só a de trás puxa e empurra. Hoje as duas vão junto. "Tem que ser ajustado muito, muito bem."
  - **Mesa** um pouco mais baixa.
  - **Quepe do Comandante Bicudo:** a viseira está na altura dos olhos e solta do quepe; juntar e assentar na cabeça.
- **Salão (ajustes rápidos):**
  - Ver a **minha própria boca mexendo** quando falo.
  - **Braços no Q e E** colados na câmera e moles: levantar firme, como no **Big Walk** (pesquisar como é).
  - **Pular em cima das coisas** com facilidade (cadeiras de praia etc.). **Derrapar também no salão**, sem limitação.
  - **Itens do quintal** (a carne e outros) todos interagíveis. **Comer** leva o item acima da boca: levar à boca. **Casca de banana** mais bem feita.
  - **Balanço:** mãos segurando as correntes, corpo solto, física melhor.
  - **Fonte da praça:** água e colisão. **Casas** do salão organizadas.
- **Levantar da cadeira** ainda não está bom, segundo ele: jogar a 0.30.1 e conferir o que sobrou.

### ORDEM NOVA (28/12, depois da 0.29.0; vale mais que a ordem dos lotes)
**Primeiro os ajustes nos jogos que já existem; modos novos por último.**
- **0.30.0 FEITA (28/12):** banco da praça, gata no caixote, cartas da Cartada, garçons/pista do quintal/basquete fora, portas, grilos, passos, cumprimento, dança na discoteca, eco, corte de barulho, fila da voz, tiros (som, sem preto, escopeta, bala, recarga com a mão, nome na cabeça), botões redondos. **Ficou para a próxima:** medidas dos outros assentos (`medidas_teste` mede; cadeiras das mesas a 0,42 e bancos altos), interfaces de cada jogo, vida e munição no estilo de poker, medir o atraso do microfone com ele, grito junto com o tiro.
- Sobras da lista da 0.30.0: **tabela única de medidas do boneco** e conferir todos os assentos; interfaces de todos os jogos (simples, ícones, vida e munição no estilo de poker); atraso do microfone.
- **0.31.0, bonecos e conversas**
  - **Levou tiro (28/12):** o jogador caído (corpo mole) continua com colisão, para os outros empurrarem, e a voz sai de onde o corpo está, não de onde levou o tiro. **TV:** os áudios dos canais estão errados, pôr os certos.
  - **Livros (28/12):** sempre **completos**, nunca cortados no meio. Preferir obras curtas (fábulas, contos) de **até ~30 minutos** de leitura. **Nas duas línguas**, traduzindo quando não houver versão pronta. Conferir se algum dos atuais está cortado.
  - **Personalização (28/12):** **presets** de personagem editado (salvar, dar nome, trocar com um clique). **Tirar os bonecos clássicos.** **Bigode, barba, cachimbo, charuto e tudo da boca e do pescoço encaixados em cada bicho** (cada um tem boca, dente e pescoço em lugar diferente: tabela por bicho, foto de todos com `acessorio_shot` e corrigir um por um). A barba atual é "um monte de bola": pode ficar, mas pôr **mais barbas** e mais opções.
  - **Mãos com mais animação:** o cumprimento sai com a mão toda dura; dedos e pulso soltos em todos os gestos. "Isso é um negócio que tem que ficar bonitinho", ele já pediu várias vezes.
  - **Rabo com física solta** em quem tem rabo (jacaré primeiro): mole na medida, nem duro nem gelatina.
  - **Armas e itens também em pé nas salas de jogo** (hoje só no salão).
  - **PRIMEIRO, chat no canto (estilo Roblox):** nada de balão em cima da cabeça. Em cima à esquerda, como já é nas mesas (`ui/papo.gd`): nome do bicho bem pequeno e a fala. Dá para digitar. Duas abas para escolher: **Mundo** (bichos e todos) e **Players** (só gente).
  - **Andar único de cada bicho** (a gata Madame Mia, vidente: mão na cintura, desfilando, charmosa), corrida melhor, mais poses paradas próprias.
  - Rig melhor sem perder o jeito duro e engraçado; **roupa atravessando** consertada em todos; física simples e leve nas roupas soltas.
  - **Conversas refeitas:** responder "como tá o dia?" e afins com assunto de verdade. Estudar como as pessoas conversam em páginas públicas, mas escrever falas nossas, sem copiar conversa de ninguém.
- **MUNDO NOVO: praça no centro e cada coisa no seu prédio (28/12, grande; "não precisa fazer por enquanto").** Fazer junto com os pedidos de salão, faroeste, TV e quartos abaixo, para não mexer duas vezes:
  - **Começa na praça**, maior, com árvores e vento, e tudo separadinho em volta.
  - **Cassino** sozinho no seu prédio, com a **discoteca** embaixo. Hoje a casa está grudada nele: separar.
  - **Casa** à parte e organizada, com o que já tem (sala da TV e livros, cozinha, banheiro, quartos com dono) e o **quintal atrás dela** (hoje fica no meio do nada).
  - **Roleta russa** ganha casa própria na praça. O **depósito** solto some ou vira parte de algum prédio.
  - **Mata-mata** com entrada própria, separada do resto. **Faroeste** em área própria.
  - Prédios de cidade ao fundo.
- **Salão de rico e fliperama (pedido de 28/12; número a definir, depois da 0.31.0):**
  - Cassino: tirar o basquete; **área de comida** de verdade e **área de cassino** com mais máquinas, melhor modeladas; conferir se todas funcionam (a de garra: clicar desce, dá para pegar o prêmio?) e melhorar a física delas. A de arremessar bolinhas está boa, só melhorar.
  - Prédio maior por fora, teto mais alto e bonito, **lustre grande no meio**, cara de lugar rico; nada de prédios passando por cima do telhado.
  - **Fliperama:** máquinas de Tetris e cobrinha (já existem no celular), Pong para 2, luta simples com os nossos bichos e um mini beat'em up. Procurar versões prontas de licença livre.
  - **Área nova de faroeste** (mudou de ideia: não é mais na praça): chão de areia, cavalos passando, **bar de cowboy antigo** com a porta de saloon que já existe (um pouco mais baixa) e o **tiro ao alvo** dentro.
  - **Bicho novo: cavalo**, com cabeça de borracha molenga, no espírito do meme da máscara de cavalo (desenho nosso).
  - **Sala da TV só com TV e livros.** O piano de cauda sai de lá e vai para um palquinho no bar; no bar de faroeste vai um **piano antigo de armário**. (Na 0.30.0: bicho não toca piano com a TV ligada.)
  - **TV:** som dos próprios vídeos no lugar da música (só material livre, com crédito) e trocar de canal clicando na própria TV, com o seletor girando.
- **Partitura para tocar (28/12):** folha no piano e no teclado, gerada das músicas/MIDIs que já estão no jogo, mostrando as **teclas do computador** na ordem e no tempo certos. Música nova: aceitar MIDI (PDF de partitura é leitura por imagem, falha muito; só tentar se ele insistir).
- **Tudo do mapa tem que ser interagível (28/12):**
  - Nada de item pequeno só de cenário: panela no fogão, louça, enfeites, tudo dá para pegar, pôr e mexer. O que não der, sai.
  - **Estante menor só com os livros que abrem**; pôr mais livros se achar (domínio público).
  - **Dardos** em outro canto: hoje estão "no nada".
  - **Quartos com dono:** cada pessoa escolhe o seu. **Áreas de fora** acessíveis (o que se vê, dá para ir).
  - **Casinhas da praça com textura piscando** (faces no mesmo plano): achar e consertar todas.
  - **Praça com mais árvores e vento**, folhas mexendo por shader (leve).
  - Pode aumentar o jogo, desde que não pese ao rodar. (Limite: 2 GB por arquivo no GitHub, e a internet dele leva ~1 h para enviar 1 GB: **diminuir o exe** ajuda muito.)
- **Dinheiro que faz sentido (28/12):** minijogos (tiro ao alvo, fliperama) **pagam fichas**, para quem quebrou poder voltar; o **dono da sala** pode dar fichas; **enviar e emprestar fichas pelo celular**; **loja** para gastar, principalmente personalização. Ideias de loja: chapéus, óculos e roupas raras; camisa e verso de baralho próprios; formato das fichas; mesa com o seu feltro; danças e emotes; placa com título embaixo do nome; toque de celular; pintura das armas e do taco; efeito de vitória (confete, chuva de fichas); móveis para um quarto seu; pagar uma rodada para a mesa. Sempre ficha fictícia, sem dinheiro real.
- **Filtro de ruído no microfone (0.31.0):** opção Desligado / Fraco (**Speex**) / Forte (**RNNoise**, o mesmo do OBS). Os dois são BSD: pôr o crédito. Caminho: DLL GDExtension guardada dentro do exe e copiada para `user://` ao abrir, para continuar sendo um arquivo só (RNNoise trabalha a 48 kHz em blocos de 10 ms). Aba Microfone mais caprichada, no jeito do Discord (barra ao vivo com o corte marcado).
- **0.32.0, Pavio Curto:** 8 itens na mesa, maleta, clicar e pegar, cena da espingarda, até 6 de vida com painel analógico, cadeira que se desmonta.
- **0.33.0, cenário e desempenho:** **noite que pareça noite** (hoje o clarão ilumina como dia; a luz tem que combinar com a lua) e céu melhor; **quintal**: fora da cerca é um infinito vazio, pôr paisagem; cooler com cerveja, refrigerante e **marshmallow para assar na fogueira** e ficar conversando; refazer no Blender os modelos fracos; sapato da Maçã melhor modelado (conferir: ele disse também que "tá direitinho já"); texturas, luz, água com física, fonte, nuvens, prédios ao longe; memória, nada rodando longe do jogador, conferir a placa de vídeo (Vulkan / Direct3D 12).
- **0.34.0, Noite dos Ossos:** seguir o quadro "DESENHO QUE VALE" (casa gigante para defender); ler as wikis inteiras primeiro; classes, chefe, reviver, pistolas, mapa fechado de vários andares, tábuas.
- **No fim, modos e coisas pesadas:** telefone/instrumentos/emotes na cripta, esconde-esconde, discoteca e DJ, mapas do mata-mata, assassino secreto, NPCs, arena de itens.
- **Áudio:** trocar os sons conforme ele mandar (`LISTA_DE_SONS.md`), em qualquer versão.

### Sempre
- **Wiki que ele mandar: ler a wiki inteira**, todas as páginas, e guardar um resumo em `referencias/` antes de desenhar o modo. Ainda não foi feito com nenhuma das que ele mandou em 28/12.
- A cada versão publicada, trocar também o `build\PorCaria.exe` dele e conferir o atualizador do GitHub (da 0.20 à 0.28 ele recusava arquivo acima de 400 MB; consertado na 0.29.0, mas quem tem versão velha precisa baixar a 0.29 à mão uma vez). O limite do GitHub é 2 GB por arquivo: não deixar o jogo passar disso.
- Som de passos desligado em todos os pisos (`LIGADO` em `passos.gd`), a pedido dele.

### Dentro dos modos da cripta (pedido de 28/12)
- No mata-mata, Ossos e esconde-esconde: usar **telefone, instrumentos e emotes** no meio da partida, para fazer graça.
- No esconde-esconde, quem virou objeto também toca: o som sai para todos, mas o caçador **não vê** o instrumento.

### Modo novo: arena de itens aleatórios (inspirado no Item Asylum, do Roblox)
- Todos lutam entre si e cada um recebe itens sorteados. Wiki que ele mandou (ler antes de desenhar o modo): https://item-asylum-wiki.fandom.com/wiki/Item_Asylum_Wiki . Nomes, itens, visual e sons têm que ser nossos.

### Roleta russa com modos de blefe (28/12, inspirado no Liar's Bar)
- **Fica dentro da roleta russa que já existe:** ao sentar, escolher o modo. Quem é pego mentindo (ou acusa errado) puxa o gatilho. Aproveitar as cartas e as regras de poker que já temos.
- Modos: blefe com cartas (variações Devil e Chaos), dados do mentiroso (e "na mosca"), pôquer do mentiroso.
- A wiki https://liarsbar.fandom.com/wiki/Liar%27s_Bar_Wiki só tem 12 páginas curtas, quase todas de personagens, sem regras. **Regras completas:** https://www.debigare.com/how-to-play-liars-deck-from-liars-bar-full-rules-and-variants/ ; também https://en.wikipedia.org/wiki/Liar%27s_Bar e https://shapes.inc/fandom/liar-s-bar/game-modes . Nomes, visual e bichos nossos.

### Modo novo: misturado com os NPCs (mais para a frente)
- Mapa grande cheio de NPCs fazendo tarefas; os jogadores parecem NPCs e têm tarefas para cumprir. Os caçadores precisam descobrir quem é gente. Se matarem NPCs demais, perdem. Tarefas prontas antes do tempo: os escondidos ganham; acabou o tempo: os caçadores ganham.
- Ele não lembra o nome do jogo. Candidatos para conferir: SpyParty, Hidden in Plain Sight, Unspottable e o modo Guess Who do Garry's Mod.

### Modo novo: assassino secreto (estilo Murder)
28. Entra pelo **mesmo portal da cripta**. Um **assassino secreto** mata sem ser descoberto, um **detetive** e os **comuns** fazendo tarefinhas simples (consertar máquinas etc.), algumas **em dupla**. Lembra Among Us, mas é o estilo Murder. Usar os cenários que já existem. Pensado para gente de verdade, uns 6 ou mais; **deixar entrar com menos e pôr bots só para ele testar**. Nome, visual e regras próprios.

### Interface e configurações
11. **Botões e telas "sem graça":** redesenhar, com cara profissional; pegar ideias de outros jogos.
12. **Fonte nova** que combine com o jogo: criar ou achar grátis (licença livre, com acentos). Hoje: Lilita One.
13. **Configurações reformuladas.** O volume de cada amigo sai do ESC e vai para Áudio > Jogadores.
14. **IP escondido** na entrada, com um olhinho para mostrar. (É o IP do Radmin, não o real.)
15. **Opção de tirar todos os NPCs do mapa:** só quem criou o mundo, já dentro dele, e vale para todos. Ficam os dealers (a Maçã é obrigatória) e os que são só cenário. Combinado, se ele não disser o contrário: o sapo DJ fica; os garçons saem e o pedido do cardápio aparece direto na mesa.

### Cenário e visual
- **Pedido de 28/12, fazer no lote 2 (texturas e luz):**
  - **Água com física** em todo lugar que tem água: ondas, respingo e anéis quando alguém entra ou algo cai, e não uma chapa parada. A **fonte do meio** também está dura: jatos e gotas caindo de verdade.
  - **Nuvens no céu.**
  - **Otimizar:** o que está em outra sala ou longe não roda nem desenha (bichos, luzes, sons, água, TV), e a memória cai. Em 28/12 o jogo aberto dele (0.28.0) usava 1,9 GB. Medir com `fps_teste` antes e depois.
  - **Prédios de Las Vegas ao longe:** não se chega lá, então trocar por imagens recortadas mais bonitas, com a enganação dos mapas do GMod (um cenário pequeno e distante que parece enorme e acompanha a câmera).
16. **Luz e cores mais naturais:** hoje está "sintético, não tá bonitinho". Pesquisar shaders e correção de cor de licença livre, cuidando do peso.
29. **PRIORIDADE DE QUALIDADE: texturas de chão e parede.** Está "muito seco, muito liso". Achar o equilíbrio: textura de verdade e natural, sem ficar sintético, sem ultra detalhe e **leve**. Buscar texturas CC0 (ambientCG, Poly Haven). Combina com o item 16 (luz).
17. **Janela da cozinha de verdade** (hoje são placas azuis; `_janela()` em `casa.gd`, a mesma dos quartos) ou tirar.
18. **Discoteca muito maior:** quase do tamanho do salão, só que embaixo, com palco e mesa do DJ maiores.
19. **Equipamento do sapo DJ refeito:** estudar fotos do CDJ-3000X e do mixer e modelar em detalhe, sem logo nem marca (`tools/blender_disco.py`).

### Som
20. **Passos altíssimos:** baixar bastante no mundo todo (`passos.gd` no salão; `PASSOS`/`pisada` em `arena_arma.gd`).
21. **Som dos filmes da TV:** hoje é uma música nossa sem relação com a cena (`CANAIS` em `tv_canais.gd`; o som original foi tirado). Pôr som que combine com cada filme.
22. (Lista feita: `LISTA_DE_SONS.md`, refazer com `tools/lista_sons.py`. Falta ele mandar os áudios. **Mais para a frente:** opção com o volume de cada som.) **Áudios "muito ruins":** fazer a **lista de todos os sons** (129 diferentes em `poker/assets/sons`, fora vozes e instrumentos): nome, onde toca, duração e quais vale trocar. Ele vai mandando áudios melhores para encaixar.
23. **Áudios que ele diz não ouvir:** falta ele dizer quais. Os que estão dentro do exe da 0.28.0 abriram todos sem erro. Conferir também nomes sem arquivo apontados por uma busca (campainha em `garcons.gd`, dados em `donos_main.gd`, virar em `livro.gd`; pode ser alarme falso).
24. **Músicas dentro do exe**, sem pastas `musicas` e `sons` ao lado. Quando ele mandar uma música, ela entra no jogo. **Atenção:** o repositório e as versões são públicos; música ou áudio protegido (a do cassino é) não pode ser publicado. Avisar e procurar uma livre parecida.

### Arquivos
25. **Única pasta extra: `PorCaria Mídias`**, com `Fotos` e `Vídeos`. Hoje é `PorCaria - arquivos` (Audios, Fotos, Recebidos, Videos; `fotos.gd`). Passar o que já existe sem perder nada e decidir para onde vão Audios e Recebidos.

### Pedidos mais antigos, ainda em aberto
- Roleta russa na área dos jogos, com modos de blefe (cartas e dados, nome e visual nossos).
- Vozes em inglês para os bichos, com sotaque por personagem.
- Conversor de PDF para livro do jogo; Ursinho Pooh (texto inglês de 1926) a partir de 01/01/2027.
- Água e fogo com física simples; dono da mesa encerrar a partida; diminuir o tamanho do exe (cerca de 1 GB).
- Trello com as notas de cada versão (falta ele conectar a conta). Pista de kart.
- **Filmadora (28/12; "bem pra frente", perto do fim da fila):** melhorar a gravação. Vídeo **com áudio** (inclusive filmando em movimento), que **toque direito na TV** com som. **Comprimir bastante** vídeo e áudio para o arquivo pesar pouco. Hoje: `filmadora.gd` grava .avi 854x480 a 30 quadros e já tem captura de som (`AudioEffectCapture`); `tv_clipes.gd` toca. Primeiro conferir com um clipe de verdade se o som sai e fica sincronizado (`filma_teste -- grava`), e medir o tamanho por minuto.
- Pista de skate: por último de tudo.

## Como ele gosta de trabalhar
- Responder em português simples; ele é iniciante e dita por voz (nomes podem vir trocados).
- Publicar em lotes: algumas coisas leves e uma grande. A cada versão, mandar o changelog **com imagens** no chat e atualizar `build/PorCaria.exe` (só com o jogo fechado).
- Gastar pouco: foco nas novidades. Jogo novo ou minigame com problema = 5 ou 6 agentes, um assunto cada; fora disso, sem agentes.
- Modelos detalhados, nunca simples. Nada de mão ou dedo atravessando objeto: medir e olhar de perto antes de mostrar.
- Pouco texto na tela, ícones pequenos. Nomes, visual e sons originais; só material de licença livre, com crédito nos `CREDITOS_*.md`.
- Pavio Curto: nunca mostrar quantos cartuchos faltam. Não mostrar na tela o texto reconhecido da voz.

## Links de referência
Servem para estudar ideias e regras. Nada de copiar nomes, arte, código ou sons dos jogos.

**Mandados por ele**
- CRUEL (Noite dos Ossos): https://store.steampowered.com/app/2689470/CRUEL/
- Buckshot Roulette (Pavio Curto): https://buckshot-roulette.fandom.com/wiki/Multiplayer
- Poker Night at the Inventory (clima do poker): https://store.steampowered.com/app/3897800/Poker_Night_at_the_Inventory/
- Design de interface, fontes e animação (usar nos itens 11 a 13): https://allo.joshpuckett.me/ , https://recent.design/ , https://60fps.design/ , https://wonderlist.design/ , https://beui.dev/ , https://icon.museum/ , https://www.scrolltide.co/ , https://benji.org/stageshow
- Shaders (item 16): https://scrollshaders.com/
- Repositórios de 3D e física: já avaliados em `referencias/ferramentas_3d.md`. Outros repositórios: `referencias/github_proximos_modos.md`.

**Achados por busca em 28/12/2026 para a lista nova (ainda não lidos a fundo)**
- Michael's Zombies: https://michaels-zombies-roblox.fandom.com/wiki/Stamin-Up (wiki; navegar a partir daí) e https://www.roblox.com/games/8054462345
- COD Zombies: https://callofduty.fandom.com/wiki/Power-Ups (wiki; ver também caixa misteriosa, barreiras e vantagens)
- Mullet MadJack: https://store.steampowered.com/app/2111190/MULLET_MADJACK/ (a vida é o tempo: matar dá mais tempo; melhorias a cada andar)
- CRUEL, matérias: https://80.lv/articles/check-out-this-fast-run-gun-horror-fps-with-roguelike-elements e https://kotaku.com/cruel-boomer-shooter-retro-fps-pc-steam-2025-review-1851737479 (não achei wiki)
- Murder do Garry's Mod: https://wiki.facepunch.com/gmod/gamemodes/Murder (o detetive vem de outro modo, o TTT)
- Prop Hunt do Garry's Mod: falta achar uma boa página de regras.
- CDJ-3000X: https://www.alphatheta.com/en/product/dj-player/cdj-3000x/black/ (mixer que costuma ir junto: DJM-A9 ou DJM-V10)
- Texturas livres (CC0): https://ambientcg.com e https://polyhaven.com/textures . Sons: https://freesound.org (filtrar CC0) e https://kenney.nl/assets . Fontes: https://fonts.google.com (licença OFL)

## O que tem na pasta
- **Usar sempre `G:\jogos\GODOT`, não uma cópia baixada do GitHub:** as vozes gravadas (`poker/assets/vozes`), o reconhecedor de voz (`poker/assets/ouvir/ouvir.zip`), `vozes/`, `sons/`, `musicas/`, `build/`, `referencias/privado/` e os executáveis do Godot só existem no computador dele. Sem eles o jogo exporta incompleto.
- `poker/`: o jogo. `tools/`: modelos do Blender e geradores. `ferramentas/`: vozes e reconhecimento. `referencias/`: regras e pesquisas. `logs/`: diário. `prints/`: fotos por versão.
- `tools/publicar/`: `publica.sh` (exporta e confere), `envia.sh` (cria a versão no GitHub), `testes_regras.sh`, `testes_cenas.sh`, `testes_online.sh` e `folha.py` (junta fotos). Exportar sempre em `build/novo`; copiar para `build/PorCaria.exe` só com o jogo fechado.
- O repositório é **público**: nunca enviar as pastas acima nem material protegido.
- Testes e fotos sempre com `--teste`, para não mexer nas configurações dele, e com a janela fora da tela.
- Dois testes falham às vezes sem ser erro: `mole_teste` ("para de mexer") e `olhos_jogos` (precisa de argumentos).

# Histórico

## 0.30.1 (2026-12-28)
- **Nick e roupa na hora:** o nick também se troca na Personalização (menu e guarda-roupa do salão). No salão, o boneco é refeito a cada escolha (`_veste()`) e os amigos recebem meio segundo depois (`_me_mudei`, evento "nome"; mesma versão de rede). Antes só valia ao entrar de novo. Teste: `online_roupa`.

## 0.30.0 (2026-12-28)
- Ajustes rápidos pedidos por ele (lista em ORDEM NOVA). Rede: PROTOCOL 18.
- `BANCO_H` em `casa_jogos.gd` e `banco_praca()` baixinho; `Maca.caixote()`; `QUANTOS := 0` em `garcons.gd` (voltar para 2 religa); `SUJA := false` em `toon.gd`; `LIGADO := false` em `passos.gd`; `Pistola.bala()`; `_na_mao` em `arma_mao.gd`; `ECO` em `acustica.gd`; `corte_mic` e `eco_voz` em `settings.gd`; `_box` em `ui_theme.gd` é a forma de todos os botões.
- Atualizador consertado: aceitava só até 400 MB.

## 0.29.0 (2026-12-28)
- **Mata-mata e Ossos:** inclinar (Q/E), derrapar (correndo + Ctrl), correr com a arma de lado, coice com caminho próprio por arma e bala onde a mira está, recarga mais lenta nas fortes, vida durando mais, aviso de dano com o lado, mapa do canto parado e inteiro.
- **Mãos na arma:** `toon._prende_bracos` + `na_ultima_hora` (0 mm de folga em todas as poses), `tira_do_corpo`; `encaixe_armas` mede. Volante da costureira consertado no modelo.
- **Ossos:** menos dano, menos vida e menos esqueletos no começo (`POR_RODADA`, `forca`, `juntos`), tiro na cabeça vale mais, sozinho não tem segunda chance.
- **Pavio Curto:** sem mira nem textos ao apontar, quem leva o tiro cai com a cadeira e volta.
- **Opções:** aba Mira, microfone aberto ou apertar para falar (tecla Z), volume de cada amigo, tirar os bichos do mundo (só o host), IP escondido.
- **Interface:** confirmação antes de sair; os botões do canto não cobrem mais os nomes (`ui/sair.gd`).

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

## Começo do projeto (2026-12-13)
Jogável sozinho contra 7 bots. Abra `poker/project.godot` no Godot 4.8 e aperte F5.
- **Menu inicial**: nome do jogador, Jogar contra bots, Hospedar/Entrar (em breve), Opções, Sair.
- **Opções** (salvas em `user://settings.cfg`): volumes (geral, música, efeitos, voz), modo de tela e tamanho da janela, sensibilidade do mouse e inverter Y, **desenhar rosto** do boneco, skin das cartas (clássica/preta neon) e cor do verso (vermelho/azul).
- **Mesa 3D**: você vê pelos olhos do seu boneco (cadeira 0); botão direito + mouse vira a cabeça. Bots viram a cabeça para quem está jogando. Rostos desenhados num quadrado transparente na frente da cabeça.
- **Cartas na mão**: cada jogador segura as cartas em leque; animação do monte até a mão; no showdown as cartas descem abertas para a mesa; quem desiste devolve ao monte.
- **Fluxo da mão completo** (PDF seções 3–8): button, blinds, heads-up, ordem de ação, check/bet/call/raise/fold/all-in, aumento mínimo, all-in curto não reabre, side pots, split pot com ficha ímpar à esquerda do button.
- Fichas 3D com as cores da referência, pote no meio, botão do dealer, placas com nome/fichas/ação.
- **Tema visual**: fundo quase preto, dourado de destaque, fonte Bahnschrift na interface e Georgia itálico nos títulos (fontes do Windows).
- **Testes**: 23 do avaliador + 37 da mesa (incluindo 2000 mãos aleatórias sem perder ficha) — todos passando.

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

**PEDIDOS NOVOS (29/12, com a 0.31.0 de teste na mão):** (1) rabos rodando loucamente e panos como em ventania com o boneco PARADO: corrigir primeiro (teste `rabo_gira` e `vento_teste`); (2) capinha e vestido da Loba clipando; (3) capuz da Loba um pouco mole (física leve); (4) cabelo da Loba melhor.
(5) desenho das almofadinhas das mãos mais bonitinho (forma de coração/gota, volume), também na sola.

**PEDIDOS (29/12, limite voltou). ORDEM DELE: personagens primeiro, depois o resto em lote, com ajustes de câmera e encaixes.**
- Rabo: ACHADO (freio 0,86 fraco na corrente de vértebras: o tranco nunca morria; com 0,6 para). Teste `rabo_gira`.
- Piscada: bicho com pálpebra da cor da pele piscava com uma segunda pálpebra por baixo.
- Patas (2 fotos dele: pata de gato e luva de pelúcia): almofada grande = triângulo arredondado com 3 gomos embaixo e topo estreito; dedos = ovais gordinhas; carocinho no pulso; volume.
- Gata vidente: agora ele PEDIU mexer na roupa: um tipo de manto e vestido (o corpo dela continua igual).
- Cel-shading: melhorar, tem cantos mal feitos.
- ARMAS: 4 vídeos em `referencias/videos armas recarregando` (Battlefield Hardline com recargas raras, compilações, sons; mais caixa/barreiras do CoD Zombies e Michael Zombies, e partida do Buckshot Roulette, se estiverem na pasta): estudar quadro a quadro, fazer armas criativas próprias, animações e sons; recarga RARA também, mas menos rara que no Battlefield.

### Estudo dos vídeos de recarga (29/12) — o que virou regra
- **Battlefield Hardline (raras):** revólver gira solto na palma aberta enquanto o polegar da outra mão dá petelecos nos cartuchos, que sobem e caem no tambor; pistola é truque de mágica (palmas juntas, some, mostra as duas mãos vazias, reaparece carregada); fuzil: o carregador flutua do lado e entra sozinho quando a mão chama. No jogo: **1 em cada 25 recargas**, mesma duração da normal (não dá vantagem).
- **Recarga gostosa (4K):** a arma sobe e vem para o meio da tela, de pé; 4 batidas claras (abre, sai, entra, fecha), cada uma com som seco e um tranquinho da arma; a mão some da tela para buscar a munição.
- **Objetos como arma (Super Compilation):** torradeira (pão nas fendas, abaixa a alavanca, dispara torrada), pistola de cola/silicone, furadeira, grampeador, secador, rolo de fita, batedeira. Usar como **armas criativas** nossas: primeiro a Torradeira.
- **Caixa misteriosa:** tampa abre com luz de dentro e névoa, armas trocando no ar cada vez mais devagar, a escolhida gira; volta para dentro se ninguém pega.
- **Barreiras:** tábua sai do chão, voa, encaixa torta com pancada e poeira; 6 tábuas, uma por vez, segurando a tecla.
- **Bebida:** garrafa aparece na esquerda, polegar arranca a tampa (estalo), vira de uma vez com a câmera inclinando, joga fora.
- **Buckshot (partida de 4):** três câmeras fixas e só. Na sua vez, vista de cima da mesa inteira; na vez dos outros, a câmera vira para a pessoa e fecha nela; na contagem de cartuchos, chega de perto num suporte de argolas em cima da arma, inclinado, com os cartuchos em fila (depois some). Tiro: tudo apaga e só o clarão ilumina. O item escolhido flutua perto do olho antes de ser usado. Vida é um visor com raios na mesa, na frente de cada um; nome em cima da cabeça. Itens saem de uma caixa, um por vez, e cada um tem o seu quadrado na mesa.
- Michael's Zombies: braço inteiro atravessa a tela, movimento curto e rápido com parada seca.
