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
- Testes: `Godot_v4.8-stable_win64_console.exe --headless --path poker -s res://tests/run_tests.gd` — rodar após mexer na lógica. Outros: run_table_tests, run_bot_tests, run_domino_tests, run_blackjack_tests, run_roulette_tests, run_cartada_tests, run_sinuca_tests, run_rede_tests. Atualizador: ligar `python ferramentas/servidor_download_teste.py` e rodar run_updater_tests. Cenas de verdade: `--headless --path poker res://tests/partida.tscn -- cartada|blackjack|roulette|sinuca`, `bichos_mesa.tscn -- main|domino`, `online.tscn -- host|Ana|Beto` (3 cópias juntas).
- Corpo e visual: cenas headless `clip_teste.tscn` (`-- so`), `treme_teste.tscn`, `visual_teste.tscn` (cor e desenho da camisa).
- Falas novas: escrever em `falas.gd`/`characters.gd`, gerar a lista (`tests/lista_falas.tscn -- <abs>/vozes/falas.json`) e gravar com `vozes/kokoro/venv/Scripts/python.exe ferramentas/gravar_falas.py vozes/falas.json <bichos>`.
- Corpos: `tools/blender_chibi.py` (Blender headless). Ícone do jogo: `tools/gerar_icone.py`.
- Fotos de bonecos: tests/corpo_shot, pose_shot, danca_shot (`.tscn -- <png>`). Corpo dos bonecos: simples, tipo avatar.
- Publicar versão: aumentar `config/version` em `poker/project.godot` (o atualizador compara com a tag), exportar `PorCaria.exe` e anexar também a cópia `PokerDosAmigos.exe` (versões antigas procuram esse nome) + `SHA256SUMS.txt` com os dois.
- Conferir visual: `Godot_v4.8-stable_win64_console.exe --path poker -- --shot <png> [--reveal]` e olhar a imagem.

## Documentação (atualizar sempre, sem pedir ao usuário)
- `resumo.md` — estado atual, decisões, próximos passos. Atualizar ao fim de cada etapa.
- `logs/AAAA-MM-DD.md` — diário: pedido, feito, problemas, decisões.
- Ao começar uma sessão: ler `resumo.md` e o log mais recente.
