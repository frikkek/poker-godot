# Ferramentas de 3D que você mandou: o que serve para o jogo

Olhado em 27/12/2026 direto no GitHub: descrição, licença, requisitos e lista de arquivos de cada repositório.
**Nada foi baixado, instalado nem rodado.** Isto não é um antivírus: procurei executáveis soltos, instaladores e coleta de dados.
Se um dia formos usar algum, o código dele precisa ser lido antes.

Seu computador tem uma placa **AMD RX 6600 (8 GB)**. As IAs de imagem para 3D abaixo pedem placa **NVIDIA** (CUDA).

| Repositório | Para que serve | Licença | Serve para nós? |
|---|---|---|---|
| TripoSG | desenho → malha 3D | MIT (o removedor de fundo do exemplo não permite uso comercial) | Não roda aqui: NVIDIA com 8 GB |
| TRELLIS.2 | imagem → 3D com textura | MIT | Não roda aqui: Linux e NVIDIA com 24 GB |
| Hunyuan3D 2.1 | imagem → 3D com textura | Própria da Tencent; não vale na União Europeia, Reino Unido e Coreia do Sul | Não: NVIDIA com 10 a 29 GB, e a licença atrapalha um jogo público |
| UniRig | cria esqueleto sozinho | MIT | Não roda aqui (NVIDIA com 8 GB). Nossos bonecos já têm esqueleto próprio |
| Mesh2Motion | animações prontas para esqueletos | código MIT; modelos e animações CC0 (livres), segundo o autor | **Talvez, nos modos de tiro**: as animações são só arquivos de dados e podem ir no jogo |
| blender-skills | guias e ferramentas de Blender para o Claude | MIT | Só como leitura; o `tools/` daqui já modela, veste e exporta |
| mcp-for-blender | o Claude mexe no Blender aberto | GPL-3.0 | Não precisa: já uso o Blender por script. Ele executa qualquer código que receber e envia dados de uso por padrão |
| geometry-script | nós de geometria por código | GPL-3.0 | Não precisa |
| PositionBasedDynamics | física de corpos moles (C++) | MIT | Pesado para um jogo online. Barriga, orelhas e quadril já balançam por código em `toon.gd` |
| Ten Minute Physics | aulas de física com exemplos | sem licença no repositório | Só para estudar a ideia; não copiar código |
| three.quarks | partículas para sites (three.js) | MIT | Não funciona no Godot |
| Godot | o motor do jogo | MIT | Já usamos |

## Caminho que vale para nós: desenho → personagem pronto
1. Você manda um desenho ou foto (como a do leopardo).
2. Eu modelo a cabeça em `tools/blender_cabecas.py` e o corpo em `tools/blender_chibi.py`. O corpo já sai com ossos, e a boca já abre para falar.
3. A roupa sai de `tools/alfaiate.py`, colada no corpo.
4. Caminhada, corrida, queda, emotes, balanço da barriga e colisão das mãos já funcionam para qualquer corpo novo.
5. As falas são gravadas por `ferramentas/gravar_falas.py`.

O que ainda precisa de olho humano: se o rosto ficou parecido e se a roupa tem a cara do personagem.

## Segunda lista (27/12/2026, noite)
Mesma olhada: licença, exigências e lista de arquivos dos 20 repositórios. **Nada foi baixado, instalado nem rodado.** Não achei executável estranho: os `.bat`, `.jar` e `.dll` que existem são arquivos de montagem de projetos conhecidos (Filament, MeshLab). Isto não é um antivírus.

| Repositório | Para que serve | Serve para nós? |
|---|---|---|
| Poly Haven (extensão do Blender) | biblioteca de texturas, céus e modelos **CC0** | **O acervo sim, a extensão não.** A extensão é paga, mas o site polyhaven.com tem os mesmos arquivos de graça. Bom para o céu e o chão da área aberta |
| Mesh2Motion | animações CC0 | **Sim, nos modos de tiro** (já estava na primeira lista) |
| Infinigen | gera florestas e montanhas | Cenas pesadas demais para um jogo online; serve de ideia |
| MeshLab | conserta malhas | Só se um dia chegar um modelo quebrado; o Blender já resolve |
| Open 3D Skills | guias de three.js (sites) | Não: é para sites |
| Blosm | cidades reais no Blender | Não: a versão completa é paga e nosso mapa é inventado |
| Three Geospatial, Spark, Babylon.js | 3D no navegador | Não funcionam no Godot |
| Filament, MoonRay | motores de imagem | Não: o Godot já desenha tudo |
| HunyuanWorld, VGGT, Depth Anything 3, TripoSG, TRELLIS.2 | IA de foto para 3D | Não rodam bem aqui: feitas para placa NVIDIA |
| Dream Textures | IA de textura no Blender | Feita para NVIDIA; nossas texturas saem de `tools/tecidos.py` e `gerar_porao.py` |
| Kimodo | movimento a partir de texto | Interessante, mas é da NVIDIA e usa um esqueleto humano realista; nossos bonecos têm esqueleto próprio |
| mcp-for-blender, blender-skills | Claude no Blender | Já avaliados: não precisa |
