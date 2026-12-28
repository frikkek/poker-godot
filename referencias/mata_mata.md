# Mata-mata (0.24.0) — projeto
Bichos do POR-CARIA se enfrentam a tiro, de brincadeira: sem sangue; quem perde toda a vida vira boneco mole (`mole.gd`), solta estrelinhas e volta em 4 s. 1 a 12 pessoas + bichos. Mapa próprio, separado do salão. Tudo que se fizer aqui (armas, vida, tiro online, bichos que perseguem) será reusado no modo de ONDAS com esqueletos: separar bem.

## Regras
- Modos: todos contra todos (quem não escolhe time) ou times. Na sala de espera cada um escolhe Sem time, Vermelho, Azul, Verde ou Amarelo; qualquer mistura vale (duplas, trios, 3x3, 1 contra 5). Botão "Equilibrar" do anfitrião (duplas com 4, trios com 6...). Quem fica sem time é inimigo de todos. Fogo amigo desligado (opção).
- Fim: `alvo` pontos (10/20/30/50; padrão 20) ou `minutos` (3/5/10; padrão 5). Placar por time ou por pessoa.
- Bichos: `bichos` 0 a 10, com `nivel` 0 a 2; entram e saem para completar. Quem chega no meio entra direto; quem sai libera a vaga.
- Vida 100, cura sozinha. Nasce longe dos inimigos com 2 s de proteção (acaba ao atirar).
- Trocar a arma principal na hora de voltar. Munição e abacaxis aparecem em caixas no mapa.

## Rede (host autoritativo com quem atira a favor)
Anda sozinho cada um (posição, olhar, arma, agachado, mira a 20 Hz; interpolação de 100 ms nos outros); o tiro acerta na tela de quem atira e o host confere (vivo, cadência, munição, distância, linha livre com folga, dano pela tabela) e só ele tira vida e conta ponto. Granada: o host decide o dano. Bichos rodam só no host. Reusar os canais `Net.lobby_*` (lobby_send, lobby_broadcast, lobby_event_send, lobby_send_roster) em vez de RPC novo; tudo que chega de fora é validado.

## Arquivos e donos
- `poker/scripts/arena/arena_armas.gd`: números (sessão principal; sugerir mudança no relatório).
- AGENTE JOGO: `arena_regras.gd` (pura, sem cena: vida, dano, pontos, times, tempo, munição; testável), `arena_main.gd` (cena, rede, sala de espera, espectador), `arena_jogador.gd` (o meu corpo e câmera), `arena_outro.gd` (amigos), `arena_bicho.gd` (bots), `arena_arma.gd` (a arma na mão e nos olhos), `scenes/arena.tscn`, `tests/run_arena_tests.gd`, `tests/arena_partida.*`, `tests/online_arena.*`, `tests/arena_shot.*`.
- AGENTE MAPA: `tools/blender_arena.py`, `tools/blender_armas2.py`, `poker/assets/models/arena_*.glb` e `arma_*.glb`, `poker/scripts/arena/arena_mapa.gd`, `tests/arena_mapa_shot.*`.
- AGENTE TELA: `poker/scripts/arena/arena_tela.gd` (e arquivos `arena_tela_*.gd`), `tests/arena_tela_shot.*`.
- Sessão principal: `net.gd`, `lobby.gd`, `casa*.gd`, `idioma_en.gd`, `project.godot`, manual. Listar o que falta ligar e os textos "pt => en" no relatório.

## Contrato: ArenaMapa (Node3D)
`const TAM := Rect2(-30, -22, 60, 44)`; `func monta()`; `var nascer: Array` (>= 16 de {p: Vector3, giro: float}); `var caixas: Array` (>= 6 posições de munição e abacaxi); `func caminho(de: Vector3, ate: Vector3) -> PackedVector3Array` (AStarGrid2D ou navegação, inclusive andar de cima); `func pontos_de_ronda() -> Array`; `func luz()`; colisão na camada 1, `metadata "piso"` = terra|madeira|pedra|metal nos corpos (som de passo e faísca); planta para o minimapa: `func planta() -> Texture2D`.
## Contrato: modelos de arma
Cano para -Z no Godot, origem no punho da mão direita, metros reais (um pouco gordinhas). Nós vazios: `Boca` (saída do tiro), `Mao` (onde vai a mão esquerda), `Mira` (olho alinhado com a mira), `Janela` (de onde sai a cápsula). Peças que mexem soltas com origem no eixo: `Pente`, `Ferrolho`. `arma_costureira`, `arma_fuzil`, `arma_olheiro` (luneta: `Lente` separada), `arma_frigideira`, `arma_abacaxi` (com `Pino` e `Alavanca`), `arma_capsula`, `arma_caixa_municao`. Revólver e escopeta já existem (`item_*`/`revolver`, ver `pistola.gd`).
## Contrato: ArenaTela (Control)
`signal escolheu_time(t: int)` (-1 sem time, 0 a 3), `signal escolheu_arma(nome)`, `signal regra(nome, valor)`, `signal comeca`, `signal equilibra`, `signal sair`, `signal bicho(quantos: int)`.
`func monta(dono)`; `func espera(d: Dictionary)` ({jogadores: [{id, nome, visual, time, arma, eu, bicho}], regras, anfitriao}); `func jogo(d: Dictionary)` a cada quadro ({vida, vida_max, arma, pente, reserva, abacaxis, recarregando 0..1, mirando, luneta, abre px, time, tempo, placar: [{nome, pontos, cor, eu}], protegido}); `func acertei(cabeca, matou)`; `func levei(angulo_rad, dano)`; `func morte(quem, arma, vitima, cabeca, meu)` (lista no canto); `func morri(quem, arma, volta_em)`; `func placar(sim, linhas)` (Tab: abates, quedas, ajudas, ping); `func radar(planta, tam, pontos)`; `func fim(d)`; `func aviso(texto)`.
