#!/usr/bin/env bash
# =============================================================================
# aplicar-marca-apollo.sh — leva uma instância JÁ NO AR para a marca nova
# (brandbook "Apollo" de 01/11/2026; APOLLO-397). Substitui os antigos
# aplicar-tema-apollo.sh e aplicar-login-apollo.sh (marca verde).
#
# Usa as fases do próprio install-apollo-cloud.sh (sem rodar o main), na ordem:
#   FASE 3 theming (cor royal, fundo branco liso, logo, ícone, favicon, manifest)
#   FASE 5 assets  (tema e apollo_theme copiados LIMPOS + Satoshi)
#   FASE 6 patches (inclui o PWA branco do patch-theming-branding v2)
#   occ upgrade    (o apollo_theme subiu de versão: é o cache-buster do CSS)
#   tema claro para TODOS os usuários (decisão da direção, 17/nov/2026: quem
#     quiser volta ao escuro em Configurações pessoais → Aparência)
#   FASE 7 final   (graceful, cachebuster, limpa o cache do Redis sem derrubar sessões)
# Idempotente: pode rodar de novo.
#
# USO (como root no servidor, de dentro de uma cópia do repositório):
#   CONTAINER=<container> REDIS=<container-redis> REDIS_PASS=... \
#     [SATOSHI_DIR=/opt/apollo-cloud/fontes-privadas/satoshi] bash aplicar-marca-apollo.sh
#   (o hq: CONTAINER=<container> REDIS=<container-redis> ...)
# PULAR_TEMA_CLARO=1 não mexe na escolha de tema de ninguém.
# =============================================================================
set -uo pipefail
HERE_APLICAR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER="${INSTALLER:-$HERE_APLICAR/install-apollo-cloud.sh}"
: "${CONTAINER:?defina CONTAINER}" "${REDIS:?defina REDIS}"
# shellcheck disable=SC1090
MODE=prod
source <(sed '$d' "$INSTALLER")
HERE="$(dirname "$INSTALLER")"
BRAND="$HERE/../brand"

wait_for_nc
occ status 2>/dev/null | grep -q 'maintenance: true' && die "instância em maintenance — conferir antes"

fase_theming
fase_assets
fase_patches
log "occ upgrade (apollo_theme $(grep -o '<version>[^<]*' "$HERE/apollo_theme/appinfo/info.xml" | cut -d'>' -f2))"
occ upgrade | tail -2

if [ "${PULAR_TEMA_CLARO:-0}" = 1 ]; then
  log "tema dos usuários: não mexido (PULAR_TEMA_CLARO=1)"
else
  log "tema claro para todos os usuários"
  n=0
  # ⚠️ nomes com espaço: --output=json + while read (nunca for-in)
  while IFS= read -r u; do
    occ user:setting "$u" theming enabled-themes '["light"]' >/dev/null && n=$((n+1))
  done < <(occ user:list --output=json | python3 -c "import json,sys;[print(u) for u in json.load(sys.stdin)]")
  log "  $n usuário(s) no tema claro"
fi

fase_final
# A FASE 7 grava cachebuster=1 (feita para instância nova). Numa instância no ar
# ele já pode valer 1: sem SUBIR o número, o navegador segura logo e favicon antigos.
cb=$(occ config:app:get theming cachebuster 2>/dev/null | tr -dc 0-9)
occ config:app:set theming cachebuster --value="$(( ${cb:-0} + $(date +%s) % 100000 ))" >/dev/null
limpa_cache_redis >/dev/null   # sessões ficam: ninguém é deslogado
log "Marca nova aplicada em $CONTAINER (cachebuster novo)."
