# Donos da Praça — projeto (0.24.0)
Jogo de comprar, trocar e construir (família do Banco Imobiliário), com nome, tabuleiro, textos e desenho NOSSOS. Nada de nomes, cantos, cores de cartas, mascote ou "-poly" dos jogos existentes. Dinheiro de mentira ("notas"). 2 a 6 jogadores, bichos completam. Host manda em tudo (Net.mode SOLO/HOST/CLIENT); clientes só pedem ações.
Pesquisa: o que torna o jogo chato é durar demais, ficar eliminado olhando e o líder disparar; leilão obrigatório e fim por tempo resolvem quase tudo.

## Regras
- Começa com 1500. Passar ou parar na Largada: +200. Dois dados; dupla joga de novo; três duplas seguidas: Xilindró.
- Casa sem dono: comprar ou recusar. Recusou: leilão para todos (inclusive quem recusou), lances livres e simultâneos, de 10 em 10 no mínimo, começa em 10; termina 6 s depois do último lance. Ninguém deu lance: continua sem dono.
- Aluguel cobrado sozinho (donos_dados.aluguel_lote; transporte; serviço = mult x dados). Penhorado não cobra. Dono no Xilindró cobra.
- Grupo completo: aluguel vazio dobra e pode construir, por igual (diferença máxima de 1). Vender andar: metade do custo, também por igual. Sem limite de casas no banco.
- Penhor: recebe metade do preço; tirar: metade + 10%. Só sem nenhuma obra no grupo.
- Troca: a qualquer hora na sua vez, com qualquer um: propriedades (grupo sem obra), notas e cartas de saída; o outro aceita ou recusa (20 s). Máximo de 2 propostas por vez.
- Xilindró: pagar 50, usar carta ou tentar dupla (na 3ª vez paga e anda).
- Dívida: se não tem dinheiro, fase "divida": vender andar, penhorar, trocar, ou desistir. Falência: tudo vai ao credor (ou volta ao banco sem dono, se a dívida for com o banco).
- Fim: sobra um; ou acabaram as rodadas; ou o tempo. Vence o maior patrimônio (notas + preço das casas, metade se penhorada + custo das obras).
- `regras` (dicionário, `PADRAO`): `notas` 1000/1500/2500, `rodadas` 0 (sem limite)/10/20/30 (padrão 20), `leilao` true, `vez` segundos 0/30/60/90 (padrão 60), `salario` 100/200/300, `descanso` false (true = o dinheiro de taxas e multas junta na Rede na Sombra e quem para lá leva).

## Arquivos e donos (ninguém mexe no arquivo do outro)
- `poker/scripts/donos/donos_dados.gd`: dados (pronto, da sessão principal; sugerir mudança no relatório).
- `poker/scripts/donos/donos_game.gd`, `donos_bot.gd`, `poker/tests/run_donos_tests.gd`: AGENTE REGRAS.
- `tools/blender_donos.py`, `tools/gerar_tabuleiro_donos.py`, `poker/assets/models/donos_*.glb`, `poker/assets/donos/*`: AGENTE MODELOS.
- `poker/scripts/donos/donos_main.gd`, `donos_tabuleiro.gd` (3D e animações), `poker/scenes/donos.tscn`: AGENTE CENA.
- `poker/scripts/donos/donos_tela.gd` (toda a interface), ícones novos em `poker/assets/icones/`: AGENTE TELA.
- `net.gd`, `lobby.gd`, `casa_jogos.gd`, `idioma_en.gd`, manual e resto: sessão principal. Textos novos: listar "pt => en" no relatório.

