## 02/01/2027 — POR-CARIA 0.35.5

**Publicada e conferida.** [Cronologia completa desde a 0.35.4, arquivos por commit, testes, backup e hash](logs/2027-01-02.md)

[Versão no GitHub](https://github.com/frikkek/poker-godot/releases/tag/v0.35.5) · [Código do jogo d2c757f](https://github.com/frikkek/poker-godot/tree/d2c757f) · [Pedido e histórico](PEDIDOS.md) · [Estudos com links, vídeos e livros](referencias/estudos/FISICA_E_PEGADA.md)

### Acervo de todos os históricos disponíveis

**[Abrir galeria geral](referencias/privado/historico/index.html)** · [Links, livros, vídeos e documentos](referencias/privado/historico/links.html) · [Como a pasta está organizada](referencias/privado/historico/README.md)

A pasta local referencias/privado/historico reúne 392 imagens distintas por SHA-256. Use o filtro de origem para ver só os anexos ou pesquise por data em formato AAAA-MM-DD, nome ou versão. Clique na imagem para abrir o arquivo. A galeria anterior de 19 imagens da arena está integralmente incluída.

- 28 registros locais do projeto consultados. Em três deles havia 41 ocorrências de imagens em mensagens de usuário, com 39 conteúdos distintos. Foram recuperadas 40 ocorrências dos arquivos de origem e uma da cópia embutida na conversa. As cópias dos anexos ficam em anexos/. O inventario.json registra hashes e origens.
- 35 imagens do acervo de referências, 123 de estudos de livros e 195 capturas de desenvolvimento ficam nas pastas de origem. A classificação preserva a distinção entre anexo do usuário e material de trabalho.
- O índice de fontes reúne 127 endereços encontrados nas conversas, 137 endereços adicionais na documentação, 39 arquivos do projeto e três livros fornecidos. O índice não garante que todo site ainda esteja disponível.
- As conversas locais disponíveis cobrem 30/12/2026 a 02/01/2027. Para períodos anteriores há registros e arquivos do projeto, inclusive logs de dezembro. Não é possível garantir a recuperação de anexos antigos que não tenham sido preservados. Os arquivos privados ficam fora do Git e do jogo.

### Recorte específico da arena

Abrir a [galeria local de 19 imagens](referencias/privado/arena-0355/index.html) ou o [índice ilustrado em Markdown](referencias/privado/arena-0355/README.md). A pasta referencias/privado/arena-0355 contém os PNG numerados e originais.csv com os nomes de origem e hashes. Cópias idênticas foram agrupadas. A pasta fica fora do Git e da exportação para preservar as fotos pessoais.

- 01 a 09 mostram as mãos, os brinquedos, a mira e o tambor aberto.
- 10 e 11 documentam o vinco impossível junto à manga e o polegar esticado. Usar como exemplos do defeito.
- 12 mostra o cabo com reentrâncias. 13 a 17 mostram Sam e Max em poses de referência. 18 e 19 isolam o perfil curvo do revólver.
- O caderno de estudos reúne os links para modelos 3D, anatomia, variações de cabo e cinco estudos de movimento com os trechos observados. Inclui aplicações de Louise Gordon ao salão, cartas, fichas, instrumentos, dança, quedas e acessórios. Essas aplicações fora da arena continuam como propostas.

Material de comparação do desenvolvimento local em build/estudoOssos — [cabos sem mão](build/estudoOssos/cabosFinal.png), [quatro vistas por item](build/estudoOssos/encaixes2.png), [pares](build/estudoOssos/paresfinal.png) e [sequência do grampeador](build/estudoOssos/stapcheck.png). Algumas imagens antecedem a última revisão do cotovelo e das coronhas.

### Mudanças jogáveis

Na sala de espera da Noite dos Ossos, o jogador escolhe Sobrevivente ou Pistoleiro. O Pistoleiro inicia com dois revólveres. A Forja também oferece pares de revólveres e de grampeadores. Os disparos alternam as mãos e compartilham munição. O intervalo entre disparos recebe fator 0,65 e a duração da recarga recebe fator 1,35. Um lado abaixa por vez. Conferir o par também pela visão de outro jogador. Usar a mesma versão em todos os clientes.

A recarga individual do revólver usa tambor articulado e carregador rápido. A tampa do grampeador acompanha a dobradiça e a mão segue o fechamento. Houve ajustes na velocidade da recarga da escopeta e na sincronização da dispersão.

### Arte e animação

Foram trabalhados no Blender revólver, grampeador, escopeta, costureira, fuzil, olheiro, torradeira, batedeira e frigideira. O critério é acomodar a palma no dorso do cabo, deixar o indicador independente e preservar a curva dos dedos inferiores. A frigideira exige orientação própria do pulso.

O rig da arena em poker/scripts/toon.gd acrescenta a articulação distal polc_D/E em tempo de execução com redistribuição de pesos. A oposição parte da base do polegar. Cascos não recebem polegar. A torção agora se distribui com 72% no antebraço armado. Em poker/scripts/arena/arena_arma.gd a pose em terceira pessoa abre espaço lateral para o fuzil e para o olheiro deitado.

### Testes e pendências para a próxima revisão

- A rodada de regras cobriu 348 verificações, a arena 59 e as ondas 4.555. A bateria de 40 cenas precisou de repetições isoladas por tempo ou falha intermitente. Donos da Praça, instrumentos e porão terminaram sem falhas nas repetições. O teste do porão passou a verificar a colisão antes de consultar o colisor.
- Online houve 18 saídas com código zero e uma partida de ondas com host, Ana e Beto até o fim. Os registros incluem avisos de objetos ainda vivos ao encerrar e erros de recursos em alguns encerramentos paralelos. Não foi observado crash nesses percursos. A cobertura não equivale a uma partida longa em todas as máquinas.
- Primeira pessoa, build/estudoOssos/giroGordon.log — 35 combinações com giros de 166° a cada seis quadros, em pé, mirando, agachado e correndo, sem mira da frigideira. Deslocamento relativo medido de 0,0 mm. Dobra visual máxima de 18,3° no punho, 8° na frigideira e 55° no cotovelo. O teste mede ossos e não detecta toda interseção da pele.
- Terceira pessoa, build/v0355/todos.txt — 30 personagens × 9 itens e 16 poses sinalizadas antes da última alteração das coronhas. A rodada menor em build/v0355/confirma.txt usou o rig da arena em sete personagens e seis itens. As amostras são diferentes e os totais não devem ser comparados como redução de defeitos.
- Quatro alertas na rodada menor, todos com mãos a 0 mm do alvo. Jonento com fuzil parado e andando, 27 e 29 mm no corpo. Coaxo com olheiro inclinado à esquerda, 48 mm. Bruna deitada com fuzil, 27 mm. Reavaliar as superfícies da palma, polegar, manga e tronco durante a recarga e repetir a matriz completa antes de declarar ausência de sobreposição.

## Histórico da implementação

Ajustado o punho direito na entrada do carregador, foto build/estudoOssos/punho.png. Grampeador usa uma mão fora da recarga. Reteste de giro nas duas armas passou.

## Revólver da arena

Modelo revolver_arena.glb gerado por tools/blender_armas.py -- revolver_arena. Recarga normal de 2,1 s com tambor articulado, cápsulas gastas e carregador rápido. Fotos de 12 fases em build/estudoOssos/rev.png, comando arena_shot maos pistola sequencia. Ajustada postura do braço. Teste recarga_escopeta inclui agora o revólver e cancelamento. Sem garantia de zero interseções. Salão e Pavio usam os modelos anteriores.

## Revisão de armas após a 0.35.4

Ajuste de alcance distribuído em três quadros. Teste encaixe_armas --fases repete quatro fases de respiração e três momentos do cálculo. Jonento com Olheiro, pico de tremor deitado caiu de 6,6 para 4,0 mm. Passaram as 675 poses da arena e 89 de 90 combinações adicionais do salão. Falhou a combinação artificial do Jonento rastejando com arma do salão (35 mm), postura disponível apenas na arena. Registros em build/estudoOssos/suave.log e fases.txt. Costureira com apoio mais atrás e polegar separado do indicador. Reteste das 75 poses passou em apoio.log, vista de perto em zoom.png. Primeira pessoa da arena: ombros acompanham câmera, punho segue a orientação da pegada e a respiração não estica a mão. arena_shot --fixed-fps 60 -- --shot x maos pistola,escopeta giro. Teste ampliado em giro.txt passou duas vezes nas 35 combinações com o avatar padrão (nove armas, parado, mira salvo panela, agachado e corrida). Mede após _process com câmera oscilando ±1,3 rad. Ajuste final do ombro oculto ao alcance real no quadro. Mede movimento relativo, não penetração. Fotos fps.png. Conferir os alertas de dedos na pistola e escopeta em fps.log, a recarga e mãos durante o tiro. Teste giro aceita o id após giro (só em memória). Em 31 personagens x 35 combinações, 3 falhas intermitentes na primeira rodada (ovelha, preguiça, tucano). Corrigida meia-volta em Toon._turn para ossos oblíquos. Seis casos geométricos passaram e repetição com 1085 combinações sem desvio acima de 1 mm em build/estudoOssos/eixo_*.log. Não garante ausência de clipping. Sem exportação.

## Após a 0.35.4 — início da revisão da arena

O dono autorizou começar. Descartou silhuetas de classe. Ver [plano](referencias/estudos/NOITE_DOS_OSSOS.md) e seção 16 de PEDIDOS.md. Primeira mudança local, sem publicação. Na Noite dos Ossos e mata-mata a escopeta leva 1,5 s para dois cartuchos e 1 s para um, antes dos bônus. Recargas parciais usam a animação normal. O dono da sala informa tempo e munição. Não mudou o Pavio Curto nem o salão.

Testados 50 casos de regras, animação de cartuchos em três situações e 15 poses da Lola. Partida local de arena com host, Ana e Beto concluída. Registros em build/estudoOssos. Não houve conferência visual em duas telas da recarga remota. Ainda há avisos ao sair do Godot. Agora a escopeta envia abertura e giro para repetir as nove trajetórias nas outras telas. Passaram 59 testes de regras e a partida local com fuzil terminou. Falta conferir visualmente os impactos da escopeta em duas telas e criar medição por dedo. Ajuste externo de armas longas de bruços e de Costureira e Olheiro na corrida. De 16 falhas para 3 em 675 (pose675.log). Depois de ajustar as duas armas, 1 em 150 no reteste (pose3.log). Tremor variável do Jonento deitado com Olheiro, 6,2 mm contra limite de 6. Ajustados tornozelos de bruços. Teste encaixe_armas com --detalhe para deitar e rastejar, --shot para ver lateral e mão. Passaram 20 poses com Costureira e Olheiro em cinco personagens, sem garantir ausência de tremor intermitente. Foto build/estudoOssos/zoom.png. Fenda entre dedos do Jonento persiste, testar malha da mão. O teste tolera 25 mm no corpo e não mede dedos. Primeira pessoa intacta.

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


## 31/12/2026 — 0.35.4 — encerramento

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


31/12 00h24 — A pedido do dono, cópia local de teste do commit a7c9f0c em G:\jogos\POR-CARIA\PorCaria-teste-0354.exe (1.326.370.568 bytes). Inicialização sem janela por 200 quadros e SHA-256 da cópia conferidos. PorCaria.exe original preservado. Menu ainda indica 0.35.3. Nenhuma publicação. Logs em build/local354.

Última pública 0.35.3. Não há build/v354/liberado.txt. Não incluir prints/x.png, referências privadas ou ZIP local. Sem agentes, economizar, salvar cada parte no Git.

O dono quer reunir na próxima versão tudo o que pediu na sessão. Priorizar armas e Pavio, manter a fila anterior no PEDIDOS. Downloads PT/EN separados com os dois idiomas no PC do dono ficaram para depois por pedido anterior. Kart e skate continuam só anotados.

- Salvo no código — Pavio Curto, painel digital plano e seis vidas, itens e adrenalina clicáveis, maletas e cartuchos sem contador posterior. Último ajuste c89c8eb inverte as palmas e faz arco ao mirar em si. Comparar build/autop1.png e autop4.png. A segunda foto é anterior ao último ajuste de movimento. Não mudar luz nem filtros.
- Armas — 7ebffdb, 298b492 e a7c9f0c. Câmera acompanha ombros, saque, mira, recarga, som de cada cartucho, giro do tambor independente dos quadros. H inspeciona em primeira pessoa na arena, salão e sinuca. Duas manobras alternadas da frigideira, pegada, sons de impacto e varredura do golpe. Ajustes de mãos e dedos, limite de pulso restaurado. Sons locais reaproveitados, falta escutar em jogo.
- Conferido em etapas — fotos da inspeção das nove armas em build/insp2.png e das manobras em panela32.png. Foto mais recente de repouso em panela35.png. A borda e o indicador ainda exigem inspeção de outros ângulos. Testes russa31, alvo31 e salao32 passaram. O erro de deita do salao31 foi corrigido. encaixe41 passou para Jonento com Olheiro antes da última mudança de pegada da panela. Não declarar ausência de atravessamentos.
- Retomar — repetir encaixe_armas.tscn para todas as armas e bichos em lotes, conferir vídeos ou fotos grandes de pulso e dedos em repouso, mira, corrida, deitado, golpe, inspeção e recarga. arena_shot.tscn --teste -- --shot <png> maos frigideira repouso (ou inspecao, angulos, olhos). No relatório !! = indício confirmado em mais direções, ? = inconclusivo. Rever sinuca31 (63 mm), Pavio após queda do Porco (831 mm no pavio31 não reproduzido no pavio32), tiro em si de perto e de fora. Testar H no salão e sinuca, acertos laterais, alcance, paredes, sons e rede no mata-mata, Ossos e esconde-esconde. Ver avisos de recursos ao sair do Godot.
- Antes de publicar — concluir os testes pendentes de cenas, regras e online descritos abaixo e no log anterior. Conferir eventos, mole, treme, diálogo, mochila, sentado, passo, reconexão e desistência. Depois da validação preparar changelog com imagens, GitHub, cópia conferida para o PC e atualizar documentos.

## Sessão de 30/12, 0.35.4 em validação

30/12 — MAPA_CODIGO.md cobre os 184 scripts. Conversa prioriza respostas próprias, evita repetição e entende pedidos de continuação em português e inglês. assuntos_teste e papo_teste passaram, inclusive duas piadas diferentes do mesmo bicho. Conferidos 13.319 OGG Vorbis de 30 bichos (180,32 MB) e tamanho dos dados de boca, sem erros. Sem regravação. Kokoro local com 20 estilos americanos e 8 britânicos, dublagem inglesa ainda pendente. Falta testar continuação no microfone real e online.

Última versão pública confirmada antes desta sessão: 0.35.3. Pausa anterior superada pelo pedido de 31/12. Nenhum envio iniciado nem exe atualizado. Prioridade atual é localizar código e melhorar conversas.

- Feito: Pavio com painel digital plano, 6 vidas, itens clicáveis, adrenalina, maletas e carga. Reconexão por código, botão de desistir, placar na arena. Chat reposicionado, ajustes em Dominó e Donos. Sem efeito de amassar. Calçados e transições ajustados. 350 verificações de regras passaram. Fotos em build/oito_430.png, build/carga1_119.png e build/depois354. Testados chat, queda no poker e dominó, Pavio online, online_ondas, fonte de quatro lados e desvios de rota.
- Em aberto: confirmar braços do Pavio (uma rodada mediu 338 mm e outra zero), corpo na câmera e mãos nas armas, flip, sons e falas, pele e roupas, Loba nas proporções da turma (folha guardada em referencias/privado), mapas e balanceamento dos Ossos. Kart, skate, patins, patinete, bike e motocicleta só para o futuro. Ver fila A–J do PEDIDOS.md. Não publicar a pasta de referências local nem prints/x.png.

# POR-CARIA (Godot 4.8): resumo para continuar em qualquer conta

_Atualizado em 30/12/2026. Versão no código: **0.35.3**. `PROTOCOL` 26 (joga online com a 0.35.2, não com a 0.35.1)._

**Conta nova? Leia nesta ordem:** este arquivo, `CLAUDE.md` (regras, testes e ferramentas), `PEDIDOS.md` (tudo o que falta) e o log mais recente em `logs/`. Abrir sempre a pasta `G:\jogos\GODOT` neste mesmo PC.
Detalhe de pedidos antigos e história das versões: `logs/resumo_antigo_ate_0.35.1.md` (só procurar nele quando precisar).

## Onde parou
- **0.35.2:** publicada e conferida em 30/12 (deitar no Alt, chat de digitar, assuntos novos, fonte, casinhas, escada do Pavio, voz do dardo).
- **0.35.3:** publicada e conferida em 30/12, exe já em `G:\jogos\POR-CARIA`. Só consertos: ícones do Personalizar trocados, quadrinho "Você" preto e calçado que entrava no chão (o cavalo afundado).
- **Teste local passou:** chat de Ana para Beto e host, reconexão no dominó e no poker, Pavio online. **Falta:** andar e pular na fonte nova; `esbarra_teste` e os bichos desviando dela; `online_ondas` depois do deitar. O changelog com imagens da 0.35.2 e da 0.35.3 não foi mandado no chat.
- **0.35.4 local em andamento: interface do Pavio Curto** (item 2 da seção 1 do `PEDIDOS.md`; seis vidas, painéis digitais embutidos, itens, maleta e carga feitos localmente. Conferir braços e testes finais). Reconexão local feita (aa53a4f), falta confirmar arena e desistência. Medições em build/medidas354. Faltam correções de pés e transições, testes gerais, exportação e publicação. Seguir a ordem dos lotes A a J no topo de PEDIDOS.md, começando por correções leves e as que ajudam vários jogos. Prioridades: interfaces, câmera, mãos nas armas, celular flip, falas, sons e mapas dos Ossos.
- 30/12: o e-mail dele foi tirado de todos os commits e marcações do GitHub (histórico reescrito; os arquivos ficaram idênticos). Cópia de antes: `build/backup/antes_email_2026-12-30.bundle` (só no PC, nunca enviar). O git desta pasta já usa o endereço anônimo: **não trocar o `user.email`**. Códigos de commit citados em textos antigos não valem mais no GitHub.

## Regras aprovadas que não mudam
- Gata: corpo e roupa prontos, não mexer. Loba: rosto e boca aprovados. Maçã: a boca antiga fica. Pantera é homem (voz e textos). Dentes só em quem já tinha.
- Mão de 4 dedos em todos, menos Maçã e humano. Cavalo com a cabeça da 0.33.2: `CURTO` em `blender_cabecas.py` ainda cita "cavalo", então rodar o script para ele desfaz isso.
- Calça comprida e boca de sino só quando escolhidas no Personalizar.
- Falas dos amigos só vão para quem hospeda se cada amigo ligar; só texto. O caderno dele é particular: ler pode, publicar não.
- `prints/x.png` aparece modificado de propósito: não incluir em commit.

## Publicar uma versão
1. Testes: `tools/publicar/testes_regras.sh`, `testes_cenas.sh` e `testes_online.sh`, cada um com uma pasta de saída que já exista. Não mexer em `poker/` enquanto rodam.
2. Notas em `build/registros/notasXYZ.md`; `bash tools/publicar/publica.sh <V> "<título>"` (cerca de 6 min; faz o commit; termina em PRONTO).
3. Com o jogo fechado, copiar `build/novo/PorCaria.exe` para `G:\jogos\POR-CARIA` e para `build/envio/`.
4. `git push origin HEAD:main`; `gh release create v<V> --draft --repo frikkek/poker-godot --target main --title "POR-CARIA <V>" --notes-file <notas> build/novo/SHA256SUMS.txt`; depois `bash tools/publicar/sobe.sh <V>` em segundo plano (cerca de 1 h; publica sozinho).
5. Changelog com imagens no chat e estes documentos atualizados.

Falhas que não são erro novo: `mole_teste` falha às vezes com o PC ocupado (repetir sozinho); `treme_teste` passa do tempo na bateria (rodar em 6 partes).

## Como ele gosta de trabalhar
- Responder em português simples; ele é iniciante e dita por voz (nomes podem vir trocados).
- Priorizar uma publicação verificada antes do fim da sessão, quando possível. Publicar em lotes: algumas coisas leves e uma grande. A cada versão, mandar o changelog **com imagens** no chat e atualizar `build/PorCaria.exe` (só com o jogo fechado).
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

## Decisões
- Godot 4.8, GDScript, Forward+. 3D em primeira pessoa, bonecos palito, sala simples (foco na mesa).
- Cartas: frente clássica creme; verso vermelho/azul com padrão próprio; skin preta neon.
- Texas Hold'em No-Limit, fichas fictícias, blinds 5/10, 1000 fichas iniciais.
- Multiplayer: host autoritativo; amigos via rede virtual (Tailscale/ZeroTier/Radmin).
- Voz por proximidade: usar o áudio 3D nativo do Godot + captura de microfone (sem FMOD).
- O repositório VAMOS (assistente de poker com IA para navegador, Python/TypeScript, MIT) não tem nada de Godot; não usado.

