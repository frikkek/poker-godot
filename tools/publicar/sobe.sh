# sobe.sh <versao>: envia build/envio/PorCaria.exe para o rascunho da versão, tenta de novo se cair, confere e publica. Demora ~1 h na internet dele: rodar solto (nohup).
cd /g/jogos/GODOT; V=$1; R=frikkek/poker-godot; T=$(stat -c %s build/envio/PorCaria.exe)
bash tools/publicar/confere_seguranca.sh || exit 1
for n in 1 2 3 4; do
  gh release upload v$V build/envio/PorCaria.exe --clobber --repo $R && [ "$(gh release view v$V --repo $R --json assets -q '.assets[]|select(.name=="PorCaria.exe")|.size')" = "$T" ] && {
    gh release edit v$V --repo $R --draft=false --latest && echo PUBLICADA; exit; }
  echo "tentativa $n falhou $(date +%H:%M)"; sleep 20
done; echo NAO DEU
