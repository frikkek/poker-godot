# POR-CARIA (Godot 4.8): resumo para continuar em qualquer conta

> **Onde parou (30/12):** 0.35.2 publicada com chat, fonte, escada do Pavio, assuntos novos e deitar no Alt. **Próximo passo: interface do Pavio Curto** (6 vidas num painel na mesa, itens clicáveis, maleta, escopeta mostrando os cartuchos); o plano pronto está no item 2 do `PEDIDOS.md`. Depois: resto da reconexão e medir o peso (não medido ainda).

_Atualizado em 30/12/2026. Versão publicada: **0.35.1**. `PROTOCOL` 25 (joga online com a 0.35.0)._

**Conta nova? Leia nesta ordem:** este arquivo, `CLAUDE.md` (regras, testes e ferramentas), `PEDIDOS.md` (tudo o que falta) e o log mais recente em `logs/`. Abrir sempre a pasta `G:\jogos\GODOT` neste mesmo PC.
Detalhe de pedidos antigos e história das versões: `logs/resumo_antigo_ate_0.35.1.md` (só procurar nele quando precisar).

## Onde parou
- **Já no código, ainda NÃO publicado (parte da 0.35.2):** chat de digitar (tecla `/`, abas Mundo e Players; no Mundo os bichos escutam) e microfone embaixo à esquerda; quatro assuntos novos na conversa (mapa, conta, briga, escolher jogo), com vozes e inglês; "quatro" não é mais entendido como o Guaxinim; bicho que leva dardo fala em vez de resmungar; fonte da praça com água nova e colisão inteira; casinhas dos jogos sem texturas tremendo; escada do Pavio fechada por trás.
- A 0.35.1 está publicada, conferida e copiada para `G:\jogos\POR-CARIA`.
- **O próximo trabalho é a 0.35.2**, com os itens que faltam na seção 1 do `PEDIDOS.md`, com o que fazer, em que arquivo e quando está pronto.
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

Falhas que não são erro novo: `dialogo_teste` acusa 1 voz do Buldogue; `mole_teste` falha às vezes com o PC ocupado (repetir sozinho); `treme_teste` passa do tempo na bateria (rodar em 6 partes).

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

## Decisões
- Godot 4.8, GDScript, Forward+. 3D em primeira pessoa, bonecos palito, sala simples (foco na mesa).
- Cartas: frente clássica creme; verso vermelho/azul com padrão próprio; skin preta neon.
- Texas Hold'em No-Limit, fichas fictícias, blinds 5/10, 1000 fichas iniciais.
- Multiplayer: host autoritativo; amigos via rede virtual (Tailscale/ZeroTier/Radmin).
- Voz por proximidade: usar o áudio 3D nativo do Godot + captura de microfone (sem FMOD).
- O repositório VAMOS (assistente de poker com IA para navegador, Python/TypeScript, MIT) não tem nada de Godot; não usado.

