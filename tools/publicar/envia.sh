# envia.sh <versao> <titulo> <notas.md>: manda para o GitHub e cria a versão. Só depois do PRONTO do publica.sh.
set -e
cd /g/jogos/GODOT
bash tools/publicar/confere_seguranca.sh build/novo
git push -q origin HEAD:main
gh release create v$1 --repo frikkek/poker-godot --target main --title "$2" --notes-file "$3" build/novo/PorCaria.exe build/novo/SHA256SUMS.txt
gh release view v$1 --repo frikkek/poker-godot --json tagName,isDraft,assets -q '.tagName, .isDraft, (.assets[]|"\(.name) \(.size)")'
