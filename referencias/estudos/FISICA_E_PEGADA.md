# Noite dos Ossos — mãos e movimento

## Referências de forma

As fotos do jogador ficaram fora do repositório. Na vista lateral, o indicador entra sozinho no guarda-mato. O polegar cruza a lateral e os outros dedos envolvem o cabo. Nas referências do Max enviadas pelo jogador a ponta do polegar fica mais alta. Essa solução deixa à vista os dois dedos inferiores na mão cartoon. Há um [modelo de Sam e Max](https://sketchfab.com/3d-models/sam-max-7bcb897df5b743909ede7ad9983a5178), sem confirmação da pose armada. A comparação de poses usou as imagens fornecidas.

- [Mobilidade do polegar](https://pmc.ncbi.nlm.nih.gov/articles/PMC3653006/) distingue CMC, MCP e IP. A aproximação do jogo separa a oposição da base, a direção da falange proximal e a flexão da ponta. Os ângulos de teste são escolhas visuais para os bonecos.
- [Revólver com sulcos](https://www.smith-wesson.com/product/red-dymondwood-deluxe-wood-finger-groove-grips-for-k-l-frame-revolvers) e [variações sem sulcos](https://eu.glock.com/en/Newsletter/Evolution-of-GLOCK17). Nos bonecos, dimensionar o dorso para a palma e a frente para o número de dedos que abraçam a madeira.
- [Winchester de Baydinman](https://sketchfab.com/3d-models/fps-hands-winchester-86f41eecba9c49f7b388b89a993728ac) e [animações de fuzil de Cransh](https://sketchfab.com/3d-models/animated-fps-hands-rifle-animation-pack-5f2d0ed780a94724b36ab505f7564057). Conferir a mão de apoio por baixo e a passagem da coronha junto ao braço. A frigideira precisa de uma pose própria com o cabo na vertical. Nenhuma malha externa foi incorporada.

## Estudos de movimento

Observações de quadros selecionados. Sem análise de áudio ou reprodução integral.

- [R13](https://x.com/r13/status/2139006229158482071) em 0,36 s e 1,94 s mostra como a inclinação expõe a culatra. Em 6,28 s há câmera lenta. Separar abertura, entrada dos cartuchos e fechamento. Amortecer a volta do conjunto inteiro.
- [Miraqle](https://x.com/0xMiraqle/status/2138176409483034884) e [Body Toy](https://miraqle.dev/body-toy/) usam molas numa imagem. Aplicação possível em 3D seria amortecer acessórios por osso, com deslocamento limitado.
- [Fater](https://x.com/ChengBroth67598/status/2137838465593356377) em 4,37 s compara quatro movimentos. Usar a mesma grade de comparação para saltar, inclinar, deitar e correr.
- [nabu](https://x.com/nabushhh/status/2136509429680152585) em 5,67 e 11,53 s mostra a relação entre quadril, coxa e roupa. Avaliar poses corretivas do tecido quando o peso muda de lado.
- [Ojigineko](https://x.com/ojigineko_tips/status/2138821714201223234) em 4,25 s e [Fabric Simulator](https://gmmsys.github.io/Fabric-Simulator/) sugerem ancorar o nó e simular as duas pontas com colisão local em pano.gd. Proposta para estudo futuro.

## Verificação

Na cena res://tests/arena_shot.tscn usar -- --shot <png> maos pistola,grampeador,escopeta,costureira,fuzil,olheiro,torradeira,batedeira,frigideira giro com --fixed-fps 60. Trocar giro por encaixes, cabos ou polegar para as vistas. O giro mede estabilidade de ossos no espaço da arma. Uma interseção constante pode passar nesse teste. Conferir silhueta, contatos e recarga separadamente.

## Caderno de referências da 0.35.5

A [galeria local](../privado/arena-0355/index.html) guarda 19 imagens distintas enviadas pelo jogador. O [índice ilustrado](../privado/arena-0355/README.md) permite ler a sequência sem abrir o arquivo HTML. A pasta é privada e só existe na máquina de trabalho. Os PNG mantêm a resolução original. O arquivo originais.csv associa o número ao nome temporário e ao SHA-256.

| Imagens | Pergunta para a revisão | O que observar |
|---|---|---|
| 01–06 | Onde a mão realmente apoia o peso? | Comparar as duas faces do brinquedo. A palma ocupa a curva traseira, o indicador tem espaço próprio e a ponta do polegar descansa na lateral. Preservar o volume na base do polegar. |
| 07 | A cena funciona vista pelos olhos? | Comparar quanto da tela a manga ocupa, se o topo da arma fica legível e se o antebraço acompanha o pulso. |
| 08–09 | O tambor tem movimento coerente? | Verificar a articulação por dois lados, a abertura e o espaço para a outra mão durante a recarga. |
| 10–11 | Como reproduzir o problema original? | A primeira captura marca o vinco na transição da manga. A segunda mostra o polegar esticado em dois ângulos. Comparar a silhueta e a sombra interna da palma. |
| 12 | O cabo precisa ser reto? | Há modelos com reentrâncias e modelos lisos. Ajustar a forma ao número e à espessura dos dedos do personagem. |
| 13–15 | Como simplificar a mão do Max? | Ler o polegar como um volume curto acima dos dois dedos inferiores. Conferir o contorno tanto de frente quanto de lado e depois no personagem inteiro. |
| 16–17 | Como o desenho do Sam mantém o gesto legível? | Os dedos têm tamanhos e direções diferentes. Evitar linhas paralelas rígidas e espaços que façam o cabo parecer solto. |
| 18–19 | Como adaptar o revólver cartoon? | Usar a curva sob a arma, o dorso arredondado e a base mais larga como referência de silhueta. Conferir se o dedo inferior cabe antes da base. |

## Livros fornecidos e uso no restante do jogo

Louise Gordon, Desenho anatômico, é o material mais abrangente dos três. A numeração abaixo é a impressa. Na digitalização consultada, subtrair dois para encontrar a página no leitor. Os outros usos são propostas de animação e revisão artística.

| Páginas | Aplicação | Como avaliar |
|---|---|---|
| 20 | Omoplata ao alcançar fichas, distribuir cartas, acenar e tocar instrumentos | O ombro acompanha o alcance antes que o braço pareça esticar. |
| 26, 30, 62 | Coluna e bacia no pôquer, ao inclinar na mesa, dançar ou se levantar | Observar o apoio no assento e o deslocamento do peso de perfil. |
| 80, 82, 85 | Cotovelo e rotação do antebraço na arena e nos instrumentos | Separar a dobra do cotovelo da rotação que vira a palma. Na arena armada o antebraço passou a receber 72% da torção. |
| 90–94 | Arco da palma e oposição do polegar ao segurar armas, cartas, copos e fichas | Ver o objeto dos dois lados e por baixo. Preservar uma curva contínua entre palma e punho. O trabalho desta versão se concentra nas armas. |
| 96–114 | Quadril, joelho e apoio em caminhada, agachamento, queda e dança | Comparar pé plantado, direção do joelho e centro do peso na troca de apoio. |
| 128 | Cabeça em perspectiva, retratos e acessórios | Conferir olhos, óculos e chapéu de frente, de perfil e em três quartos. |

Chapter3.pdf tem 22 páginas. As duas primeiras ajudam a distinguir perfis de coronha e a página 18 traz uma vista de referência do tambor na recarga. Ballistics Theory and Design of Guns and Ammunition.pdf tem 514 páginas. A consulta ao índice e por termos indicou utilidade limitada para a pose das mãos. Serve como glossário técnico para a equipe de arte. Os três livros ficam em Downloads e não integram a distribuição.
