# GitHub: o que serve para os próximos modos (27/12/2026)
Pesquisa só de leitura (nada baixado). Licenças conferidas nas páginas; ler o trecho e guardar o aviso MIT antes de copiar.

## Tiro, ondas, kart
**Vale usar:** KayKit Skeletons (CC0, esqueletos com 90+ animações) https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 ·
Kenney Starter Kit Racing (MIT/CC0, `vehicle.gd` como base do kart) https://github.com/KenneyNL/Starter-Kit-Racing ·
Kenney Starter Kit FPS (MIT/CC0, armas como Resource, coice, impacto) https://github.com/KenneyNL/Starter-Kit-FPS ·
netfox (MIT, só se o tiro online ficar injusto; não serve para RigidBody) https://github.com/foxssake/netfox
**Só referência:** VoronoiShatter (cacos só no editor), All Alone (ondas), Utility AI (bichos menos previsíveis), Beehave, demos oficiais de navegação, Kickback.
**Não entra:** LimboAI (DLL ao lado do exe único), Godot-Lag-Compensation (C#), lag-compensation-netfox-1 (14 DLLs), Jeh3no (origem das armas incerta), Easy Vehicle Physics (exagero), Breakable Glass Custom (mal testado), ShardShatter, Fugitive3D (sem licença).
Ordem sugerida: tiro → ondas → kart; cacos e IA dos bichos como itens leves.

## Jogos de mesa (propriedades, truco, dados, buraco)
**Vale usar (com aviso de licença):** miniTruco (BSD-3, Java, regras + bots, paulista e mineiro) https://github.com/chesterbr/minitruco-android ·
dorm-monopoly (MIT, Godot 4.6, rede local e bots que assumem quem cai; assets à parte) https://github.com/Lousync/dorm-monopoly ·
Liars_dice (MIT, Python, IAs) https://github.com/mu-zhao/Liars_dice
**Só referência:** monopoly-strategy-sim (MIT), OpenSpiel (Apache-2.0), intrepidcoder/monopoly (MIT), CTruco (GPL: não copiar código), wejesuss/truco (MIT).
**Não entra:** liars-bar-llm, thomasahle/liars-dice e canastra (sem licença), Monopoly-2 (sem licença, com DLL), LiarsBarCheat.
**Regras:** truco https://www.pagat.com/put/truco_br.html · buraco https://www.pagat.com/rummy/buraco.html · dados https://en.wikipedia.org/wiki/Dudo ·
base livre do jogo de propriedades: patente de 1904 de Lizzie Magie (acaba em 5 voltas) https://patents.google.com/patent/US748626A/en
**Cuidados (não é parecer jurídico):** Monopoly é da Hasbro, Banco Imobiliário é usado pela Estrela; mesma família de regras. Nada de nome, "-poly", mascote, ruas, cores, cantos ou textos de cartas; não usar "Liar's Bar" nem "Perudo".
**Ideia escolhida para o nosso: "Donos da Noite"**: comprar salas de um cassino de bichos; 24 a 28 casas em traçado próprio, 5 voltas ou relógio, leilão de 10 s, falido volta com empréstimo, quem chega no meio assume um bicho. Ordem sugerida: dados, truco, propriedades, buraco. Marcas não conferidas no INPI.

## Área externa, luz, sons e TV
**Vale usar:** Stylized-Water-Shader (CC0) https://github.com/Malidos/Stylized-Water-Shader · godot-4-stylized-sky (só o shader, MIT; as texturas são não comerciais) https://github.com/gdquest-demos/godot-4-stylized-sky ·
Stylized Nature da Quaternius (CC0) https://quaternius.com/packs/ultimatestylizednature.html · Poly Haven (CC0) · grama: nosso MultiMesh com shader próprio de vento ·
ossos: https://opengameart.org/content/deep-bone-crackbreak-sfx e https://opengameart.org/content/fleshy-bone-breaksnap-sfx (CC0)
**Luz:** ficar com `luz.gd`; somar ReflectionProbe "Once"; SDFGI só como opção medida; LightmapGI não serve (salas montadas por script).
**TV antiga (Prelinger):** preferir até 1955 (no Brasil, audiovisual conta 70 anos da publicação): https://archive.org/details/1955Chev1955 · https://archive.org/details/InMyMerr1932
**Só referência:** Stylized Grass, godot-water-shader, Cosmo Tree Gen, Sky3D, Godot Shaders (só CC0/MIT).
**Não entra:** Terrain3D (extensão C++), Proton Scatter, Realistic Water, Sonniss GDC (proíbe redistribuir solto), coletâneas de comerciais até 1969.
**Mapa sem teto:** câmera ortográfica escondendo a camada `Luz.TETO`.
