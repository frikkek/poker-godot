# testes_cenas.sh <pasta de saida>: 41 cenas de teste, 7 por vez; resumo em <saida>/_saidas
cd /g/jogos/GODOT; export G=./Godot_v4.8-stable_win64_console.exe; export O=${1:?diga a pasta de saida}; mkdir -p "$O"; rm -f "${O:?}"/*.txt "${O:?}"/_saidas
echo 'minijogos_teste.tscn russa
partida.tscn cartada
partida.tscn blackjack
partida.tscn roulette
partida.tscn sinuca
partida.tscn pavio
bichos_mesa.tscn main
bichos_mesa.tscn domino
pedidos_teste.tscn
eventos_teste.tscn
porao_teste.tscn
acustica_teste.tscn
passeio_teste.tscn
minijogos_teste.tscn alvo
viva_teste.tscn domino
mochila_teste.tscn
escolhe_teste.tscn
dialogo_teste.tscn
instrumentos_teste.tscn
banheiro_teste.tscn
porta_teste.tscn
coisas_teste.tscn
parque_teste.tscn
livro_teste.tscn
pianista_teste.tscn
treme_teste.tscn
visual_teste.tscn
arma_teste.tscn
algema_teste.tscn
sentado_teste.tscn
ultima_teste.tscn
clip_teste.tscn so 0 3
clip_teste.tscn so 1 3
clip_teste.tscn so 2 3
mole_teste.tscn
donos_partida.tscn
arena_partida.tscn vegas
arena_partida.tscn sombrio times
manual_teste.tscn
papo_teste.tscn' | tr -d '\r' | xargs -P 7 -d '\n' -n1 sh -c 'set -- $1; n=$(echo "$*"|tr " " _); s=$1; shift; timeout 150 $G --headless --path poker res://tests/$s --teste -- "$@" > $O/$n.txt 2>&1; echo "$n $?" >> $O/_saidas' _
