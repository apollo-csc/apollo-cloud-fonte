#!/usr/bin/env bash
# =============================================================================
# mk-client-admin.sh — Par de admins padrão de uma instância Apollo Cloud
# =============================================================================
# Modelo (DECISOES "lockdown do admin do contratante", 13/jul):
#   - apollo-admin  = admin REAL do NC (grupo admin) — SÓ Apollo. Já nasce na
#     instalação (NEXTCLOUD_ADMIN_USER do compose); este script NÃO mexe nele.
#   - admin         = admin do CONTRATANTE: usuário comum + SUBADMIN do grupo
#     dos funcionários — cria/gerencia as contas do grupo dele na tela
#     "Contas" e NÃO vê nenhuma tela de administração (versão, apps, sistema).
#
# O que faz (idempotente): cria o grupo (se faltar) + o usuário (se faltar,
# senha de CLIENT_ADMIN_PASS ou gerada) + torna subadmin (via mk-subadmin.php
# ao lado — não existe occ p/ subadmin).
#
# USO (no servidor):
#   CRED_FILE=/caminho/seguro/credenciais.txt bash mk-client-admin.sh
#   CONTAINER=<nc> CLIENT_ADMIN=admin CLIENT_GROUP=funcionarios \
#     CLIENT_ADMIN_PASS=... CRED_FILE=... bash mk-client-admin.sh
# Senha gerada é gravada em CRED_FILE (chmod 600); sem CRED_FILE ela sai no
# stdout — cuidado com logs (tee do instalador!).
# =============================================================================
set -uo pipefail
export MSYS_NO_PATHCONV=1

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLIENT_ADMIN="${CLIENT_ADMIN:-admin}"
CLIENT_GROUP="${CLIENT_GROUP:-funcionarios}"
CRED_FILE="${CRED_FILE:-}"

c()   { printf '\033[%sm' "$1"; }
log() { echo "$(c '1;32')[apollo]$(c 0) $*"; }
warn(){ echo "$(c '1;33')[apollo:warn]$(c 0) $*"; }
die() { echo "$(c '1;31')[apollo:ERRO]$(c 0) $*" >&2; exit 1; }

if [ -z "${CONTAINER:-}" ]; then
  CONTAINER=$(docker ps --format '{{.Names}}\t{{.Image}}' \
    | awk -F'\t' '$2 ~ /nextcloud/ && $1 !~ /cron/ {print $1; exit}')
fi
[ -n "$CONTAINER" ] || die "não achei container Nextcloud — passe CONTAINER=<nome>"
occ() { docker exec -u www-data "$CONTAINER" php occ "$@"; }

log "container=$CONTAINER · admin do contratante=$CLIENT_ADMIN · grupo=$CLIENT_GROUP"

# Grupo dos funcionários (idempotente: erro de 'já existe' é tolerado)
occ group:add "$CLIENT_GROUP" 2>/dev/null && log "grupo '$CLIENT_GROUP' criado" \
  || log "grupo '$CLIENT_GROUP' já existia"

# Usuário admin do contratante
if occ user:info "$CLIENT_ADMIN" >/dev/null 2>&1; then
  log "usuário '$CLIENT_ADMIN' já existe (senha preservada)"
else
  PASS="${CLIENT_ADMIN_PASS:-$(openssl rand -base64 18 | tr -d '=+/')}"
  docker exec -e OC_PASS="$PASS" -u www-data "$CONTAINER" \
    php occ user:add --password-from-env \
      --display-name "Administrador" --group "$CLIENT_GROUP" "$CLIENT_ADMIN" \
    || die "user:add $CLIENT_ADMIN falhou"
  log "usuário '$CLIENT_ADMIN' criado no grupo '$CLIENT_GROUP'"
  if [ -n "$CRED_FILE" ]; then
    { echo ""; echo "Admin do contratante (subadmin do grupo $CLIENT_GROUP)"; \
      echo "Usuário: $CLIENT_ADMIN"; echo "Senha: $PASS"; } >> "$CRED_FILE"
    chmod 600 "$CRED_FILE"
    log "credenciais gravadas em $CRED_FILE (chmod 600)"
  elif [ -z "${CLIENT_ADMIN_PASS:-}" ]; then
    warn "SENHA GERADA de $CLIENT_ADMIN: $PASS  ← salvar AGORA (não ficará em outro lugar)"
  fi
fi

# Subadmin do grupo (não existe occ; usa o mk-subadmin.php ao lado)
[ -f "$HERE/mk-subadmin.php" ] || die "mk-subadmin.php não está ao lado deste script"
docker cp "$HERE/mk-subadmin.php" "$CONTAINER:/tmp/mk-subadmin.php"
docker exec -u www-data "$CONTAINER" php /tmp/mk-subadmin.php "$CLIENT_ADMIN" "$CLIENT_GROUP" \
  || die "mk-subadmin falhou"

log "verificação: $(occ user:info "$CLIENT_ADMIN" | grep -A2 "subadmin" | tr -d '\n' | tr -s ' ')"
log "OK — '$CLIENT_ADMIN' gerencia as contas do grupo '$CLIENT_GROUP' sem ver administração."
