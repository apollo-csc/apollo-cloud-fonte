#!/usr/bin/env bash
# Testa grava_link_fonte do install-apollo-cloud.sh sem Docker (docker falso).
# Uso: bash deploy/testes/apollo-541/instalador-fonte.sh   (sai 1 se algum falhar)
set -u
INST="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/install-apollo-cloud.sh"
falhas=0
REG=$(mktemp); trap 'rm -f "$REG"' EXIT
roda() {  # roda <variáveis...> ; imprime os valores gravados pelo occ e os avisos
  : > "$REG"
  env -i PATH=/usr/bin:/bin REG="$REG" "$@" bash -c '
    source <(sed "\$d" "$0")
    docker() { case "$*" in
        *config:app:get*) echo "${GRAVADO:-}" ;;
        *config:app:set*) a="$*"; echo "SET ${a##*--value=}" >> "$REG" ;;
      esac; return 0; }
    grava_link_fonte 2>&1' "$INST" 2>&1
  cat "$REG"
}
confere() {  # confere <nome> <padrão esperado> <saída>
  if printf '%s' "$3" | grep -qE -- "$2"; then echo "ok      $1"; else echo "FALHOU  $1"; printf '%s\n' "$3" | sed 's/^/        /'; falhas=$((falhas+1)); fi
}
nao() { if printf '%s' "$3" | grep -qE -- "$2"; then echo "FALHOU  $1"; falhas=$((falhas+1)); else echo "ok      $1"; fi; }

s=$(roda SOURCE_TAG=33.0.11-apollo-1.1.5)
confere "SOURCE_TAG vira URL da tag no espelho" 'SET https://github.com/apollo-csc/apollo-cloud-fonte/tree/33.0.11-apollo-1.1.5' "$s"
s=$(roda SOURCE_URL=https://exemplo.org/fonte SOURCE_TAG=ignorada)
confere "SOURCE_URL tem prioridade sobre SOURCE_TAG" 'SET https://exemplo.org/fonte$' "$s"
s=$(roda SOURCE_REPO=https://exemplo.org/espelho SOURCE_TAG=v1)
confere "SOURCE_REPO troca o espelho" 'SET https://exemplo.org/espelho/tree/v1' "$s"
s=$(roda SOURCE_URL=http://exemplo.org/fonte)
nao "recusa http (não grava)" 'SET ' "$s"
confere "avisa que precisa https" 'precisa começar com https' "$s"
s=$(roda)
nao "sem variável não grava nada" 'SET ' "$s"
confere "sem variável e sem valor gravado: avisa" 'não aparece' "$s"
s=$(roda GRAVADO=https://ja.gravado/x)
nao "sem variável e com valor gravado: mantém, sem aviso" 'SET |não aparece' "$s"

[ $falhas -eq 0 ] && echo -e "\nTUDO OK" || echo -e "\n$falhas FALHA(S)"
exit $([ $falhas -eq 0 ] && echo 0 || echo 1)
