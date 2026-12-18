#!/usr/bin/env bash
# pos-upgrade-apollo-cloud.sh — reaplica a marca Apollo depois de um upgrade de imagem do Nextcloud.
# O entrypoint da imagem oficial regrava o core (/var/www/html, menos config/data/custom_apps/themes),
# então o que o instalador grava no core se perde: o manifest estatico do PWA e os patches da FASE 6.
# Usa as funcoes do proprio install-apollo-cloud.sh (sem rodar o main) e executa só:
#   manifest do PWA (trecho da FASE 3) -> FASE 6 (patches) -> FASE 7 (graceful, cachebuster, cache do Redis sem derrubar sessões)
#   e, se vier SOURCE_TAG/SOURCE_URL, atualiza o link do código-fonte (AGPL; APOLLO-541) para a tag da versão nova.
# USO: CONTAINER=<container> REDIS=<container-redis> [REDIS_PASS=...] [SOURCE_TAG=<tag do espelho>] bash pos-upgrade-apollo-cloud.sh
set -uo pipefail
INSTALLER="${INSTALLER:-/opt/apollo-cloud/deploy/install-apollo-cloud.sh}"
: "${CONTAINER:?defina CONTAINER}" "${REDIS:?defina REDIS}"
# carrega helpers e fases sem a ultima linha (main "$@")
# shellcheck disable=SC1090
source <(sed '$d' "$INSTALLER")
HERE="$(dirname "$INSTALLER")"
wait_for_nc
if occ status 2>/dev/null | grep -q 'maintenance: true'; then die "instancia em maintenance — conferir o upgrade antes"; fi
dcp "$HERE/apollo-manifest.json" /var/www/html/core/img/manifest.json && chwn /var/www/html/core/img/manifest.json \
  && log "PWA manifest da marca aplicado (/core/img/manifest.json)"
grava_link_fonte
fase_patches
fase_final
