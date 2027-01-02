#!/usr/bin/env bash
# Rodar da raiz antes de exportar ou enviar. Não imprime conteúdo de arquivos.
set -euo pipefail
shopt -s nocasematch
confere() {
  local caminho nome
  while IFS= read -r -d '' caminho; do
    nome=${caminho##*/}
    case "$nome" in
      .env.example) continue ;;
      .env|.env.*|*.env|*.key|*.pem|*.p12|*.pfx|*.jks|*.keystore|*.ppk|id_rsa|id_ed25519|id_ecdsa|credentials.json|secrets.json|service-account*.json|service_account*.json|client_secret*.json|export_credentials.cfg|.git-credentials|.netrc|.pypirc)
        printf 'Publicação bloqueada. Verifique o arquivo sensível %q\n' "$caminho" >&2
        return 1 ;;
    esac
  done
}
git ls-files -z | confere
# Inclui arquivos locais ignorados que o Godot pode exportar.
find poker -name .godot -prune -o -type f -print0 | confere
if [[ $# -eq 1 ]]; then
  cd "$1"
  read -r esperado nome < SHA256SUMS.txt
  calculado=$(sha256sum PorCaria.exe)
  [[ "$nome" == PorCaria.exe && "$esperado" == "${calculado:0:64}" ]] || { echo 'O SHA-256 do executável diverge da publicação.' >&2; exit 1; }
fi