## Contrato: DonosGame (RefCounted)
`_init(nomes: Array, semente := 0, rs := {})`; `static func limpa(rs: Dictionary) -> Dictionary` (valida o que vem de fora).
Variáveis: `players: Array` de `{name, notas, casa, preso (0 = livre, 1..3 = tentativa), livres (cartas), fora: bool, metade: bool}`; `dono: Array[32]` (-1); `nivel: Array[32]`; `penhor: Array[32] bool`; `turn`; `rodada`; `dados: [a, b]`; `phase`; `leilao: {casa, lance, quem, fora: []}`; `proposta: {de, para, da: {casas, notas, livres}, quer: {...}}`; `divida: {quem, valor, credor (-1 banco)}`; `carta: int` (última fofoca, -1); `pote`; `log_lines`; `winner`.
Fases: "rolar" | "comprar" | "leilao" | "proposta" | "divida" | "acoes" (já andou: pode construir, penhorar, trocar, encerrar) | "fim".
`evento: {n: int (só cresce), lista: Array}`: o que acabou de acontecer, em ordem, para a cena animar: `{t:"dados",quem,a,b}`, `{t:"anda",quem,de,para,frente:bool,direto:bool}`, `{t:"paga",de,para,valor,porque}` (-1 = banco), `{t:"compra",quem,casa,valor}`, `{t:"leilao",casa}`, `{t:"lance",quem,valor}`, `{t:"obra",casa,nivel}`, `{t:"penhor",casa,sim}`, `{t:"carta",quem,qual}`, `{t:"preso",quem}`, `{t:"solto",quem}`, `{t:"troca",de,para,da,quer}`, `{t:"recusa",quem}`, `{t:"faliu",quem,credor}`, `{t:"fim",quem}`.
Ações: `acao(gi: int, nome: String, arg: Variant = null) -> String` ("" = deu certo; senão o motivo em português): "rolar", "comprar", "recusar", "lance" int, "passar_leilao", "construir" casa, "vender" casa, "penhorar" casa, "resgatar" casa, "propor" {para, da, quer}, "aceitar", "negar", "cancelar", "pagar_saida", "usar_carta", "desistir", "encerrar". `fecha_leilao()` (o host chama quando os 6 s acabam). `pode(gi) -> Dictionary` de listas: `{rolar: bool, comprar: bool, lance_min: int, construir: [], vender: [], penhorar: [], resgatar: [], ...}`. `patrimonio(gi)`. `snapshot() -> Dictionary` (só tipos simples, tudo o que a tela e a cena usam, inclusive `regras`, `evento`, `patrimonio` de cada um) e `static func de_snapshot(s) -> DonosGame` para o cliente reusar `pode`.
Tudo que entra por `acao` vem da rede: validar tipo e faixa sem estourar.
`DonosBot`: `static func decide(g: DonosGame, gi: int) -> Array` = [nome, arg] (ou [] se não é com ele): compra, lance até um valor que avalia, constrói com reserva, aceita ou nega troca, propõe troca que completa grupo (sem insistir), sai de dívida.

## Contrato: DonosTela (Control), feito por código
`signal acao(nome: String, arg: Variant)`; `signal sair`; `signal camera(modo: String)`.
`func monta(dono: Control)`; `func mostra(snap: Dictionary, eu: int, visuais: Array)` (eu = -1 espectador; visuais = chave do boneco por jogador, para `ui/retrato.gd`); `func casa_clicada(casa: int)` (abre a ficha); `func tempo(segundos: float)`; `func carta(qual: int)`; `func trava(sim: bool)` (enquanto a cena anima).
Pouco texto, ícones pequenos (Phosphor em assets/icones), cores do `ui/ui_theme.gd`. Peças: faixa dos jogadores no alto (retrato, notas, cor do peão, de quem é a vez); botão grande de jogar os dados; ficha da casa (cor, preços, aluguéis por andar, dono) com comprar/recusar; leilão (lance atual, +10 +50 +100, tempo); minhas propriedades agrupadas por cor, com construir/vender/penhorar; troca (dois lados lado a lado, clicando nas propriedades e nas notas); dívida; cartas de fofoca; fim com ranking.

## Contrato: modelos (metros do jogo, base em y = 0, frente +Z)
Tabuleiro quadrado de 1,30 m de lado e 0,03 m de altura, textura própria (2048) gerada de donos_dados: cantos de 0,20 m; 7 casas de 0,1286 m por lado (soma 0,90). Casa 0 no canto (+x, +z); anda para -x, depois -z, depois +x, depois +z. Meio do tabuleiro: a Praça da Sorte vista de cima (chafariz em relevo).
Modelos: `donos_tabuleiro`, `donos_peao_<leao|caca_niquel|pato|jukebox|piano|banana>` (altura 0,06), `donos_andar` (um andar de sobrado, 0,035 x 0,03 x 0,035, empilhável), `donos_predio` (0,045 de base, 0,14 de altura, letreiro), `donos_dado` (0,035, pontos nas faces, 1 em cima de +Y, 6 em -Y, 2 em +Z, 5 em -Z, 3 em +X, 4 em -X), `donos_nota` (0,075 x 0,035) em 5 cores, `donos_maco`, `donos_carta` (0,062 x 0,09), `donos_placa` (plaquinha de dono, cor trocável no material "cor"), `donos_martelo`, `donos_mesa` (HEXAGONAL, centro ao lado 0,98 m, canto 1,13 m, tampo em y = 0,76, uma cadeira por lado).
