# publica.sh <versao> <titulo>: põe a versão, faz o commit, exporta para build/novo (uns 3 min) e confere. Rodar em segundo plano; no fim escreve PRONTO.
set -e
cd /g/jogos/GODOT; V=$1; S=G:/jogos/GODOT/build; G=./Godot_v4.8-stable_win64_console.exe; X=build/novo/PorCaria.exe
sed -i "s/config\/version=\"[0-9.]*\"/config\/version=\"$V\"/" poker/project.godot; grep -q "config/version=\"$V\"" poker/project.godot
git add -A; git reset -q prints/x.png
git diff --cached --name-only | grep -E "^(musicas|sons|build|vozes|referencias/privado|poker/assets/vozes)/|ouvir.zip" && { echo PROIBIDO; exit 1; } || true
git diff --cached --name-only --diff-filter=AM -z | xargs -0 -r stat -c "%s %n" | awk '$1>50000000{print "GRANDE",$0; e=1} END{exit e}'
printf '%s\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\n' "$2" > "$S/msg.txt"; git commit -q -F "$S/msg.txt"
rm -f $X; timeout 500 $G --headless --path poker --export-release "Windows" G:/jogos/GODOT/$X > "$S/exp.txt" 2>&1 || true
grep -n "SCRIPT ERROR\|Parse Error" "$S/exp.txt" && exit 1 || true
for k in ouvir.zip movimentos/aviao.json vozes/porco/bocas.json instrumentos/musicas/maple.json roupa_hippo; do grep -aq "$k" $X && echo "tem $k" || { echo "FALTA $k"; exit 1; }; done
timeout 60 $X --headless --quit-after 200 -- --teste > "$S/exe.txt" 2>&1 || true; grep "SCRIPT ERROR" "$S/exe.txt" && exit 1 || true
(cd build/novo; printf "%s  PorCaria.exe\n" "$(sha256sum PorCaria.exe | cut -d' ' -f1)" > SHA256SUMS.txt; cat SHA256SUMS.txt; stat -c %s PorCaria.exe)
echo PRONTO
