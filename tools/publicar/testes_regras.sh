# bateria de testes: lote.sh <saida> ; roda em paralelo e resume
cd /g/jogos/GODOT; G=./Godot_v4.8-stable_win64_console.exe; O=${1:?diga a pasta de saida}; mkdir -p "$O"; rm -f "${O:?}"/*.txt "${O:?}"/_saidas
t(){ n=$1; shift; timeout 110 $G --headless --path poker "$@" > $O/$n.txt 2>&1; }
for x in tests table_tests bot_tests domino_tests blackjack_tests roulette_tests cartada_tests sinuca_tests pavio_tests rede_tests; do t $x -s res://tests/run_$x.gd & done; wait
