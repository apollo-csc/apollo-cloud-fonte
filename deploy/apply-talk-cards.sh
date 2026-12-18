#!/usr/bin/env bash
# =============================================================================
# apply-talk-cards.sh — Cards Apollo na home do Talk (ilustrações do dashboard)
# =============================================================================
# As artes emerald (600×600, brand/talk-cards-apollo/) substituem as azuis do
# fornecedor em custom_apps/spreed/img/dashboard/. Era um passo MANUAL do lab
# (docker cp) que nunca entrou no instalador — a produção de 12/jul subiu azul
# por isso. Agora o instalador chama este script (FASE 6) e ele também roda
# avulso em instâncias no ar.
#
# ⚠️ O caminho é do APP spreed → upgrade do spreed SOBRESCREVE; re-rodar após
#    upgrade (mesma família dos patches do spreed).
# ⚠️ Os <img> do dashboard não têm ?v= (cache-bust) → navegador segura as azuis
#    até um hard-reload (Ctrl+Shift+R).
#
# USO:
#   bash apply-talk-cards.sh                          # fonte: ../brand/talk-cards-apollo
#   CARDS_DIR=/tmp/talk-cards bash apply-talk-cards.sh
#   CONTAINER=deploy-cloud-1 bash apply-talk-cards.sh
# =============================================================================
set -uo pipefail
export MSYS_NO_PATHCONV=1

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CARDS_DIR="${CARDS_DIR:-$HERE/../brand/talk-cards-apollo}"
DEST=/var/www/html/custom_apps/spreed/img/dashboard

c()   { printf '\033[%sm' "$1"; }
log() { echo "$(c '1;32')[apollo]$(c 0) $*"; }
warn(){ echo "$(c '1;33')[apollo:warn]$(c 0) $*"; }
die() { echo "$(c '1;31')[apollo:ERRO]$(c 0) $*" >&2; exit 1; }
winpath(){ if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }

if [ -z "${CONTAINER:-}" ]; then
  CONTAINER=$(docker ps --format '{{.Names}}\t{{.Image}}' \
    | awk -F'\t' '$2 ~ /nextcloud/ && $1 !~ /cron/ {print $1; exit}')
fi
[ -n "$CONTAINER" ] || die "não achei container Nextcloud rodando — passe CONTAINER=<nome>"
[ -d "$CARDS_DIR" ] || die "pasta das artes não existe: $CARDS_DIR (passe CARDS_DIR=<dir>)"
docker exec "$CONTAINER" test -d "$DEST" || die "spreed não instalado? não existe $DEST"

# Mapeamento (DECISOES 1.0.10): balão→meetings · @→mentions · sino→reminders
# (welcome.png fica de fora — sem versão Apollo; o CSS do apollo_theme a esconde)
ok=0
for f in meetings.png mentions.png reminders.png; do
  if [ -f "$CARDS_DIR/$f" ]; then
    docker cp "$(winpath "$CARDS_DIR/$f")" "$CONTAINER:$DEST/$f" && { log "  aplicado: $f"; ok=$((ok+1)); } \
      || warn "  docker cp falhou: $f"
  else warn "  ausente na fonte: $CARDS_DIR/$f"; fi
done
docker exec "$CONTAINER" chown -R www-data:www-data "$DEST"
[ "$ok" -eq 3 ] && log "OK — 3 cards Apollo no dashboard do Talk (hard-reload no navegador p/ ver)" \
               || warn "aplicados $ok/3 — conferir avisos acima"
