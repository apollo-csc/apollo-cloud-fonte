#!/usr/bin/env bash
# =============================================================================
# apply-pwa-branding.sh — PWA "ApolloCloud" (nome + nuvem lisa) numa instância no ar
# =============================================================================
# Reaplica em instância JÁ INSTALADA tudo que define a identidade do PWA:
#   1. patch-theming-branding.php (4 patches no app theming: fundo #141414,
#      ícone = apollocloud-pwa-512.png, 1 manifest único, nome "ApolloCloud" +
#      splash/barra #141414)
#   2. apollo-manifest.json -> /core/img/manifest.json (manifest ESTÁTICO do login)
#   3. limpa touchIcon-*/favIcon-* cacheados no appdata (gerados com a arte antiga)
#   4. INCREMENTA o cachebuster do theming (o ?v= dos ícones/manifest)
#   5. redis FLUSHALL
#
# ⚠️ /apps/theming é sobrescrito em UPGRADE do NC → re-rodar este script.
# ⚠️ Cliente: PWA já instalado atualiza nome/ícone quando o navegador revalida
#    o manifest (Chrome: até ~1 dia). P/ ver na hora: desinstalar e reinstalar
#    o app, ou chrome://apps. O prompt "Instalar app" novo já vem certo.
#
# USO (no servidor ou no lab):
#   bash apply-pwa-branding.sh                       # auto-detecta containers
#   CONTAINER=deploy-cloud-1 REDIS_PASS=xxx bash apply-pwa-branding.sh
# =============================================================================
set -uo pipefail
export MSYS_NO_PATHCONV=1

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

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
if [ -z "${REDIS:-}" ]; then
  REDIS=$(docker ps --format '{{.Names}}\t{{.Image}}' \
    | awk -F'\t' '$2 ~ /redis/ {print $1; exit}')
fi

occ() { docker exec -u www-data "$CONTAINER" php occ "$@"; }
dcp() { docker cp "$(winpath "$1")" "$CONTAINER:$2"; }

# 0) a arte é a FONTE do ícone (patch 5 serve o PNG cru) — copiar SEMPRE que
#    existir localmente, p/ o container refletir a versão do repo
if [ -f "$HERE/theme-apollo/core/img/apollocloud-pwa-512.png" ]; then
  dcp "$HERE/theme-apollo/core/img/apollocloud-pwa-512.png" /var/www/html/themes/apollo/core/img/apollocloud-pwa-512.png \
    && docker exec "$CONTAINER" chown www-data:www-data /var/www/html/themes/apollo/core/img/apollocloud-pwa-512.png \
    && log "apollocloud-pwa-512.png atualizado no tema do container"
else
  docker exec "$CONTAINER" test -f /var/www/html/themes/apollo/core/img/apollocloud-pwa-512.png \
    || die "apollocloud-pwa-512.png não está nem no container nem em $HERE/theme-apollo"
fi

# 1) patches no app theming
dcp "$HERE/patch-theming-branding.php" /tmp/patch-theming-branding.php || die "docker cp do patch falhou"
docker exec -u www-data "$CONTAINER" php /tmp/patch-theming-branding.php || die "patch-theming-branding.php falhou — ver erros acima (NÃO segui adiante)"

# 2) manifest estático do login
dcp "$HERE/apollo-manifest.json" /var/www/html/core/img/manifest.json \
  && docker exec "$CONTAINER" chown www-data:www-data /var/www/html/core/img/manifest.json \
  && log "manifest estático do login aplicado (/core/img/manifest.json)" \
  || warn "não consegui aplicar o manifest estático"

# 2b) favicon: regenerar da MESMA arte (nuvem crua transparente) e subir no theming
#     — o ICO enviado via occ persiste no NC; sem este passo uma instância antiga
#     segue servindo o favicon da época do upload (foi o caso da arte pixel).
if [ -f "$HERE/make-ico.php" ]; then
  dcp "$HERE/make-ico.php" /tmp/make-ico.php \
    && docker exec -u www-data "$CONTAINER" sh -c 'cp /var/www/html/themes/apollo/core/img/apollocloud-pwa-512.png /tmp/apollocloud-pwa-512.png && php /tmp/make-ico.php /tmp/apollocloud-pwa-512.png /tmp/favicon-apollo.ico' \
    && occ theming:config favicon /tmp/favicon-apollo.ico >/dev/null \
    && log "favicon regenerado da nuvem crua e aplicado no theming" \
    || warn "não consegui regenerar/aplicar o favicon"
else
  warn "make-ico.php ausente — favicon não regenerado"
fi

# 3) ícones gerados com a arte antiga ficam cacheados no appdata — apagar
docker exec -u www-data "$CONTAINER" sh -c 'rm -f /var/www/html/data/appdata_*/theming/global/*/touchIcon-* /var/www/html/data/appdata_*/theming/global/*/favIcon-* 2>/dev/null' || true
log "ícones cacheados do theming apagados (serão regerados com a nuvem nova)"

# 4) cachebuster: INCREMENTA (o instalador fixa em 1; aqui é sempre +1)
CB=$(occ config:app:get theming cachebuster 2>/dev/null | tr -dc '0-9')
CB=$(( ${CB:-0} + 1 ))
occ config:app:set theming cachebuster --value="$CB" >/dev/null && log "cachebuster do theming -> $CB"

# 5) caches de PHP/redis
if [ -n "$REDIS" ]; then
  if [ -n "${REDIS_PASS:-}" ]; then docker exec "$REDIS" redis-cli -a "$REDIS_PASS" FLUSHALL >/dev/null 2>&1; \
  else docker exec "$REDIS" redis-cli FLUSHALL >/dev/null 2>&1; fi \
    && log "redis FLUSHALL ($REDIS)" || warn "redis FLUSHALL falhou (container $REDIS)"
else
  warn "container redis não encontrado — pulei o FLUSHALL"
fi

log "OK — validar: curl -s https://<dominio>/index.php/apps/theming/manifest/files (nome ApolloCloud, cores #141414)"
log "            e o ícone: https://<dominio>/apps/theming/icon?v=$CB (nuvem lisa)"
