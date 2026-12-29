# testes_online.sh <pasta de saida>: testes com várias cópias do jogo
export PORCARIA_PORTA=7791   # não bate no jogo dele, se estiver aberto
cd /g/jogos/GODOT; O=$1; G=./Godot_v4.8-stable_win64_console.exe
t(){ n=$1; shift; timeout 110 $G --headless --path poker "$@" > $O/$n 2>&1; echo "$n $?" >> $O/_s; }
(for c in arena donos lobby menu; do t id_$c res://tests/idioma_teste.tscn --teste -- $c 6 & done; wait) &
for q in host Ana Beto; do t ar_$q res://tests/online_arena.tscn --teste -- $q & sleep 1; done; sleep 60; wait %2 %3 %4 2>/dev/null; wait
for q in host Ana Beto; do t pv_$q res://tests/online_pavio.tscn --teste -- $q & sleep 1; done; wait
for q in host A1 A2 A3 A4; do t me_$q res://tests/online_meio.tscn --teste -- $q poker & sleep 1; done; wait
for q in host Ana Beto; do t te_$q res://tests/telefone_teste.tscn --teste -- $q --fake-voice & sleep 1; done; wait
