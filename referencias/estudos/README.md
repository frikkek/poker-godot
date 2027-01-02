# Estudos (pedido de 28/12/2026)
Pedido: "vasculhar de verdade, não é pra ver rapidinho e já ir fazendo". Um tema só está pronto quando tem: páginas lidas inteiras, imagens abertas, medidas, regras e a lista do que está errado no jogo. Estado abaixo: **primeira leitura**, nenhum tema fechado.

## 1. Armas 3D cartoon
Lido: [arma estilo quadrinho](https://80.lv/articles/making-a-compact-gun-in-the-borderlands-style), [arma estilizada](https://80.lv/articles/stylized-pbr-weapons-workflow-for-creating-props/), [dicas de arma](https://80.lv/articles/weapon-art-tips-for-design-texturing-and-presentation).
- Formas grandes primeiro, depois médias, depois pequenas. Quatro perguntas: funciona de verdade? tem identidade? dá para reconhecer só pela sombra? o que o jogador vê?
- Só um ou dois pontos da silhueta chamam atenção (ferrolho, tambor). Faces viradas para o jogador e faces inclinadas dão contraste.
- Chanfro nas quinas, cano bem redondo, contorno preto com grossura que varia, cor nem apagada nem saturada demais.
- Recarga precisa de uma peça interessante mexendo.
- FALTA: abrir imagens de cada tipo de arma, medir proporções, comparar com as nossas em foto.

## 2. Animação de arma
Lido: [guia de primeira pessoa](https://mocaponline.com/blogs/mocap-news/first-person-animation-guide) (números do autor, não são padrão). Bloqueado: artigo da Riot; PC Gamer só o começo.
- Mirar: 8 a 15 quadros; arma pesada até 25. Interrompível. Mirando, o balanço cai de 50% a 80%.
- Respirar parado: 12 a 18 vezes por minuto. Balanço de andar: 30% a 60% do real.
- Recarga em etapas bem separadas, cada uma com som, e um fim claro.
- FALTA: tempos de sacar, atirar e inspecionar; ver vídeos quadro a quadro.

## 3. Sons
Lido: [som de arma](https://splice.com/blog/design-weapon-sound-video-games/), [camadas](https://www.liortega.com/post/first-person-shooter-gun-sound-design), Godot: [canais](https://docs.godotengine.org/en/4.8/tutorials/audio/audio_buses.html), [sorteio](https://docs.godotengine.org/en/4.8/classes/class_audiostreamrandomizer.html), [som 3D](https://docs.godotengine.org/en/4.8/classes/class_audiostreamplayer3d.html), [Sonniss](https://sonniss.com/gameaudiogdc).
- Tiro = estalo + corpo + grave (~80 Hz) + mecânica + cauda. Tiro dos outros: só versão de perto e de longe. Atraso de milissegundos entre camadas.
- Exemplo de variações: 4 de perto, 3 de mecânica, 4 de cauda. Nunca repetir a mesma duas vezes seguidas.
- Godot: `max_polyphony` padrão 1 corta o tiro anterior; som distante já abafa em 5000 Hz.
- Sonniss: pode no jogo pronto, NÃO pode redistribuir os arquivos soltos. O repositório é público, então não colocar lá.
- FALTA: volume entre categorias, baixar a música quando alguém fala, medir os nossos.

## 4. Organização da casa
Lido: [medidas de sala](https://www.homesandgardens.com/interior-design/living-rooms/a-guide-to-living-room-clearances-measurements-and-spacing), [ambiente estilizado](https://80.lv/articles/simple-stylized-approach-to-environments/). São medidas de casa real: ponto de partida, a corrigir pela altura dos bichos.
- Passagem 76 a 91 cm (mínimo 61). Sofá à mesa de centro 36 a 46. Sofá à parede 8 a 13. Mesa lateral a 5 a 10 do sofá e na altura do braço.
- Piso aparecendo entre tapete e parede 30 a 46. Centro da TV 107 a 122 do chão. Lustre 76 a 91 acima da mesa e 213 do chão.
- Detalhe só nas formas grandes; uma cor de destaque; névoa forte atrapalha.
- FALTA: ponto de destaque por cômodo, quartos, cozinha, bar; medir a nossa casa.

## 5. Interface
Lido: [Unity](https://unity.com/blog/video-game-ui-ux-basics), [Roblox](https://create.roblox.com/docs/production/game-design/ui-ux-design).
- Centro livre, o importante nas bordas; mostrar só o que serve agora; número que dá, vira barra.
- Cor viva só no essencial e com o mesmo sentido no jogo todo; indisponível em cinza; X em cima à direita.
- Nunca avisar só por cor ou só por som. Botão sempre com fundo.
- FALTA: tamanhos de letra e margens; fotografar todas as nossas telas e comparar.

## 6. Bancos de recursos do Godot
Só busca, nenhuma página lida ainda. Ver um por um, com a licença: Kenney, KayKit (CC0, já conferido), Quaternius, Poly Pizza, Freesound, godotshaders, biblioteca oficial.

## 7. Corpo, mão e pose (28/12)
Baixados do [GitHub do GDQuest](https://github.com/gdquest-demos/godot-4-3D-Characters) só para medir (Gobot, gdbot, Sophia), e apagados. Nada deles entra no jogo. Medidas em fração da altura total.
- **Quadril** a 0,27 a 0,33; **ombro** a 0,37 a 0,50, bem junto ao corpo (x 0,06 a 0,11); pés que quase se tocam; tronco pequeno.
- **Mão da Sophia (a que o usuário gostou):** largura dos quatro dedos 0,116; cada dedo 0,030, paralelos e encostados; palma 0,10 de comprimento, dedo 0,06; médio e anelar iguais, indicador e mindinho 0,006 mais curtos; polegar curto (0,05), saindo perto do punho para baixo e para a frente; espessura da palma 0,05.
- **Parado:** 2,0 s por ciclo; quadril balança 0,012 para cada lado, o peito 2 graus.
- **Correr:** 0,6 s por ciclo; quadril sobe e desce de 0,21 a 0,34; peito 18 graus para a frente; a cabeça compensa.
- **Tombar de lado:** 20 graus no total, pernas retas embaixo.
- **Agarrar beirada:** 1,07 s. **Pulo:** 0,53 s, peito 17 graus e cabeça 32 para trás.
- Nossa pose de espiar (Q/E): pés plantados, quadril desliza 0,115, bacia 6 graus, coluna 21, cabeça quase nivelada, pé de fora abre 0,085.

## 8. Boca de fantoche (28/12, primeira busca)
- A boca abre uma vez por sílaba, e mais nas vogais e nas sílabas fortes; fechada é o repouso.
- O polegar (queixo) DESCE. Levantar o topo da cabeça a cada sílaba parece errado. O nosso faz justamente isso (`INCLINA` em toon.gd): o queixo fica e a cabeça levanta.
- Placa da boca em U, com a dobra atrás; por dentro escuro, com a língua.
- FALTA: ver vídeos de manipulação e abrir imagens; decidir quanto desce o queixo e quanto sobe a cabeça.

## 9. Olhos (28/12)
Lido: [movimento rápido do olho](https://en.wikipedia.org/wiki/Saccade), [piscar](https://en.wikipedia.org/wiki/Blinking), [olhos em animação](https://www.animatorisland.com/?p=1551).
- Olhar de 10 graus: pico de 300 graus por segundo; o salto todo dura de 20 a 200 ms. De 2 a 3 paradas por segundo.
- Acima de uns 20 graus a cabeça vai junto; o olho sai primeiro e a cabeça chega depois.
- Piscar: 0,1 a 0,4 s, a cada 2 a 10 s.
- A pálpebra desce junto quando olha para baixo. A pupila costuma encostar na pálpebra; branco em volta toda só no susto.
- O nosso: as pupilas deslizam (suavização) em vez de saltar e parar; a cabeça não espera o olho.

## Telas de configuração e interfaces (29/12/2026)
- [Checklist de configurações, Game Developer](https://gamedeveloper.com/design/create-better-game-settings-options-handy-checklist-): qualidade pronta (baixa a extrema) + ajustes separados; efeito aparece na hora; avisar se sair sem salvar; "voltar" volta UM nível; opções completas também na pausa; inverter mouse, eixos separados, repor teclas.
- [Menu intuitivo, Indieklem](https://indieklem.substack.com/p/9-creating-an-intuitive-in-game-menu): no máximo 6 ou 7 grupos; básico à vista e avançado recolhido; continuar no alto e sair embaixo; um ícone por grupo; busca se for grande.
- [Navegação, Xbox 112](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112): título e dicas de tecla sempre no mesmo lugar; ordem do foco igual ao desenho; texto maior sem rolar para os lados.
- [Guia de acessibilidade](https://gameaccessibilityguidelines.com/full-list/): volume separado (música, efeitos, voz, ambiente), tamanho de letra, contraste, cor nunca sozinha para informar. Só os títulos lidos.
- [Tese sobre menus de configuração, Drexel](https://researchdiscovery.drexel.edu/esploro/outputs/graduate/The-UX-of-settings-menus-in/991020340714604721): só o resumo lido.
- PEAK (prints da Steam): quase nada na tela; barra grossa embaixo à esquerda com pedaços coloridos e ícone em cima; espaços de item embaixo à direita com o número da tecla; nome do objeto + tecla junto dele; letra gorda desenhada, branca, sem caixa.
- R.E.P.O. (prints da Steam): números grandes nos cantos (vida verde, energia amarela, com o máximo pequeno do lado), dinheiro à direita, espaços 1 2 3 apagados no centro embaixo, aviso curto com um visto; letra estreita inclinada, sem caixas.

## Arena 0.35.5

[Pegada, anatomia e movimento](FISICA_E_PEGADA.md) reúne o catálogo de imagens locais, os estudos de vídeo, os links de modelos e as páginas de referência para outras animações do jogo.
