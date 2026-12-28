# Poker (Godot) — instruções para o Claude

## Sobre o projeto
Jogo de poker Texas Hold'em no **Godot 4.8** (GDScript, versão normal, não .NET), para jogar online com amigos (até ~12 pessoas).
Começou como projeto no Roblox; migrou para o Godot porque o Roblox proíbe jogo de azar jogável mesmo com fichas fictícias. Histórico em `logs/roblox/`.
Executáveis do Godot nesta pasta: `Godot_v4.8-stable_win64.exe` (editor) e `..._console.exe` (linha de comando, usado pelo Claude para rodar testes/headless).

## Regras
- Responder sempre em **português**; o usuário é iniciante.
- **Fichas fictícias**, sem dinheiro real.
- Multiplayer: um jogador **hospeda** (host autoritativo); o host embaralha e controla a mesa; clientes só mandam ações e recebem só as próprias cartas privadas.
- Conexão recomendada entre amigos: rede virtual (Tailscale/ZeroTier/Radmin VPN).
- Mesa de Texas Hold'em: no máximo 10 jogadores; com 12 → duas mesas ou espectadores (decisão pendente).
- Regras do jogo seguem `referencias/regras_texas_holdem_roblox_referencia.pdf` (avaliador e checklist de testes da seção 12). Visual segue `referencias/referencias.md`.
- Projeto Godot em `poker/` (código e cenas como texto, editáveis direto).
- Visual: **3D em primeira pessoa**, sala simples e bonecos palito por enquanto; foco na mesa e no poker. Visual original (não copiar jogos existentes).
- Testes: `Godot_v4.8-stable_win64_console.exe --headless --path poker -s res://tests/run_tests.gd` — rodar após mexer na lógica. Outros: run_table_tests, run_bot_tests, run_domino_tests, run_blackjack_tests, run_roulette_tests, run_cartada_tests, run_sinuca_tests, run_pavio_tests, run_rede_tests. Atualizador: ligar `python ferramentas/servidor_download_teste.py` e rodar run_updater_tests. Cenas de verdade: `--headless --path poker res://tests/partida.tscn -- cartada|blackjack|roulette|sinuca|pavio`, `bichos_mesa.tscn -- main|domino`, `online.tscn -- host|Ana|Beto` (3 cópias juntas).
- Corpo e visual: cenas headless `clip_teste.tscn` (`-- so`), `treme_teste.tscn`, `visual_teste.tscn` (cor e desenho da camisa).
- Falas novas: escrever em `falas.gd`/`characters.gd`, gerar a lista (`tests/lista_falas.tscn -- <abs>/vozes/falas.json`) e gravar com `vozes/kokoro/venv/Scripts/python.exe ferramentas/gravar_falas.py vozes/falas.json <bichos>`.
- Inglês: todo texto novo na tela ganha uma linha em `idioma_en.gd` (falas em `idioma_en_falas.gd`); `idioma_teste.tscn -- <cena> [seg]` lista o que faltou; `-- --idioma en` abre em inglês.
- Corpos: `tools/blender_chibi.py` (Blender headless; `-- terno nomes`, `-- roupa nomes`). Roupas padrão: `tools/alfaiate.py`; tecidos: `tools/tecidos.py`. Cabeças: `blender_cabecas.py -- nomes`; chapéus: `blender_chapeus.py -- nomes`; estátua: `blender_estatua.py`. Sons gravados: `cortar_sons_gravados.py`. Baralho: `tools/gerar_cartas.py`. Armas, casa, estofados e itens: `blender_armas/casa/estofados/itens/pavio.py`. Ícone do jogo: `tools/gerar_icone.py`; retratos dos bichos: `tests/retratos_bichos.tscn` (bicho novo ou cabeça nova).
- Janelas de teste sempre fora da tela do usuário: `--position -4000,-4000 --audio-driver Dummy`.
- Mais cenas de teste: viva_teste (`-- domino`: entrar, assistir e trocar com bicho), online_meio (`-- host|A1..A4 <jogo>`, 5 cópias: entrar no meio), pedidos_teste (bichos obedecendo), olhos_jogos (mãos na mesa), gestos_teste, cartas_teste, ultima_teste, arma_teste, encaixe_teste (instrumentos), minijogos_teste, acustica_teste, travada_teste, passeio_teste, painel_shot, opcoes_shot, casa_shot (fogo e água), acessorio_shot (um acessório em todos), emote_mesa_teste, pianista_teste, gruda_teste e gestos_teste (estes dois só com janela), fps_teste (peso de cada canto); o uso está no topo de cada arquivo.
- Também: eventos_teste (eventos dos bichos; `-- <png>` fotografa), instrumentos_teste, banheiro_teste, pega_shot (armas e taco), ragdoll_shot, emote_anda_shot (`-- anda|selfie <png>`), blackjack_as_shot. Ícones de emotes e gestos: `tools/gerar_icones_emotes.py`; bateria: `tools/gerar_bateria.py`; keytar: `tools/gerar_lead_pads.py` (`keytar` = os sons extras).
- Lote 0.21: dialogo_teste (conversas escritas em `dialogos.gd` e câmera livre), mochila_teste, filma_teste (`-- grava <png> | host | Ana`, com janela). Fita e balanço: `tools/cortar_sons_fita.py`. Recursos de terceiros já avaliados (IA de 3D, rig, física): `referencias/ferramentas_3d.md`.
- Lote 0.22: livro_teste (estante e leitor; `-- <png>`), luz_shot (`-- <base.png> [salas]`: foto de cada sala e quanto estourou), vitrine_shot (`-- <png> nomes`: vários modelos juntos), movel_shot, escolhe_teste (escolher o bicho da mesa; `-- <png>`), porta_teste (física das portas), perto_shot (`-- <png> x,y,z,x,y,z`: olhar de perto no salão), manual_teste (Manual da Casa), mao_livro_shot, manual_fotos (refaz as fotos do manual), porao_teste, telefone_teste, papo_lado, filma_fluida. Blender: `blender_quintal/moveis_casa/mobilia/salao/faroeste/porao.py`; livros: `tools/montar_livros.py <pasta>` (junta o acervo com o manual de regras de `tools/manual/`; regra ou jogo novo = atualizar o manual nas duas línguas); `gerar_porao.py`, `cortar_sons_porao.py`, `cortar_sons_porta.py`. Depois de gerar modelos: `desvirar_modelos.py` (Blender; `-- ver` só lista) acha e conserta peças do avesso. Luz ambiente em `luz.gd`. Pesquisa de repositórios: `referencias/github_proximos_modos.md`.
- Pavio Curto: algema_teste (`-- <png>`: algema em todos os bichos, mira), online_pavio (`-- host|Ana|Beto`). Fotos: `scenes/pavio.tscn -- --shot <png> --deal [--aponta x y] [--roubo] [--usa item quem t1 t2]`, `--regras`. Salão de jogos: `tools/blender_ala.py`.
- Tiro em quem está sentado: sentado_teste (`-- <base png>`); falas no canto: papo_lado (`-- <base.png> [en] [main]`).
- Voz: papo_teste (conversa no salão) e ouvido_teste; mudou nome ou assunto em `banco_falas.gd`/`banco_en.gd` → `ferramentas/ouvir/lista.py`; pacote do reconhecedor: `ferramentas/ouvir/montar.py`. Som novo em `assets/sons`: `tools/nivelar_sons.py`. Fotos do salão aceitam `--mira` e `--centro`.
- Fotos de roupas: roupas_shot; mãos e gestos: mao_shot. Fotos de bonecos: tests/corpo_shot, pose_shot, danca_shot (`.tscn -- <png>`). Corpo dos bonecos: simples, tipo avatar.
- Lote 0.24: mata-mata: run_arena_tests, arena_partida (`-- [oeste|vegas|sombrio] [times]`), online_arena (`-- host|Ana|Beto`), arena_shot (`--shot <png> maos|jogo|espera [mapa]`), arena_mapa_shot (`-- teste`); modelos `blender_arena.py`. Donos da Praça: run_donos_tests, donos_partida, online_donos, donos_tela_shot; `blender_donos.py`, `gerar_tabuleiro_donos.py`. Praça: ala_shot, `blender_vegas.py`, `gerar_praca.py`; mudou a casa → mapa_foto (com janela) e `--import`. parque_teste + `blender_parque.py`; coisas_teste + `blender_coisas.py`; pegada_teste (`-- <png> [itens] [bichos]`: a mão em cada item, tabela em `pegada.gd`); retratos com `--mapa`.
- Lote 0.25: passo_teste (pé escorregando e pulos ao sentar), esbarra_teste (bichos presos nos móveis), anda_shot (`-- <png>`: andar, correr, de lado e pulo); sons do mundo: `tools/cortar_sons_mundo.py <pacotes> <saída>`; passos por piso em `passos.gd`.
- Publicar versão: aumentar `config/version` em `poker/project.godot` (o atualizador compara com a tag), exportar em `build\novo` e anexar SÓ `PorCaria.exe` + `SHA256SUMS.txt` (sem a cópia `PokerDosAmigos.exe`: o usuário não quer dois).
- Conferir visual: `Godot_v4.8-stable_win64_console.exe --path poker -- --shot <png> [--reveal]` e olhar a imagem.

## Documentação (atualizar sempre, sem pedir ao usuário)
- `resumo.md` — estado atual, decisões, próximos passos. Atualizar ao fim de cada etapa.
- `logs/AAAA-MM-DD.md` — diário: pedido, feito, problemas, decisões.
- Ao começar uma sessão: ler `resumo.md` e o log mais recente.
